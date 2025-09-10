## Jenkins + Terraform + ECR + Helm + Argo CD (Lesson 8–9)

Мета: повний GitOps-конвеєр для Django: збірка Docker-образу → пуш в ECR → оновлення тега в Helm-чарті → Argo CD автоматично синхронізує деплой у EKS.

Передумови

 - Terraform ≥ 1.5, Helm, kubectl, AWS CLI, Docker.

 - Доступ до AWS з правами на S3/DynamoDB/ECR/EKS.

 - Два репозиторії:

     - app-repo (код Django, Dockerfile, Jenkinsfile).

     - helm-repo (чарт charts/django-app, де змінюється values.yaml).

## Швидкий старт

Каталог проєкту: Project/

1) Bootstrap бекенду Terraform (S3 + DynamoDB)

```bash
cd Project
terraform init
terraform apply -target=module.s3_backend -auto-approve
# розкоментуйте backend.tf і підставте свій bucket/key/region/table
terraform init -migrate-state
```

2) Розгорнути інфраструктуру (VPC, ECR, EKS, Jenkins, Argo CD)
```bash
terraform apply -auto-approve
```
Очікувані outputs:

 - ecr_repository_url — URI ECR (наприклад, 123456789012.dkr.ecr.us-west-2.amazonaws.com/lesson-8-9-ecr).

 - eks_cluster_name, eks_cluster_endpoint — дані кластера.

 - jenkins_url, jenkins_admin_pass — доступ до Jenkins.

 - argocd_url, argocd_admin_pass — доступ до Argo CD.

3) kubectl доступ та метрики HPA
```bash
aws eks update-kubeconfig --region us-west-2 --name $(terraform output -raw eks_cluster_name)
kubectl get nodes
# metrics-server (для HPA)
helm repo add metrics-server https://kubernetes-sigs.github.io/metrics-server/
helm repo update
helm upgrade --install metrics-server metrics-server/metrics-server \
  --namespace kube-system \
  --set args="{--kubelet-insecure-tls}"
```

4) Пуш Docker-образу Django в ECR (разово для перевірки)

```bash
ECR=$(terraform output -raw ecr_repository_url)
aws ecr get-login-password --region us-west-2 | \
  docker login --username AWS --password-stdin ${ECR%/*}
# у каталозі з Dockerfile вашого Django-проєкту
docker build -t django-app:latest .
docker tag django-app:latest $ECR:latest
docker push $ECR:latest
```

5) Jenkins pipeline (Kaniko → ECR → оновлення Helm)

 - Відкрийте Jenkins за jenkins_url, увійдіть адміном (пароль з output).

- Додайте credentials:

    - SSH key helm-repo-ssh для доступу до helm-repo.

    - (Якщо не IRSA) K8s Secret aws-creds із ключами AWS у namespace Jenkins.

- Розмістіть Jenkinsfile у app-repo (приклад є в цьому проєкті).

- Запустіть job django-build-and-deploy або створіть Pipeline/Multi-branch на ваш Jenkinsfile.

Очікуваний результат:

- Kaniko збирає образ і пушить в ${ECR}:${short_commit}.

- Скрипт оновлює charts/django-app/values.yaml у helm-repo (image.repository, image.tag).

- Коміт пушиться в main helm-repo.

6) Argo CD — автосинхронізація

- Відкрийте Argo CD за argocd_url (пароль з output; або з argocd-initial-admin-secret).

- Має з’явитися django-app у статусі Synced/Healthy.

- Отримайте публічну адресу сервісу:
```bash
kubectl get svc django -w
```

Змінні та налаштування

- Регіон/мережа/імена можна задати у variables.tf або через -var.

- SSH/HTTPS URL helm-repo встановіть у модулі argocd (main.tf, змінні helm_repo_url, helm_repo_branch).

- Значення env для Django — у charts/django-app/values.yaml → секція env:; ConfigMap підключено через envFrom.

- HPA: min=2, max=6, targetCPU=70% (налаштовується у values.yaml).

Завершення (щоб не нараховувалися кошти)
```bash
# (опційно) відв’язати застосунок в ArgoCD
kubectl -n argocd delete application django-app || true


# знищити інфраструктуру
terraform destroy
```