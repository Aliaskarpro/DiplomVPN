# Диагностика и решение проблем

## Быстрая диагностика

### Проверка основного статуса

```bash
# Проверить статус firewall
sudo iptables -L -v | head -30

# Проверить политики по умолчанию
sudo iptables -L -n | head -5

# Количество правил
sudo iptables -L -v | grep "^Chain" | wc -l

# Статистика соединений
echo "Активных соединений: $(cat /proc/net/nf_conntrack | wc -l)"
echo "Максимум соединений: $(cat /proc/sys/net/netfilter/nf_conntrack_max)"
```

---

## Проблема 1: Полностью заблокирован трафик

###症状
- Не получается подключиться по SSH
- Нет доступа в интернет
- Всё работало, потом перестало

### Диагностика

```bash
# Проверить текущие правила
sudo iptables -L -v

# Проверить статус firewall сервиса
sudo systemctl status firewall
# или
sudo systemctl status iptables

# Проверить дефолтную политику
sudo iptables -L -n | grep "^Chain"

# Проверить размер таблицы соединений
cat /proc/net/nf_conntrack | wc -l
```

### Решение

**Если нет SSH доступа:**
```bash
# 1. Используйте Serial Console (Yandex Cloud)
# 2. Или перезагрузитесь в recovery mode

# Сбросить все правила и включить доступ
sudo iptables -F  # Flush all rules
sudo iptables -X  # Delete all custom chains
sudo iptables -P INPUT ACCEPT
sudo iptables -P FORWARD ACCEPT
sudo iptables -P OUTPUT ACCEPT

# Попытаться подключиться по SSH
ssh -l ali 94.131.92.101

# После восстановления доступа, найти что было не так
```

**Если IP forwarding отключён:**
```bash
# Проверить
cat /proc/sys/net/ipv4/ip_forward

# Включить
sudo sysctl -w net.ipv4.ip_forward=1

# Или постоянно
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

---

## Проблема 2: SSH не работает

### Симптомы
- Connection refused
- Connection timeout
- Network unreachable

### Диагностика

```bash
# Проверить что SSH сервис работает
sudo systemctl status ssh
sudo ss -tulpn | grep :22

# Проверить firewall правила для SSH
sudo iptables -L INPUT -v | grep 22

# Проверить что сервис слушает на правильном интерфейсе
sudo netstat -tulpn | grep sshd

# Проверить логи SSH
tail -f /var/log/auth.log

# Проверить с другого хоста доступность
telnet 94.131.92.101 22
# или
nmap -p 22 94.131.92.101
```

### Решение

**SSH сервис не включен:**
```bash
sudo systemctl enable ssh
sudo systemctl start ssh
sudo systemctl restart ssh
```

**SSH порт не разрешён в firewall:**
```bash
# Добавить правило для SSH
sudo iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# Или более конкретно (только с определённого IP)
sudo iptables -A INPUT -p tcp --dport 22 -s 10.128.0.0/24 -j ACCEPT
```

**SSH слушает на неправильном IP:**
```bash
# Отредактировать конфиг SSH
sudo nano /etc/ssh/sshd_config

# Найти и изменить:
# ListenAddress 0.0.0.0  # слушать на всех интерфейсах
# или
# ListenAddress 10.128.0.19  # слушать на локальном адресу

sudo systemctl restart ssh
```

---

## Проблема 3: NAT не работает

### Симптомы
- Локальные хосты не могут выходить в интернет
- Port forwarding не работает
- Трафик из локальной сети идёт не туда

### Диагностика

```bash
# Проверить включён ли IP forwarding
cat /proc/sys/net/ipv4/ip_forward
# Должно быть: 1

# Проверить NAT правила
sudo iptables -t nat -L -v

# Проверить MASQUERADE правило
sudo iptables -t nat -L POSTROUTING -v

# Проверить DNAT правила
sudo iptables -t nat -L PREROUTING -v

# Проверить что FORWARD цепь разрешает трафик
sudo iptables -L FORWARD -v

# Проверить conntrack для NAT соединений
cat /proc/net/nf_conntrack | grep external_ip | head -5
```

### Решение

**IP forwarding отключён:**
```bash
sudo sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

**MASQUERADE правило отсутствует:**
```bash
# Добавить MASQUERADE для исходящего трафика
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

# ИЛИ используйте явный SNAT
sudo iptables -t nat -A POSTROUTING -s 10.128.0.0/24 -o eth0 -j SNAT --to-source 94.131.92.101
```

