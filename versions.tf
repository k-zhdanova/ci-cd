terraform {
  required_version = ">= 1.5.0"
  required_providers {
    aws         = { source = "hashicorp/aws", version = ">= 5.0" }
    kubernetes  = { source = "hashicorp/kubernetes", version = ">= 2.27.0" }
    helm        = { source = "hashicorp/helm",        version = ">= 2.11.0" }
  }
}

provider "aws" {
  region = var.aws_region
  default_tags {
    tags = {
      Project   = "final-project"
      ManagedBy = "Terraform"
      Env       = var.environment
    }
  }
}

# helm/kubernetes провайдери оголошуються всередині модулів, де потрібен kubeconfig
