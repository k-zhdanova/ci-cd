# lesson-5 — Terraform (S3+DynamoDB backend, VPC, ECR)

## Структура
- **modules/s3-backend** — S3-бакет (versioning + SSE) і DynamoDB для блокування стейтів.
- **modules/vpc** — VPC з 3 публічними та 3 приватними підмережами, IGW, NAT, маршрути.
- **modules/ecr** — ECR-репозиторій зі скануванням та lifecycle.

## Підготовка
1. Встановіть Terraform >= 1.5, налаштуйте AWS креденшели (`aws configure` або через ENV).
2. У `variables.tf` задайте:
   - `tf_state_bucket_name` — **унікальну** назву бакета (наприклад, `katherine-tfstate-12345`).
   - (за потреби) region/AZs/ім'я VPC/ECR.

## Bootstrapping бекенду 
Поки S3/DynamoDB не існують — використовуйте **локальний** бекенд:
1. Залиште `backend.tf` закоментованим (або порожнім).
2. Створіть S3/DynamoDB локально:
   ```bash
   terraform init
   terraform plan -target=module.s3_backend
   terraform apply -target=module.s3_backend
3. Розкоментуйте backend.tf, укажіть bucket/key/region/table.

4. Перемістіть стейт:

   ```bash
   terraform init -migrate-state


  Команди
   ```bash
   terraform init
   terraform plan
   terraform apply
   terraform destroy
