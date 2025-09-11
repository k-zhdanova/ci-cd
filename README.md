# Універсальний Terraform-модуль для БД: RDS (PostgreSQL/MySQL) або Aurora

Модуль `modules/rds` створює **або** звичайну RDS-інстанцію (PostgreSQL/MySQL), **або** кластер **Aurora** — залежно від прапора `use_aurora`.
Він автоматично піднімає:
- **DB Subnet Group** (з переданих приватних сабнетів),
- **Security Group** (ingress під вказаний порт, egress 0.0.0.0/0),
- **Parameter Group** під обраний тип БД з переданими параметрами.

> Працює для `engine_family = postgres | mysql`. Параметри та версії задаються змінними.

---

## Приклад використання

```hcl
module "rds" {
  source      = "./modules/rds"

  # Базові імена та мережа
  name_prefix = "lesson-db"
  vpc_id      = var.vpc_id
  subnet_ids  = var.subnet_ids   # зазвичай приватні сабнети

  # Оберіть тип: Aurora чи звичайна RDS
  use_aurora    = true           # false → aws_db_instance
  engine_family = "postgres"     # або "mysql"

  # Версії рушіїв
  # RDS: postgres|mysql
  rds_engine         = "postgres"
  rds_engine_version = "16.3"

  # Aurora: aurora-postgresql|aurora-mysql
  aurora_engine         = "aurora-postgresql"
  aurora_engine_version = "16.1"

  # Розмір інстансу (і для RDS, і для Aurora writer)
  instance_class = "db.t3.medium"

  # Лише для звичайної RDS
  allocated_storage = 20
  storage_type      = "gp3"
  multi_az          = false

  # Доступ
  allowed_cidr_blocks = ["10.0.0.0/16"]  # у проді обмежуйте за SG!
  port                = 5432             # 5432 для postgres, 3306 для mysql
  publicly_accessible = false

  # Креденшели (для демо; у продакшні — Secrets Manager/SSM)
  master_username = "appuser"
  master_password = "ChangeMePlease123!"

  # Ім'я БД
  db_name = "appdb"

  # Параметри parameter group (ключ→значення)
  parameters = {
    max_connections = "200"
    log_statement   = "none"  # none|mod|all (postgres)
    work_mem        = "4MB"
  }

  # Політики видалення/бекапів
  backup_retention_days = 7
  deletion_protection   = false
}

```


Як змінити тип БД та конфігурацію

use_aurora = true|false — перемикає Aurora/звичайну RDS.

engine_family = "postgres"|"mysql" — підбирає порт за замовчуванням (5432/3306) та сімейство параметрів.

Aurora: aurora_engine = "aurora-postgresql"|"aurora-mysql", aurora_engine_version.

RDS: rds_engine = "postgres"|"mysql", rds_engine_version.

instance_class — тип інстансу (наприклад, db.t3.medium).

allocated_storage, storage_type, multi_az — лише для звичайної RDS.

parameters — довільна мапа ключ→значення, застосовується у параметр-групі.

allowed_cidr_blocks і port — керують мережею доступу (SG ingress).