**FORWARD порта не разрешён:**
```bash
# Для port forwarding нужно разрешить FORWARD
sudo iptables -A FORWARD -m state --state NEW,ESTABLISHED,RELATED -j ACCEPT

# Или более конкретно для определённого сервиса
sudo iptables -A FORWARD -d 10.128.0.10 -p tcp --dport 80 -j ACCEPT
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT
```

**Проверить путь маршрутизации:**
```bash
# На локальном хосте проверить конфигурацию сети
ip route show
# Должно быть: default via 10.128.0.19 (IP firewall)

# На firewall проверить маршруты
ip route show
route -n

# Трассировка маршрута
traceroute 8.8.8.8
tracert 8.8.8.8  # Windows
```

---

## Проблема 4: OpenVPN не работает

### Симптомы
- OpenVPN сервис не запускается
- Клиент не может подключиться
- "Unable to resolve host"

### Диагностика

```bash
# Проверить статус OpenVPN
sudo systemctl status openvpn@server

# Проверить логи OpenVPN
sudo tail -f /var/log/openvpn/server.log

# Проверить что процесс запущен
ps aux | grep openvpn

# Проверить что слушает на порту 1194
sudo netstat -tulpn | grep 1194
sudo ss -tulpn | grep 1194

# Проверить сертификаты
ls -la /etc/openvpn/*.crt
ls -la /etc/openvpn/*.key

# Проверить периоды действия сертификатов
openssl x509 -in /etc/openvpn/ca.crt -text -noout | grep -A 2 Validity
openssl x509 -in /etc/openvpn/server.crt -text -noout | grep -A 2 Validity
```

### Решение

**OpenVPN не запускается (ошибка сертификата):**
```bash
# Проверить права на файлы
sudo ls -la /etc/openvpn/

# Исправить права
sudo chmod 600 /etc/openvpn/*.key
sudo chmod 644 /etc/openvpn/*.crt

# Рестартовать сервис
sudo systemctl restart openvpn@server
```

**Сертификаты истекли:**
```bash
# Проверить даты
openssl x509 -in /etc/openvpn/server.crt -text | grep -A 2 Validity

# Если истекли, перегенерировать
cd ~/openvpn-ca/easy-rsa
./easyrsa --batch renew server nopass
sudo cp pki/issued/server.crt /etc/openvpn/
sudo systemctl restart openvpn@server
```

**Клиент не может подключиться по DNS:**
```bash
# В клиент конфиге убедиться что правильный хост/IP
# client.ovpn:
# remote 94.131.92.101 1194

# Проверить с другого хоста connectivity
nmap -p 1194 94.131.92.101
telnet 94.131.92.101 1194
```

**Трафик VPN блокируется firewall:**
```bash
# Проверить правило для OpenVPN порта
sudo iptables -L INPUT -v | grep 1194

# Добавить если отсутствует
sudo iptables -A INPUT -p udp --dport 1194 -j ACCEPT

# Разрешить трафик между VPN и локальной сетью
sudo iptables -A FORWARD -i tun0 -o eth0 -j ACCEPT
sudo iptables -A FORWARD -i eth0 -o tun0 -j ACCEPT
```

---

## Проблема 5: Высокая CPU нагрузка

### Симптомы
- CPU использование > 80%
- Firewall работает медленно
- Соединения таймаутят

### Диагностика

```bash
# Мониторить CPU в реальном времени
top -b -n 1 | head -30

# Просмотреть какой процесс использует CPU
ps aux --sort=-%cpu | head -10

# Проверить размер conntrack таблицы
cat /proc/net/nf_conntrack | wc -l
cat /proc/sys/net/netfilter/nf_conntrack_max

# Проверить сложность firewall правил
sudo iptables -L -v | grep -E "pkts|Chain" | head -20

# Проверить состояние памяти
free -h
```

### Решение

**Слишком много отслеживаемых соединений:**
```bash
# Увеличить лимит conntrack'а
sudo sysctl -w net.netfilter.nf_conntrack_max=500000

# Постоянно
echo "net.netfilter.nf_conntrack_max=500000" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p

# Оптимизировать таймауты
sudo sysctl -w "net.netfilter.nf_conntrack_tcp_timeout_close_wait=60"
```

**Слишком сложный firewall:**
```bash
# Переупорядочить правила (самые частые вверхи)
# или оптимизировать правила используя nftables вместо iptables

# Проверить какие правила самые "горячие"
sudo iptables -L -v | sort -k2 -rn | head -20
```

