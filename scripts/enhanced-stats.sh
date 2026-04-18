#!/bin/bash
# scripts/enhanced-stats.sh
# Улучшенный скрипт мониторинга

echo "======================================"
echo "   Статистика сервера"
echo "======================================"
echo ""

# Системная информация
echo "=== Система ==="
uptime
echo ""

# CPU и память
echo "=== CPU и память ==="
top -bn1 | head -5
free -h
echo ""

# Диск
echo "=== Использование диска ==="
df -h | grep -E '^/dev/'
echo ""

# Сеть
echo "=== Сетевая статистика ==="
if command -v vnstat &> /dev/null; then
    vnstat -d
else
    echo "vnstat не установлен"
fi
echo ""

# Firewall статистика
echo "=== Firewall статистика ==="
sudo iptables -L -n -v | head -20
echo ""

# VPN подключения
echo "=== WireGuard подключения ==="
if sudo wg show &> /dev/null; then
    sudo wg show
else
    echo "WireGuard не запущен или не настроен"
fi
echo ""

# Fail2ban статистика
echo "=== Fail2ban статистика ==="
if command -v fail2ban-client &> /dev/null; then
    sudo fail2ban-client status
else
    echo "Fail2ban не установлен"
fi
echo ""

# Последние атаки
echo "=== Последние заблокированные IP ==="
if [ -f /var/log/kern.log ]; then
    sudo grep "FIREWALL-DROP" /var/log/kern.log 2>/dev/null | tail -10 | awk '{print $11}' | sort | uniq -c
else
    echo "Логи не найдены"
fi
echo ""

echo "======================================"
echo "Отчет сгенерирован: $(date)"
echo "======================================"
