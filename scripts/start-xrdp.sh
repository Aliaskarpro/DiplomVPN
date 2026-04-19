#!/bin/bash

# ============================================
# ЗАПУСК XRDP СЕРВЕРА
# ============================================

echo "========================================"
echo "  ЗАПУСК XRDP"
echo "========================================"
echo ""

# Цвета
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# ============================================
# 1. ПРОВЕРКА УСТАНОВКИ XRDP
# ============================================
echo -e "${YELLOW}[1/5] Проверка установки xrdp...${NC}"

if ! command -v xrdp &>/dev/null; then
    echo -e "${RED}✗ xrdp не установлен${NC}"
    echo "Установка xrdp..."
    sudo apt update
    sudo apt install -y xrdp
    echo -e "${GREEN}✓ xrdp установлен${NC}"
else
    echo -e "${GREEN}✓ xrdp установлен${NC}"
fi

# ============================================
# 2. ЗАПУСК XRDP
# ============================================
echo ""
echo -e "${YELLOW}[2/5] Запуск xrdp...${NC}"

sudo systemctl start xrdp

if systemctl is-active --quiet xrdp; then
    echo -e "${GREEN}✓ xrdp запущен${NC}"
else
    echo -e "${RED}✗ Не удалось запустить xrdp${NC}"
    echo "Проверьте логи: sudo journalctl -u xrdp -n 50"
    exit 1
fi

# ============================================
# 3. ВКЛЮЧЕНИЕ АВТОЗАПУСКА
# ============================================
echo ""
echo -e "${YELLOW}[3/5] Включение автозапуска...${NC}"

sudo systemctl enable xrdp
echo -e "${GREEN}✓ Автозапуск включен${NC}"

# ============================================
# 4. НАСТРОЙКА FIREWALL
# ============================================
echo ""
echo -e "${YELLOW}[4/5] Настройка firewall...${NC}"

# Проверка существующего правила
if sudo iptables -L INPUT -n -v | grep -q "3389"; then
    echo -e "${GREEN}✓ Правило для порта 3389 уже существует${NC}"
else
    echo "Добавление правила для порта 3389..."
    sudo iptables -I INPUT -p tcp --dport 3389 -j ACCEPT
    echo -e "${GREEN}✓ Правило добавлено${NC}"
fi

# Разрешить доступ только из VPN сети
if ! sudo iptables -L INPUT -n -v | grep -q "10.9.0.0/24.*3389"; then
    echo "Настройка доступа только из VPN..."
    sudo iptables -I INPUT -s 10.9.0.0/24 -p tcp --dport 3389 -j ACCEPT
    echo -e "${GREEN}✓ Доступ из VPN настроен${NC}"
fi

# Сохранение правил
sudo mkdir -p /etc/iptables
sudo iptables-save > /etc/iptables/rules.v4 2>/dev/null
echo -e "${GREEN}✓ Правила firewall сохранены${NC}"

# ============================================
# 5. ПРОВЕРКА СТАТУСА
# ============================================
echo ""
echo -e "${YELLOW}[5/5] Проверка статуса...${NC}"

# Статус сервиса
if systemctl is-active --quiet xrdp; then
    echo -e "${GREEN}✓ xrdp работает${NC}"
else
    echo -e "${RED}✗ xrdp не работает${NC}"
fi

# Проверка порта
if sudo netstat -tlnp | grep -q ":3389"; then
    echo -e "${GREEN}✓ Порт 3389 слушается${NC}"
    XRDP_PID=$(sudo netstat -tlnp | grep ":3389" | awk '{print $7}' | cut -d'/' -f1 | head -n1)
    echo "  PID: $XRDP_PID"
else
    echo -e "${RED}✗ Порт 3389 не слушается${NC}"
fi

# Проверка xrdp-sesman
if systemctl is-active --quiet xrdp-sesman; then
    echo -e "${GREEN}✓ xrdp-sesman работает${NC}"
else
    echo -e "${YELLOW}⚠ xrdp-sesman не работает${NC}"
    echo "Запуск xrdp-sesman..."
    sudo systemctl start xrdp-sesman
    sudo systemctl enable xrdp-sesman
fi

# ============================================
# ИТОГОВАЯ ИНФОРМАЦИЯ
# ============================================
echo ""
echo "========================================"
echo "  ИТОГОВАЯ ИНФОРМАЦИЯ"
echo "========================================"
echo ""

echo "Статус xrdp:"
sudo systemctl status xrdp --no-pager | head -n 5
echo ""

echo "Статус xrdp-sesman:"
sudo systemctl status xrdp-sesman --no-pager | head -n 5
echo ""

echo "Порты:"
sudo netstat -tlnp | grep -E "3389|3350"
echo ""

echo "Firewall правила:"
sudo iptables -L INPUT -n -v | grep -E "3389|RDP"
echo ""

echo "========================================"
echo -e "${GREEN}✓ XRDP ЗАПУЩЕН${NC}"
echo "========================================"
echo ""
echo "Подключение:"
echo "  IP: 10.9.0.1 (через VPN)"
echo "  Порт: 3389"
echo "  Пользователь: root"
echo ""
echo "Команды управления:"
echo "  Статус:     sudo systemctl status xrdp"
echo "  Остановка:  sudo systemctl stop xrdp"
echo "  Перезапуск: sudo systemctl restart xrdp"
echo "  Логи:       sudo journalctl -u xrdp -f"
echo ""
