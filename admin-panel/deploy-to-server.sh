#!/bin/bash

# Deploy Admin Panel to Real Server
# Скрипт для развертывания админки на реальном сервере

set -e

echo "========================================="
echo "  Admin Panel - Deploy to Server"
echo "========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

SERVER_IP="94.131.92.101"
SERVER_USER="ali"
SSH_KEY="keys/ssh-key-1775144646793"

echo -e "${YELLOW}Deploying to: ${SERVER_USER}@${SERVER_IP}${NC}"
echo ""

# Check if SSH key exists
if [ ! -f "../$SSH_KEY" ]; then
    echo -e "${RED}SSH key not found: ../$SSH_KEY${NC}"
    exit 1
fi

# Step 1: Copy files to server
echo -e "${YELLOW}Step 1: Copying files to server...${NC}"
scp -i "../$SSH_KEY" -r . ${SERVER_USER}@${SERVER_IP}:~/admin-panel/
echo -e "${GREEN}✓ Files copied${NC}"
echo ""

# Step 2: Install dependencies on server
echo -e "${YELLOW}Step 2: Installing dependencies...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
cd ~/admin-panel

# Update system
sudo apt update

# Install Python and dependencies
sudo apt install -y python3 python3-pip python3-venv nginx

# Create virtual environment
python3 -m venv venv
source venv/bin/activate

# Install Python packages
cd api
pip install -r requirements.txt
cd ..

echo "✓ Dependencies installed"
ENDSSH

echo -e "${GREEN}✓ Dependencies installed${NC}"
echo ""

# Step 3: Configure sudoers
echo -e "${YELLOW}Step 3: Configuring permissions...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
sudo tee /etc/sudoers.d/admin-panel > /dev/null <<'EOF'
# Admin Panel API permissions
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl start wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl start xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg show *
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg set *
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg-quick save *
www-data ALL=(ALL) NOPASSWD: /usr/sbin/iptables -L *
www-data ALL=(ALL) NOPASSWD: /usr/bin/fail2ban-client status *
EOF

sudo chmod 0440 /etc/sudoers.d/admin-panel
sudo visudo -c

echo "✓ Permissions configured"
ENDSSH

echo -e "${GREEN}✓ Permissions configured${NC}"
echo ""

# Step 4: Configure Nginx
echo -e "${YELLOW}Step 4: Configuring Nginx...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
sudo tee /etc/nginx/sites-available/admin-panel > /dev/null <<'EOF'
server {
    listen 80;
    server_name _;

    # Frontend
    location / {
        root /home/ali/admin-panel;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # API
    location /api {
        proxy_pass http://localhost:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Grafana proxy
    location /grafana/ {
        proxy_pass http://localhost:3000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }
}
EOF

sudo ln -sf /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx

echo "✓ Nginx configured"
ENDSSH

echo -e "${GREEN}✓ Nginx configured${NC}"
echo ""

# Step 5: Create systemd service
echo -e "${YELLOW}Step 5: Creating systemd service...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
sudo tee /etc/systemd/system/admin-panel-api.service > /dev/null <<'EOF'
[Unit]
Description=Admin Panel API
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=/home/ali/admin-panel/api
Environment="PATH=/home/ali/admin-panel/venv/bin"
ExecStart=/home/ali/admin-panel/venv/bin/gunicorn -w 4 -b 0.0.0.0:5000 server:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

sudo systemctl daemon-reload
sudo systemctl enable admin-panel-api
sudo systemctl start admin-panel-api

echo "✓ Systemd service created"
ENDSSH

echo -e "${GREEN}✓ Systemd service created${NC}"
echo ""

# Step 6: Configure Grafana
echo -e "${YELLOW}Step 6: Configuring Grafana...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
if [ -f /etc/grafana/grafana.ini ]; then
    sudo sed -i 's/;enabled = false/enabled = true/' /etc/grafana/grafana.ini
    sudo sed -i 's/;org_name = Main Org./org_name = Main Org./' /etc/grafana/grafana.ini
    sudo sed -i 's/;org_role = Viewer/org_role = Viewer/' /etc/grafana/grafana.ini
    
    sudo systemctl restart grafana-server
    echo "✓ Grafana configured"
else
    echo "⚠ Grafana not installed"
fi
ENDSSH

echo -e "${GREEN}✓ Grafana configured${NC}"
echo ""

# Step 7: Set permissions
echo -e "${YELLOW}Step 7: Setting file permissions...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
sudo chown -R www-data:www-data /home/ali/admin-panel
sudo chmod -R 755 /home/ali/admin-panel

# Allow WireGuard config reading
if [ -f /etc/wireguard/wg0.conf ]; then
    sudo chmod 644 /etc/wireguard/wg0.conf
fi

echo "✓ Permissions set"
ENDSSH

echo -e "${GREEN}✓ Permissions set${NC}"
echo ""

# Step 8: Check services
echo -e "${YELLOW}Step 8: Checking services...${NC}"
ssh -i "../$SSH_KEY" ${SERVER_USER}@${SERVER_IP} << 'ENDSSH'
echo "API Service:"
sudo systemctl status admin-panel-api --no-pager | head -5

echo ""
echo "Nginx Service:"
sudo systemctl status nginx --no-pager | head -5

echo ""
echo "Grafana Service:"
sudo systemctl status grafana-server --no-pager | head -5
ENDSSH

echo ""
echo "========================================="
echo -e "${GREEN}  ✓ Deployment Complete!${NC}"
echo "========================================="
echo ""
echo -e "${YELLOW}Access:${NC}"
echo "  Admin Panel: http://${SERVER_IP}/"
echo "  API: http://${SERVER_IP}:5000/api"
echo "  Grafana: http://${SERVER_IP}:3000"
echo ""
echo -e "${YELLOW}Check logs:${NC}"
echo "  sudo journalctl -u admin-panel-api -f"
echo "  sudo tail -f /var/log/nginx/error.log"
echo ""
