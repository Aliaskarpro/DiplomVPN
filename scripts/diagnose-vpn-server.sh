#!/bin/bash

# ============================================
# ДИАГНОСТИКА VPN СЕРВЕРА
# ============================================

echo "========================================"
echo "  ДИАГНОСТИКА WIREGUARD СЕРВЕРА"
echo "========================================"
echo ""

# Цвета
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================
# 1. ПРОВЕРКА СЕРВИСА WIREGUARD
# ============================================
echo -e "${YELLOW}[1/8] Проверка сервиса WireGuard...${NC}"

if systemctl is-active --quiet wg-quick@wg0; then
    echo -e "${GREEN}✓ WireGuard запущен${NC}"
else
    echo -e "${RED}✗ WireGuard НЕ запущен${NC}"
    echo "Запуск сервиса..."
    sudo systemctl start wg-quick@wg0
    sleep 2
    if systemctl is-active --quiet wg-quick@wg0; then
        echo -e "${GREEN}✓ WireGuard успешно запущен${NC}"
    else
        echo -e "${RED}✗ Не удалось запустить WireGuard${NC}"
        echo "Проверьте логи: sudo journalctl -u wg-quick@wg0 -n 50"
        exit 1
    fi
fi

# ============================================
# 2. ПРОВЕРКА ИНТЕРФЕЙСА
# ============================================
echo ""
echo -e "${YELLOW}[2/8] Проверка интерфейса wg0...${NC}"

if ip addr show wg0 &>/dev/null; then
    echo -e "${GREEN}✓ Интерфейс wg0 существует${NC}"
    WG0_IP=$(ip addr show wg0 | grep "inet " | awk '{print $2}')
    echo "  IP адрес: $WG0_IP"
else
    echo -e "${RED}✗ Интерфейс wg0 не найден${NC}"
    exit 1
fi

# ============================================
# 3. ПРОВЕРКА IP FORWARDING
# ============================================
echo ""
echo -e "${YELLOW}[3/8] Проверка IP forwarding...${NC}"

IP_FORWARD=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$IP_FORWARD" = "1" ]; then
    echo -e "${GREEN}✓ IP forwarding включен${NC}"
else
    echo -e "${RED}✗ IP forwarding ВЫКЛЮЧЕН${NC}"
    echo "Включение IP forwarding..."
    sudo sysctl -w net.ipv4.ip_forward=1
    sudo sysctl -w net.ipv6.conf.all.forwarding=1
    echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
    echo "net.ipv6.conf.all.forwarding=1" | sudo tee -a /etc/sysctl.conf
    echo -e "${GREEN}✓ IP forwarding включен${NC}"
fi

# ============================================
# 4. ПРОВЕРКА FIREWALL (UDP 51820)
# ============================================
echo ""
echo -e "${YELLOW}[4/8] Проверка firewall (порт 51820/UDP)...${NC}"

if sudo iptables -L INPUT -n -v | grep -q "51820"; then
    echo -e "${GREEN}✓ Правило для порта 51820 существует${NC}"
else
    echo -e "${RED}✗ Правило для порта 51820 НЕ найдено${NC}"
    echo "Добавление правила..."
    sudo iptables -I INPUT -p udp --dport 51820 -j ACCEPT
    echo -e "${GREEN}✓ Правило добавлено${NC}"
fi

# ============================================
# 5. ПРОВЕРКА NAT/MASQUERADE
# ============================================
echo ""
echo -e "${YELLOW}[5/8] Проверка NAT/MASQUERADE...${NC}"

if sudo iptables -t nat -L POSTROUTING -n -v | grep -q "MASQUERADE"; then
    echo -e "${GREEN}✓ MASQUERADE настроен${NC}"
else
    echo -e "${RED}✗ MASQUERADE НЕ настроен${NC}"
    echo "Добавление правила MASQUERADE..."
    sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
    echo -e "${GREEN}✓ MASQUERADE добавлен${NC}"
fi

# ============================================
# 6. ПРОВЕРКА FORWARD ПРАВИЛ
# ============================================
echo ""
echo -e "${YELLOW}[6/8] Проверка FORWARD правил...${NC}"

if sudo iptables -L FORWARD -n -v | grep -q "wg0"; then
    echo -e "${GREEN}✓ FORWARD правила для wg0 существуют${NC}"
else
    echo -e "${RED}✗ FORWARD правила для wg0 НЕ найдены${NC}"
    echo "Добавление FORWARD правил..."
    sudo iptables -A FORWARD -i wg0 -j ACCEPT
    sudo iptables -A FORWARD -o wg0 -j ACCEPT
    echo -e "${GREEN}✓ FORWARD правила добавлены${NC}"
fi

# ============================================
# 7. ПРОВЕРКА КЛИЕНТОВ (PEERS)
# ============================================
echo ""
echo -e "${YELLOW}[7/8] Проверка подключенных клиентов...${NC}"

PEERS=$(sudo wg show wg0 peers 2>/dev/null | wc -l)
if [ "$PEERS" -gt 0 ]; then
    echo -e "${GREEN}✓ Найдено клиентов: $PEERS${NC}"
    echo ""
    sudo wg show wg0
else
    echo -e "${RED}✗ Клиенты НЕ настроены${NC}"
    echo "Проверьте конфигурацию: /etc/wireguard/wg0.conf"
fi

# ============================================
# 8. СОХРАНЕНИЕ ПРАВИЛ IPTABLES
# ============================================
echo ""
echo -e "${YELLOW}[8/8] Сохранение правил iptables...${NC}"

if command -v iptables-save &>/dev/null; then
    sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
    echo -e "${GREEN}✓ Правила iptables сохранены${NC}"
else
    echo -e "${YELLOW}⚠ iptables-persistent не установлен${NC}"
    echo "Установите: sudo apt install iptables-persistent"
fi

# ============================================
# ИТОГОВАЯ ИНФОРМАЦИЯ
# ============================================
echo ""
echo "========================================"
echo "  ИТОГОВАЯ ИНФОРМАЦИЯ"
echo "========================================"
echo ""
echo "Статус WireGuard:"
sudo systemctl status wg-quick@wg0 --no-pager | head -n 5
echo ""
echo "Интерфейс wg0:"
ip addr show wg0 | grep "inet"
echo ""
echo "Подключенные клиенты:"
sudo wg show wg0 | grep -E "peer:|endpoint:|allowed|transfer"
echo ""
echo "========================================"
echo -e "${GREEN}ДИАГНОСТИКА ЗАВЕРШЕНА${NC}"
echo "========================================"
echo ""
echo "Для просмотра логов:"
echo "  sudo journalctl -u wg-quick@wg0 -f"
echo ""
echo "Для перезапуска WireGuard:"
echo "  sudo systemctl restart wg-quick@wg0"
echo ""
