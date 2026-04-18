    Нужно проверить всю конфигурацию сервера, все файлы и конфигурации сервисов и написать все в файл, нужно создать папку config-server/ и внутри создать файлды с конфигами сервисов. Для каждого сервиса отдельный файл. Нужно проверить также системные конфиги с например firewall и так далее# Пошаговое руководство по развертыванию системы межсетевого экранирования

## Дипломная работа: Настройка firewall для защиты локальной сети

**Сервер:** Ubuntu 24.04 LTS на Yandex Cloud  
**IP:** 94.131.92.101 (внешний), 10.128.0.19 (внутренний)  
**Пользователь:** ali

---

## ЭТАП 1: Подготовка системы и проверка окружения

### 1.1 Подключение к серверу

```bash
ssh -l ali 94.131.92.101
```

**📸 СКРИНШОТ 1.1:** Успешное подключение к серверу через SSH

---

### 1.2 Проверка системной информации

```bash
# Проверить версию ОС
cat /etc/os-release

# Проверить сетевые интерфейсы
ip addr show

# Проверить текущие маршруты
ip route show

# Проверить версию iptables
sudo iptables --version
```

**📸 СКРИНШОТ 1.2:** Вывод системной информации и сетевых интерфейсов

---

### 1.3 Обновление системы и установка необходимого ПО

```bash
# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить iptables-persistent для сохранения правил
sudo apt install -y iptables-persistent

# Установить утилиты для мониторинга
sudo apt install -y net-tools iftop nethogs tcpdump

# Установить OpenVPN и Easy-RSA
sudo apt install -y openvpn easy-rsa

# Проверить установку
dpkg -l | grep -E "iptables|openvpn|easy-rsa"
```

**📸 СКРИНШОТ 1.3:** Результат установки пакетов

---

## ЭТАП 2: Настройка базового firewall (фильтрация пакетов)

### 2.1 Просмотр текущих правил (до настройки)

```bash
# Просмотреть текущие правила
sudo iptables -L -v -n

# Просмотреть NAT правила
sudo iptables -t nat -L -v -n
```

**📸 СКРИНШОТ 2.1:** Текущее состояние firewall (пустые правила)

---

### 2.2 Включение IP forwarding

```bash
# Проверить текущее значение
cat /proc/sys/net/ipv4/ip_forward

# Включить IP forwarding
sudo sysctl -w net.ipv4.ip_forward=1

# Сделать постоянным
sudo bash -c 'echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf'

# Применить изменения
sudo sysctl -p

# Проверить результат
cat /proc/sys/net/ipv4/ip_forward
```

**📸 СКРИНШОТ 2.2:** Включение IP forwarding

---

### 2.3 Создание базового скрипта firewall

```bash
# Создать директорию для скриптов
mkdir -p ~/firewall-scripts
cd ~/firewall-scripts

# Создать базовый скрипт
nano firewall-basic.sh
```

Содержимое файла `firewall-basic.sh`:

```bash
#!/bin/bash
# Базовая конфигурация firewall

echo "[*] Настройка базового firewall..."

# 1. Установить политики по умолчанию
echo "[*] Установка политик DROP по умолчанию"
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# 2. Разрешить loopback
echo "[*] Разрешение loopback интерфейса"
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A OUTPUT -o lo -j ACCEPT

# 3. Разрешить ESTABLISHED и RELATED соединения
echo "[*] Разрешение ESTABLISHED/RELATED соединений"
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# 4. Разрешить SSH
echo "[*] Разрешение SSH (порт 22)"
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# 5. Защита от сканирования портов
echo "[*] Добавление защиты от port scanning"
sudo iptables -A INPUT -f -j DROP
sudo iptables -A INPUT -m state --state INVALID -j DROP
sudo iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP
sudo iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP

# 6. Rate limiting для ICMP (защита от ping flood)
echo "[*] Настройка rate limiting для ICMP"
sudo iptables -A INPUT -p icmp -m limit --limit 1/s --limit-burst 1 -j ACCEPT
sudo iptables -A INPUT -p icmp -j DROP

# 7. Разрешить FORWARD для локальной сети
echo "[*] Настройка FORWARD для локальной сети"
sudo iptables -A FORWARD -s 10.128.0.0/24 -j ACCEPT

# 8. Настроить NAT (Masquerading)
echo "[*] Настройка NAT"
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

echo "[+] Базовая конфигурация firewall завершена!"
```

Сохранить и выйти (Ctrl+O, Enter, Ctrl+X)

```bash
# Сделать скрипт исполняемым
chmod +x firewall-basic.sh

# Запустить скрипт
sudo ./firewall-basic.sh
```

