resource "aws_ecr_repository" "frontend" {
  name         = "${var.project_name}-${var.environment}-frontend"
  force_delete = true
}

resource "aws_ecr_repository" "backend" {
  name         = "${var.project_name}-${var.environment}-backend"
  force_delete = true
}