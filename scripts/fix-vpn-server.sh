#!/bin/bash

# ============================================
# БЫСТРОЕ ИСПРАВЛЕНИЕ VPN СЕРВЕРА
# ============================================

echo "========================================"
echo "  ИСПРАВЛЕНИЕ WIREGUARD СЕРВЕРА"
echo "========================================"
echo ""

# Проверка прав root
if [ "$EUID" -ne 0 ]; then 
    echo "Запустите с sudo: sudo bash $0"
    exit 1
fi

# ============================================
# 1. ВКЛЮЧЕНИЕ IP FORWARDING
# ============================================
echo "[1/5] Включение IP forwarding..."
sysctl -w net.ipv4.ip_forward=1
sysctl -w net.ipv6.conf.all.forwarding=1

# Сохранение в конфиг
if ! grep -q "net.ipv4.ip_forward=1" /etc/sysctl.conf; then
    echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf
fi
if ! grep -q "net.ipv6.conf.all.forwarding=1" /etc/sysctl.conf; then
    echo "net.ipv6.conf.all.forwarding=1" >> /etc/sysctl.conf
fi

echo "✓ IP forwarding включен"

# ============================================
# 2. НАСТРОЙКА FIREWALL
# ============================================
echo ""
echo "[2/5] Настройка firewall..."

# Разрешить WireGuard порт
iptables -D INPUT -p udp --dport 51820 -j ACCEPT 2>/dev/null
iptables -I INPUT -p udp --dport 51820 -j ACCEPT

# Разрешить FORWARD для wg0
iptables -D FORWARD -i wg0 -j ACCEPT 2>/dev/null
iptables -D FORWARD -o wg0 -j ACCEPT 2>/dev/null
iptables -A FORWARD -i wg0 -j ACCEPT
iptables -A FORWARD -o wg0 -j ACCEPT

# Настроить NAT
iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE 2>/dev/null
iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

echo "✓ Firewall настроен"

# ============================================
# 3. ПРОВЕРКА КОНФИГУРАЦИИ WIREGUARD
# ============================================
echo ""
echo "[3/5] Проверка конфигурации WireGuard..."

if [ ! -f /etc/wireguard/wg0.conf ]; then
    echo "✗ Конфигурация /etc/wireguard/wg0.conf не найдена!"
    exit 1
fi

# Проверка наличия клиентов
PEER_COUNT=$(grep -c "^\[Peer\]" /etc/wireguard/wg0.conf)
if [ "$PEER_COUNT" -eq 0 ]; then
    echo "⚠ В конфигурации нет клиентов (Peer)"
    echo "Добавьте клиента в /etc/wireguard/wg0.conf"
else
    echo "✓ Найдено клиентов: $PEER_COUNT"
fi

# ============================================
# 4. ПЕРЕЗАПУСК WIREGUARD
# ============================================
echo ""
echo "[4/5] Перезапуск WireGuard..."

systemctl stop wg-quick@wg0 2>/dev/null
sleep 1
systemctl start wg-quick@wg0

if systemctl is-active --quiet wg-quick@wg0; then
    echo "✓ WireGuard запущен"
    systemctl enable wg-quick@wg0 2>/dev/null
else
    echo "✗ Ошибка запуска WireGuard"
    echo "Проверьте логи: journalctl -u wg-quick@wg0 -n 50"
    exit 1
fi

# ============================================
# 5. СОХРАНЕНИЕ ПРАВИЛ
# ============================================
echo ""
echo "[5/5] Сохранение правил iptables..."

mkdir -p /etc/iptables
iptables-save > /etc/iptables/rules.v4 2>/dev/null

if command -v netfilter-persistent &>/dev/null; then
    netfilter-persistent save
    echo "✓ Правила сохранены (netfilter-persistent)"
else
    echo "✓ Правила сохранены (/etc/iptables/rules.v4)"
fi

# ============================================
# ПРОВЕРКА РЕЗУЛЬТАТА
# ============================================
echo ""
echo "========================================"
echo "  ПРОВЕРКА РЕЗУЛЬТАТА"
echo "========================================"
echo ""

echo "Статус WireGuard:"
systemctl status wg-quick@wg0 --no-pager | head -n 3
echo ""

echo "Интерфейс wg0:"
ip addr show wg0 | grep "inet" || echo "✗ Интерфейс не найден"
echo ""

echo "IP Forwarding:"
echo "  IPv4: $(cat /proc/sys/net/ipv4/ip_forward)"
echo "  IPv6: $(cat /proc/sys/net/ipv6/conf/all/forwarding)"
echo ""

echo "Подключенные клиенты:"
wg show wg0 2>/dev/null || echo "Нет данных"
echo ""

echo "========================================"
echo "✓ ИСПРАВЛЕНИЕ ЗАВЕРШЕНО"
echo "========================================"
echo ""
echo "Теперь попробуйте подключиться с клиента:"
echo "  1. Отключите VPN на клиенте"
echo "  2. Подключитесь заново"
echo "  3. Проверьте: ping 10.9.0.1"
echo ""