**📸 СКРИНШОТ 2.3:** Выполнение базового скрипта firewall

---

### 2.4 Проверка примененных правил

```bash
# Просмотреть правила INPUT
sudo iptables -L INPUT -v -n --line-numbers

# Просмотреть правила FORWARD
sudo iptables -L FORWARD -v -n --line-numbers

# Просмотреть NAT правила
sudo iptables -t nat -L POSTROUTING -v -n --line-numbers
```

**📸 СКРИНШОТ 2.4:** Примененные правила firewall

---

### 2.5 Сохранение правил

```bash
# Сохранить правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4

# Проверить сохраненные правила
sudo cat /etc/iptables/rules.v4
```

**📸 СКРИНШОТ 2.5:** Сохранение правил firewall

---

## ЭТАП 3: Настройка Stateful Inspection и Connection Tracking

### 3.1 Проверка модулей conntrack

```bash
# Проверить загруженные модули
lsmod | grep nf_conntrack

# Просмотреть текущие tracked соединения
sudo cat /proc/net/nf_conntrack | head -10

# Проверить лимит conntrack
cat /proc/sys/net/netfilter/nf_conntrack_max
```

**📸 СКРИНШОТ 3.1:** Состояние connection tracking

---

### 3.2 Оптимизация параметров conntrack

```bash
# Создать файл с параметрами
sudo nano /etc/sysctl.d/99-conntrack.conf
```

Содержимое файла:

```ini
# Connection Tracking оптимизация
net.netfilter.nf_conntrack_max = 1000000
net.netfilter.nf_conntrack_tcp_timeout_established = 600
net.netfilter.nf_conntrack_tcp_timeout_time_wait = 120
net.netfilter.nf_conntrack_tcp_timeout_close_wait = 60
net.netfilter.nf_conntrack_udp_timeout = 180

# TCP оптимизация
net.ipv4.tcp_syncookies = 1
net.ipv4.tcp_max_syn_backlog = 2048
net.ipv4.tcp_synack_retries = 2
net.ipv4.tcp_syn_retries = 2

# Защита от spoofing
net.ipv4.conf.all.rp_filter = 1
net.ipv4.conf.default.rp_filter = 1

# Отключить ICMP redirect
net.ipv4.conf.all.send_redirects = 0
net.ipv4.conf.default.send_redirects = 0
```

```bash
# Применить параметры
sudo sysctl -p /etc/sysctl.d/99-conntrack.conf

# Проверить применение
sudo sysctl -a | grep conntrack
```

**📸 СКРИНШОТ 3.2:** Применение параметров conntrack

---

## ЭТАП 4: Настройка NAT и Port Forwarding

### 4.1 Добавление правил Port Forwarding

```bash
# Создать скрипт для port forwarding
nano ~/firewall-scripts/port-forwarding.sh
```

Содержимое файла:

```bash
#!/bin/bash
# Port Forwarding конфигурация

echo "[*] Настройка Port Forwarding..."

# Пример: перенаправление порта 8080 на внутренний сервер 10.128.0.10:80
# sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 8080 -j DNAT --to-destination 10.128.0.10:80
# sudo iptables -A FORWARD -d 10.128.0.10 -p tcp --dport 80 -m state --state NEW -j ACCEPT

echo "[*] Port Forwarding настроен (примеры закомментированы)"
echo "[*] Раскомментируйте нужные правила при необходимости"
```

```bash
chmod +x ~/firewall-scripts/port-forwarding.sh
```

### 4.2 Проверка NAT

```bash
# Просмотреть все NAT правила
sudo iptables -t nat -L -v -n

# Просмотреть статистику NAT
sudo cat /proc/net/nf_conntrack | grep -i nat | head -5
```

**📸 СКРИНШОТ 4.1:** Настройка NAT и Port Forwarding

---

## ЭТАП 5: Настройка OpenVPN сервера

### 5.1 Подготовка директории и инициализация PKI

```bash
# Создать директорию для OpenVPN CA
mkdir -p ~/openvpn-ca
cd ~/openvpn-ca

# Скопировать easy-rsa
cp -r /usr/share/easy-rsa ./
cd easy-rsa

# Инициализировать PKI
./easyrsa init-pki
```

**📸 СКРИНШОТ 5.1:** Инициализация PKI

---

### 5.2 Создание CA сертификата

```bash
# Создать CA (без пароля для упрощения)
./easyrsa build-ca nopass
```

При запросе Common Name ввести: `Firewall-CA`

