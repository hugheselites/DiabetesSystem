# Outputs for Dexcom Nightscout Alarm System

# EC2 Instance Information
output "nightscout_instance_id" {
  description = "ID of the Nightscout EC2 instance"
  value       = aws_instance.nightscout.id
}

output "nightscout_public_ip" {
  description = "Public IP address of the Nightscout instance"
  value       = aws_eip.nightscout_eip.public_ip
}

output "nightscout_public_dns" {
  description = "Public DNS name of the Nightscout instance"
  value       = aws_eip.nightscout_eip.public_dns
}

output "nightscout_url" {
  description = "URL to access Nightscout application"
  value       = "http://${aws_eip.nightscout_eip.public_ip}"
}

# VPC Information
output "vpc_id" {
  description = "ID of the VPC"
  value       = aws_vpc.nightscout_vpc.id
}

output "subnet_id" {
  description = "ID of the public subnet"
  value       = aws_subnet.nightscout_public_subnet.id
}

output "security_group_id" {
  description = "ID of the security group"
  value       = aws_security_group.nightscout_sg.id
}

# Lambda Function Information
output "lambda_function_name" {
  description = "Name of the Lambda monitoring function"
  value       = aws_lambda_function.nightscout_monitor.function_name
}

output "lambda_function_arn" {
  description = "ARN of the Lambda monitoring function"
  value       = aws_lambda_function.nightscout_monitor.arn
}

# CloudWatch Information
output "cloudwatch_event_rule" {
  description = "Name of the CloudWatch event rule for monitoring schedule"
  value       = aws_cloudwatch_event_rule.nightscout_monitor_schedule.name
}

output "lambda_log_group" {
  description = "CloudWatch log group for Lambda function"
  value       = aws_cloudwatch_log_group.lambda_logs.name
}

# SSH Connection Information
output "ssh_connection_command" {
  description = "SSH command to connect to the instance (if key pair is configured)"
  value       = var.key_pair_name != "" ? "ssh -i ~/.ssh/${var.key_pair_name}.pem ec2-user@${aws_eip.nightscout_eip.public_ip}" : "Key pair not configured - use AWS Systems Manager Session Manager instead"
}

# AWS Systems Manager Session Manager connection
output "ssm_session_command" {
  description = "AWS CLI command to start SSM session"
  value       = "aws ssm start-session --target ${aws_instance.nightscout.id}"
}

# Configuration Information
output "configuration_summary" {
  description = "Summary of the deployed configuration"
  value = {
    project_name     = var.project_name
    environment      = var.environment
    instance_type    = var.instance_type
    aws_region       = var.aws_region
    nightscout_url   = "http://${aws_eip.nightscout_eip.public_ip}"
    monitoring_enabled = true
    backup_enabled   = false
  }
}

# Next Steps Information
output "next_steps" {
  description = "Next steps after deployment"
  value = [
    "1. Wait 5-10 minutes for the instance to fully bootstrap",
    "2. Access Nightscout at: http://${aws_eip.nightscout_eip.public_ip}",
    "3. Configure MongoDB Atlas manually if not using Terraform provider",
    "4. Set up Pushover notifications if desired",
    "5. Configure Voice Monkey for Alexa alerts",
    "6. Test the system with your Dexcom Share credentials",
    "7. Monitor Lambda function logs: aws logs tail /aws/lambda/${aws_lambda_function.nightscout_monitor.function_name}",
    "8. Consider setting up SSL/TLS with Let's Encrypt for production use"
  ]
}

# Troubleshooting Information
output "troubleshooting" {
  description = "Troubleshooting commands and information"
  value = {
    check_instance_logs = "aws ssm start-session --target ${aws_instance.nightscout.id} then 'sudo journalctl -u pm2-nightscout -f'"
    check_nightscout_logs = "tail -f /var/log/nightscout/combined.log"
    check_lambda_logs = "aws logs tail /aws/lambda/${aws_lambda_function.nightscout_monitor.function_name} --follow"
    restart_nightscout = "sudo systemctl restart pm2-nightscout"
    check_nginx_status = "sudo systemctl status nginx"
    instance_public_ip = aws_eip.nightscout_eip.public_ip
    security_group_id = aws_security_group.nightscout_sg.id
  }
}
