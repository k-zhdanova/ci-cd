#!/usr/bin/env bash
set -e

# Очікуємо, поки підніметься Postgres
echo "Waiting for Postgres at ${DB_HOST}:${DB_PORT}..."
until nc -z "${DB_HOST:-db}" "${DB_PORT:-5432}"; do
  sleep 0.5
done
echo "Postgres is up."

# Створити порожній проєкт, якщо ще не ініціалізований
if [ ! -f "/app/manage.py" ]; then
  echo "Creating Django project..."
  django-admin startproject config /app
fi

# Міграції та запуск dev-сервера
python /app/manage.py migrate --noinput
python /app/manage.py runserver 0.0.0.0:8000
