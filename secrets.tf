resource "aws_ssm_parameter" "app_name" {
  name  = "/${var.project_name}/app_name"
  type  = "String"
  value = "two-tier-app"

  tags = {
    Name = "${var.project_name}-app-name"
  }
}

resource "aws_ssm_parameter" "owner_name" {
  name  = "/${var.project_name}/owner_name"
  type  = "String"
  value = var.your_full_name

  tags = {
    Name = "${var.project_name}-owner-name"
  }
}

resource "aws_ssm_parameter" "backend_port" {
  name  = "/${var.project_name}/backend_port"
  type  = "String"
  value = "3000"

  tags = {
    Name = "${var.project_name}-backend-port"
  }
}

resource "aws_iam_role" "ec2_ssm_role" {
  name = "${var.project_name}-ec2-ssm-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Action = "sts:AssumeRole"
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
      }
    ]
  })

  tags = {
    Name = "${var.project_name}-ec2-ssm-role"
  }
}

resource "aws_iam_role_policy" "ec2_ssm_parameter_policy" {
  name = "${var.project_name}-ec2-ssm-parameter-policy"
  role = aws_iam_role.ec2_ssm_role.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}",
          "arn:aws:ssm:${var.aws_region}:${data.aws_caller_identity.current.account_id}:parameter/${var.project_name}/*"
        ]
      }
    ]
  })
}

resource "aws_iam_instance_profile" "ec2_ssm_profile" {
  name = "${var.project_name}-ec2-ssm-profile"
  role = aws_iam_role.ec2_ssm_role.name
}