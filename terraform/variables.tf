# Variables for Dexcom Nightscout Alarm System

variable "aws_region" {
  description = "AWS region for resources"
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Name of the project for resource naming"
  type        = string
  default     = "nightscout-diabetes"
}

variable "environment" {
  description = "Environment name"
  type        = string
  default     = "prod"
}

variable "instance_type" {
  description = "EC2 instance type (t2.micro for free tier, t4g.nano for cheap long-term)"
  type        = string
  default     = "t2.micro"
}

variable "key_pair_name" {
  description = "Name of the AWS key pair for SSH access"
  type        = string
  default     = ""
}

variable "allowed_ssh_cidr" {
  description = "CIDR block allowed for SSH access (your IP)"
  type        = string
  default     = "0.0.0.0/0"  # Change this to your IP for security
}

# Nightscout Configuration Variables
variable "api_secret" {
  description = "Nightscout API secret (minimum 12 characters)"
  type        = string
  sensitive   = true
}

variable "dexcom_username" {
  description = "Dexcom Share username"
  type        = string
  sensitive   = true
}

variable "dexcom_password" {
  description = "Dexcom Share password"
  type        = string
  sensitive   = true
}

variable "mongodb_uri" {
  description = "MongoDB Atlas connection URI"
  type        = string
  sensitive   = true
}

# Optional Pushover Configuration
variable "pushover_user_key" {
  description = "Pushover user key for notifications (optional)"
  type        = string
  default     = ""
  sensitive   = true
}

variable "pushover_api_token" {
  description = "Pushover API token for notifications (optional)"
  type        = string
  default     = ""
  sensitive   = true
}

# Optional Voice Monkey Configuration
variable "voice_monkey_token" {
  description = "Voice Monkey API token for Alexa notifications (optional)"
  type        = string
  default     = ""
  sensitive   = true
}

# MongoDB Atlas Configuration (optional)
variable "atlas_project_id" {
  description = "MongoDB Atlas project ID (optional, for Terraform management)"
  type        = string
  default     = ""
}

variable "atlas_cluster_name" {
  description = "MongoDB Atlas cluster name"
  type        = string
  default     = "nightscout-cluster"
}
