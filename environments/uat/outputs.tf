output "vpc_id" {
  description = "UAT VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "UAT Public Subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "UAT Private App Subnet IDs"
  value       = module.vpc.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "UAT Private DB Subnet IDs"
  value       = module.vpc.private_db_subnet_ids
}

output "nat_gateway_id" {
  description = "UAT NAT Gateway ID"
  value       = module.vpc.nat_gateway_id
}