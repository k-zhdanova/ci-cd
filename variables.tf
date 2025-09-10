variable "aws_region" {
  type    = string
  default = "us-west-2"
}

variable "environment" {
  type    = string
  default = "dev"
}

/* Backend (S3 + DynamoDB) */
variable "tf_state_bucket_name" {
  type        = string
  description = "Unique S3 bucket name for Terraform state"
}

variable "tf_state_table_name" {
  type    = string
  default = "terraform-locks"
}

/* VPC */
variable "vpc_cidr_block" {
  type    = string
  default = "10.0.0.0/16"
}

variable "public_subnets" {
  type    = list(string)
  default = ["10.0.1.0/24","10.0.2.0/24","10.0.3.0/24"]
}

variable "private_subnets" {
  type    = list(string)
  default = ["10.0.4.0/24","10.0.5.0/24","10.0.6.0/24"]
}

variable "availability_zones" {
  type    = list(string)
  default = ["us-west-2a","us-west-2b","us-west-2c"]
}

variable "vpc_name" {
  type    = string
  default = "lesson-7-vpc"
}

/* ECR */
variable "ecr_name" {
  type    = string
  default = "lesson-7-ecr"
}

variable "scan_on_push" {
  type    = bool
  default = true
}

/* EKS */
variable "cluster_name" {
  type    = string
  default = "lesson-7-eks"
}
variable "kubernetes_version" {
  type    = string
  default = "1.29"
}
variable "node_group_name" {
  type    = string
  default = "lesson-7-ng"
}
variable "instance_types" {
  type    = list(string)
  default = ["t3.medium"]
}
variable "desired_size" {
  type    = number
  default = 2
}
variable "min_size" {
  type    = number
  default = 2
}
variable "max_size" {
  type    = number
  default = 4
}
