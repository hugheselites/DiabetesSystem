# MongoDB Atlas Configuration (Optional)
# This file provides Terraform configuration for MongoDB Atlas
# You can either use this or manually create an M0 cluster and provide the connection string

# Note: To use this configuration, you need to:
# 1. Set environment variables: MONGODB_ATLAS_PUBLIC_KEY and MONGODB_ATLAS_PRIVATE_KEY
# 2. Uncomment the resources below
# 3. Provide the atlas_project_id variable

/*
# MongoDB Atlas Project (if managing via Terraform)
resource "mongodbatlas_project" "nightscout_project" {
  count = var.atlas_project_id == "" ? 1 : 0
  name  = "${var.project_name}-${var.environment}"
  
  org_id = var.atlas_org_id  # You'll need to add this variable
}

# Use existing project or newly created one
locals {
  project_id = var.atlas_project_id != "" ? var.atlas_project_id : mongodbatlas_project.nightscout_project[0].id
}

# MongoDB Atlas Cluster (M0 Free Tier)
resource "mongodbatlas_cluster" "nightscout_cluster" {
  project_id = local.project_id
  name       = var.atlas_cluster_name

  # M0 Free Tier Configuration
  cluster_type = "REPLICASET"
  
  provider_settings {
    provider_name     = "TENANT"
    backing_provider  = "AWS"
    region_name      = "US_EAST_1"  # Adjust based on your AWS region
    instance_size_name = "M0"
  }

  # MongoDB version
  mongo_db_major_version = "7.0"

  # Backup configuration (not available for M0)
  backup_enabled = false

  # Auto-scaling (not available for M0)
  auto_scaling_disk_gb_enabled = false
}

# Database user for Nightscout
resource "mongodbatlas_database_user" "nightscout_user" {
  username           = "nightscout"
  password           = var.atlas_db_password  # You'll need to add this variable
  project_id         = local.project_id
  auth_database_name = "admin"

  roles {
    role_name     = "readWrite"
    database_name = "nightscout"
  }
}

# Network access list (IP whitelist)
resource "mongodbatlas_project_ip_access_list" "nightscout_ip" {
  project_id = local.project_id
  ip_address = aws_eip.nightscout_eip.public_ip
  comment    = "Nightscout EC2 instance"
}

# Allow access from anywhere (for development/testing - not recommended for production)
resource "mongodbatlas_project_ip_access_list" "allow_all" {
  project_id = local.project_id
  cidr_block = "0.0.0.0/0"
  comment    = "Allow all (development only)"
}

# Output the connection string
output "atlas_connection_string" {
  value = replace(
    mongodbatlas_cluster.nightscout_cluster.connection_strings[0].standard_srv,
    "mongodb+srv://",
    "mongodb+srv://${mongodbatlas_database_user.nightscout_user.username}:${mongodbatlas_database_user.nightscout_user.password}@"
  )
  sensitive = true
}
*/

# Manual MongoDB Atlas Setup Instructions
# If you prefer to create the cluster manually:
# 
# 1. Go to https://cloud.mongodb.com/
# 2. Create a new project or use existing
# 3. Create a new cluster:
#    - Choose M0 (Free tier)
#    - Provider: AWS
#    - Region: US East (N. Virginia) - us-east-1
#    - Cluster Name: nightscout-cluster
# 4. Create a database user:
#    - Username: nightscout
#    - Password: <secure password>
#    - Database User Privileges: Read and write to any database
# 5. Configure Network Access:
#    - Add your EC2 instance's IP address
#    - Or add 0.0.0.0/0 for testing (not recommended for production)
# 6. Get the connection string:
#    - Go to Clusters -> Connect -> Connect your application
#    - Choose Node.js driver
#    - Copy the connection string
#    - Replace <password> with your database user password
#    - Replace <dbname> with "nightscout"
# 7. Use this connection string as the mongodb_uri variable

# Example connection string format:
# mongodb+srv://nightscout:<password>@nightscout-cluster.xxxxx.mongodb.net/nightscout?retryWrites=true&w=majority
