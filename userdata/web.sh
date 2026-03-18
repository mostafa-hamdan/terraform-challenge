#!/bin/bash
set -eux

dnf update -y
dnf install -y nginx awscli

systemctl enable nginx

OWNER_NAME=$(aws ssm get-parameter --name "/${project_name}/owner_name" --query "Parameter.Value" --output text --region ${aws_region})

cat > /usr/share/nginx/html/index.html <<EOF
<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Two-Tier App</title>
  <style>
    body {
      font-family: Arial, sans-serif;
      margin: 40px;
      background: #f5f7fb;
      color: #222;
    }
    .box {
      max-width: 900px;
      margin: auto;
      background: white;
      padding: 30px;
      border-radius: 12px;
      box-shadow: 0 2px 12px rgba(0,0,0,0.08);
    }
    h1 {
      color: #1f4fa3;
    }
    .section {
      margin-top: 20px;
      padding: 16px;
      background: #f0f4ff;
      border-radius: 8px;
    }
    pre {
      background: #111;
      color: #0f0;
      padding: 12px;
      border-radius: 8px;
      overflow-x: auto;
      white-space: pre-wrap;
      word-break: break-word;
    }
    button {
      background: #1f4fa3;
      color: white;
      border: none;
      padding: 10px 18px;
      border-radius: 8px;
      cursor: pointer;
      margin-top: 10px;
    }
    button:hover {
      background: #163b79;
    }
  </style>
</head>
<body>
  <div class="box">
    <h1>Two-Tier AWS Terraform Lab</h1>
    <p><strong>Name:</strong> $${OWNER_NAME}</p>
    <p>This web tier is running on Nginx behind an external Application Load Balancer.</p>

    <div class="section">
      <h2>Backend Health</h2>
      <button onclick="loadHealth()">Check Backend Health</button>
      <pre id="healthOutput">Click the button to load /api/health</pre>
    </div>

    <div class="section">
      <h2>Backend Data</h2>
      <button onclick="loadData()">Load Backend Data</button>
      <pre id="dataOutput">Click the button to load /api/data</pre>
    </div>
  </div>

  <script>
    async function loadHealth() {
      const out = document.getElementById('healthOutput');
      out.textContent = 'Loading...';
      try {
        const res = await fetch('/api/health');
        const data = await res.json();
        out.textContent = JSON.stringify(data, null, 2);
      } catch (err) {
        out.textContent = 'Error calling /api/health: ' + err;
      }
    }

    async function loadData() {
      const out = document.getElementById('dataOutput');
      out.textContent = 'Loading...';
      try {
        const res = await fetch('/api/data');
        const data = await res.json();
        out.textContent = JSON.stringify(data, null, 2);
      } catch (err) {
        out.textContent = 'Error calling /api/data: ' + err;
      }
    }
  </script>
</body>
</html>
EOF

cat > /etc/nginx/conf.d/default.conf <<EOF
server {
    listen 80 default_server;
    server_name _;

    root /usr/share/nginx/html;
    index index.html;

    location / {
        try_files \$uri \$uri/ =404;
    }

    location /api/ {
        proxy_pass http://${internal_alb_dns};
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF

nginx -t
systemctl restart nginx