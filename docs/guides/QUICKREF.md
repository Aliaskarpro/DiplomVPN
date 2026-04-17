# Шпаргалка: Быстрый справочник команд firewall

## 🚀 Быстрый старт

```bash
# Применить базовую конфигурацию
sudo bash scripts/firewall-basic-setup.sh

# Проверить статус
sudo bash scripts/check-firewall-status.sh

# Создать резервную копию
sudo bash scripts/backup-firewall-config.sh
```

---

## 📊 Просмотр текущих правил

```bash
# Все INPUT правила
sudo iptables -L INPUT -v -n

# Все FORWARD правила 
sudo iptables -L FORWARD -v -n

# Все OUTPUT правила
sudo iptables -L OUTPUT -v -n

# NAT таблица (DNAT, SNAT, Masquerading)
sudo iptables -t nat -L -v -n

# Mangle таблица (QoS, marks)
sudo iptables -t mangle -L -v -n

# Все правила в формате команд
sudo iptables-save

# Количество правил
sudo iptables -L -n | grep "Chain" | wc -l
```

---

## 🔐 Установка базовых правил

```bash
# Политики по умолчанию
sudo iptables -P INPUT DROP
sudo iptables -P FORWARD DROP
sudo iptables -P OUTPUT ACCEPT

# Разрешить loopback
sudo iptables -A INPUT -i lo -j ACCEPT
sudo iptables -A OUTPUT -o lo -j ACCEPT

# Разрешить established соединения
sudo iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# Разрешить SSH
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Разрешить HTTP/HTTPS
sudo iptables -A INPUT -p tcp --dport 80 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -j ACCEPT
```

---

## 🛡️ Защита от атак

```bash
# Защита от фрагментированных пакетов
sudo iptables -A INPUT -f -j DROP

# Защита от invalid пакетов
sudo iptables -A INPUT -m state --state INVALID -j DROP

# Защита от XMAS scan
sudo iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP

# Защита от NULL scan
sudo iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP

# Protection от SYN flood (rate limiting)
sudo iptables -A INPUT -p tcp --dport 443 -m state --state NEW -m limit --limit 10/minute -j ACCEPT

# ICMP rate limiting (ping flood)
sudo iptables -A INPUT -p icmp -m limit --limit 1/s --limit-burst 1 -j ACCEPT
sudo iptables -A INPUT -p icmp -j DROP
```

---

## 🌐 NAT и Port Forwarding

```bash
# IP Forwarding включить
sudo sysctl -w net.ipv4.ip_forward=1

# Masquerading (SNAT)
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# Явный SNAT с конкретным IP
sudo iptables -t nat -A POSTROUTING -s 10.128.0.0/24 -o eth0 -j SNAT --to-source 94.131.92.101

# Port Forwarding (DNAT)
# Пример: 8080 → 10.128.0.10:80
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 8080 -j DNAT --to-destination 10.128.0.10:80

# Разрешить FORWARD для этого сервиса
sudo iptables -A FORWARD -d 10.128.0.10 -p tcp --dport 80 -m state --state NEW -j ACCEPT
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT
```

---

## 🔗 VPN - OpenVPN

```bash
# Проверить что OpenVPN работает
sudo systemctl status openvpn@server
sudo netstat -tulpn | grep 1194

# Просмотреть статус VPN
sudo cat /var/log/openvpn/server.log | tail -20

# Слушающий порт
sudo ss -tulpn | grep openvpn

# Подключённые VPN клиенты
sudo cat /var/log/openvpn/server-status.log

# Разрешить VPN в firewall
sudo iptables -A INPUT -p udp --dport 1194 -j ACCEPT
sudo iptables -A FORWARD -i tun0 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth0 -o tun0 -j ACCEPT
sudo iptables -t nat -A POSTROUTING -s 10.8.0.0/24 -j MASQUERADE
```

---

## 🎯 DPI Фильтрация

```bash
# DNS Filtering (разрешить только определённые серверы)
sudo iptables -A OUTPUT -p udp --dport 53 -d 8.8.8.8 -j ACCEPT
sudo iptables -A OUTPUT -p udp --dport 53 -j DROP

# Блокировать BitTorrent порты
sudo iptables -A FORWARD -p tcp --dport 6881:6889 -j DROP
sudo iptables -A FORWARD -p tcp --dport 6969 -j DROP

# Блокировать SMB (file sharing)
sudo iptables -A FORWARD -p tcp --dport 445 -j DROP
sudo iptables -A FORWARD -p tcp --dport 139 -j DROP

# QoS - Traffic Shaping (ограничить до 100Mbps)
sudo tc qdisc add dev eth0 root tbf rate 100mbit burst 32kbit latency 400ms

# Просмотреть QoS
sudo tc qdisc show

# Удалить QoS
sudo tc qdisc del dev eth0 root
```

---

## 📝 Логирование

```bash
# Добавить логирование перед DROP
sudo iptables -A INPUT -j LOG --log-prefix "DROP_INPUT: " --log-level 7

# Просмотреть логи DROP
sudo grep "DROP_INPUT" /var/log/syslog | tail -20

# Логи в реальном времени
sudo tail -f /var/log/syslog | grep DROP

# Количество DROP событий за последний час
sudo grep "DROP" /var/log/syslog | wc -l

# Топ IP адресов которые блокировались
sudo grep "SRC=" /var/log/syslog | awk '{print $NF}' | sort | uniq -c | sort -rn | head -10
```

---

## 📊 Мониторинг и диагностика

