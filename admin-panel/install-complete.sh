#!/bin/bash

#=============================================================================
# VPN & RDP Admin Panel - Complete Installation Script
# One-click installation with security, SSL, and real-time monitoring
#=============================================================================

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configuration
ADMIN_USER="admin"
ADMIN_PASSWORD="Admin2026!"
SERVER_IP=$(hostname -I | awk '{print $1}')
DOMAIN=""  # Leave empty for IP-based access
API_PORT=5000
PANEL_PORT=80
SSL_PORT=443

#=============================================================================
# Helper Functions
#=============================================================================

print_header() {
    echo -e "${BLUE}============================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}============================================${NC}"
}

print_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

print_error() {
    echo -e "${RED}❌ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

print_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

check_root() {
    if [ "$EUID" -ne 0 ]; then
        print_error "Please run as root (use sudo)"
        exit 1
    fi
}

#=============================================================================
# Installation Steps
#=============================================================================

install_dependencies() {
    print_header "Installing Dependencies"
    
    apt-get update
    apt-get install -y \
        python3 \
        python3-pip \
        python3-venv \
        nginx \
        ufw \
        fail2ban \
        certbot \
        python3-certbot-nginx \
        wireguard \
        xrdp \
        git \
        curl \
        wget
    
    print_success "Dependencies installed"
}

setup_python_environment() {
    print_header "Setting up Python Environment"
    
    cd /opt
    
    # Create admin panel directory
    if [ ! -d "admin-panel" ]; then
        mkdir -p admin-panel/api
    fi
    
    cd admin-panel
    
    # Create virtual environment
    python3 -m venv venv
    source venv/bin/activate
    
    # Install Python packages
    pip install --upgrade pip
    pip install Flask==3.0.0 \
                flask-cors==4.0.0 \
                Flask-SocketIO==5.3.5 \
                Flask-Limiter==3.5.0 \
                python-socketio==5.10.0 \
                python-engineio==4.8.0 \
                python-dotenv==1.0.0 \
                eventlet==0.33.3 \
                gunicorn==21.2.0
    
    deactivate
    
    print_success "Python environment ready"
}

configure_firewall() {
    print_header "Configuring Firewall"
    
    # Reset UFW
    ufw --force reset
    
    # Default policies
    ufw default deny incoming
    ufw default allow outgoing
    
    # Allow SSH
    ufw allow 22/tcp comment 'SSH'
    
    # Allow HTTP/HTTPS
    ufw allow 80/tcp comment 'HTTP'
    ufw allow 443/tcp comment 'HTTPS'
    
    # Allow WireGuard
    ufw allow 51820/udp comment 'WireGuard VPN'
    
    # Allow RDP (only from VPN network)
    ufw allow from 10.9.0.0/24 to any port 3389 proto tcp comment 'RDP from VPN'
    
    # Allow API (only from localhost and VPN)
    ufw allow from 127.0.0.1 to any port $API_PORT proto tcp comment 'API localhost'
    ufw allow from 10.9.0.0/24 to any port $API_PORT proto tcp comment 'API from VPN'
    
    # Enable UFW
    ufw --force enable
    
    print_success "Firewall configured"
}

configure_fail2ban() {
    print_header "Configuring Fail2ban"
    
    # Create jail.local
    cat > /etc/fail2ban/jail.local <<EOF
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5
destemail = root@localhost
sendername = Fail2Ban
action = %(action_mwl)s

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 7200

[nginx-http-auth]
enabled = true
port = http,https
filter = nginx-http-auth
logpath = /var/log/nginx/error.log
maxretry = 3

[nginx-limit-req]
enabled = true
port = http,https
filter = nginx-limit-req
logpath = /var/log/nginx/error.log
maxretry = 10
EOF
    
    # Restart fail2ban
    systemctl restart fail2ban
    systemctl enable fail2ban
    
    print_success "Fail2ban configured"
}

setup_nginx() {
    print_header "Configuring Nginx"
    
    # Remove default config
    rm -f /etc/nginx/sites-enabled/default
    
    # Create admin panel config
    cat > /etc/nginx/sites-available/admin-panel <<EOF
# Rate limiting
limit_req_zone \$binary_remote_addr zone=admin_limit:10m rate=10r/s;
limit_conn_zone \$binary_remote_addr zone=admin_conn:10m;

# Upstream API server
upstream api_backend {
    server 127.0.0.1:$API_PORT;
}

server {
    listen 80;
    listen [::]:80;
    server_name ${DOMAIN:-$SERVER_IP};
    
    # Security headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    
    # Rate limiting
    limit_req zone=admin_limit burst=20 nodelay;
    limit_conn admin_conn 10;
    
    # Root directory
    root /opt/admin-panel/public;
    index index.html;
    
    # Static files
    location / {
        try_files \$uri \$uri/ /index.html;
    }
    
    # API proxy
    location /api/ {
        proxy_pass http://api_backend/api/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_read_timeout 86400;
    }
    
    # WebSocket support
    location /socket.io/ {
        proxy_pass http://api_backend/socket.io/;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_read_timeout 86400;
    }
    
    # Deny access to sensitive files
    location ~ /\. {
        deny all;
    }
    
    # Logging
    access_log /var/log/nginx/admin-panel-access.log;
    error_log /var/log/nginx/admin-panel-error.log;
}
EOF
    
    # Enable site
    ln -sf /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
    
    # Test configuration
    nginx -t
    
    # Restart nginx
    systemctl restart nginx
    systemctl enable nginx
    
    print_success "Nginx configured"
}

create_systemd_service() {
    print_header "Creating Systemd Service"
    
    cat > /etc/systemd/system/admin-panel-api.service <<EOF
[Unit]
Description=VPN & RDP Admin Panel API
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/admin-panel
Environment="PATH=/opt/admin-panel/venv/bin"
ExecStart=/opt/admin-panel/venv/bin/python3 /opt/admin-panel/api/server-realtime.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
EOF
    
    # Reload systemd
    systemctl daemon-reload
    systemctl enable admin-panel-api
    systemctl start admin-panel-api
    
    print_success "Systemd service created"
}

setup_ssl() {
    print_header "Setting up SSL (Optional)"
    
    if [ -n "$DOMAIN" ]; then
        print_info "Domain detected: $DOMAIN"
        print_info "Obtaining SSL certificate..."
        
        certbot --nginx -d $DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN
        
        print_success "SSL certificate obtained"
    else
        print_warning "No domain specified, skipping SSL setup"
        print_info "You can manually setup SSL later with: certbot --nginx -d yourdomain.com"
    fi
}

configure_sudoers() {
    print_header "Configuring Sudoers"
    
    # Allow API to run specific commands without password
    cat > /etc/sudoers.d/admin-panel <<EOF
# Admin Panel API commands
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl start wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl start xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/wg show*
root ALL=(ALL) NOPASSWD: /usr/bin/wg set*
root ALL=(ALL) NOPASSWD: /usr/bin/wg-quick save*
root ALL=(ALL) NOPASSWD: /usr/sbin/iptables*
root ALL=(ALL) NOPASSWD: /usr/bin/fail2ban-client*
EOF
    
    chmod 0440 /etc/sudoers.d/admin-panel
    
    print_success "Sudoers configured"
}

create_admin_user() {
    print_header "Creating Admin User"
    
    # This is handled in the API with hashed passwords
    print_info "Default admin credentials:"
    print_info "Username: $ADMIN_USER"
    print_info "Password: $ADMIN_PASSWORD"
    print_warning "Please change the password after first login!"
    
    print_success "Admin user configured"
}

display_summary() {
    print_header "Installation Complete!"
    
    echo ""
    print_success "Admin Panel is now running!"
    echo ""
    print_info "Access Information:"
    echo "  🌐 Panel URL: http://$SERVER_IP"
    if [ -n "$DOMAIN" ]; then
        echo "  🌐 Domain URL: https://$DOMAIN"
    fi
    echo "  👤 Username: $ADMIN_USER"
    echo "  🔑 Password: $ADMIN_PASSWORD"
    echo ""
    print_info "API Information:"
    echo "  📡 API Endpoint: http://$SERVER_IP:$API_PORT/api"
    echo "  🔌 WebSocket: ws://$SERVER_IP:$API_PORT/socket.io"
    echo ""
    print_info "Services Status:"
    echo "  • Admin Panel API: $(systemctl is-active admin-panel-api)"
    echo "  • Nginx: $(systemctl is-active nginx)"
    echo "  • Fail2ban: $(systemctl is-active fail2ban)"
    echo "  • UFW: $(ufw status | grep -q 'Status: active' && echo 'active' || echo 'inactive')"
    echo ""
    print_info "Useful Commands:"
    echo "  • Check API logs: journalctl -u admin-panel-api -f"
    echo "  • Check Nginx logs: tail -f /var/log/nginx/admin-panel-access.log"
    echo "  • Restart API: systemctl restart admin-panel-api"
    echo "  • Check firewall: ufw status verbose"
    echo ""
    print_warning "Security Reminders:"
    echo "  1. Change the default admin password immediately"
    echo "  2. Setup SSL certificate if using a domain"
    echo "  3. Review firewall rules: ufw status"
    echo "  4. Monitor fail2ban: fail2ban-client status"
    echo ""
    print_success "Installation completed successfully!"
    echo ""
}

#=============================================================================
# Main Installation Flow
#=============================================================================

main() {
    clear
    print_header "VPN & RDP Admin Panel - Complete Installation"
    echo ""
    print_info "This script will install and configure:"
    echo "  • Python API with real-time WebSocket support"
    echo "  • Nginx reverse proxy with SSL support"
    echo "  • Firewall (UFW) with security rules"
    echo "  • Fail2ban for brute-force protection"
    echo "  • Systemd service for auto-start"
    echo ""
    
    # Check if running as root
    check_root
    
    # Confirm installation
    read -p "Do you want to continue? (y/n): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        print_error "Installation cancelled"
        exit 1
    fi
    
    # Optional: Ask for domain
    echo ""
    read -p "Enter domain name (leave empty for IP-based access): " DOMAIN
    
    # Start installation
    echo ""
    print_header "Starting Installation..."
    sleep 2
    
    install_dependencies
    setup_python_environment
    configure_firewall
    configure_fail2ban
    configure_sudoers
    setup_nginx
    create_systemd_service
    create_admin_user
    
    # Optional SSL
    if [ -n "$DOMAIN" ]; then
        setup_ssl
    fi
    
    # Display summary
    echo ""
    display_summary
}

# Run main function
main
