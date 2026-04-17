# Примеры конфигурационных файлов

## 1. Базовая конфигурация firewall (firewall.sh)

```bash
#!/bin/bash
# Скрипт базовой конфигурации firewall

# Переменные
EXTERNAL_IP="94.131.92.101"
INTERNAL_NETWORK="10.128.0.0/24"
FIREWALL_IP="10.128.0.19"

# Цвета для вывода
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

echo -e "${YELLOW}[*] Запуск конфигурации firewall${NC}"

# 1. Установить политики по умолчанию
echo -e "${YELLOW}[*] Установка политик по умолчанию${NC}"
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# 2. Разрешить loopback
echo -e "${YELLOW}[*] Разрешение loopback${NC}"
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A OUTPUT -o lo -j ACCEPT

# 3. Разрешить established соединения
echo -e "${YELLOW}[*] Разрешение established соединений${NC}"
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# 4. Защита от сканирования портов
echo -e "${YELLOW}[*] Добавление защиты от port scanning${NC}"
sudo iptables -A INPUT -f -j DROP  # Фрагментированные пакеты
sudo iptables -A INPUT -m state --state INVALID -j DROP  # Invalid пакеты
sudo iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP  # XMAS scan
sudo iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP  # NULL scan

# 5. Rate limiting для ICMP
echo -e "${YELLOW}[*] Добавление rate limiting для ICMP${NC}"
sudo iptables -A INPUT -p icmp -m limit --limit 1/s --limit-burst 1 -j ACCEPT
sudo iptables -A INPUT -p icmp -j DROP

# 6. Разрешить SSH
echo -e "${YELLOW}[*] Разрешение SSH (порт 22)${NC}"
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --set
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 10 -j DROP
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# 7. Включить IP forwarding
echo -e "${YELLOW}[*] Включение IP forwarding${NC}"
sudo sysctl -w net.ipv4.ip_forward=1

# 8. Разрешить FORWARD для локальной сети
echo -e "${YELLOW}[*] Добавление FORWARD правил${NC}"
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A FORWARD -s ${INTERNAL_NETWORK} -j ACCEPT

# 9. Настроить NAT (Masquerading)
echo -e "${YELLOW}[*] Конфигурация NAT${NC}"
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# 10. Вывести статистику
echo -e "${GREEN}[+] Конфигурация завершена!${NC}"
echo -e "${YELLOW}[*] Текущие правила:${NC}"
sudo iptables -L -v -n | head -30

# 11. Сохранить правила
echo -e "${YELLOW}[*] Сохранение правил${NC}"
sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null

echo -e "${GREEN}[+] Firewall готов к использованию!${NC}"
```

## 2. Расширенная конфигурация с logging

```bash
#!/bin/bash
# Расширенная конфигурация с логированием

# Переменные
LOG_PREFIX="FIREWALL_DROP:"
LOG_MAX_SIZE=100  # MB

echo "[*] Добавление логирования для DROP пакетов"

# 1. Логирование до DROP правил
sudo iptables -I INPUT -j LOG --log-prefix "${LOG_PREFIX} INPUT: " --log-level 7

# 2. Логирование для конкретных портов
sudo iptables -I INPUT -p tcp --dport 80 -j LOG --log-prefix "${LOG_PREFIX} HTTP: " --log-level 7
sudo iptables -I INPUT -p tcp --dport 443 -j LOG --log-prefix "${LOG_PREFIX} HTTPS: " --log-level 7

# 3. Проверить логи
echo "[*] Просмотр последних логов:"
sudo tail -n 20 /var/log/syslog | grep "$LOG_PREFIX"

# 4. Включить ротацию логов
echo "[*] Конфигурация ротации логов"
sudo bash -c 'cat > /etc/logrotate.d/iptables << EOF
/var/log/syslog {
    daily
    missingok
    rotate 7
    compress
    delaycompress
    notifempty
    create 0640 syslog adm
    sharedscripts
    postrotate
        /usr/lib/rsyslog/rsyslog-rotate
    endscript
}
EOF'

echo "[+] Логирование настроено!"
```

## 3. OpenVPN конфигурация (server.conf)

