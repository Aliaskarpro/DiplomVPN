#!/bin/bash

# VPN & RDP Admin Panel - Installation Script
# Автоматическая установка и настройка админки

set -e

echo "========================================="
echo "  VPN & RDP Admin Panel - Установка"
echo "========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Functions
print_success() {
    echo -e "${GREEN}✓${NC} $1"
}

print_error() {
    echo -e "${RED}✗${NC} $1"
}

print_info() {
    echo -e "${YELLOW}ℹ${NC} $1"
}

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    print_error "Пожалуйста, запустите скрипт с правами root (sudo)"
    exit 1
fi

# Get current directory
INSTALL_DIR=$(pwd)
print_info "Директория установки: $INSTALL_DIR"

# Step 1: Update system
print_info "Обновление системы..."
apt update && apt upgrade -y
print_success "Система обновлена"

# Step 2: Install dependencies
print_info "Установка зависимостей..."
apt install -y python3 python3-pip python3-venv nginx curl
print_success "Зависимости установлены"

# Step 3: Create virtual environment
print_info "Создание виртуального окружения Python..."
python3 -m venv venv
source venv/bin/activate
print_success "Виртуальное окружение создано"

# Step 4: Install Python packages
print_info "Установка Python пакетов..."
cd api
pip install -r requirements.txt
cd ..
print_success "Python пакеты установлены"

# Step 5: Configure sudoers
print_info "Настройка прав доступа..."
cat > /etc/sudoers.d/admin-panel <<'EOF'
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

chmod 0440 /etc/sudoers.d/admin-panel
visudo -c
print_success "Права доступа настроены"

# Step 6: Configure Nginx
print_info "Настройка Nginx..."
cat > /etc/nginx/sites-available/admin-panel <<EOF
server {
    listen 80;
    server_name _;

    # Frontend
    location / {
        root $INSTALL_DIR;
        index index.html;
        try_files \$uri \$uri/ /index.html;
    }

    # API
    location /api {
        proxy_pass http://localhost:5000;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
    }

    # Grafana proxy
    location /grafana/ {
        proxy_pass http://localhost:3000/;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
    }
}
EOF

ln -sf /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl restart nginx
print_success "Nginx настроен"

# Step 7: Create systemd service
print_info "Создание systemd service..."
cat > /etc/systemd/system/admin-panel-api.service <<EOF
[Unit]
Description=Admin Panel API
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=$INSTALL_DIR/api
Environment="PATH=$INSTALL_DIR/venv/bin"
ExecStart=$INSTALL_DIR/venv/bin/gunicorn -w 4 -b 0.0.0.0:5000 server:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable admin-panel-api
systemctl start admin-panel-api
print_success "Systemd service создан и запущен"

# Step 8: Configure Grafana
print_info "Настройка Grafana..."
if [ -f /etc/grafana/grafana.ini ]; then
    # Enable anonymous access
    sed -i 's/;enabled = false/enabled = true/' /etc/grafana/grafana.ini
    sed -i 's/;org_name = Main Org./org_name = Main Org./' /etc/grafana/grafana.ini
    sed -i 's/;org_role = Viewer/org_role = Viewer/' /etc/grafana/grafana.ini
    
    systemctl restart grafana-server
    print_success "Grafana настроена"
else
    print_info "Grafana не установлена, пропускаем настройку"
fi

# Step 9: Set permissions
print_info "Установка прав на файлы..."
chown -R www-data:www-data $INSTALL_DIR
chmod -R 755 $INSTALL_DIR
print_success "Права установлены"

# Step 10: Configure firewall
print_info "Настройка firewall..."
if command -v ufw &> /dev/null; then
    ufw allow 80/tcp
    ufw allow 443/tcp
    ufw allow 5000/tcp
    print_success "Firewall настроен"
else
    print_info "UFW не установлен, пропускаем настройку firewall"
fi

# Get server IP
SERVER_IP=$(hostname -I | awk '{print $1}')

echo ""
echo "========================================="
echo "  ✓ Установка завершена успешно!"
echo "========================================="
echo ""
echo "📊 Доступ к админке:"
echo "   http://$SERVER_IP/"
echo ""
echo "🔌 API endpoint:"
echo "   http://$SERVER_IP:5000/api/"
echo ""
echo "📈 Grafana:"
echo "   http://$SERVER_IP:3000/"
echo ""
echo "🔧 Управление сервисом:"
echo "   sudo systemctl status admin-panel-api"
echo "   sudo systemctl restart admin-panel-api"
echo "   sudo journalctl -u admin-panel-api -f"
echo ""
echo "📝 Логи Nginx:"
echo "   sudo tail -f /var/log/nginx/access.log"
echo "   sudo tail -f /var/log/nginx/error.log"
echo ""
echo "========================================="
