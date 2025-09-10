# Lesson 7 — EKS + ECR + Helm (Django з HPA та ConfigMap)

Terraform піднімає **EKS** і **ECR**; Docker-образ Django пушиться в ECR; **Helm** деплоїть додаток з **Service: LoadBalancer**, **HPA (2–6, CPU>70%)** і **ConfigMap** для env.

---

## Передумови
- Terraform ≥ 1.5, AWS CLI, kubectl, Helm, Docker.
- Налаштований AWS профіль (`aws configure`), регіон за замовчуванням — `us-west-2`.

---

## Команди

Bootstrap бекенду стейтів (локально), потім — міграція в S3

```bash
cd lesson-7

# створити S3/DynamoDB локально (backend.tf поки закоментований)
terraform init
terraform apply -target=module.s3_backend -auto-approve

# розкоментуйте backend.tf, підставте bucket/key/region/table і перенесіть стейт
terraform init -migrate-state
```

Розгорнути інфраструктуру (VPC, ECR, EKS)

```bash
terraform apply -auto-approve
```

Підключити kubectl до кластера

```bash
aws eks update-kubeconfig --region us-west-2 --name $(terraform output -raw eks_cluster_name)
kubectl get nodes
```

Встановити Metrics Server (необхідний для HPA)

```bash
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update
helm upgrade --install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --set args="{--kubelet-insecure-tls}"
```

Зібрати й запушити образ Django в ECR

```bash
ECR=$(terraform output -raw ecr_repository_url)

aws ecr get-login-password --region us-west-2 \
| docker login --username AWS --password-stdin ${ECR%/*}

docker build -t django-app:latest path/to/your/django/
docker tag django-app:latest $ECR:latest
docker push $ECR:latest
```
Деплой Helm-чарта

У charts/django-app/values.yaml вкажіть змінні середовища в секції env: (нижче приклад).

Деплой із передачою image.repository та image.tag:

```bash
helm upgrade --install django charts/django-app \
  --set image.repository=$(terraform output -raw ecr_repository_url) \
  --set image.tag=latest
```

Отримати зовнішню адресу:

```bash
kubectl get svc django -w
```

Налаштування Helm (мінімум)
charts/django-app/values.yaml — ключові параметри:

```yaml
image:
  repository: "<ACCOUNT_ID>.dkr.ecr.us-west-2.amazonaws.com/lesson-7-ecr"
  tag: "latest"
  pullPolicy: IfNotPresent

service:
  type: LoadBalancer
  port: 80
  targetPort: 8000

replicaCount: 2

hpa:
  enabled: true
  minReplicas: 2
  maxReplicas: 6
  targetCPUUtilizationPercentage: 70

env:
  DJANGO_SETTINGS_MODULE: "project.settings"
  DEBUG: "false"
  ALLOWED_HOSTS: "*"
  # DATABASE_URL: "postgres://..."

```

ConfigMap генерується з env: і підключається в Deployment через envFrom: configMapRef.

Очищення (щоб не витрачати кошти)
```bash
helm uninstall django || true
terraform destroy
```