**📸 СКРИНШОТ 5.2:** Создание CA сертификата

---

### 5.3 Создание серверного сертификата

```bash
# Создать запрос на сертификат сервера
./easyrsa gen-req server nopass

# Подписать сертификат сервера
./easyrsa sign-req server server
```

При запросе подтверждения ввести: `yes`

**📸 СКРИНШОТ 5.3:** Создание серверного сертификата

---

### 5.4 Создание DH параметров

```bash
# Создать Diffie-Hellman параметры (может занять несколько минут)
./easyrsa gen-dh
```

**📸 СКРИНШОТ 5.4:** Генерация DH параметров

---

### 5.5 Копирование сертификатов в OpenVPN

```bash
# Создать директорию
sudo mkdir -p /etc/openvpn/server

# Скопировать сертификаты
sudo cp pki/ca.crt /etc/openvpn/server/
sudo cp pki/issued/server.crt /etc/openvpn/server/
sudo cp pki/private/server.key /etc/openvpn/server/
sudo cp pki/dh.pem /etc/openvpn/server/

# Проверить скопированные файлы
ls -lh /etc/openvpn/server/
```

**📸 СКРИНШОТ 5.5:** Копирование сертификатов

---

### 5.6 Создание конфигурации OpenVPN сервера

```bash
# Создать конфигурационный файл
sudo nano /etc/openvpn/server/server.conf
```

Содержимое файла:

```ini
port 1194
proto udp
dev tun

ca ca.crt
cert server.crt
key server.key
dh dh.pem

# VPN подсеть
server 10.8.0.0 255.255.255.0

# Маршруты для клиентов
push "route 10.128.0.0 255.255.255.0"

# DNS серверы
push "dhcp-option DNS 8.8.8.8"
push "dhcp-option DNS 8.8.4.4"

# Разрешить трафик между клиентами
client-to-client

# Keepalive
keepalive 10 120

# Сжатие
compress lz4-v2
push "compress lz4-v2"

# Безопасность
cipher AES-256-GCM
auth SHA256

# Логи
log-append /var/log/openvpn/server.log
status /var/log/openvpn/server-status.log
verb 3

# Постоянство
persist-key
persist-tun

# Максимум клиентов
max-clients 50
```

```bash
# Создать директорию для логов
sudo mkdir -p /var/log/openvpn
```

**📸 СКРИНШОТ 5.6:** Создание конфигурации OpenVPN

---

### 5.7 Запуск OpenVPN сервера

```bash
# Включить автозапуск
sudo systemctl enable openvpn-server@server

# Запустить сервис
sudo systemctl start openvpn-server@server

# Проверить статус
sudo systemctl status openvpn-server@server

# Проверить что порт слушается
sudo netstat -tulpn | grep 1194
```

**📸 СКРИНШОТ 5.7:** Запуск OpenVPN сервера

---

### 5.8 Проверка интерфейса tun0

```bash
# Проверить что создался интерфейс tun0
ip addr show tun0

# Проверить маршруты
ip route | grep tun0
```

**📸 СКРИНШОТ 5.8:** Интерфейс tun0

---

### 5.9 Настройка firewall для OpenVPN

```bash
# Создать скрипт
nano ~/firewall-scripts/openvpn-firewall.sh
```

Содержимое:

```bash
#!/bin/bash
# Firewall правила для OpenVPN

echo "[*] Настройка firewall для OpenVPN..."

# Разрешить входящий UDP на порт 1194
sudo iptables -A INPUT -p udp --dport 1194 -j ACCEPT

# Разрешить трафик между VPN и локальной сетью
sudo iptables -A FORWARD -i tun0 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth0 -o tun0 -m state --state ESTABLISHED,RELATED -j ACCEPT

# NAT для VPN клиентов
sudo iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE

echo "[+] Firewall для OpenVPN настроен!"
```

```bash
chmod +x ~/firewall-scripts/openvpn-firewall.sh
sudo ./openvpn-firewall.sh

# Проверить правила
sudo iptables -L -v -n | grep 1194
sudo iptables -L FORWARD -v -n | grep tun0
```

**📸 СКРИНШОТ 5.9:** Firewall правила для OpenVPN

---

## ЭТАП 6: Создание клиентских конфигураций

### 6.1 Создание клиентских сертификатов

```bash
cd ~/openvpn-ca/easy-rsa

# Создать сертификат для первого клиента
./easyrsa gen-req client1 nopass
./easyrsa sign-req client client1

# Создать сертификат для второго клиента
./easyrsa gen-req client2 nopass
./easyrsa sign-req client client2
```

