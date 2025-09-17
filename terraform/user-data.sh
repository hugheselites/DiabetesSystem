#!/bin/bash
# Nightscout Bootstrap Script for Amazon Linux 2023

set -e  # Exit on any error

# Update system
dnf update -y

# Install required packages
dnf install -y git nginx

# Install Node.js 18 (LTS)
curl -fsSL https://rpm.nodesource.com/setup_18.x | bash -
dnf install -y nodejs

# Install PM2 globally
npm install -g pm2

# Create nightscout user
useradd -m -s /bin/bash nightscout

# Create application directory
mkdir -p /opt/nightscout
chown nightscout:nightscout /opt/nightscout

# Switch to nightscout user context for application setup
sudo -u nightscout bash << 'EOF'
cd /opt/nightscout

# Clone cgm-remote-monitor
git clone https://github.com/nightscout/cgm-remote-monitor.git .

# Install dependencies
npm install --production

# Create environment file
cat > /opt/nightscout/.env << 'ENVEOF'
# MongoDB Configuration
MONGODB_URI=${mongodb_uri}

# API Secret (minimum 12 characters)
API_SECRET=${api_secret}

# Enable plugins
ENABLE=careportal basal dbsize bridge rawbg iob cage bwp sage iage

# Dexcom Bridge Configuration
BRIDGE_USER_NAME=${dexcom_username}
BRIDGE_PASSWORD=${dexcom_password}

# Alarm Configuration
ALARM_TYPES=stale bg delta predict
ALARM_TIMEAGO_WARN=15
ALARM_TIMEAGO_URGENT=30

# Display Units
DISPLAY_UNITS=mg/dl

# Time Format
TIME_FORMAT=12

# Language
LANGUAGE=en

# Theme
THEME=colors

# Show Plugins
SHOW_PLUGINS=careportal

# Port (will be proxied by nginx)
PORT=1337

# Pushover Configuration (optional)
PUSHOVER_USER_KEY=${pushover_user_key}
PUSHOVER_API_TOKEN=${pushover_api_token}

# Auth default roles
AUTH_DEFAULT_ROLES=readable

# Disable auth for now (can be enabled later)
# API_SECRET is still required for data writes
ENVEOF

EOF

# Create PM2 ecosystem file
cat > /opt/nightscout/ecosystem.config.js << 'ECOEOF'
module.exports = {
  apps: [{
    name: 'nightscout',
    script: 'server.js',
    cwd: '/opt/nightscout',
    user: 'nightscout',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '1G',
    env: {
      NODE_ENV: 'production'
    },
    error_file: '/var/log/nightscout/error.log',
    out_file: '/var/log/nightscout/out.log',
    log_file: '/var/log/nightscout/combined.log',
    time: true
  }]
};
ECOEOF

# Create log directory
mkdir -p /var/log/nightscout
chown nightscout:nightscout /var/log/nightscout

# Set proper ownership
chown -R nightscout:nightscout /opt/nightscout

# Configure nginx
cat > /etc/nginx/conf.d/nightscout.conf << 'NGINXEOF'
server {
    listen 80;
    server_name _;
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    
    # Proxy to Nightscout
    location / {
        proxy_pass http://127.0.0.1:1337;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;
        proxy_read_timeout 300s;
        proxy_connect_timeout 75s;
    }
    
    # Health check endpoint
    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
}
NGINXEOF

# Remove default nginx config
rm -f /etc/nginx/sites-enabled/default

# Test nginx configuration
nginx -t

# Enable and start nginx
systemctl enable nginx
systemctl start nginx

# Setup PM2 startup script
sudo -u nightscout bash << 'EOF'
cd /opt/nightscout
pm2 start ecosystem.config.js
pm2 save
EOF

# Install PM2 startup script as root
env PATH=$PATH:/usr/bin pm2 startup systemd -u nightscout --hp /home/nightscout

# Enable PM2 to start on boot
systemctl enable pm2-nightscout

# Create a simple health check script
cat > /usr/local/bin/nightscout-health.sh << 'HEALTHEOF'
#!/bin/bash
# Simple health check for Nightscout

HEALTH_URL="http://localhost:1337/api/v1/status"
RESPONSE=$(curl -s -o /dev/null -w "%%{http_code}" $HEALTH_URL)

if [ "$RESPONSE" = "200" ]; then
    echo "Nightscout is healthy"
    exit 0
else
    echo "Nightscout health check failed (HTTP $RESPONSE)"
    exit 1
fi
HEALTHEOF

chmod +x /usr/local/bin/nightscout-health.sh

# Create systemd timer for health checks (optional monitoring)
cat > /etc/systemd/system/nightscout-health.service << 'SERVICEEOF'
[Unit]
Description=Nightscout Health Check
After=network.target

[Service]
Type=oneshot
ExecStart=/usr/local/bin/nightscout-health.sh
User=nightscout
SERVICEEOF

cat > /etc/systemd/system/nightscout-health.timer << 'TIMEREOF'
[Unit]
Description=Run Nightscout Health Check every 5 minutes
Requires=nightscout-health.service

[Timer]
OnCalendar=*:0/5
Persistent=true

[Install]
WantedBy=timers.target
TIMEREOF

# Enable health check timer
systemctl daemon-reload
systemctl enable nightscout-health.timer
systemctl start nightscout-health.timer

# Create a startup completion marker
echo "Nightscout bootstrap completed at $(date)" > /var/log/nightscout-bootstrap.log

# Final status check
sleep 30
systemctl status nginx
systemctl status pm2-nightscout
/usr/local/bin/nightscout-health.sh || echo "Initial health check failed - service may still be starting up"

echo "Nightscout installation and configuration completed!"
echo "Access your Nightscout instance at: http://$(curl -s http://169.254.169.254/latest/meta-data/public-hostname)"
