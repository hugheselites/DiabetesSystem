# Dexcom Nightscout Alarm System - Terraform Infrastructure

This Terraform configuration deploys a complete Nightscout CGM monitoring system on AWS with automated stale-data alerts.

## 🎯 What This Deploys

- **EC2 Instance**: Runs Nightscout application with Node.js and PM2
- **VPC & Networking**: Secure network infrastructure
- **MongoDB Atlas**: Database for storing CGM data (manual setup required)
- **Lambda Function**: Monitors for stale data and sends alerts
- **CloudWatch**: Automated scheduling and logging
- **Elastic IP**: Static IP address for your Nightscout instance

## 📋 Prerequisites

### 1. AWS Account & CLI

- AWS account with appropriate permissions
- AWS CLI configured with credentials
- Terraform installed (>= 1.0)

### 2. MongoDB Atlas Account

- Free MongoDB Atlas account
- M0 cluster created (instructions below)

### 3. Optional Services

- **Pushover**: For phone notifications
- **Voice Monkey**: For Alexa alerts
- **AWS Key Pair**: For SSH access (optional)

## 🚀 Quick Start

### 1. Clone and Setup

```bash
cd terraform/
cp terraform.tfvars.example terraform.tfvars
```

### 2. Configure Variables

Edit `terraform.tfvars` with your values:

```hcl
# Required
api_secret = "your-very-long-api-secret-minimum-12-characters"
dexcom_username = "your-dexcom-share-username"
dexcom_password = "your-dexcom-share-password"
mongodb_uri = "mongodb+srv://user:pass@cluster.mongodb.net/nightscout"

# Optional
pushover_user_key = "your-pushover-user-key"
pushover_api_token = "your-pushover-api-token"
voice_monkey_token = "your-voice-monkey-token"
```

### 3. Deploy Infrastructure

```bash
terraform init
terraform plan
terraform apply
```

### 4. Access Your Nightscout

After deployment (5-10 minutes for bootstrap):

```bash
# Get the URL from Terraform output
terraform output nightscout_url
```

## 🗄️ MongoDB Atlas Setup

### Manual Setup (Recommended)

1. Go to [MongoDB Atlas](https://cloud.mongodb.com/)
2. Create new project: "nightscout-diabetes"
3. Create M0 cluster:
   - Provider: AWS
   - Region: US East (N. Virginia)
   - Name: nightscout-cluster
4. Create database user:
   - Username: `nightscout`
   - Password: `<secure-password>`
   - Role: Read and write to any database
5. Configure network access:
   - Add your EC2 IP (get from Terraform output)
   - Or `0.0.0.0/0` for testing (not recommended for production)
6. Get connection string:
   - Connect → Connect your application → Node.js
   - Replace `<password>` and set database to `nightscout`

### Terraform Atlas Setup (Optional)

To manage Atlas via Terraform:

1. Get Atlas API keys from Atlas UI
2. Set environment variables:
   ```bash
   export MONGODB_ATLAS_PUBLIC_KEY="your-public-key"
   export MONGODB_ATLAS_PRIVATE_KEY="your-private-key"
   ```
3. Uncomment Atlas resources in `atlas.tf`
4. Add `atlas_project_id` to your `terraform.tfvars`

## 📱 Notification Setup

### Pushover (Phone Notifications)

1. Install Pushover app on your phone
2. Create account at [pushover.net](https://pushover.net/)
3. Get your User Key and create an API Token
4. Add to `terraform.tfvars`:
   ```hcl
   pushover_user_key = "your-user-key"
   pushover_api_token = "your-api-token"
   ```

### Voice Monkey (Alexa Alerts)

1. Sign up at [Voice Monkey](https://voicemonkey.io/)
2. Create two "monkeys":
   - `glucose-alert` (for warnings)
   - `urgent-glucose-alert` (for urgent alerts)
3. Set up Alexa routines to respond to these triggers
4. Add your API token to `terraform.tfvars`:
   ```hcl
   voice_monkey_token = "your-api-token"
   ```

## 🔧 Configuration

### Nightscout Settings

The system is configured with these alarm thresholds:

- **Warning**: No data for 15 minutes
- **Urgent**: No data for 30 minutes

To modify these, update the Lambda environment variables in `lambda.tf`.

### Security

- EC2 instance uses IMDSv2 (secure metadata service)
- Root volume is encrypted
- Security group restricts access to necessary ports
- SSH access restricted to your IP (if configured)

## 📊 Monitoring & Troubleshooting

### Check System Status

```bash
# Get instance details
terraform output

# Connect via SSM (no SSH key needed)
aws ssm start-session --target $(terraform output -raw nightscout_instance_id)

# Check Nightscout logs
sudo tail -f /var/log/nightscout/combined.log

# Check Lambda logs
aws logs tail /aws/lambda/$(terraform output -raw lambda_function_name) --follow
```

### Common Issues

1. **Nightscout not accessible**: Wait 5-10 minutes for bootstrap completion
2. **No data from Dexcom**: Check Dexcom Share credentials and permissions
3. **Alerts not working**: Verify Pushover/Voice Monkey configuration
4. **MongoDB connection issues**: Check Atlas network access list

## 💰 Cost Estimate

### Free Tier (First 12 months)

- EC2 t2.micro: Free (750 hours/month)
- Lambda: Free (1M requests/month)
- CloudWatch: Free (basic tier)
- **Total: $0/month**

### After Free Tier

- EC2 t4g.nano: ~$3.50/month
- Lambda: ~$0.20/month
- CloudWatch: ~$0.50/month
- Data transfer: ~$1/month
- **Total: ~$5.20/month**

### Always Free

- MongoDB Atlas M0: $0 (forever)
- AWS Lambda (first 1M requests): $0

## 🔄 Updates & Maintenance

### Update Nightscout

```bash
# SSH to instance
aws ssm start-session --target $(terraform output -raw nightscout_instance_id)

# Update Nightscout
sudo -u nightscout bash
cd /opt/nightscout
git pull
npm install --production
pm2 restart nightscout
```

### Infrastructure Updates

```bash
# Update Terraform configuration
terraform plan
terraform apply
```

## 🗑️ Cleanup

To destroy all resources:

```bash
terraform destroy
```

**Note**: This will delete your EC2 instance and all data. MongoDB Atlas resources (if created manually) need to be deleted separately.

## 📚 Additional Resources

- [Nightscout Documentation](http://nightscout.github.io/)
- [Dexcom Share API](https://github.com/nightscout/cgm-remote-monitor#dexcom)
- [Pushover API](https://pushover.net/api)
- [Voice Monkey Documentation](https://voicemonkey.io/docs)
- [MongoDB Atlas Documentation](https://docs.atlas.mongodb.com/)

## 🆘 Support

For issues with:

- **Nightscout**: Check [Nightscout GitHub](https://github.com/nightscout/cgm-remote-monitor)
- **Terraform**: Review AWS provider documentation
- **This configuration**: Check the troubleshooting section above