При каждом запросе подтверждения вводить: `yes`

**📸 СКРИНШОТ 6.1:** Создание клиентских сертификатов

---

### 6.2 Создание скрипта генерации .ovpn файлов

```bash
# Создать директорию для клиентских конфигов
mkdir -p ~/openvpn-clients

# Создать скрипт
nano ~/openvpn-ca/generate-client-config.sh
```

Содержимое:

```bash
#!/bin/bash
# Генерация .ovpn файла для клиента

CLIENT_NAME=$1

if [ -z "$CLIENT_NAME" ]; then
    echo "Использование: $0 <имя_клиента>"
    exit 1
fi

OUTPUT_DIR=~/openvpn-clients
CA_CERT=~/openvpn-ca/easy-rsa/pki/ca.crt
CLIENT_CERT=~/openvpn-ca/easy-rsa/pki/issued/${CLIENT_NAME}.crt
CLIENT_KEY=~/openvpn-ca/easy-rsa/pki/private/${CLIENT_NAME}.key

if [ ! -f "$CLIENT_CERT" ]; then
    echo "Ошибка: Сертификат не найден: $CLIENT_CERT"
    exit 1
fi

cat > $OUTPUT_DIR/${CLIENT_NAME}.ovpn <<EOF
client
dev tun
proto udp
remote 94.131.92.101 1194
resolv-retry infinite
nobind
persist-key
persist-tun
cipher AES-256-GCM
auth SHA256
compress lz4-v2
verb 3

<ca>
$(cat $CA_CERT)
</ca>

<cert>
$(openssl x509 -in $CLIENT_CERT)
</cert>

<key>
$(cat $CLIENT_KEY)
</key>
EOF

echo "[+] Конфигурация создана: $OUTPUT_DIR/${CLIENT_NAME}.ovpn"
```

```bash
chmod +x ~/openvpn-ca/generate-client-config.sh

# Создать конфигурации для клиентов
~/openvpn-ca/generate-client-config.sh client1
~/openvpn-ca/generate-client-config.sh client2

# Проверить созданные файлы
ls -lh ~/openvpn-clients/
```

**📸 СКРИНШОТ 6.2:** Генерация клиентских конфигураций

---

## ЭТАП 7: Тестирование и мониторинг

### 7.1 Создание скрипта проверки статуса

```bash
nano ~/firewall-scripts/check-status.sh
```

Содержимое:

```bash
#!/bin/bash
# Проверка статуса firewall и сервисов

echo "╔════════════════════════════════════════╗"
echo "║      СТАТУС FIREWALL СИСТЕМЫ           ║"
echo "╚════════════════════════════════════════╝"

echo -e "\n[*] Политики по умолчанию:"
sudo iptables -L -n | grep "^Chain" | head -3

echo -e "\n[*] Количество правил:"
echo "INPUT: $(sudo iptables -L INPUT --line-numbers | tail -n +3 | wc -l)"
echo "FORWARD: $(sudo iptables -L FORWARD --line-numbers | tail -n +3 | wc -l)"
echo "OUTPUT: $(sudo iptables -L OUTPUT --line-numbers | tail -n +3 | wc -l)"

echo -e "\n[*] IP Forwarding:"
if [ "$(cat /proc/sys/net/ipv4/ip_forward)" = "1" ]; then
    echo "✓ Включён"
else
    echo "✗ Отключён"
fi

echo -e "\n[*] Статус OpenVPN:"
systemctl is-active openvpn-server@server && echo "✓ Активен" || echo "✗ Неактивен"

echo -e "\n[*] Интерфейс tun0:"
if ip addr show tun0 &>/dev/null; then
    ip addr show tun0 | grep "inet "
else
    echo "✗ Не найден"
fi

echo -e "\n[*] Активные соединения:"
echo "Слушающих портов: $(sudo netstat -tulpn 2>/dev/null | grep LISTEN | wc -l)"
echo "Tracked соединений: $(cat /proc/net/nf_conntrack 2>/dev/null | wc -l)"

echo -e "\n[*] Подключённые VPN клиенты:"
if [ -f /var/log/openvpn/server-status.log ]; then
    CLIENTS=$(grep "^CLIENT_LIST" /var/log/openvpn/server-status.log 2>/dev/null | wc -l)
    echo "Клиентов: $CLIENTS"
else
    echo "Нет данных"
fi

echo -e "\n[+] Проверка завершена!"
```

```bash
chmod +x ~/firewall-scripts/check-status.sh
./firewall-scripts/check-status.sh
```

**📸 СКРИНШОТ 7.1:** Проверка статуса системы

