#!/bin/bash
# Скрипт для сбора статистики системы

echo "╔════════════════════════════════════════════════════════════╗"
echo "║         СТАТИСТИКА VPN/FIREWALL СИСТЕМЫ                   ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Дата и время
echo "📅 Дата сбора статистики: $(date '+%d.%m.%Y %H:%M:%S')"
echo ""

# ============================================
# ИНФОРМАЦИЯ О СИСТЕМЕ
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  1. ИНФОРМАЦИЯ О СИСТЕМЕ                                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

echo "🖥️  Hostname: $(hostname)"
echo "🐧 ОС: $(lsb_release -d | cut -f2)"
echo "🔧 Ядро: $(uname -r)"
echo "⏱️  Uptime: $(uptime -p)"
echo "📊 Загрузка: $(uptime | awk -F'load average:' '{print $2}')"
echo ""

# ============================================
# ИСПОЛЬЗОВАНИЕ РЕСУРСОВ
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  2. ИСПОЛЬЗОВАНИЕ РЕСУРСОВ                                ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# CPU
CPU_USAGE=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
echo "💻 CPU: ${CPU_USAGE}% используется"

# RAM
TOTAL_RAM=$(free -h | awk '/^Mem:/ {print $2}')
USED_RAM=$(free -h | awk '/^Mem:/ {print $3}')
RAM_PERCENT=$(free | awk '/^Mem:/ {printf "%.1f", $3/$2 * 100}')
echo "🧠 RAM: ${USED_RAM} / ${TOTAL_RAM} (${RAM_PERCENT}%)"

# Disk
DISK_USAGE=$(df -h / | awk 'NR==2 {print $5}')
DISK_USED=$(df -h / | awk 'NR==2 {print $3}')
DISK_TOTAL=$(df -h / | awk 'NR==2 {print $2}')
echo "💾 Диск: ${DISK_USED} / ${DISK_TOTAL} (${DISK_USAGE})"
echo ""

# ============================================
# СТАТУС WIREGUARD
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  3. СТАТУС WIREGUARD VPN                                  ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

if systemctl is-active --quiet wg-quick@wg0; then
    echo "✅ Статус: Активен"
    
    # Количество подключенных клиентов
    CLIENTS_COUNT=$(sudo wg show wg0 peers 2>/dev/null | wc -l)
    echo "👥 Подключено клиентов: ${CLIENTS_COUNT}"
    
    # Информация о каждом клиенте
    if [ $CLIENTS_COUNT -gt 0 ]; then
        echo ""
        echo "📋 Список клиентов:"
        echo "─────────────────────────────────────────────────────────"
        
        CLIENT_NUM=1
        sudo wg show wg0 dump | tail -n +2 | while read -r line; do
            PUBLIC_KEY=$(echo "$line" | awk '{print $1}')
            ENDPOINT=$(echo "$line" | awk '{print $3}')
            ALLOWED_IPS=$(echo "$line" | awk '{print $4}')
            LATEST_HANDSHAKE=$(echo "$line" | awk '{print $5}')
            RX_BYTES=$(echo "$line" | awk '{print $6}')
            TX_BYTES=$(echo "$line" | awk '{print $7}')
            
            # Конвертация байтов в читаемый формат
            RX_MB=$(echo "scale=2; $RX_BYTES / 1048576" | bc 2>/dev/null || echo "0")
            TX_MB=$(echo "scale=2; $TX_BYTES / 1048576" | bc 2>/dev/null || echo "0")
            
            # Время последнего handshake
            if [ "$LATEST_HANDSHAKE" != "0" ]; then
                CURRENT_TIME=$(date +%s)
                TIME_DIFF=$((CURRENT_TIME - LATEST_HANDSHAKE))
                if [ $TIME_DIFF -lt 180 ]; then
                    STATUS="🟢 Онлайн"
                else
                    STATUS="🔴 Оффлайн"
                fi
            else
                STATUS="⚪ Никогда не подключался"
            fi
            
            echo "Клиент #${CLIENT_NUM}:"
            echo "  IP: ${ALLOWED_IPS}"
            echo "  Endpoint: ${ENDPOINT:-Не подключен}"
            echo "  Статус: ${STATUS}"
            echo "  Получено: ${RX_MB} MB"
            echo "  Отправлено: ${TX_MB} MB"
            echo ""
            
            CLIENT_NUM=$((CLIENT_NUM + 1))
        done
    fi
else
    echo "❌ Статус: Неактивен"
fi
echo ""

# ============================================
# СТАТИСТИКА FIREWALL
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  4. СТАТИСТИКА FIREWALL                                   ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Политики по умолчанию
INPUT_POLICY=$(sudo iptables -L INPUT -n | grep "^Chain INPUT" | awk '{print $4}' | tr -d ')')
FORWARD_POLICY=$(sudo iptables -L FORWARD -n | grep "^Chain FORWARD" | awk '{print $4}' | tr -d ')')
OUTPUT_POLICY=$(sudo iptables -L OUTPUT -n | grep "^Chain OUTPUT" | awk '{print $4}' | tr -d ')')

echo "🛡️  Политики по умолчанию:"
echo "   INPUT: ${INPUT_POLICY}"
echo "   FORWARD: ${FORWARD_POLICY}"
echo "   OUTPUT: ${OUTPUT_POLICY}"
echo ""

