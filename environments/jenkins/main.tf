module "jenkins" {
  source = "../../modules/jenkins"

  ami_id        = var.ami_id
  instance_type = var.instance_type
  subnet_id     = var.subnet_id
  vpc_id        = var.vpc_id
  admin_cidr    = var.admin_cidr
  key_name      = var.key_name
}