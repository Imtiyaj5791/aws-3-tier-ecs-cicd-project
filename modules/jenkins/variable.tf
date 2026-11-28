variable "ami_id" {
  type        = string
  description = "Amazon Linux 2023 AMI ID"
}

variable "instance_type" {
  type        = string
  default     = "t3.medium"
}

variable "subnet_id" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "admin_cidr" {
  type        = string
  description = "Your public IP with /32"
}

variable "key_name" {
  type        = string
  description = "Existing EC2 key pair name"
}