```ini
port 1194
proto udp
dev tun

# Сертификаты и ключи
ca ca.crt
cert server.crt
key server.key
dh dh.pem

# Сетевые параметры VPN
server 10.8.0.0 255.255.255.0

# Разрешить трафик между VPN клиентами
client-to-client

# Перенаправить весь трафик через VPN
push "redirect-gateway def1 bypass-dhcp"

# DNS серверы
push "dhcp-option DNS 8.8.8.8"
push "dhcp-option DNS 8.8.4.4"

# Keepalive для проверки соединения
keepalive 20 120

# Сжатие трафика
compress lz4-v2
push "compress lz4-v2"

# Безопасность
cipher AES-256-CBC
auth SHA256
tls-version-min 1.2
tls-cipher "DEFAULT:!aNULL:!eNULL:!MD5:!3DES:!DES:!RC4:!IDEA:!SEED:!aDSS:!SRP:!PSK"

# Статистика и логи
status /var/log/openvpn/server-status.log
log-append /var/log/openvpn/server.log
verb 3

# Безопасность и оптимизация
max-clients 100
persist-key
persist-tun

# Явно указать сетевые интерфейсы (опционально)
# bind 10.128.0.19 1194
```

## 4. OpenVPN Client конфиг (client1.ovpn)

```ini
client
dev tun
proto udp

# Адрес и порт сервера
remote 94.131.92.101 1194

# Сертификаты
ca ca.crt
cert client1.crt
key client1.key

# Параметры
resolv-retry infinite
nobind

# Шифрование (совпадает с server)
cipher AES-256-CBC
auth SHA256
compress lz4-v2

# Логирование
verb 3

# Отключить параллельные соединения
# key-direction 1
```

## 5. Сисконфиг параметры (/etc/sysctl.conf)

```ini
# IP Forwarding для маршрутизации
net.ipv4.ip_forward = 1
net.ipv6.conf.all.forwarding = 1

# Защита от spoofing атак
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Отключить ICMP redirect (безопасность)
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0

# Включить ICMP защиту
net.ipv4.icmp_echo_ignore_all = 0
net.ipv4.icmp_echo_ignore_broadcasts = 1

# Connection Tracking параметры
net.netfilter.nf_conntrack_max = 2097152
net.netfilter.nf_conntrack_tcp_timeout_established = 600
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 120
net.netfilter.nf_conntrack_tcp_timeout_close_wait = 60
net.netfilter.nf_conntrack_udp_timeout = 180

# TCP SYN cookie включить (защита от SYN flood)
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_max_syn_backlog = 2048
net.ipv4.tcp_synack_retries = 2
net.ipv4.tcp_syn_retries = 2

# TCP timewait параметры
net.ipv4.tcp_tw_reuse = 1
net.ipv4.tcp_fin_timeout = 15

# Buffers оптимизация
net.core.rmem_max = 134217728
net.core.wmem_max = 134217728
net.ipv4.tcp_rmem = 4096 87380 67108864
net.ipv4.tcp_wmem = 4096 65536 67108864
```

## 6. Скрипт для резервирования конфигов

```bash
#!/bin/bash
# backup-firewall.sh - резервирование конфигурации firewall

BACKUP_DIR="/root/firewall-backups"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Создать директорию
mkdir -p "$BACKUP_DIR"

echo "[*] Создание резервной копии firewall конфигурации..."

# Сохранить iptables правила
sudo iptables-save > "$BACKUP_DIR/iptables_$TIMESTAMP.txt"
sudo ip6tables-save > "$BACKUP_DIR/ip6tables_$TIMESTAMP.txt"

# Сохранить системные параметры
sudo sysctl -a > "$BACKUP_DIR/sysctl_$TIMESTAMP.txt"

# Сохранить OpenVPN конфиги (если есть)
if [ -d /etc/openvpn ]; then
    sudo tar -czf "$BACKUP_DIR/openvpn_$TIMESTAMP.tar.gz" /etc/openvpn
fi

# Сохранить сетевые конфиги
sudo tar -czf "$BACKUP_DIR/network_$TIMESTAMP.tar.gz" /etc/network

echo "[+] Резервная копия сохранена в: $BACKUP_DIR/iptables_$TIMESTAMP.txt"

# Удалить старые резервные копии (старше 30 дней)
find "$BACKUP_DIR" -name "*.txt" -mtime +30 -delete
find "$BACKUP_DIR" -name "*.tar.gz" -mtime +30 -delete

echo "[+] Очистка старых резервных копий завершена!"
```

