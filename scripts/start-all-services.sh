#!/bin/bash

# ============================================
# ЗАПУСК ВСЕХ СЕРВИСОВ (VPN + XRDP)
# ============================================

echo "========================================"
echo "  ЗАПУСК ВСЕХ СЕРВИСОВ"
echo "========================================"
echo ""

# Цвета
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

# ============================================
# ЧАСТЬ 1: WIREGUARD VPN
# ============================================
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  ЧАСТЬ 1: WIREGUARD VPN${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

# 1.1 Включение IP forwarding
echo -e "${YELLOW}[1/8] Включение IP forwarding...${NC}"
sudo sysctl -w net.ipv4.ip_forward=1 >/dev/null
sudo sysctl -w net.ipv6.conf.all.forwarding=1 >/dev/null

if ! grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf; then
    echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf >/dev/null
fi
if ! grep -q "net.ipv6.conf.all.forwarding=1" /etc/sysctl.conf; then
    echo "net.ipv6.conf.all.forwarding=1" | sudo tee -a /etc/sysctl.conf >/dev/null
fi

IP_FORWARD=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$IP_FORWARD" = "1" ]; then
    echo -e "${GREEN}✓ IP forwarding включен${NC}"
else
    echo -e "${RED}✗ IP forwarding не включен${NC}"
fi

# 1.2 Настройка firewall для VPN
echo ""
echo -e "${YELLOW}[2/8] Настройка firewall для VPN...${NC}"

sudo iptables -D INPUT -p udp --dport 51820 -j ACCEPT 2>/dev/null
sudo iptables -I INPUT -p udp --dport 51820 -j ACCEPT

sudo iptables -D FORWARD -i wg0 -j ACCEPT 2>/dev/null
sudo iptables -D FORWARD -o wg0 -j ACCEPT 2>/dev/null
sudo iptables -A FORWARD -i wg0 -j ACCEPT
sudo iptables -A FORWARD -o wg0 -j ACCEPT

sudo iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE 2>/dev/null
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

echo -e "${GREEN}✓ Firewall для VPN настроен${NC}"

# 1.3 Запуск WireGuard
echo ""
echo -e "${YELLOW}[3/8] Запуск WireGuard...${NC}"

sudo systemctl stop wg-quick@wg0 2>/dev/null
sleep 1
sudo systemctl start wg-quick@wg0

if systemctl is-active --quiet wg-quick@wg0; then
    echo -e "${GREEN}✓ WireGuard запущен${NC}"
    sudo systemctl enable wg-quick@wg0 2>/dev/null
else
    echo -e "${RED}✗ Ошибка запуска WireGuard${NC}"
    echo "Проверьте логи: sudo journalctl -u wg-quick@wg0 -n 50"
fi

# 1.4 Проверка интерфейса wg0
echo ""
echo -e "${YELLOW}[4/8] Проверка интерфейса wg0...${NC}"

if ip addr show wg0 &>/dev/null; then
    WG0_IP=$(ip addr show wg0 | grep "inet " | awk '{print $2}')
    echo -e "${GREEN}✓ Интерфейс wg0 активен: $WG0_IP${NC}"
else
    echo -e "${RED}✗ Интерфейс wg0 не найден${NC}"
fi

# ============================================
# ЧАСТЬ 2: XRDP
# ============================================
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  ЧАСТЬ 2: XRDP${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

# 2.1 Проверка установки xrdp
echo -e "${YELLOW}[5/8] Проверка установки xrdp...${NC}"

if ! command -v xrdp &>/dev/null; then
    echo -e "${YELLOW}⚠ xrdp не установлен, установка...${NC}"
    sudo apt update -qq
    sudo apt install -y xrdp >/dev/null 2>&1
    echo -e "${GREEN}✓ xrdp установлен${NC}"
else
    echo -e "${GREEN}✓ xrdp установлен${NC}"
fi

# 2.2 Запуск xrdp
echo ""
echo -e "${YELLOW}[6/8] Запуск xrdp...${NC}"

sudo systemctl start xrdp
sudo systemctl start xrdp-sesman

if systemctl is-active --quiet xrdp; then
    echo -e "${GREEN}✓ xrdp запущен${NC}"
    sudo systemctl enable xrdp >/dev/null 2>&1
    sudo systemctl enable xrdp-sesman >/dev/null 2>&1
else
    echo -e "${RED}✗ Не удалось запустить xrdp${NC}"
fi

# 2.3 Настройка firewall для RDP
echo ""
echo -e "${YELLOW}[7/8] Настройка firewall для RDP...${NC}"

# Разрешить RDP из VPN сети
sudo iptables -D INPUT -s 10.9.0.0/24 -p tcp --dport 3389 -j ACCEPT 2>/dev/null
sudo iptables -I INPUT -s 10.9.0.0/24 -p tcp --dport 3389 -j ACCEPT

echo -e "${GREEN}✓ Firewall для RDP настроен${NC}"

# 2.4 Сохранение правил iptables
echo ""
echo -e "${YELLOW}[8/8] Сохранение правил iptables...${NC}"

sudo mkdir -p /etc/iptables
sudo iptables-save > /etc/iptables/rules.v4 2>/dev/null

if command -v netfilter-persistent &>/dev/null; then
    sudo netfilter-persistent save >/dev/null 2>&1
    echo -e "${GREEN}✓ Правила сохранены (netfilter-persistent)${NC}"
else
    echo -e "${GREEN}✓ Правила сохранены (/etc/iptables/rules.v4)${NC}"
fi

# ============================================
# ИТОГОВАЯ ИНФОРМАЦИЯ
# ============================================
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  ИТОГОВАЯ ИНФОРМАЦИЯ${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

echo -e "${YELLOW}WireGuard VPN:${NC}"
if systemctl is-active --quiet wg-quick@wg0; then
    echo -e "  Статус: ${GREEN}✓ Работает${NC}"
    WG0_IP=$(ip addr show wg0 2>/dev/null | grep "inet " | awk '{print $2}')
    echo "  IP адрес: $WG0_IP"
    PEER_COUNT=$(sudo wg show wg0 peers 2>/dev/null | wc -l)
    echo "  Клиентов: $PEER_COUNT"
else
    echo -e "  Статус: ${RED}✗ Не работает${NC}"
fi

echo ""
echo -e "${YELLOW}XRDP:${NC}"
if systemctl is-active --quiet xrdp; then
    echo -e "  Статус: ${GREEN}✓ Работает${NC}"
    if sudo netstat -tlnp 2>/dev/null | grep -q ":3389"; then
        echo -e "  Порт 3389: ${GREEN}✓ Слушается${NC}"
    else
        echo -e "  Порт 3389: ${RED}✗ Не слушается${NC}"
    fi
else
    echo -e "  Статус: ${RED}✗ Не работает${NC}"
fi

echo ""
echo -e "${YELLOW}IP Forwarding:${NC}"
IP_FWD=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$IP_FWD" = "1" ]; then
    echo -e "  IPv4: ${GREEN}✓ Включен${NC}"
else
    echo -e "  IPv4: ${RED}✗ Выключен${NC}"
fi

echo ""
echo -e "${YELLOW}Firewall:${NC}"
if sudo iptables -L INPUT -n -v | grep -q "51820"; then
    echo -e "  VPN (51820): ${GREEN}✓ Разрешен${NC}"
else
    echo -e "  VPN (51820): ${RED}✗ Не настроен${NC}"
fi

if sudo iptables -L INPUT -n -v | grep -q "3389"; then
    echo -e "  RDP (3389): ${GREEN}✓ Разрешен${NC}"
else
    echo -e "  RDP (3389): ${RED}✗ Не настроен${NC}"
fi

# ============================================
# ПОДКЛЮЧЕНИЕ
# ============================================
echo ""
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  ПОДКЛЮЧЕНИЕ${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

echo "Для подключения с клиента:"
echo ""
echo "1. Подключите VPN (Windows):"
echo "   .\start-vpn-and-rdp.ps1"
echo ""
echo "2. Или подключитесь вручную:"
echo "   - VPN: Импортируйте client1-REAL.conf в WireGuard"
echo "   - RDP: mstsc.exe /v:10.9.0.1"
echo ""
echo "Данные для входа:"
echo "  IP: 10.9.0.1"
echo "  Пользователь: root"
echo "  Порт RDP: 3389"
echo ""

# ============================================
# КОМАНДЫ УПРАВЛЕНИЯ
# ============================================
echo -e "${CYAN}========================================${NC}"
echo -e "${CYAN}  КОМАНДЫ УПРАВЛЕНИЯ${NC}"
echo -e "${CYAN}========================================${NC}"
echo ""

echo "WireGuard:"
echo "  Статус:     sudo systemctl status wg-quick@wg0"
echo "  Перезапуск: sudo systemctl restart wg-quick@wg0"
echo "  Клиенты:    sudo wg show"
echo "  Логи:       sudo journalctl -u wg-quick@wg0 -f"
echo ""

echo "XRDP:"
echo "  Статус:     sudo systemctl status xrdp"
echo "  Перезапуск: sudo systemctl restart xrdp"
echo "  Логи:       sudo journalctl -u xrdp -f"
echo ""

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}  ВСЕ СЕРВИСЫ ЗАПУЩЕНЫ${NC}"
echo -e "${GREEN}========================================${NC}"
echo ""
