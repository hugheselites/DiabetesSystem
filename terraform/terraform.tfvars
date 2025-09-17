# Terraform Variables Example File
# Copy this file to terraform.tfvars and fill in your actual values

# AWS Configuration
aws_region = "us-east-1"
project_name = "nightscout-diabetes"
environment = "prod"

# EC2 Configuration
instance_type = "t2.micro"  # Use t2.micro for free tier, t4g.nano for cheaper long-term
key_pair_name = ""  # Optional: AWS key pair name for SSH access
allowed_ssh_cidr = "67.4.129.114/32"  # Your current IP address for security

# Nightscout Configuration (REQUIRED)
api_secret = "219fe4c4779bed28eb9de7b380485afb3da3543abf50a17023e644e5f5db6299"
dexcom_username = "your-dexcom-share-username"
dexcom_password = "your-dexcom-share-password"
mongodb_uri = "mongodb+srv://username:password@cluster.mongodb.net/nightscout?retryWrites=true&w=majority"

# Optional: Pushover Configuration for Phone Notifications
pushover_user_key = ""  # Your Pushover user key
pushover_api_token = ""  # Your Pushover API token

# Optional: Voice Monkey Configuration for Alexa Alerts
voice_monkey_token = ""  # Your Voice Monkey API token

# Optional: MongoDB Atlas Terraform Configuration
# If you want to manage Atlas via Terraform, uncomment and fill these:
# atlas_project_id = ""  # Leave empty to create new project
# atlas_cluster_name = "nightscout-cluster"

# MongoDB Atlas API Keys (set as environment variables instead):
# export MONGODB_ATLAS_PUBLIC_KEY="your-public-key"
# export MONGODB_ATLAS_PRIVATE_KEY="your-private-key"