**DDoS attack:**
```bash
# Если under attack, усилить rate limiting
sudo iptables -A INPUT -p tcp --dport 443 -m state --state NEW -m limit --limit 10/minute --limit-burst 20 -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -m state --state NEW -j DROP

# Или заблокировать источник рано
sudo fail2ban-client set sshd banip 192.168.1.100
```

---

## Проблема 6: Port Forwarding не работает

### Симптомы
- Запрос на внешний порт не передаётся внутреннему серверу
- статус code 4 (network unreachable)
- Timeout при подключении

### Диагностика

```bash
# Проверить PREROUTING правила (где настроен DNAT)
sudo iptables -t nat -L PREROUTING -v

# Проверить FORWARD разрешает ли трафик
sudo iptables -L FORWARD -v | grep "вашего_внутреннего_IP"

# Проверить POSTROUTING для ответного трафика
sudo iptables -t nat -L POSTROUTING -v

# Проверить что внутренний сервис работает
nc -zv 10.128.0.10 80
telnet 10.128.0.10 80
```

### Решение

**DNAT правило неправильное:**
```bash
# Если неправильно настроено, удалить и добавить заново
sudo iptables -t nat -D PREROUTING 1  # удалить первое правило

# Правильное добавление
sudo iptables -t nat -A PREROUTING -d 94.131.92.101 -p tcp --dport 8080 -j DNAT --to-destination 10.128.0.10:80

# Проверить
sudo iptables -t nat -L PREROUTING -v
```

**FORWARD не разрешает:**
```bash
# Добавить FORWARD правило
sudo iptables -A FORWARD -d 10.128.0.10 -p tcp --dport 80 -m state --state NEW -j ACCEPT
sudo iptables -A FORWARD -m state --state ESTABLISHED,RELATED -j ACCEPT

# Проверить
sudo iptables -L FORWARD -v -n
```

**Обратный путь не работает (SNAT ответа):**
```bash
# Убедиться что автоматически применяется SNAT
sudo iptables -t nat -L POSTROUTING -v | grep MASQUERADE

# Если нет, добавить
sudo iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
```

**Проверить с помощью tcpdump:**
```bash
# На firewall захватить трафик
sudo tcpdump -i eth0 -n 'port 8080'

# На другом хосте попытаться подключиться
curl http://94.131.92.101:8080

# Должны быть видны пакеты SYN → SYN-ACK → ...
```

---

## Проблема 7: Блокируются легитимные соединения

### Симптомы
- Пользователи не могут подключиться к сервисам
- HTTPS не работает
- SSH отвечает очень медленно

### Диагностика

```bash
# Просмотреть все DROP/REJECT логи
sudo grep -i "DROP\|REJECT" /var/log/syslog | tail -20

# Или включить логирование для INPUT цепи
sudo iptables -A INPUT -j LOG --log-prefix "FINAL_DROP:" --log-level 7

# Просмотреть логи
sudo tail -f /var/log/syslog | grep FINAL_DROP

# Проверить что соединение в conntrack
cat /proc/net/nf_conntrack | grep "dport=443"
```

### Решение

**Правило слишком строгое:**
```bash
# Найти какое правило блокирует
sudo iptables -L INPUT -v -n -x

# Добавить исключение до DROP правила
# Порядок важен! Правила проверяются по порядку

# Например, разрешить HTTPS
sudo iptables -I INPUT -p tcp --dport 443 -j ACCEPT
# флаг -I вставляет в начало (у приоритет выше)
```

**Rate limit слишком агрессивный:**
```bash
# Проверить current rate limit правила
sudo iptables -L -v | grep limit

# Увеличить лимит
sudo iptables -D INPUT -p tcp --dport 443 -m state --state NEW -m limit --limit 10/minute -j ACCEPT
sudo iptables -A INPUT -p tcp --dport 443 -m state --state NEW -m limit --limit 100/minute -j ACCEPT
```

**conntrack table переполнена:**
```bash
# Проверить размер таблицы
echo "Текущий размер: $(cat /proc/net/nf_conntrack | wc -l)"
echo "Максимальный размер: $(cat /proc/sys/net/netfilter/nf_conntrack_max)"

# Если >90%, увеличить
sudo sysctl -w net.netfilter.nf_conntrack_max=1000000
```

---

## Проблема 8: OpenVPN медленно работает

### Симптомы
- Низкая скорость внутри VPN
- Высокая задержка (latency)
- Разрывается соединение

