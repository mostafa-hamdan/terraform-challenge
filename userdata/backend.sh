#!/bin/bash
set -eux

dnf update -y
dnf install -y nodejs awscli

mkdir -p /opt/backend-app
cd /opt/backend-app

APP_NAME=$(aws ssm get-parameter --name "/${project_name}/app_name" --query "Parameter.Value" --output text --region ${aws_region})
OWNER_NAME=$(aws ssm get-parameter --name "/${project_name}/owner_name" --query "Parameter.Value" --output text --region ${aws_region})
BACKEND_PORT=$(aws ssm get-parameter --name "/${project_name}/backend_port" --query "Parameter.Value" --output text --region ${aws_region})

TOKEN=$(curl -X PUT "http://169.254.169.254/latest/api/token" -H "X-aws-ec2-metadata-token-ttl-seconds: 21600")
INSTANCE_ID=$(curl -H "X-aws-ec2-metadata-token: $TOKEN" -s http://169.254.169.254/latest/meta-data/instance-id)

cat > /opt/backend-app/package.json <<'EOF'
{
  "name": "backend-app",
  "version": "1.0.0",
  "main": "server.js"
}
EOF

npm install express

cat > /opt/backend-app/server.js <<EOF
const express = require('express');
const app = express();

const PORT = $${BACKEND_PORT};
const APP_NAME = "$${APP_NAME}";
const OWNER_NAME = "$${OWNER_NAME}";
const INSTANCE_ID = "$${INSTANCE_ID}";

app.get('/api/health', (req, res) => {
  res.status(200).json({
    status: 'healthy',
    app: APP_NAME,
    owner: OWNER_NAME,
    instanceId: INSTANCE_ID
  });
});

app.get('/api/data', (req, res) => {
  res.status(200).json({
    message: 'Hello from backend',
    app: APP_NAME,
    owner: OWNER_NAME,
    instanceId: INSTANCE_ID
  });
});

app.get('/', (req, res) => {
  res.status(200).send('Backend is running');
});

app.listen(PORT, '0.0.0.0', () => {
  console.log(\`Backend listening on port \$${PORT}\`);
});
EOF

cat > /etc/systemd/system/backend-app.service <<'EOF'
[Unit]
Description=Node.js Backend App
After=network.target

[Service]
Type=simple
WorkingDirectory=/opt/backend-app
ExecStart=/usr/bin/node /opt/backend-app/server.js
Restart=always
User=root
Environment=NODE_ENV=production

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable backend-app
systemctl start backend-app