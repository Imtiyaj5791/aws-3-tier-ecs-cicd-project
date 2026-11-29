resource "aws_instance" "jenkins" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.subnet_id
  vpc_security_group_ids      = [aws_security_group.jenkins.id]
  iam_instance_profile        = aws_iam_instance_profile.jenkins.name
  key_name                    = var.key_name
  associate_public_ip_address = true

  user_data = file("${path.module}/install-jenkins.sh")

  root_block_device {
    volume_size = 30
    volume_type = "gp3"
  }

  tags = {
    Name = "centralized-jenkins-server"
  }
}

resource "aws_security_group" "jenkins" {
  name        = "centralized-jenkins-sg"
  description = "Allow Jenkins UI access"
  vpc_id      = var.vpc_id

  ingress {
    description = "Jenkins UI"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }
  ingress {
    description = "SSH access"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = [var.admin_cidr]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_iam_role" "jenkins" {
  name = "centralized-jenkins-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "ec2.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "ecr" {
  role       = aws_iam_role.jenkins.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryPowerUser"
}

resource "aws_iam_instance_profile" "jenkins" {
  name = "centralized-jenkins-profile"
  role = aws_iam_role.jenkins.name
}

resource "aws_iam_role_policy" "ecs_deployment" {
  name = "jenkins-ecs-deployment-policy"
  role = aws_iam_role.jenkins.id

  policy = jsonencode({
    Version = "2012-10-17"

    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ecs:RegisterTaskDefinition",
          "ecs:DeregisterTaskDefinition",
          "ecs:DescribeTaskDefinition",
          "ecs:DescribeClusters",
          "ecs:DescribeServices",
          "ecs:DescribeTasks",
          "ecs:ListTasks",
          "ecs:CreateService",
          "ecs:UpdateService",
          "ecs:TagResource",
          "ecs:RunTask",
          "ec2:DescribeSecurityGroups",
          "elasticloadbalancing:DescribeTargetGroups",
          "logs:CreateLogGroup",
          "logs:DescribeLogStreams",
          "logs:GetLogEvents",
          "rds:DescribeDBInstances",
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "iam:PassRole"
        ]
        
Resource = [
  "arn:aws:iam::857909159927:role/ecommerce-dev-ecs-execution-role",
  "arn:aws:iam::857909159927:role/ecommerce-dev-ecs-task-role",
  "arn:aws:iam::857909159927:role/ecommerce-uat-ecs-execution-role",
  "arn:aws:iam::857909159927:role/ecommerce-uat-ecs-task-role",
  "arn:aws:iam::857909159927:role/ecommerce-prod-ecs-execution-role",
  "arn:aws:iam::857909159927:role/ecommerce-prod-ecs-task-role"
]

      }
    ]
  })
}

resource "aws_iam_role_policy" "ssm_parameters" {
  name = "jenkins-ssm-parameters-policy"
  role = aws_iam_role.jenkins.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:PutParameter"
        ]
        Resource = "arn:aws:ssm:ap-south-1:857909159927:parameter/ecommerce/*"
      }
    ]
  })
}