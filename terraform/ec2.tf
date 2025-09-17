# EC2 Instance Configuration for Nightscout

# Get the latest Amazon Linux 2023 AMI
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-*-x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}

# Template the user-data script with variables
locals {
  user_data = templatefile("${path.module}/user-data.sh", {
    mongodb_uri       = var.mongodb_uri
    api_secret        = var.api_secret
    dexcom_username   = var.dexcom_username
    dexcom_password   = var.dexcom_password
    pushover_user_key = var.pushover_user_key
    pushover_api_token = var.pushover_api_token
  })
}

# Elastic IP for the instance (optional but recommended)
resource "aws_eip" "nightscout_eip" {
  instance = aws_instance.nightscout.id
  domain   = "vpc"

  tags = {
    Name        = "${var.project_name}-${var.environment}-eip"
    Environment = var.environment
    Project     = var.project_name
  }

  depends_on = [aws_internet_gateway.nightscout_igw]
}

# IAM role for EC2 instance (for CloudWatch logs, SSM, etc.)
resource "aws_iam_role" "nightscout_instance_role" {
  name = "${var.project_name}-${var.environment}-instance-role"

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
    Name        = "${var.project_name}-${var.environment}-instance-role"
    Environment = var.environment
    Project     = var.project_name
  }
}

# Attach CloudWatch agent policy to the role
resource "aws_iam_role_policy_attachment" "cloudwatch_agent_policy" {
  role       = aws_iam_role.nightscout_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

# Attach SSM managed instance policy to the role
resource "aws_iam_role_policy_attachment" "ssm_managed_instance_policy" {
  role       = aws_iam_role.nightscout_instance_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

# Instance profile for the EC2 instance
resource "aws_iam_instance_profile" "nightscout_instance_profile" {
  name = "${var.project_name}-${var.environment}-instance-profile"
  role = aws_iam_role.nightscout_instance_role.name

  tags = {
    Name        = "${var.project_name}-${var.environment}-instance-profile"
    Environment = var.environment
    Project     = var.project_name
  }
}

# Create EC2 instance for Nightscout
resource "aws_instance" "nightscout" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  key_name              = var.key_pair_name != "" ? var.key_pair_name : null
  vpc_security_group_ids = [aws_security_group.nightscout_sg.id]
  subnet_id             = aws_subnet.nightscout_public_subnet.id
  iam_instance_profile  = aws_iam_instance_profile.nightscout_instance_profile.name
  
  # User data script to bootstrap Nightscout
  user_data = local.user_data

  # Root volume configuration
  root_block_device {
    volume_type = "gp3"
    volume_size = 20
    encrypted   = true
    
    tags = {
      Name = "${var.project_name}-${var.environment}-root-volume"
    }
  }

  # Enable detailed monitoring (optional, costs extra)
  monitoring = false

  # Instance metadata options (security best practices)
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
    http_put_response_hop_limit = 2
  }

  tags = {
    Name        = "${var.project_name}-${var.environment}-instance"
    Environment = var.environment
    Project     = var.project_name
    Purpose     = "Nightscout CGM Monitor"
  }

  # Ensure the instance is replaced if user data changes
  user_data_replace_on_change = true

  lifecycle {
    create_before_destroy = true
    # Prevent accidental destruction of the instance
    prevent_destroy = false
  }
}
