variable "name_prefix" { type = string }
variable "use_aurora"  { type = bool, default = false }
variable "engine_family" { type = string, description = "postgres | mysql", default = "postgres" }

variable "aurora_engine"         { type = string, default = "aurora-postgresql" }
variable "aurora_engine_version" { type = string, default = null }

variable "rds_engine"         { type = string, default = "postgres" }
variable "rds_engine_version" { type = string, default = null }

variable "vpc_id"     { type = string }
variable "subnet_ids" { type = list(string) }

variable "allowed_cidr_blocks" { type = list(string), default = [] }
variable "port" { type = number, default = 5432 }

variable "instance_class" { type = string, default = "db.t3.medium" }
variable "multi_az"       { type = bool,   default = false }

variable "allocated_storage" { type = number, default = 20 }
variable "storage_type"      { type = string, default = "gp3" }

variable "master_username" { type = string }
variable "master_password" { type = string, sensitive = true }

variable "db_name" { type = string, default = null }

variable "parameters" { type = map(string), default = {} }

variable "publicly_accessible" { type = bool, default = false }

variable "backup_retention_days" { type = number, default = 7 }
variable "deletion_protection"   { type = bool,   default = false }