```bash
# Статус и количество соединений
ss -tulpn      # современная утилита
netstat -tulpn # старая утилита

# Активные соединения (не слушающие)
ss -tun | grep ESTAB

# Connection tracking таблица
cat /proc/net/nf_conntrack | wc -l
cat /proc/sys/net/netfilter/nf_conntrack_max

# Статистика нетфильтера
cat /proc/net/netfilter/nf_conntrack_stat

# Просмотреть статистику по каждому правилу
sudo iptables -L -v

# iftop - заглм по трафику в реальном времени
sudo iftop -i eth0

# nethogs - какие процессы используют сеть
sudo nethogs

# Мониторить CPU и Memory
top -b -n 1 | head -20

# Информация о сетевых интерфейсах
ip addr show
ip route show
ss -r
```

---

## 💾 Резервирование и восстановление

```bash
# Сохранить iptables правила
sudo iptables-save > ~/backup-iptables.txt

# Сохранить ip6tables правила
sudo ip6tables-save > ~/backup-ip6tables.txt

# Восстановить из резервной копии
sudo iptables-restore < ~/backup-iptables.txt
sudo ip6tables-restore < ~/backup-ip6tables.txt

# Постоянное сохранение (Debian/Ubuntu)
sudo iptables-save | sudo tee /etc/iptables/rules.v4 > /dev/null
sudo ip6tables-save | sudo tee /etc/iptables/rules.v6 > /dev/null

# Проверить сохранённые правила
cat /etc/iptables/rules.v4
```

---

## 🔧 Системные параметры

```bash
# IP Forwarding
sudo sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf

# IPv6 Forwarding
echo "net.ipv6.conf.all.forwarding=1" | sudo tee -a /etc/sysctl.conf

# Увеличить лимит соединений
sudo sysctl -w net.netfilter.nf_conntrack_max=1000000

# TCP SYN cookies (защита от SYN flood)
sudo sysctl -w net.ipv4.tcp_syncookies=1

# Разрешение IP spoofing (anti-spoofing)
sudo sysctl -w net.ipv4.conf.all.rp_filter=1

# Применить все параметры из конфига
sudo sysctl -p
```

---

## 🚨 Экстренные команды

```bash
# СБРОСИТЬ все правила (ОПАСНО!)
sudo iptables -F
sudo iptables -t nat -F
sudo iptables -t mangle -F
sudo iptables -X

# Разрешить всё (временно, для восстановления)
sudo iptables -P INPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -P OUTPUT ACCEPT

# Блокировать конкретный IP
sudo iptables -A INPUT -s 192.168.1.100 -j DROP

# Разблокировать IP
sudo iptables -D INPUT -s 192.168.1.100 -j DROP

# Вставить правило в конкретную позицию
sudo iptables -I INPUT 3 -p tcp --dport 3306 -j DROP

# Удалить правило по номеру
sudo iptables -D INPUT 3
```

---

## 🧪 Тестирование

```bash
# Проверить доступность порта
telnet 94.131.92.101 22
nc -zv 94.131.92.101 22

# Ping с определённым количеством пакетов
ping -c 4 94.131.92.101

# Трассировка маршрута
traceroute 8.8.8.8
mtr 8.8.8.8  # лучше чем traceroute

# Проверить пропускную способность
iperf3 -s        # сервер
iperf3 -c SERVER_IP -t 30  # клиент

# Nmap проверка
nmap -p 22,80,443 94.131.92.101
nmap -A 94.131.92.101
```

---

## 📁 Управление конфигурацией

```bash
# Посмотреть текущие правила в формате для сохранения
sudo iptables-save

# Сохранить в файл
sudo iptables-save > /tmp/fw-config.txt

# Посмотреть из файла
cat /tmp/fw-config.txt

# Восстановить из файла
sudo iptables-restore < /tmp/fw-config.txt

# Добавить комментариев к правилам
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT -m comment --comment "SSH access"

# Просмотреть правила с комментариями
sudo iptables -L -n -v | grep comment
```

---

## 📚 Дополнительный справочник

### Флаги TCP
- SYN - Инициация соединения
- ACK - Подтверждение
- FIN - Закрытие соединения
- RST - Сброс соединения
- PSH - Push данных
- URG - Urgent

### Состояния соединений (conntrack)
- NEW - Новое соединение
- ESTABLISHED - Установленное соединение
- RELATED - Соответствующее соединению
- INVALID - Невалидный пакет

### Таблицы iptables
- **filter** - Фильтрация (INPUT, FORWARD, OUTPUT)
- **nat** - Трансляция адресов (PREROUTING, POSTROUTING)
- **mangle** - Модификация пакетов (QoS, marking)
- **raw** - Перекрытие conntrack
- **security** - SELinux контекст

### Цепи по умолчанию
- INPUT - входящие пакеты
- OUTPUT - исходящие пакеты
- FORWARD - проходящие пакеты (маршрутизация)

### Действия (targets)
- ACCEPT - разрешить пакет
- DROP - отбросить пакет молча
- REJECT - отклонить с ошибкой
- LOG - залогировать
- DNAT - изменить адрес назначения
- SNAT - изменить адрес источника
- MASQUERADE - маскировать адрес

---

## 🔗 Полезные ссылки для справки

- iptables man: `man iptables`
- nftables man: `man nft`
- Linux kernel networking: `man 7 netdevice`
- IP man: `man 7 ip`
- TCP man: `man 7 tcp`

---

**Создано:** 02.04.2026
**Обновлено:** постоянно при необходимости
**Версия:** 1.0

💡 Совет: Сохраняйте эту спаргалку в отдельном окне для быстрого доступа!