### Диагностика

```bash
# Проверить скорость VPN
# На server'е
iperf3 -s

# На клиент'е через VPN
iperf3 -c 10.8.0.1 -t 10

# Проверить CPU load на server'е
top -b -n 1 | head -5

# Проверить пакеты на тун интерфейсе
ifconfig tun0
ip -s link show tun0

# Проверить OpenVPN процесс
ps aux | grep openvpn

# Проверить логи
tail -f /var/log/openvpn/server.log
```

### Решение

**CPU bottleneck на server'е:**
```bash
# Включить аппаратное ускорение если доступно
# или оптимизировать OpenVPN конфиг

# Скомпилировать с OpenSSL поддержкой
sudo apt install -y libssl-dev
sudo apt install -y openvpn

# Или увеличить приоритет процесса
sudo renice -n -10 -p $(pgrep openvpn)
```

**Плохие настройки сжатия:**
```bash
# Отключить сжатие если невысокая полоса
# В server.conf
# compress lz4-v2
# push "compress lz4-v2"

# Заменить на:
# compress lz4-v2 --fast

# Рестартовать
sudo systemctl restart openvpn@server
```

**Плохое качество сети:**
```bash
# Увеличить buffer sizes
# В server.conf:
# rcvbuf 0
# sndbuf 0

# На Linux это использует адаптивные буферы
```

---

## Проблема 9: Логирование не работает

### Симптомы
- Нет логов DROP пакетов
- /var/log/syslog не обновляется
- Невозможно найти источник проблемы

### Диагностика

```bash
# Проверить что loggin enabled
sudo iptables -L INPUT -v | grep LOG

# Проверить syslog работает
sudo systemctl status rsyslog
# или
sudo systemctl status systemd-journald

# Проверить логи firewall
sudo grep "IN=\|OUT=" /var/log/syslog | head -20
# или
sudo journalctl -f | grep -i firewall
```

### Решение

**Включить логирование:**
```bash
# Добавить LOG правило перед DROP
sudo iptables -I INPUT -j LOG --log-prefix "INPUT_DROP:" --log-level 7

# Или для конкретного порта
sudo iptables -A INPUT -p tcp --dport 999 -j LOG --log-prefix "PORT_999:" --log-level 7
sudo iptables -A INPUT -p tcp --dport 999 -j DROP
```

**Проверить syslog конфиг:**
```bash
# Просмотреть конфиг syslog
cat /etc/rsyslog.conf | grep -v "^#\|^$"

# Убедиться что логируется kernel messages
grep -i "kern" /etc/rsyslog.conf

# Рестартовать rsyslog
sudo systemctl restart rsyslog
```

**Слишком много логов:**
```bash
# Если слишком много DROP логов, уменьшить detail
# Убрать --log-level и использовать rate limiting на самом iptables

sudo iptables -A INPUT -m limit --limit 10/minute --limit-burst 20 -j LOG --log-prefix "DROP:" --log-level 7
```

---

## Экстренное восстановление

### Если firewall полностью заблокирован

**Используя Serial Console (Yandex Cloud):**
1. Перейти в консоль VM в Yandex Cloud
2. Нажать "Серийная консоль" (Serial Console)
3. Выполнить:

```bash
# Сбросить все правила
iptables -F
iptables -X
iptables -P INPUT ACCEPT
iptables -P FORWARD ACCEPT
iptables -P OUTPUT ACCEPT

# Убедиться
iptables -L

# Сохранить
iptables-save > /etc/iptables/rules.v4
```

### Если VM недоступна

**Через Yandex Cloud:**
1. Остановить VM
2. Подключить как диск к другой VM
3. Отредактировать конфиги
4. Переподключить и запустить

---

## Полезные команды для диагностики

```bash
# Архив всех логов firewall
sudo grep "IN=\|OUT=" /var/log/syslog* | tee /tmp/firewall-logs.txt

# Просмотр активных соединений
sudo cat /proc/net/nf_conntrack | wc -l
netstat -tunap | wc -l
ss -tunap | wc -l

# Статистика по состояниям
cat /proc/net/nf_conntrack | awk '{print $4}' | sort | uniq -c | sort -rn

# Топ IP адресов по трафику
sudo tcpdump -D
sudo tcpdump -i eth0 -n | awk '{print $3, $5}' | sort | uniq -c | sort -rn | head -20

# Сохранить конфиг на потом
sudo iptables-save | tee ~/firewall-backup-$(date +%Y%m%d).txt
```
