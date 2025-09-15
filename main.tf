provider "aws" {
  region = "us-east-1"
}

data "aws_vpc" "default" {
  default = true
}

resource "aws_security_group" "vscode_sg" {
  name        = "vscode-server-sg"
  description = "Security group for VS Code server"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    description = "Allow VSCode traffic"
    from_port   = 8080
    to_port     = 8080
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # 🔐 Change to your IP range for better security
  }

  ingress {
    description = "Allow SSH"
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"] # 🔐 Change to your IP range for better security
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_instance" "vscode_server" {
  ami                    = var.ami_id
  instance_type          = var.instance_type
  key_name               = var.key_pair_name
  vpc_security_group_ids = [aws_security_group.vscode_sg.id]

  root_block_device {
    volume_size = 20
    volume_type = "gp3"
  }

  user_data = <<-EOT
#!/bin/bash
exec > >(tee -a /var/log/user-data.log | logger -t user-data -s 2>/dev/console) 2>&1
set -euxo pipefail
trap 'echo "❌ ERROR on line $LINENO. Check /var/log/user-data.log for details."' ERR

# Ensure HOME is set (critical for code-server installer)
export HOME=/root
export DEBIAN_FRONTEND=noninteractive

# Update & install dependencies
apt-get update -y
apt-get install -y curl sudo net-tools

# Install code-server
curl -fsSL https://code-server.dev/install.sh | sh

# Configure code-server
mkdir -p /root/.config/code-server
cat > /root/.config/code-server/config.yaml <<'CONFIG'
bind-addr: 0.0.0.0:8080
auth: password
password: Alpha@1234
cert: false
CONFIG

# Override ExecStart
mkdir -p /etc/systemd/system/code-server@root.service.d
cat > /etc/systemd/system/code-server@root.service.d/override.conf <<'OVERRIDE'
[Service]
ExecStart=
ExecStart=/usr/bin/code-server --config /root/.config/code-server/config.yaml
OVERRIDE

# Enable & start service
systemctl daemon-reload
systemctl enable --now code-server@root

# Wait for service to come up
sleep 5
systemctl status code-server@root --no-pager || true
netstat -tulnp | grep 8080 || echo "⚠ code-server not listening"
EOT

  tags = {
    Name = "VSCode-Server"
  }
}

