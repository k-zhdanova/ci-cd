#!/usr/bin/env bash
set -euo pipefail

# ========= pretty print =========
info(){ printf "\033[1;34m[INFO]\033[0m %s\n" "$*"; }
ok(){   printf "\033[1;32m[OK]\033[0m   %s\n" "$*"; }
warn(){ printf "\033[1;33m[WARN]\033[0m %s\n" "$*"; }
err(){  printf "\033[1;31m[ERR]\033[0m  %s\n" "$*" >&2; }

UNAME="$(uname -s)"

SUDO=""
if [ "${EUID:-$(id -u)}" -ne 0 ]; then
  if command -v sudo >/dev/null 2>&1; then SUDO="sudo"; else
    err "Потрібні root-права або встановлений sudo."; exit 1
  fi
fi

have(){ command -v "$1" >/dev/null 2>&1; }

# -------- пакетний менеджер (визначаємо лише коли треба встановлювати) --------
PM=""
detect_pm(){
  if   have apt-get; then PM="apt"
  elif have dnf;     then PM="dnf"
  elif have yum;     then PM="yum"
  elif have zypper;  then PM="zypper"
  else PM=""; return 1
  fi
}

pm_update(){
  case "$PM" in
    apt)    $SUDO apt-get update -y ;;
    dnf)    $SUDO dnf -y makecache ;;
    yum)    $SUDO yum -y makecache ;;
    zypper) $SUDO zypper -n refresh ;;
  esac
}

pm_install(){ # $@ packages
  case "$PM" in
    apt)    $SUDO apt-get install -y "$@" ;;
    dnf)    $SUDO dnf -y install "$@" ;;
    yum)    $SUDO yum -y install "$@" ;;
    zypper) $SUDO zypper -n install --no-confirm "$@" ;;
  esac
}

# -------- Docker --------
setup_docker_repo_and_install(){
  case "$PM" in
    apt)
      pm_update
      pm_install ca-certificates curl gnupg
      $SUDO install -m 0755 -d /etc/apt/keyrings
      if [ ! -f /etc/apt/keyrings/docker.gpg ]; then
        . /etc/os-release
        curl -fsSL "https://download.docker.com/linux/${ID}/gpg" \
          | $SUDO gpg --dearmor -o /etc/apt/keyrings/docker.gpg
        $SUDO chmod a+r /etc/apt/keyrings/docker.gpg
      fi
      . /etc/os-release
      arch="$(dpkg --print-architecture)"
      echo "deb [arch=${arch} signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${ID} ${VERSION_CODENAME} stable" \
        | $SUDO tee /etc/apt/sources.list.d/docker.list >/dev/null
      pm_update
      pm_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
      ;;
    dnf|yum)
      pm_update
      pm_install dnf-plugins-core || true
      if have dnf; then
        $SUDO dnf config-manager --add-repo https://download.docker.com/linux/fedora/docker-ce.repo 2>/dev/null || \
        $SUDO dnf config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo 2>/dev/null || true
      else
        $SUDO yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo 2>/dev/null || true
      fi
      pm_update
      pm_install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
      ;;
    zypper)
      pm_update
      pm_install docker || true
      pm_install docker-compose 2>/dev/null || true
      ;;
  esac
  have systemctl && $SUDO systemctl enable --now docker || true
}

install_docker(){
  if have docker; then
    ok "Docker вже встановлено: $(docker --version | head -n1)"
  else
    info "Встановлення Docker Engine через $PM"
    setup_docker_repo_and_install
    ok "Docker встановлено"
  fi

  if docker compose version >/dev/null 2>&1; then
    ok "Docker Compose v2: $(docker compose version | head -n1)"
  elif have docker-compose; then
    info "Налаштовую сумісність 'docker compose' → 'docker-compose'"
    $SUDO mkdir -p /usr/local/lib/docker-compose-wrapper
    cat <<'SH' | $SUDO tee /usr/local/bin/docker >/dev/null
#!/usr/bin/env bash
if [ "$1" = "compose" ]; then shift; exec docker-compose "$@"; else exec /usr/bin/docker "$@"; fi
SH
    $SUDO chmod +x /usr/local/bin/docker
    ok "Сумісність налаштовано"
  else
    warn "Docker Compose не знайдено. Встанови docker-compose-plugin або пакет docker-compose."
  fi

  user="${SUDO_USER:-$USER}"
  if getent group docker >/dev/null 2>&1; then
    if ! id -nG "$user" | tr ' ' '\n' | grep -qx docker; then
      $SUDO usermod -aG docker "$user" || true
      warn "Користувача $user додано до групи docker. Перелогінься."
    else ok "Користувач $user вже в групі docker"; fi
  fi
}

