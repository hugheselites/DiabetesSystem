# Dexcom Nightscout Alarm System - Main Terraform Configuration

terraform {
  required_version = ">= 1.0"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    mongodbatlas = {
      source  = "mongodb/mongodbatlas"
      version = "~> 1.0"
    }
  }
}

# Configure AWS Provider
provider "aws" {
  region = var.aws_region
}

# Configure MongoDB Atlas Provider (optional)
provider "mongodbatlas" {
  # Set MONGODB_ATLAS_PUBLIC_KEY and MONGODB_ATLAS_PRIVATE_KEY environment variables
}

# Data sources
data "aws_availability_zones" "available" {
  state = "available"
}

# Get current AWS caller identity for naming
data "aws_caller_identity" "current" {}