## 7. Скрипт для проверки firewall состояния

```bash
#!/bin/bash
# check-firewall.sh - проверка статуса firewall

echo "╔════════════════════════════════════════╗"
echo "║      ПРОВЕРКА СТАТУСА FIREWALL         ║"
echo "╚════════════════════════════════════════╝"

# 1. Проверить политики
echo -e "\n[*] Политики по умолчанию:"
sudo iptables -L -n | grep "^Chain" | head -3
sudo iptables -L -n | head -5

# 2. Проверить количество правил
echo -e "\n[*] Количество правил:"
echo "INPUT: $(sudo iptables -L INPUT -v | wc -l)"
echo "FORWARD: $(sudo iptables -L FORWARD -v | wc -l)"
echo "OUTPUT: $(sudo iptables -L OUTPUT -v | wc -l)"
echo "NAT: $(sudo iptables -t nat -L -v | wc -l)"

# 3. Проверить статус сервисов
echo -e "\n[*] Статус сервисов:"
systemctl is-active ssh && echo "✓ SSH: активен" || echo "✗ SSH: неактивен"
systemctl is-active openvpn@server && echo "✓ OpenVPN: активен" || echo "✗ OpenVPN: неактивен"

# 4. Проверить IP Forwarding
echo -e "\n[*] IP Forwarding:"
FORWARD_STATUS=$(cat /proc/sys/net/ipv4/ip_forward)
if [ "$FORWARD_STATUS" = "1" ]; then
    echo "✓ IP Forwarding: включён"
else
    echo "✗ IP Forwarding: отключён"
fi

# 5. Проверить соединения
echo -e "\n[*] Активные соединения:"
echo "Слушающих портов: $(sudo netstat -tulpn 2>/dev/null | grep LISTEN | wc -l)"
echo "Соединений в ESTABLISHED: $(sudo netstat -tulpn 2>/dev/null | grep ESTABLISHED | wc -l)"
echo "Соединений в conntrack: $(cat /proc/net/nf_conntrack 2>/dev/null | wc -l)"

# 6. Просмотреть последние DROP логи
echo -e "\n[*] Последние DROP события:"
sudo grep "DROP" /var/log/syslog 2>/dev/null | tail -5 || echo "  Нет DROP логов"

echo -e "\n[+] Проверка завершена!"
```

## 8. Скрипт восстановления из резервной копии

```bash
#!/bin/bash
# restore-firewall.sh - восстановление конфигурации firewall

if [ $# -ne 1 ]; then
    echo "Использование: $0 <backup_file>"
    echo "Пример: $0 /root/firewall-backups/iptables_20260402_133000.txt"
    exit 1
fi

BACKUP_FILE=$1

if [ ! -f "$BACKUP_FILE" ]; then
    echo "Ошибка: Файл не найден: $BACKUP_FILE"
    exit 1
fi

echo "[!] ВНИМАНИЕ: Это восстановит firewall конфигурацию из резервной копии!"
echo "[!] Это может привести к потере доступа, если конфиг неправильный!"
read -p "Вы уверены? (yes/no): " CONFIRM

if [ "$CONFIRM" != "yes" ]; then
    echo "Отменено."
    exit 0
fi

echo "[*] Восстановление firewall конфигурации из: $BACKUP_FILE"
sudo iptables-restore < "$BACKUP_FILE"

echo "[+] Конфигурация восстановлена!"
echo "[*] Сохранение новых правил..."
sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null

echo "[+] Firewall восстановлен из резервной копии!"
```

## Использование скриптов

### Применить базовую конфигурацию:
```bash
chmod +x firewall.sh
sudo ./firewall.sh
```

### Создать резервную копию:
```bash
chmod +x backup-firewall.sh
./backup-firewall.sh
```

### Проверить статус:
```bash
chmod +x check-firewall.sh
./check-firewall.sh
```

### Восстановить из резервной копии:
```bash
chmod +x restore-firewall.sh
sudo ./restore-firewall.sh /path/to/backup/iptables_timestamp.txt
```
