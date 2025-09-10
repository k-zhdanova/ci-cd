module "s3_backend" {
  source      = "./modules/s3-backend"
  bucket_name = var.tf_state_bucket_name
  table_name  = var.tf_state_table_name
  aws_region  = var.aws_region
}

module "vpc" {
  source             = "./modules/vpc"
  vpc_cidr_block     = var.vpc_cidr_block
  public_subnets     = var.public_subnets
  private_subnets    = var.private_subnets
  availability_zones = var.availability_zones
  vpc_name           = var.vpc_name
}

module "ecr" {
  source       = "./modules/ecr"
  ecr_name     = var.ecr_name
  scan_on_push = var.scan_on_push
}

module "eks" {
  source              = "./modules/eks"
  cluster_name        = var.cluster_name
  kubernetes_version  = var.kubernetes_version
  node_group_name     = var.node_group_name
  instance_types      = var.instance_types
  desired_size        = var.desired_size
  min_size            = var.min_size
  max_size            = var.max_size
  subnet_ids_private  = module.vpc.private_subnet_ids
  subnet_ids_public   = module.vpc.public_subnet_ids
  vpc_id              = module.vpc.vpc_id
}

# Jenkins (helm) — після EKS
module "jenkins" {
  source            = "./modules/jenkins"
  kubeconfig_path   = var.kubeconfig_path
  namespace         = var.jenkins_namespace
  release_name      = var.jenkins_release
  chart             = var.jenkins_chart
  chart_version     = var.jenkins_chart_ver
  ecr_repo_url      = module.ecr.repository_url
}

# Argo CD (helm) та Argo Applications
module "argocd" {
  source               = "./modules/argo_cd"
  kubeconfig_path      = var.kubeconfig_path
  namespace            = var.argocd_namespace
  release_name         = var.argocd_release
  chart                = var.argocd_chart
  chart_version        = var.argocd_chart_ver

  app_name             = "django-app"
  app_namespace        = "default"
  helm_repo_url        = "git@github.com:org/helm-repo.git"   # <-- заміни
  helm_repo_branch     = "main"
  helm_chart_path      = "charts/django-app"
  helm_release_name    = "django"
}