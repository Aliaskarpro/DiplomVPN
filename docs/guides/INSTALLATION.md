# Руководство по конфигурации firewall

## Оглавление
1. [Подготовка системы](#подготовка-системы)
2. [Основной фильтр пакетов](#основной-фильтр-пакетов)
3. [Stateful инспекция трафика](#stateful-инспекция-трафика)
4. [NAT и Port Forwarding](#nat-и-port-forwarding)
5. [VPN туннелирование](#vpn-туннелирование)
6. [Фильтрация по приложениям](#фильтрация-по-приложениям)
7. [Проверка конфигурации](#проверка-конфигурации)

---

## Подготовка системы

### 1.1 Проверка установленных инструментов

```bash
# Проверить версию iptables
sudo iptables --version

# Проверить доступность nftables (новая альтернатива)
sudo nft --version

# Проверить модули ядра
sudo lsmod | grep netfilter
sudo lsmod | grep conntrack

# Просмотреть текущие правила
sudo iptables -L -v -n
sudo iptables -L -t nat -v -n
sudo iptables -L -t mangle -v -n
```

### 1.2 Установка необходимого ПО

```bash
# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить iptables-persistent (сохранение правил после перезагрузки)
sudo apt install -y iptables-persistent

# Установить утилиты для мониторинга
sudo apt install -y net-tools netstat-nat iftop nethogs

# Установить OpenVPN
sudo apt install -y openvpn openvpn-systemd-resolved easy-rsa

# Установить инструменты для DPI (опционально)
sudo apt install -y nfstream ndpi-netfilter

# Установить утилиты для тестирования
sudo apt install -y curl wget nc netcat-openbsd
```

### 1.3 Включение IP forwarding (для маршрутизации)

```bash
# Просмотреть текущее значение
sudo cat /proc/sys/net/ipv4/ip_forward

# Включить IP forwarding (временно)
sudo sysctl -w net.ipv4.ip_forward=1

# Включить IP forwarding (постоянно)
sudo bash -c 'echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf'
sudo sysctl -p

# Включить IP forwarding для IPv6 (если нужно)
sudo bash -c 'echo "net.ipv6.conf.all.forwarding=1" >> /etc/sysctl.conf'
```

### 1.4 Проверка сетевых интерфейсов

```bash
# Просмотреть сетевые интерфейсы
ip addr show
# или
ifconfig

# Проверить маршруты
ip route show
route -n

# Проверить текущие соединения
ss -tulpn
# или
netstat -tulpn
```

---

## Основной фильтр пакетов

### 2.1 Настройка политик по умолчанию

```bash
# Установить политику DROP для входящего трафика
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# Проверить политики
sudo iptables -L -v
```

### 2.2 Разрешить локальные соединения

```bash
# Разрешить loopback интерфейс (localhost)
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A OUTPUT -o lo -j ACCEPT

# Проверить
sudo iptables -L -v | head -20
```

### 2.3 Разрешить ESTABLISHED и RELATED соединения

```bash
# Разрешить ответный трафик на ESTABLISHED и RELATED соединения
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Проверить
sudo iptables -L -v | grep ESTABLISHED
```

### 2.4 Разрешить SSH для управления

```bash
# Разрешить SSH (порт 22) с любого адреса
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# ИЛИ разрешить SSH только с конкретного IP адреса (более безопасно)
sudo iptables -A INPUT -p tcp --dport 22 -s 10.128.0.0/24 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 22 -s 94.131.92.0/24 -j ACCEPT

# Проверить
sudo iptables -L -v | grep 22
```

### 2.5 Защита от scan'ирования портов

```bash
# Защита от Nmap SYN scan
sudo iptables -N port-scanning
sudo iptables -A port-scanning -p tcp --tcp-flags SYN,ACK,FIN,RST RST -m limit --limit 1/s --limit-burst 2 -j RETURN
sudo iptables -A port-scanning -j DROP

# Защита от фрагментированных пакетов
sudo iptables -A INPUT -f -j DROP

# Защита от invalid пакетов (невалидные флаги)
sudo iptables -A INPUT -m state --state INVALID -j DROP

# Защита от XMAS scan (все флаги установлены)
sudo iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP

# Защита от NULL scan (все флаги сброшены)
sudo iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP
```

### 2.6 Rate limiting (защита от DDoS)

```bash
# Ограничить входящие новые соединения на SSH
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --set
sudo iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 10 -j DROP

# Ограничить ICMP пакеты (ping requests)
sudo iptables -A INPUT -p icmp -m icmp --icmp-type echo-request -m limit --limit 1/s --limit-burst 1 -j ACCEPT
sudo iptables -A INPUT -p icmp -m icmp --icmp-type echo-request -j DROP

# Просмотреть ограничения
sudo iptables -L -v | grep limit
```

### 2.7 Разрешить внутренним серверам выходить в сеть

```bash
# Разрешить трафик от внутренней сети (локальные серверы)
sudo iptables -A FORWARD -i eth0 -o eth0 -s 10.128.0.0/24 -j ACCEPT

# Разрешить ответный трафик
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# Проверить
sudo iptables -L FORWARD -v
```

---

## Stateful инспекция трафика

### 3.1 Connection Tracking

```bash
# Проверить текущее состояние conntrack
cat /proc/net/nf_conntrack | wc -l

# Просмотреть максимальное количество tracked соединений
sudo cat /proc/sys/net/netfilter/nf_conntrack_max

# Увеличить лимит (если нужно для большого количества соединений)
sudo bash -c 'echo "net.netfilter.nf_conntrack_max=1000000" >> /etc/sysctl.conf'
sudo sysctl -p

# Просмотреть текущие отслеживаемые соединения
sudo cat /proc/net/nf_conntrack | head -10
```

### 3.2 Настройка timeouts

```bash
# Просмотреть текущие timeouts
sudo cat /proc/sys/net/netfilter/nf_conntrack_tcp_timeout_close_wait
sudo cat /proc/sys/net/netfilter/nf_conntrack_tcp_timeout_established
sudo cat /proc/sys/net/netfilter/nf_conntrack_tcp_timeout_time_wait
sudo cat /proc/sys/net/netfilter/nf_conntrack_udp_timeout

# Установить пользовательские timeouts
sudo bash -c 'cat >> /etc/sysctl.conf << EOF
net.netfilter.nf_conntrack_tcp_timeout_established=600
net.netfilter.nf_conntrack_tcp_timeout_close_wait=60
net.netfilter.nf_conntrack_tcp_timeout_time_wait=120
net.netfilter.nf_conntrack_udp_timeout=180
EOF'

sudo sysctl -p
```

### 3.3 Фильтрация по состоянию

```bash
# Разрешить только NEW, ESTABLISHED и RELATED соединения
sudo iptables -A INPUT -m state --state NEW -m tcp -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -m state --state NEW -m tcp -p tcp --dport 443 -j ACCEPT
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Отклонить INVALID пакеты
sudo iptables -A INPUT -m state --state INVALID -j DROP

# Просмотреть правила
sudo iptables -L -v | grep state
```

### 3.4 Защита от ненормальных TCP флагов

```bash
# Отклонить пакеты с ненормальными TCP флагами
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags FIN,SYN FIN,SYN -j DROP
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags SYN,RST SYN,RST -j DROP
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags FIN,RST FIN,RST -j DROP
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags FIN,ACK FIN -j DROP
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags PSH,ACK PSH -j DROP
sudo iptables -A INPUT -p tcp -m tcp --tcp-flags ACK,URG URG -j DROP

# Проверить
sudo iptables -L -v | grep tcp-flags
```

---

## NAT и Port Forwarding

### 4.1 Включение NAT (SNAT/Masquerade)

```bash
# Включить маскарадинг для исходящего трафика из локальной сети
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# ИЛИ использовать явный SNAT с IP firewall
sudo iptables -t nat -A POSTROUTING -s 10.128.0.0/24 -o eth0 -j SNAT --to-source 94.131.92.101

# Просмотреть NAT правила
sudo iptables -t nat -L -v
```

### 4.2 Port Forwarding (DNAT)

```bash
# Пример: переадресовать входящий трафик на порт 8080 -> 10.128.0.10:80
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 8080 -j DNAT --to-destination 10.128.0.10:80

# Убедиться что FORWARD разрешён для этого трафика
sudo iptables -A FORWARD -m state --state NEW -p tcp -d 10.128.0.10 --dport 80 -j ACCEPT

# Когда ответный трафик идёт от server'а обратно, нужно его переводить обратно
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# Просмотреть PREROUTING правила
sudo iptables -t nat -L PREROUTING -v
```

### 4.3 Несколько port forwarding правил

```bash
# Веб-сервер на портах 80 и 443
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 80 -j DNAT --to-destination 10.128.0.10:80
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 443 -j DNAT --to-destination 10.128.0.10:443

# Mail сервер
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 25 -j DNAT --to-destination 10.128.0.20:25
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 587 -j DNAT --to-destination 10.128.0.20:587

# SSH на внутренний сервер (на нестандартном порту)
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 2222 -j DNAT --to-destination 10.128.0.30:22

# Соответствующие FORWARD правила
sudo iptables -A FORWARD -d 10.128.0.10 -p tcp -m state --state NEW -m tcp --dport 80 -j ACCEPT
sudo iptables -A FORWARD -d 10.128.0.10 -p tcp -m state --state NEW -m tcp --dport 443 -j ACCEPT
sudo iptables -A FORWARD -d 10.128.0.20 -p tcp -m state --state NEW -m tcp --dport 25 -j ACCEPT
sudo iptables -A FORWARD -d 10.128.0.20 -p tcp -m state --state NEW -m tcp --dport 587 -j ACCEPT
sudo iptables -A FORWARD -d 10.128.0.30 -p tcp -m state --state NEW -m tcp --dport 22 -j ACCEPT

# Проверить
sudo iptables -t nat -L -v
sudo iptables -L FORWARD -v
```

### 4.4 Проверка NAT работы

```bash
# На внутреннем сервере проверить что видит исходящий трафик с IP firewall'а
sudo tcpdump -i eth0 -n 'tcp port 80'

# На firewall'е поверить статистику NAT
sudo iptables -t nat -L -v

# Просмотреть active NAT соединения
sudo cat /proc/net/nf_conntrack | grep natted
```

---

## VPN туннелирование

### 5.1 OpenVPN Server Setup

#### Создание сертификатов

```bash
# Перейти в директорию easy-rsa
mkdir -p ~/openvpn-ca && cd ~/openvpn-ca
cp -r /usr/share/easy-rsa ./ 

cd easy-rsa
./easyrsa init-pki

# Создать CA сертификат
./easyrsa build-ca nopass

# Создать server сертификат
./easyrsa gen-req server nopass
./easyrsa sign-req server server

# Создать client сертификаты
./easyrsa gen-req client1 nopass
./easyrsa sign-req client client1

# Создать DH ключ (может занять время)
./easyrsa gen-dh

# Скопировать сертификаты в OpenVPN директорию
sudo mkdir -p /etc/openvpn/easy-rsa
sudo cp pki/ca.crt /etc/openvpn/
sudo cp pki/issued/server.crt /etc/openvpn/
sudo cp pki/private/server.key /etc/openvpn/
sudo cp pki/dh.pem /etc/openvpn/
```

#### Создание конфигурации OpenVPN server

```bash
# Создать конфиг файл
sudo nano /etc/openvpn/server.conf
```

Содержимое конфига `/etc/openvpn/server.conf`:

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

# Перенаправить весь трафик через VPN
push "redirect-gateway def1 bypass-dhcp"

# Определить DNS серверы для clients
push "dhcp-option DNS 8.8.8.8"
push "dhcp-option DNS 8.8.4.4"

# Разрешить трафик между clients
client-to-client

# Периодически ping для проверки живого соединения
keepalive 20 120

# Сжатие трафика
compress lz4-v2
push "compress lz4-v2"

# Безопасность
cipher AES-256-CBC
auth SHA256

# Логи
log-append /var/log/openvpn/server.log
verb 3

# Статистика
status /var/log/openvpn/server-status.log
```

#### Запуск OpenVPN

```bash
# Создать лог директорию
sudo mkdir -p /var/log/openvpn

# Включить и запустить OpenVPN service
sudo systemctl enable openvpn@server
sudo systemctl start openvpn@server

# Проверить статус
sudo systemctl status openvpn@server

# Проверить что слушает на порту
sudo netstat -tulpn | grep openvpn
```

### 5.2 Firewall правила для VPN

```bash
# Разрешить входящий UDP трафик на порт 1194
sudo iptables -A INPUT -p udp --dport 1194 -j ACCEPT

# Разрешить трафик между VPN клиентами и локальной сетью
sudo iptables -A FORWARD -i tun0 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth0 -o tun0 -j ACCEPT

# NAT для VPN трафика
sudo iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -j MASQUERADE

# Проверить
sudo iptables -L FORWARD -v
sudo iptables -t nat -L POSTROUTING -v
```

### 5.3 OpenVPN Client конфигурация

Содержимое файла `client.ovpn` для распределения клиентам:

```ini
client
dev tun
proto udp
remote 94.131.92.101 1194
resolv-retry infinite
nobind

ca ca.crt
cert client1.crt
key client1.key

cipher AES-256-CBC
auth SHA256
compress lz4-v2

verb 3
```

---

## Фильтрация по приложениям

### 6.1 DNS Filtering

```bash
# Разрешить DNS queries только на определённые DNS серверы
sudo iptables -A OUTPUT -p udp --dport 53 -d 8.8.8.8 -j ACCEPT
sudo iptables -A OUTPUT -p udp --dport 53 -d 8.8.4.4 -j ACCEPT
sudo iptables -A OUTPUT -p udp --dport 53 -j REJECT

# Разрешить внутренним клиентам DNS
sudo iptables -A FORWARD -s 10.128.0.0/24 -p udp --dport 53 -j ACCEPT
```

### 6.2 Port-based Application Filtering

```bash
# Разрешить HTTP/HTTPS
sudo iptables -A FORWARD -p tcp --dport 80 -j ACCEPT
sudo iptables -A FORWARD -p tcp --dport 443 -j ACCEPT

# Разрешить FTP
sudo iptables -A FORWARD -p tcp --dport 21 -j ACCEPT
sudo iptables -A FORWARD -p tcp --dport 20 -j ACCEPT

# Запретить Telnet (небезопасный)
sudo iptables -A FORWARD -p tcp --dport 23 -j DROP

# Запретить File Sharing (SMB)
sudo iptables -A FORWARD -p tcp --dport 445 -j DROP
sudo iptables -A FORWARD -p tcp --dport 139 -j DROP
```

### 6.3 Bandwidth Management (Traffic Shaping)

```bash
# Установить tc (Traffic Control) если не установлен
sudo apt install -y iproute2

# Создать qdisc (queue discipline) для ограничения bandwidth
# Ограничить исходящий трафик на eth0 до 100Mbps
sudo tc qdisc add dev eth0 root tbf rate 100mbit burst 32kbit latency 400ms

# Просмотреть qdisc
sudo tc qdisc show

# Удалить qdisc
sudo tc qdisc del dev eth0 root

# Более сложный пример с классификацией:
# Создать HTB (Hierarchical Token Bucket) qdisc
sudo tc qdisc add dev eth0 root handle 1: htb default 30

# Создать классы
sudo tc class add dev eth0 parent 1: classid 1:1 htb rate 100mbit
sudo tc class add dev eth0 parent 1:1 classid 1:10 htb rate 80mbit  # HTTP/HTTPS
sudo tc class add dev eth0 parent 1:1 classid 1:20 htb rate 15mbit  # Video streaming
sudo tc class add dev eth0 parent 1:1 classid 1:30 htb rate 5mbit   # P2P

# Классифицировать трафик с iptables marks
sudo iptables -t mangle -A FORWARD -p tcp --dport 80 -j MARK --set-mark 10
sudo iptables -t mangle -A FORWARD -p tcp --dport 443 -j MARK --set-mark 10
sudo iptables -t mangle -A FORWARD -p tcp --sport 6881:6889 -j MARK --set-mark 30  # BitTorrent
sudo iptables -t mangle -A FORWARD -p tcp --sport 6969 -j MARK --set-mark 30

# Применить классы в tc
sudo tc filter add dev eth0 parent 1: protocol ip prio 10 handle 10 fw flowid 1:10
sudo tc filter add dev eth0 parent 1: protocol ip prio 10 handle 20 fw flowid 1:20
sudo tc filter add dev eth0 parent 1: protocol ip prio 10 handle 30 fw flowid 1:30
```

### 6.4 P2P Traffic Detection and Blocking

```bash
# Заблокировать известные P2P потоки (значительно упрощено)

# BitTorrent (блокировать порты DHT и connectors)
sudo iptables -A FORWARD -p tcp --dport 6881:6889 -j DROP
sudo iptables -A FORWARD -p udp --dport 6881:6889 -j DROP
sudo iptables -A FORWARD -p tcp --dport 6969 -j DROP  # BitTorrent tracker

# eMule
sudo iptables -A FORWARD -p tcp --dport 4672 -j DROP
sudo iptables -A FORWARD -p udp --dport 4672 -j DROP

# Direct Connect
sudo iptables -A FORWARD -p tcp --dport 412 -j DROP

# Просмотреть добавленные правила
sudo iptables -L FORWARD -v | grep DROP
```

---

## Проверка конфигурации

### 7.1 Сохранение правил

```bash
# После всех изменений нужно сохранить правила
# Для iptables-persistent
sudo iptables-save > /etc/iptables/rules.v4
sudo ip6tables-save > /etc/iptables/rules.v6

# ИЛИ использовать systemd
sudo systemctl enable iptables
sudo systemctl save iptables
```

### 7.2 Просмотр всех текущих правил

```bash
# Все правила в filter таблице
sudo iptables -L -v -n

# Все правила в nat таблице
sudo iptables -t nat -L -v -n

# Все правила в mangle таблице
sudo iptables -t mangle -L -v -n

# Все правила в форме команд (для скопирования)
sudo iptables-save

# Статистика по правилам (сколько пакетов обработано)
sudo iptables -L -v -n | grep -E "^Chain|prot|target"
```

### 7.3 Тестирование правил

```bash
# Тест доступа к SSH
ssh -l username 94.131.92.101
# или
ssh -l ali 94.131.92.101

# Тест доступа к порту 80 (если разрешён)
curl http://94.131.92.101

# Тест доступа к порту 443 (если разрешён)
curl https://94.131.92.101

# Тест внутренних портов (из другого сервера)
telnet 10.128.0.19 22
# или
nc -zv 10.128.0.19 22

# Тест OpenVPN
openvpn --config client.ovpn

# Просмотр активных соединений
ss -tulpn | grep LISTEN
# или
netstat -tulpn | grep LISTEN

# Просмотр conntrack статистики
cat /proc/net/nf_conntrack | wc -l
