Project Brief: Dexcom Nightscout Alarm System
🎯 Goal

Set up a low-cost Nightscout instance on AWS that:

Pulls CGM data from Dexcom Share (my son’s Dexcom account).

Stores data in MongoDB Atlas.

Enables stale-data alarms when no new glucose readings arrive.

Sends those alarms to:

My phone (via Pushover or Twilio SMS).

My Alexa device (via Voice Monkey or similar webhook).

This system should be built and deployed using Terraform for reproducible infrastructure.

✅ Tech Stack Decisions

Compute: AWS EC2 (t2.micro/t3.micro free tier → t4g.nano for cheap long-term).

Database: MongoDB Atlas (M0 free tier, “free forever”).

App: Nightscout (cgm-remote-monitor Node.js app).

Auth/Data Source: Dexcom Share API via Nightscout “bridge” plugin (no Dexcom approval needed).

Alarms: Nightscout’s built-in stale alarm + integration with Pushover/Voice Monkey.

Infra as Code: Terraform (AWS + Atlas).

Runtime: Node.js on Amazon Linux 2023.

Process Mgmt: pm2 or systemd.

TLS: Let’s Encrypt (via nginx reverse proxy).

🛠️ Terraform Deliverables

VPC + Networking: small, secure network for EC2.

EC2 instance:

Type: t2.micro/t3.micro (free tier) or t4g.nano (paid).

Security group: inbound 80/443, SSH from my IP.

User-data script: installs Node.js, pm2, clones Nightscout, sets up systemd service.

Outputs: public DNS / IP, so I can map a domain.

Atlas setup:

(Optional) Use Terraform MongoDB Atlas provider.

Or provide instructions to manually create an M0 cluster and copy the MONGODB_URI.

⚙️ Nightscout Configuration (env vars)

MONGODB_URI=<Atlas URI>

API_SECRET=<long secret>

ENABLE="careportal basal dbsize bridge rawbg iob cage bwp sage iage"

BRIDGE_USER_NAME=<Dexcom username>

BRIDGE_PASSWORD=<Dexcom password>

ALARM_TYPES="stale bg delta predict"

ALARM_TIMEAGO_WARN=15

ALARM_TIMEAGO_URGENT=30

(Optional) Pushover config: PUSHOVER_USER_KEY, PUSHOVER_API_TOKEN.

📡 Alerts Flow

Stale Data → Nightscout triggers alarm.

Phone: Nightscout → Pushover (or Twilio SMS).

Alexa: Lambda (poll Nightscout API) → Voice Monkey webhook → Alexa Routine.

🚀 Development Tasks for GPT

Write Terraform configs for:

VPC, subnet, security group.

EC2 instance with user-data to bootstrap Nightscout.

Write user-data script to:

Install Node.js, git, pm2.

Clone cgm-remote-monitor.

Write .env with values above.

Register a systemd service or pm2 startup.

Provide sample Terraform Atlas config or instructions for manual cluster creation.

Create Lambda stub (Node.js/TypeScript) for stale-data polling + Voice Monkey webhook call.

Document how to configure Pushover and Voice Monkey with Nightscout alarms.
