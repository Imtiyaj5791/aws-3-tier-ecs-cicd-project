module "vpc" {
  source = "../../modules/vpc"

  vpc_cidr                  = var.vpc_cidr
  vpc_name                  = var.vpc_name
  availability_zones        = var.availability_zones
  public_subnet_cidrs       = var.public_subnet_cidrs
  private_app_subnet_cidrs  = var.private_app_subnet_cidrs
  private_db_subnet_cidrs   = var.private_db_subnet_cidrs
}

module "security_groups" {
  source = "../../modules/security-groups"

  vpc_id       = module.vpc.vpc_id
  environment  = "dev"
  project_name = "ecommerce"
}

module "ecr" {
  source = "../../modules/ecr"

  project_name = "ecommerce"
  environment  = "dev"
}

module "ecs_cluster" {
  source = "../../modules/ecs-cluster"

  project_name = "ecommerce"
  environment  = "dev"
}

module "alb" {
  source = "../../modules/alb"

  project_name      = "ecommerce"
  environment       = "dev"
  vpc_id            = module.vpc.vpc_id
  alb_sg_id         = module.security_groups.alb_sg_id
  public_subnet_ids = module.vpc.public_subnet_ids
}

module "iam" {
  source = "../../modules/iam"

  project_name = "ecommerce"
  environment  = "dev"
}

module "rds" {
  source = "../../modules/rds"

  project_name          = "ecommerce"
  environment           = "dev"
  private_db_subnet_ids = module.vpc.private_db_subnet_ids
  rds_sg_id             = module.security_groups.rds_sg_id

  db_name     = "ecommerce"
  db_username = "dbadmin"
  db_password = var.db_password
}