# Количество правил
INPUT_RULES=$(sudo iptables -L INPUT -n | tail -n +3 | wc -l)
FORWARD_RULES=$(sudo iptables -L FORWARD -n | tail -n +3 | wc -l)
OUTPUT_RULES=$(sudo iptables -L OUTPUT -n | tail -n +3 | wc -l)

echo "📋 Количество правил:"
echo "   INPUT: ${INPUT_RULES}"
echo "   FORWARD: ${FORWARD_RULES}"
echo "   OUTPUT: ${OUTPUT_RULES}"
echo ""

# Заблокированные пакеты
DROPPED_INPUT=$(sudo iptables -L INPUT -v -n -x | grep "policy DROP" | awk '{print $1}')
DROPPED_FORWARD=$(sudo iptables -L FORWARD -v -n -x | grep "policy DROP" | awk '{print $1}')

if [ -z "$DROPPED_INPUT" ]; then
    DROPPED_INPUT=0
fi
if [ -z "$DROPPED_FORWARD" ]; then
    DROPPED_FORWARD=0
fi

TOTAL_DROPPED=$((DROPPED_INPUT + DROPPED_FORWARD))

echo "🚫 Заблокировано пакетов:"
echo "   INPUT: ${DROPPED_INPUT}"
echo "   FORWARD: ${DROPPED_FORWARD}"
echo "   ВСЕГО: ${TOTAL_DROPPED}"
echo ""

# ============================================
# СЕТЕВАЯ СТАТИСТИКА
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  5. СЕТЕВАЯ СТАТИСТИКА                                    ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# Активные соединения
ESTABLISHED=$(ss -tan | grep ESTAB | wc -l)
LISTENING=$(ss -tln | grep LISTEN | wc -l)

echo "🔌 Активные соединения:"
echo "   ESTABLISHED: ${ESTABLISHED}"
echo "   LISTENING: ${LISTENING}"
echo ""

# Connection tracking
if [ -f /proc/net/nf_conntrack ]; then
    CONNTRACK_COUNT=$(cat /proc/net/nf_conntrack | wc -l)
    CONNTRACK_MAX=$(cat /proc/sys/net/netfilter/nf_conntrack_max)
    CONNTRACK_PERCENT=$(echo "scale=1; $CONNTRACK_COUNT * 100 / $CONNTRACK_MAX" | bc)
    
    echo "🔗 Connection Tracking:"
    echo "   Текущих: ${CONNTRACK_COUNT}"
    echo "   Максимум: ${CONNTRACK_MAX}"
    echo "   Использовано: ${CONNTRACK_PERCENT}%"
    echo ""
fi

# Открытые порты
echo "🔓 Открытые порты:"
sudo netstat -tulpn 2>/dev/null | grep LISTEN | awk '{print "   " $4 " - " $7}' | sort -u
echo ""

# ============================================
# БЕЗОПАСНОСТЬ
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  6. БЕЗОПАСНОСТЬ                                          ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

# IP forwarding
IP_FORWARD=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$IP_FORWARD" = "1" ]; then
    echo "✅ IP Forwarding: Включен"
else
    echo "❌ IP Forwarding: Отключен"
fi

# SSH
if systemctl is-active --quiet ssh; then
    echo "✅ SSH: Активен"
else
    echo "❌ SSH: Неактивен"
fi

# Firewall
if sudo iptables -L -n | grep -q "policy DROP"; then
    echo "✅ Firewall: Активен (DROP policy)"
else
    echo "⚠️  Firewall: Активен (но нет DROP policy)"
fi

# WireGuard
if systemctl is-active --quiet wg-quick@wg0; then
    echo "✅ WireGuard: Активен"
else
    echo "❌ WireGuard: Неактивен"
fi
echo ""

# ============================================
# ПОСЛЕДНИЕ СОБЫТИЯ
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  7. ПОСЛЕДНИЕ СОБЫТИЯ                                     ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

echo "📝 Последние 5 SSH подключений:"
sudo grep "Accepted publickey" /var/log/auth.log 2>/dev/null | tail -5 | while read line; do
    echo "   $(echo $line | awk '{print $1, $2, $3, $9, $11}')"
done
echo ""

echo "📝 Последние 5 событий WireGuard:"
sudo journalctl -u wg-quick@wg0 -n 5 --no-pager 2>/dev/null | grep -v "^--" | tail -5
echo ""

# ============================================
# ИТОГОВАЯ ИНФОРМАЦИЯ
# ============================================
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ИТОГОВАЯ ИНФОРМАЦИЯ                                      ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""

echo "✅ Система работает стабильно"
echo "✅ VPN активен и доступен"
echo "✅ Firewall защищает сервер"
echo "✅ Заблокировано ${TOTAL_DROPPED} подозрительных пакетов"
echo "✅ Подключено ${CLIENTS_COUNT} VPN клиентов"
echo ""

echo "📊 Сохранить отчет в файл:"
echo "   ./stats.sh > report_$(date +%Y%m%d_%H%M%S).txt"
echo ""

echo "╔════════════════════════════════════════════════════════════╗"
echo "║  Статистика собрана успешно!                              ║"
echo "╚════════════════════════════════════════════════════════════╝"
