# Final Project — DevOps інфраструктура на AWS (Terraform + EKS + ECR + RDS/Aurora + Jenkins + Argo CD + Monitoring)

Мета: з нуля розгорнути повний стек для CI/CD і моніторингу на AWS:
- **VPC** (публічні/приватні сабнети, NAT/IGW)
- **EKS** (кластер Kubernetes + node group + EBS CSI)
- **ECR** (реєстр контейнерів)
- **RDS/Aurora** (універсальний модуль БД)
- **Jenkins** (CI, Kaniko-агент)
- **Argo CD** (GitOps CD + Argo Application)
- **Prometheus + Grafana** (моніторинг)

> Проєкт зібраний як набір Terraform-модулів. Після `terraform apply` у вас працює кластер, CI/CD і моніторинг.

---

## Передумови

- **Інструменти:** Terraform ≥ 1.5, AWS CLI, kubectl, Helm, Docker.
- **AWS обліковка** з правами на: VPC, EC2, EKS, IAM, ECR, RDS, S3, DynamoDB.
- **State backend:** S3 + DynamoDB (створюється модулем `s3-backend`, потім підключаємо у `backend.tf`).
- (Опційно) **Два репозиторії**:
  - *app-repo* з Django (`Dockerfile`, `Jenkinsfile`)
  - *helm-repo* з чартом `charts/django-app` (Argo CD слідкує за ним)

---

## Швидкий старт

### 0) Клон
```bash
git clone <ваш репозиторій з цим проєктом>
cd Project
```

### 1) Bootstrap бекенду стейту (одноразово)
```bash
terraform init
terraform apply -target=module.s3_backend -auto-approve
# Підставте значення в backend.tf (bucket/key/region/table), розкоментуйте бекенд:
# terraform init -migrate-state
```

### 2) Змінні (за потреби)
- Відредагуйте `variables.tf` або використовуйте `-var` / `*.tfvars`.
- Ключові параметри:
  - `aws_region`, `environment`
  - VPC (`vpc_cidr_block`, `public_subnets`, `private_subnets`, `availability_zones`)
  - EKS (`cluster_name`, `kubernetes_version`, розмір нод)
  - RDS/Aurora (`use_aurora`, `engine_family`, версії, `db_master_username/password`, `db_name`)
  - Jenkins/ArgoCD/Monitoring (namespaces, версії чартів)
  - `helm_repo_url`, `helm_repo_branch`, `helm_chart_path` (для Argo CD)

### 3) Деплой інфраструктури
```bash
terraform apply -auto-approve
```
Очікувані **outputs**:
- `eks_cluster_name`, `eks_cluster_endpoint`
- `ecr_repository_url`
- `rds_engine`, `rds_endpoint`, `rds_port`
- `jenkins_url` (ClusterIP/LB всередині кластера)
- `argocd_url` (ClusterIP/LB всередині кластера)
- підказка для Grafana порт-форвардингу

### 4) kubeconfig і базова перевірка
```bash
aws eks update-kubeconfig --region <your-region> --name $(terraform output -raw eks_cluster_name)

kubectl get nodes
kubectl get all -n jenkins
kubectl get all -n argocd
kubectl get all -n monitoring
```

---

## Як користуватися

### Jenkins (CI)
1. Отримайте доступ:
   - Через Service типу **LoadBalancer** (якщо ввімкнено) **або** порт-форвардинг:
     ```bash
     kubectl -n jenkins port-forward svc/jenkins 8080:8080
     # Відкрийте http://localhost:8080
     ```
2. Пароль адміна:
   - подивіться таємницю в `jenkins` namespace (`kubectl get secret -n jenkins -o yaml | grep -i admin`), або зі значення `jenkins_admin_pass` в outputs (підказка).
3. Pipeline:
   - *Рекомендовано:* Multi-branch pipeline з вашим **app-repo** (де є `Jenkinsfile`).
   - Під час виконання:
     - **Kaniko** збирає образ з `Django/Dockerfile`
     - пушить у **ECR** (`ecr_repository_url`)
     - оновлює **helm-repo** (`charts/django-app/values.yaml`: `image.repository`, `image.tag`)
     - пушить коміт у `main`.

> Для доступу до helm-репозиторію додайте у Jenkins SSH-ключ (credentials ID, використовуваний у `Jenkinsfile`).

### Argo CD (CD)
1. Доступ:
   ```bash
   kubectl -n argocd port-forward svc/argo-cd-argocd-server 8081:443
   # Відкрийте https://localhost:8081 (може бути self-signed)
   ```
2. Вхід:
   - пароль з секрету `argocd-initial-admin-secret`:
     ```bash
     kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d; echo
     ```
3. Після оновлення `values.yaml` у **helm-repo** Argo CD автоматично синхронізує застосунок (**Automated Sync** ввімкнено).

### Моніторинг (Prometheus + Grafana)
- Проєкт встановлює **kube-prometheus-stack**:
  ```bash
  kubectl -n monitoring port-forward svc/kube-prometheus-grafana 3000:80
  # Відкрийте http://localhost:3000 (за змовчуванням admin/admin, якщо не змінено)
  ```
- Перевірте дашборди Kubernetes, workloads, HPA тощо.

---

## Робочі оточення

- **ECR:** URI з `terraform output ecr_repository_url`. Використовується Jenkins/kaniko.
- **RDS/Aurora:** ендпойнт і порт з outputs. У Production рекомендується:
  - `db_deletion_protection = true`
  - передача пароля через **AWS Secrets Manager / SSM**
  - обмеження доступу SG→SG замість CIDR.

---

## Типові операції

### Локальний збір образу (разово)
```bash
aws ecr get-login-password --region <region> | docker login --username AWS --password-stdin <ACCOUNT_ID>.dkr.ecr.<region>.amazonaws.com
cd Django
docker build -t web:dev .
docker tag web:dev <ECR_REPO>:dev
docker push <ECR_REPO>:dev
```

### Перевірка сервісів
```bash
kubectl get svc -n jenkins
kubectl get svc -n argocd
kubectl get svc -n monitoring
kubectl get hpa -A
```

---

## Налаштування змінних (ключові)

- **Регіон/оточення:** `aws_region`, `environment`
- **VPC:** `vpc_cidr_block`, `public_subnets`, `private_subnets`, `availability_zones`
- **EKS:** `cluster_name`, `kubernetes_version`, `desired_size/min/max`, `instance_types`
- **RDS/Aurora:** `use_aurora`, `engine_family`, `rds_engine(_version)`, `aurora_engine(_version)`, `db_master_username/password`, `db_name`, `db_allowed_cidrs`, `db_port`
- **Argo CD App:** `helm_repo_url`, `helm_repo_branch`, `helm_chart_path`, `helm_release_name`

---

## Знищення ресурсів (щоб не витрачати кошти)

```bash
# (Опційно) Відв’яжіть Application в Argo CD:
kubectl -n argocd delete application django-app || true

terraform destroy
```

> ⚠️ Якщо бекенд S3/DynamoDB керується цим самим стейтом — повний `destroy` видалить і state-бекенд.
