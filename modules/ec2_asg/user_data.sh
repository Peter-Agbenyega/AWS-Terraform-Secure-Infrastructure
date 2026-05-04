#!/bin/bash
set -euo pipefail

# ---------------------------------------------------------------------------
# User data script for Amazon Linux 2023
# - Ensures SSM agent is installed and running
# - Installs and starts the CloudWatch agent
# - Hardens SSH: disables password-based authentication
# - Enables automatic security updates via dnf-automatic
# ---------------------------------------------------------------------------

# Update all packages first
dnf update -y

# ---------------------------------------------------------------------------
# SSM Agent
# The SSM agent is pre-installed on Amazon Linux 2023, but we make sure it
# is enabled and running.
# ---------------------------------------------------------------------------
systemctl enable amazon-ssm-agent
systemctl start  amazon-ssm-agent

# ---------------------------------------------------------------------------
# CloudWatch Agent
# ---------------------------------------------------------------------------
dnf install -y amazon-cloudwatch-agent

# Write a minimal CloudWatch agent configuration
cat > /opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json <<'CWCONFIG'
{
  "agent": {
    "metrics_collection_interval": 60,
    "run_as_user": "cwagent"
  },
  "logs": {
    "logs_collected": {
      "files": {
        "collect_list": [
          {
            "file_path": "/var/log/messages",
            "log_group_name": "/ec2/system/messages",
            "log_stream_name": "{instance_id}",
            "retention_in_days": 90
          },
          {
            "file_path": "/var/log/secure",
            "log_group_name": "/ec2/system/secure",
            "log_stream_name": "{instance_id}",
            "retention_in_days": 90
          }
        ]
      }
    }
  },
  "metrics": {
    "namespace": "CWAgent",
    "metrics_collected": {
      "mem": {
        "measurement": ["mem_used_percent"]
      },
      "disk": {
        "measurement": ["disk_used_percent"],
        "resources": ["/"]
      }
    }
  }
}
CWCONFIG

/opt/aws/amazon-cloudwatch-agent/bin/amazon-cloudwatch-agent-ctl \
  -a fetch-config \
  -m ec2 \
  -c file:/opt/aws/amazon-cloudwatch-agent/etc/amazon-cloudwatch-agent.json \
  -s

systemctl enable  amazon-cloudwatch-agent
systemctl restart amazon-cloudwatch-agent

# ---------------------------------------------------------------------------
# SSH hardening – disable password authentication
# ---------------------------------------------------------------------------
SSHD_CONFIG="/etc/ssh/sshd_config"

# Remove any existing PasswordAuthentication lines and append the secure value
sed -i 's/^#*\s*PasswordAuthentication\s.*/PasswordAuthentication no/' "$SSHD_CONFIG"
grep -q "^PasswordAuthentication no" "$SSHD_CONFIG" || echo "PasswordAuthentication no" >> "$SSHD_CONFIG"

# Also disable ChallengeResponseAuthentication for additional safety
sed -i 's/^#*\s*ChallengeResponseAuthentication\s.*/ChallengeResponseAuthentication no/' "$SSHD_CONFIG"
grep -q "^ChallengeResponseAuthentication no" "$SSHD_CONFIG" || echo "ChallengeResponseAuthentication no" >> "$SSHD_CONFIG"

systemctl restart sshd

# ---------------------------------------------------------------------------
# Automatic security updates via dnf-automatic
# ---------------------------------------------------------------------------
dnf install -y dnf-automatic

# Configure to apply security updates automatically
sed -i 's/^upgrade_type\s*=.*/upgrade_type = security/' /etc/dnf/automatic.conf
sed -i 's/^apply_updates\s*=.*/apply_updates = yes/'    /etc/dnf/automatic.conf
sed -i 's/^emit_via\s*=.*/emit_via = stdio/'             /etc/dnf/automatic.conf

systemctl enable  --now dnf-automatic-install.timer
systemctl restart        dnf-automatic-install.timer
