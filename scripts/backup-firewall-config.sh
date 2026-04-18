#!/bin/bash
# backup-firewall-config.sh
# Резервирование конфигурации firewall

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
NC='\033[0m'

BACKUP_DIR="/root/firewall-backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

echo -e "${YELLOW}╔════════════════════════════════════════╗${NC}"
echo -e "${YELLOW}║   Резервирование конфигурации firewall ║${NC}"
echo -e "${YELLOW}╚════════════════════════════════════════╝${NC}"

# Проверка прав администратора
if [[ $EUID -ne 0 ]]; then
   echo -e "${RED}[!] Этот скрипт должен быть запущен от root!${NC}"
   exit 1
fi

# Создать директорию
if [ ! -d "$BACKUP_DIR" ]; then
    echo -e "${YELLOW}[*] Создание директории резервирования...${NC}"
    mkdir -p "$BACKUP_DIR"
fi

echo -e "${YELLOW}[*] Резервирование в: $BACKUP_DIR${NC}"

# 1. Сохранить iptables правила
echo -e "${YELLOW}[*] Сохранение iptables правил...${NC}"
iptables-save > "$BACKUP_DIR/iptables_$TIMESTAMP.txt"
ip6tables-save > "$BACKUP_DIR/ip6tables_$TIMESTAMP.txt"
echo -e "${GREEN}[+] iptables сохранены${NC}"

# 2. Сохранить системные параметры
echo -e "${YELLOW}[*] Сохранение системных параметров...${NC}"
sysctl -a > "$BACKUP_DIR/sysctl_$TIMESTAMP.txt" 2>/dev/null
echo -e "${GREEN}[+] sysctl сохранены${NC}"

# 3. Сохранить сетевые конфиги
echo -e "${YELLOW}[*] Сохранение сетевых конфигов...${NC}"
tar -czf "$BACKUP_DIR/network_$TIMESTAMP.tar.gz" /etc/network 2>/dev/null || true
echo -e "${GREEN}[+] Сетевые конфиги сохранены${NC}"

# 4. Сохранить WireGuard конфиги
if [ -d /etc/wireguard ]; then
    echo -e "${YELLOW}[*] Сохранение WireGuard конфигов...${NC}"
    tar -czf "$BACKUP_DIR/wireguard_$TIMESTAMP.tar.gz" /etc/wireguard --exclude='*.log' 2>/dev/null || true
    echo -e "${GREEN}[+] OpenVPN конфиги сохранены${NC}"
fi

# 5. Создать index файл со сводкой
echo -e "${YELLOW}[*] Создание index файла...${NC}"
cat > "$BACKUP_DIR/backup_index_$TIMESTAMP.txt" << EOF
╔═══════════════════════════════════════════════════════════╗
║         РЕЗЕРВНАЯ КОПИЯ КОНФИГУРАЦИИ FIREWALL             ║
╚═══════════════════════════════════════════════════════════╝

Дата и время: $(date)
Timestamp: $TIMESTAMP

СОДЕРЖИМОЕ РЕЗЕРВНОЙ КОПИИ:
────────────────────────────────────────────────────────────
✓ iptables_$TIMESTAMP.txt         iptables v4 правила
✓ ip6tables_$TIMESTAMP.txt       iptables v6 правила
✓ sysctl_$TIMESTAMP.txt          Системные параметры ядра
✓ network_$TIMESTAMP.tar.gz      Сетевые конфигурации
EOF

if [ -f "$BACKUP_DIR/openvpn_$TIMESTAMP.tar.gz" ]; then
    echo "✓ openvpn_$TIMESTAMP.tar.gz        OpenVPN конфигурация" >> "$BACKUP_DIR/backup_index_$TIMESTAMP.txt"
fi

cat >> "$BACKUP_DIR/backup_index_$TIMESTAMP.txt" << EOF

ИНФОРМАЦИЯ О СИСТЕМЕ:
────────────────────────────────────────────────────────────
Хост: $(hostname)
ОС: $(cat /etc/os-release | grep PRETTY_NAME | cut -d= -f2 | tr -d '"')
Ядро: $(uname -r)
Архитектура: $(uname -m)

СТАТИСТИКА FIREWALL:
────────────────────────────────────────────────────────────
INPUT правила: $(iptables -L INPUT -n | tail -n +3 | wc -l)
FORWARD правила: $(iptables -L FORWARD -n | tail -n +3 | wc -l)
OUTPUT правила: $(iptables -L OUTPUT -n | tail -n +3 | wc -l)
NAT правила: $(iptables -t nat -L -n | tail -n +3 | wc -l)
IP Forwarding: $(cat /proc/sys/net/ipv4/ip_forward)

ВОССТАНОВЛЕНИЕ:
────────────────────────────────────────────────────────────
Для восстановления конфигурации используйте:

1. Восстановить iptables правила:
   sudo iptables-restore < iptables_$TIMESTAMP.txt

2. Восстановить системные параметры (осторожно!):
   sudo sysctl -f sysctl_$TIMESTAMP.txt

3. Распаковать сетевые конфиги:
   sudo tar -xzf network_$TIMESTAMP.tar.gz -C /

4. Если есть OpenVPN:
   sudo tar -xzf openvpn_$TIMESTAMP.tar.gz -C /

────────────────────────────────────────────────────────────
EOF

echo -e "${GREEN}[+] Index файл создан${NC}"

# 6. Удалить старые резервные копии (старше 30 дней)
echo -e "${YELLOW}[*] Удаление старых резервных копий (> 30 дней)...${NC}"
DELETED=$(find "$BACKUP_DIR" \( -name "*.txt" -o -name "*.tar.gz" \) -mtime +30 -delete -print | wc -l)
echo -e "${GREEN}[+] Удалено старых копий: $DELETED${NC}"

# 7. Вывести информацию
echo -e "\n${YELLOW}═══════════════════════════════════════${NC}"
echo -e "${GREEN}[+] Резервная копия успешно создана!${NC}"
echo -e "${YELLOW}═══════════════════════════════════════${NC}"

echo -e "${YELLOW}[*] Информация о резервной копии:${NC}"
echo "Директория: $BACKUP_DIR"
echo ""
ls -lh "$BACKUP_DIR" | grep "$TIMESTAMP" | awk '{print "  " $9 " (" $5 ")"}'

echo -e "\n${YELLOW}[*] Статистика:${NC}"
TOTAL_SIZE=$(du -sh "$BACKUP_DIR" | cut -f1)
FILE_COUNT=$(find "$BACKUP_DIR" -type f | wc -l)
echo "Всего файлов в директории: $FILE_COUNT"
echo "Общий размер: $TOTAL_SIZE"

echo -e "\n${GREEN}[+] Резервирование завершено!${NC}"
