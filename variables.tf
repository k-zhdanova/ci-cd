variable "aws_region" {
  description = "AWS region"
  type        = string
  default     = "us-west-2"
}

variable "environment" {
  description = "Environment tag"
  type        = string
  default     = "dev"
}

/* S3 backend bootstrap */
variable "tf_state_bucket_name" {
  description = "S3 bucket name for Terraform state (must be globally unique)"
  type        = string
}

variable "tf_state_table_name" {
  description = "DynamoDB table for state locking"
  type        = string
  default     = "terraform-locks"
}

/* VPC */
variable "vpc_cidr_block" {
  type        = string
  default     = "10.0.0.0/16"
}

variable "public_subnets" {
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24", "10.0.3.0/24"]
}

variable "private_subnets" {
  type        = list(string)
  default     = ["10.0.4.0/24", "10.0.5.0/24", "10.0.6.0/24"]
}

variable "availability_zones" {
  type        = list(string)
  default     = ["us-west-2a", "us-west-2b", "us-west-2c"]
}

variable "vpc_name" {
  type        = string
  default     = "lesson-5-vpc"
}

/* ECR */
variable "ecr_name" {
  type        = string
  default     = "lesson-5-ecr"
}

variable "scan_on_push" {
  type        = bool
  default     = true
}
