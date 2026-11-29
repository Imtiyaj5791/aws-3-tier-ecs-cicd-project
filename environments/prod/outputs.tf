output "vpc_id" {
  description = "PROD VPC ID"
  value       = module.vpc.vpc_id
}

output "public_subnet_ids" {
  description = "PROD Public Subnet IDs"
  value       = module.vpc.public_subnet_ids
}

output "private_app_subnet_ids" {
  description = "PROD Private App Subnet IDs"
  value       = module.vpc.private_app_subnet_ids
}

output "private_db_subnet_ids" {
  description = "PROD Private DB Subnet IDs"
  value       = module.vpc.private_db_subnet_ids
}

output "nat_gateway_id" {
  description = "PROD NAT Gateway ID"
  value       = module.vpc.nat_gateway_id
}