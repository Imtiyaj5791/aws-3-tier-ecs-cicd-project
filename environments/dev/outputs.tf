output "vpc_id" {
  description = "DEV VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "DEV Public Subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "DEV Private App Subnet IDs"
  value       = module.vpc.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "DEV Private DB Subnet IDs"
  value       = module.vpc.private_db_subnet_ids
}

output "nat_gateway_id" {
  description = "DEV NAT Gateway ID"
  value       = module.vpc.nat_gateway_id
}