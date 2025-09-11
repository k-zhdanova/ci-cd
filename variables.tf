variable "aws_region"         { type = string  default = "us-west-2" }
variable "environment"        { type = string  default = "dev" }

# Backend
variable "tf_state_bucket_name" { type = string }
variable "tf_state_table_name"  { type = string  default = "terraform-locks" }

# VPC
variable "vpc_cidr_block"     { type = string  default = "10.0.0.0/16" }
variable "public_subnets"     { type = list(string) default = ["10.0.1.0/24","10.0.2.0/24","10.0.3.0/24"] }
variable "private_subnets"    { type = list(string) default = ["10.0.4.0/24","10.0.5.0/24","10.0.6.0/24"] }
variable "availability_zones" { type = list(string) default = ["us-west-2a","us-west-2b","us-west-2c"] }
variable "vpc_name"           { type = string  default = "lesson-8-9-vpc" }

# ECR
variable "ecr_name"     { type = string default = "lesson-8-9-ecr" }
variable "scan_on_push" { type = bool   default = true }

# EKS
variable "cluster_name"       { type = string default = "lesson-8-9-eks" }
variable "kubernetes_version" { type = string default = "1.29" }
variable "node_group_name"    { type = string default = "lesson-8-9-ng" }
variable "instance_types"     { type = list(string) default = ["t3.medium"] }
variable "desired_size"       { type = number default = 2 }
variable "min_size"           { type = number default = 2 }
variable "max_size"           { type = number default = 4 }

# Jenkins
variable "jenkins_namespace"   { type = string default = "jenkins" }
variable "jenkins_release"     { type = string default = "jenkins" }
variable "jenkins_chart"       { type = string default = "jenkinsci/jenkins" }
variable "jenkins_chart_ver"   { type = string default = "5.6.2" } # приклад версії

# Argo CD
variable "argocd_namespace"  { type = string default = "argocd" }
variable "argocd_release"    { type = string default = "argo-cd" }
variable "argocd_chart"      { type = string default = "argo/argo-cd" }
variable "argocd_chart_ver"  { type = string default = "6.7.8" } # приклад версії

# Kubeconfig шлях (створюється після EKS)
variable "kubeconfig_path" { type = string default = "~/.kube/config" }

variable "db_name" { type = string, default = "appdb" }