# -------- Python & Django --------
choose_python(){ for v in 3.12 3.11 3.10 3.9; do have "python$v" && { echo "python$v"; return; }; done; have python3 && echo python3 || echo ""; }
ensure_python(){
  local py; py="$(choose_python || true)"
  if [ -n "$py" ] && "$py" - <<'PY' >/dev/null 2>&1
import sys; raise SystemExit(0 if sys.version_info[:2] >= (3,9) else 1)
PY
  then ok "Python: $($py --version 2>&1)"; PY="$py"
  else
    info "Встановлення Python через $PM"
    case "$PM" in
      apt)    pm_update; pm_install python3 python3-pip python3-venv ;;
      dnf|yum)pm_update; pm_install python3 python3-pip python3-virtualenv || pm_install python3 python3-pip ;;
      zypper) pm_update; pm_install python3 python3-pip python3-venv || pm_install python3 python3-pip ;;
    esac
    PY="$(choose_python || true)"; [ -z "$PY" ] && err "Python не знайдено після встановлення" && exit 1
    ok "Python: $($PY --version 2>&1)"
  fi
  "$PY" -m pip --version >/dev/null 2>&1 || "$PY" -m ensurepip --upgrade || true
  "$PY" -m pip install -U pip >/dev/null 2>&1 || true
}
install_django(){
  info "Перевірка Django…"
  if "$PY" - <<'PY' >/dev/null 2>&1
import django
PY
  then ok "Django вже встановлено (інтерпретатор: ${PY})"
  else
    if [ "${EUID:-$(id -u)}" -eq 0 ]; then
      "$PY" -m pip install -U --break-system-packages django || "$PY" -m pip install -U django
    else
      "$PY" -m pip install -U --user django
      echo ":$PATH:" | grep -q ":$HOME/.local/bin:" || warn "Додай $HOME/.local/bin у PATH."
    fi
    ok "Django: $("$PY" - <<'PY'
import django; print(django.get_version())
PY
)"
  fi
}

maybe_install_htop(){
  if [ "$UNAME" != "Darwin" ] && ! have htop; then
    info "Встановлення htop"
    pm_update; pm_install htop || true
  fi
}

# -------- DIAG (Linux/macOS) --------
diag_linux(){
  echo "===== ПРОЦЕСИ ====="; ps -ef | head -n 10 || true
  echo; echo "top (batch, 1 зйомка):"; top -b -n1 | head -n 15 || true
  echo; echo "===== СЛУЖБИ ====="
  if have systemctl; then $SUDO systemctl status docker --no-pager || true
  else echo "systemctl недоступний (наприклад, WSL або мінімальний дистрибутив)"; fi
  echo; echo "===== МЕРЕЖА ====="
  echo "# Маршрути:"; ip route || true
  echo; echo "# Ping 8.8.8.8:"; ping -c 2 -W 2 8.8.8.8 || true
  echo; echo "# DNS (systemd-resolved):"
  if have resolvectl; then resolvectl status || true
  else $SUDO systemctl status systemd-resolved --no-pager 2>/dev/null || true; fi
  echo; echo "===== БРАНДМАУЕР ====="
  if have ufw; then ufw status || true; else echo "ufw не встановлено."; fi
  echo; echo "Готово."
}

diag_macos(){
  echo "===== ПРОЦЕСИ ====="; ps aux | head -n 10 || true
  echo; echo "top (1 зйомка):"; top -l 1 | head -n 15 || true
  echo; echo "===== СЛУЖБИ (launchctl/brew) ====="
  command -v brew >/dev/null 2>&1 && brew services list || echo "brew services недоступні."
  launchctl list | head -n 10 || true
  echo; echo "===== МЕРЕЖА ====="
  echo "# Default route:"; route -n get default 2>/dev/null | sed -n 's/ *gateway: */gateway: /p' || true
  echo "# Таблиця маршрутів:"; netstat -nr | head -n 10 || true
  echo "# Ping 8.8.8.8:"; ping -c 2 -W 2000 8.8.8.8 || true
  echo "# DNS:"; scutil --dns | sed -n '/nameserver\[[0-9]\+\]/p' || true
}

usage(){
cat <<'HLP'
Використання:
  ./install_dev_tools.sh         # (Linux) встановити Docker, Compose v2, Python>=3.9, Django
  ./install_dev_tools.sh diag    # діагностика процесів/служб/мережі (Linux або macOS)
  ./install_dev_tools.sh -h      # допомога
HLP
}

main(){
  case "${1:-}" in
    "" )
      if [ "$UNAME" = "Darwin" ]; then
        err "Цей режим установки працює тільки на Linux (Ubuntu/Debian/Fedora/CentOS/openSUSE). Запусти у ВМ/WSL."
        exit 1
      fi
      detect_pm || { err "Не знайдено пакетний менеджер apt/dnf/yum/zypper (Linux)."; exit 1; }
      pm_update
      install_docker
      ensure_python
      install_django
      maybe_install_htop
      echo
      ok "Перевірка версій:"
      echo "  $(docker --version 2>/dev/null || echo 'docker: недоступний')"
      echo "  $(docker compose version 2>/dev/null | head -n1 || echo 'docker compose: недоступний')"
      echo "  $(${PY:-python3} --version 2>/dev/null || echo 'python: недоступний')"
      echo "  Django: $(${PY:-python3} - <<'PY' 2>/dev/null || echo 'н/д'
import django; print(django.get_version())
PY
)"
      warn "Якщо додалися до групи docker — перелогінься."
      ;;
    diag )
      if [ "$UNAME" = "Darwin" ]; then diag_macos; else diag_linux; fi
      ;;
    -h|--help ) usage ;;
    * ) usage; exit 1 ;;
  esac
}
main "$@"