---

### 7.2 Просмотр всех правил firewall

```bash
# Все правила filter таблицы
sudo iptables -L -v -n --line-numbers

# Все правила NAT таблицы
sudo iptables -t nat -L -v -n --line-numbers
```

**📸 СКРИНШОТ 7.2:** Полный список правил firewall

---

### 7.3 Сохранение финальной конфигурации

```bash
# Сохранить все правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4

# Создать резервную копию
mkdir -p ~/firewall-backups
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
sudo iptables-save > ~/firewall-backups/iptables_${TIMESTAMP}.txt

# Сохранить системные параметры
sudo sysctl -a > ~/firewall-backups/sysctl_${TIMESTAMP}.txt

# Создать архив конфигураций
tar -czf ~/firewall-backups/openvpn_${TIMESTAMP}.tar.gz -C /etc/openvpn/server .

ls -lh ~/firewall-backups/
```

**📸 СКРИНШОТ 7.3:** Сохранение конфигураций

---

## ЭТАП 8: Тестирование с клиента Windows

### 8.1 Подготовка файла для передачи клиенту

```bash
# Просмотреть содержимое клиентского конфига
cat ~/openvpn-clients/client1.ovpn | head -20
```

**📸 СКРИНШОТ 8.1:** Содержимое клиентского конфига

---

### 8.2 Установка OpenVPN на Windows (на клиентской машине)

1. Скачать OpenVPN GUI с https://openvpn.net/community-downloads/
2. Установить программу
3. Скопировать файл client1.ovpn в C:\Program Files\OpenVPN\config\

**📸 СКРИНШОТ 8.2:** Установка OpenVPN на Windows

---

### 8.3 Подключение клиента

1. Запустить OpenVPN GUI
2. Правой кнопкой на иконку в трее → Connect

**📸 СКРИНШОТ 8.3:** Подключение VPN клиента

---

### 8.4 Проверка подключения на сервере

```bash
# Просмотреть подключённых клиентов
sudo cat /var/log/openvpn/server-status.log

# Просмотреть логи подключения
sudo tail -20 /var/log/openvpn/server.log

# Проверить conntrack для VPN соединений
sudo cat /proc/net/nf_conntrack | grep 10.8.0
```

**📸 СКРИНШОТ 8.4:** Подключённый VPN клиент на сервере

---

### 8.5 Проверка доступа с клиента (на Windows)

```cmd
# Проверить IP адрес VPN
ipconfig

# Проверить доступ к серверу
ping 10.8.0.1

# Проверить доступ к локальной сети
ping 10.128.0.19
```

**📸 СКРИНШОТ 8.5:** Проверка подключения с клиента

---

## ЭТАП 9: Финальная проверка и документация

### 9.1 Итоговая статистика

```bash
# Запустить финальную проверку
./firewall-scripts/check-status.sh

# Просмотреть статистику по правилам
sudo iptables -L -v -n -x

# Просмотреть статистику NAT
sudo iptables -t nat -L -v -n -x
```

**📸 СКРИНШОТ 9.1:** Финальная статистика системы

---

### 9.2 Список созданных файлов и скриптов

```bash
# Просмотреть структуру проекта
tree -L 2 ~/ -I '.cache|.local|snap' | head -50

# Список скриптов
ls -lh ~/firewall-scripts/

# Список клиентских конфигов
ls -lh ~/openvpn-clients/

# Список резервных копий
ls -lh ~/firewall-backups/
```

**📸 СКРИНШОТ 9.2:** Структура проекта и созданные файлы

---

## Заключение

### Реализованные компоненты:

✅ **Фильтрация пакетов** - базовые правила firewall с защитой от сканирования  
✅ **Stateful Inspection** - отслеживание состояния соединений через conntrack  
✅ **NAT/Masquerading** - трансляция адресов для локальной сети  
✅ **OpenVPN** - защищённый удалённый доступ для сотрудников  
✅ **Мониторинг** - скрипты для проверки статуса системы  

### Параметры системы:

- **Сервер:** Ubuntu 24.04 LTS
- **Внешний IP:** 94.131.92.101
- **Внутренний IP:** 10.128.0.19
- **VPN подсеть:** 10.8.0.0/24
- **OpenVPN порт:** 1194/UDP
- **Шифрование:** AES-256-GCM

### Безопасность:

- Политика DROP по умолчанию
- Защита от port scanning
- Rate limiting для ICMP
- Connection tracking
- VPN с сертификатной аутентификацией

---

**Дата развертывания:** _________________  
**Выполнил:** _________________  
**Проверил:** _________________
