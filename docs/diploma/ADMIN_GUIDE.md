# Руководство администратора

**Проект:** Система защиты сервера  
**Дата:** 19 апреля 2026  
**Версия:** 3.0

---

## Содержание

1. [Установка и настройка](#1-установка-и-настройка)
2. [Управление firewall](#2-управление-firewall)
3. [Управление VPN](#3-управление-vpn)
4. [Управление пользователями](#4-управление-пользователями)
5. [Мониторинг системы](#5-мониторинг-системы)
6. [Резервное копирование](#6-резервное-копирование)
7. [Обслуживание](#7-обслуживание)
8. [Устранение неполадок](#8-устранение-неполадок)

---

## 1. Установка и настройка

### 1.1 Подготовка сервера

```bash
# Подключение к серверу
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101

# Обновление системы
sudo apt update
sudo apt upgrade -y

# Установка необходимых пакетов
sudo apt install -y iptables iptables-persistent \
  wireguard wireguard-tools xrdp \
  rsyslog fail2ban vnstat
```

### 1.2 Установка компонентов

#### Firewall (iptables)
```bash
# Установка
sudo apt install iptables iptables-persistent

# Включение автозагрузки
sudo systemctl enable netfilter-persistent
```

#### WireGuard VPN
```bash
# Установка
sudo apt install wireguard wireguard-tools

# Включение IP forwarding
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

#### XRDP
```bash
# Установка
sudo apt install xrdp

# Включение автозагрузки
sudo systemctl enable xrdp
sudo systemctl start xrdp
```

#### Fail2ban
```bash
# Установка
sudo apt install fail2ban

# Включение автозагрузки
sudo systemctl enable fail2ban
sudo systemctl start fail2ban
```

### 1.3 Базовая настройка

```bash
# Применить правила firewall
sudo iptables-restore < /etc/iptables/rules.v4

# Запустить WireGuard
sudo wg-quick up wg0

# Проверить статус служб
sudo systemctl status netfilter-persistent
sudo systemctl status wg-quick@wg0
sudo systemctl status xrdp
sudo systemctl status fail2ban
```

---

## 2. Управление firewall

### 2.1 Просмотр правил

```bash
# Все правила
sudo iptables -L -n -v

# Правила INPUT
sudo iptables -L INPUT -n -v --line-numbers

# Правила с счетчиками
sudo iptables -L -n -v -x

# Правила NAT
sudo iptables -t nat -L -n -v
```

### 2.2 Добавление правил

```bash
# Разрешить порт
sudo iptables -A INPUT -p tcp --dport 8080 -j ACCEPT

# Разрешить IP адрес
sudo iptables -A INPUT -s 192.168.1.100 -j ACCEPT

# Разрешить подсеть
sudo iptables -A INPUT -s 192.168.1.0/24 -j ACCEPT
```

### 2.3 Удаление правил

```bash
# Просмотр с номерами строк
sudo iptables -L INPUT -n -v --line-numbers

# Удаление по номеру строки
sudo iptables -D INPUT 5

# Удаление конкретного правила
sudo iptables -D INPUT -p tcp --dport 8080 -j ACCEPT
```

### 2.4 Сохранение конфигурации

```bash
# Сохранить правила
sudo iptables-save > /etc/iptables/rules.v4

# Или через netfilter-persistent
sudo netfilter-persistent save

# Восстановить правила
sudo iptables-restore < /etc/iptables/rules.v4
```

### 2.5 Резервное копирование firewall

```bash
# Создать бэкап
sudo iptables-save > ~/firewall-backup-$(date +%Y%m%d).rules

# Восстановить из бэкапа
sudo iptables-restore < ~/firewall-backup-20260419.rules
```

---

## 3. Управление VPN

### 3.1 Управление сервером

```bash
# Запуск WireGuard
sudo wg-quick up wg0

# Остановка WireGuard
sudo wg-quick down wg0

# Перезапуск
sudo wg-quick down wg0 && sudo wg-quick up wg0

# Статус
sudo systemctl status wg-quick@wg0

# Автозагрузка
sudo systemctl enable wg-quick@wg0
```

### 3.2 Просмотр подключений

```bash
# Показать все подключения
sudo wg show

# Показать конкретный интерфейс
sudo wg show wg0

# Показать только peers
sudo wg show wg0 peers

# Показать статистику
sudo wg show wg0 transfer
```

### 3.3 Создание клиентов

**Использование скрипта:**
```bash
# Создать одного клиента
./scripts/create-vpn-client.sh client3

# Создать несколько клиентов
./scripts/create-multiple-clients.sh 5
```

**Вручную:**
```bash
# Генерация ключей
wg genkey | tee client_private.key | wg pubkey > client_public.key

# Создание конфигурации клиента
cat > client.conf << EOF
[Interface]
PrivateKey = $(cat client_private.key)
Address = 10.8.0.X/24
DNS = 8.8.8.8

[Peer]
PublicKey = [SERVER_PUBLIC_KEY]
Endpoint = 94.131.92.101:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF

# Добавить peer на сервере
sudo wg set wg0 peer $(cat client_public.key) allowed-ips 10.8.0.X/32

# Сохранить конфигурацию
sudo wg-quick save wg0
```

### 3.4 Удаление клиентов

```bash
# Удалить peer
sudo wg set wg0 peer [CLIENT_PUBLIC_KEY] remove

# Сохранить конфигурацию
sudo wg-quick save wg0

# Перезапустить WireGuard
sudo wg-quick down wg0 && sudo wg-quick up wg0
```

### 3.5 Диагностика проблем

```bash
# Проверить интерфейс
ip addr show wg0

# Проверить маршруты
ip route | grep wg0

# Проверить логи
sudo journalctl -u wg-quick@wg0 -f

# Проверить firewall
sudo iptables -L -n -v | grep 51820

# Тест подключения
ping 10.8.0.1
```

---

## 4. Управление пользователями

### 4.1 Создание пользователей

```bash
# Создать пользователя
sudo adduser username

# Добавить в группу sudo
sudo usermod -aG sudo username

# Создать без интерактивного режима
sudo useradd -m -s /bin/bash username
sudo passwd username
```

### 4.2 Управление правами

```bash
# Просмотр групп пользователя
groups username

# Добавить в группу
sudo usermod -aG groupname username

# Удалить из группы
sudo gpasswd -d username groupname

# Изменить shell
sudo chsh -s /bin/bash username
```

### 4.3 Удаление пользователей

```bash
# Удалить пользователя
sudo userdel username

# Удалить с домашней директорией
sudo userdel -r username

# Заблокировать пользователя
sudo usermod -L username

# Разблокировать
sudo usermod -U username
```

---

## 5. Мониторинг системы

### 5.1 Просмотр логов

```bash
# Системные логи
sudo tail -f /var/log/syslog

# Логи аутентификации
sudo tail -f /var/log/auth.log

# Логи firewall
sudo tail -f /var/log/kern.log | grep FIREWALL

# Логи WireGuard
sudo journalctl -u wg-quick@wg0 -f

# Логи XRDP
sudo tail -f /var/log/xrdp.log
```

### 5.2 Анализ атак

```bash
# Запустить скрипт анализа
./scripts/analyze-firewall-logs.sh

# Топ атакующих IP
sudo grep "FIREWALL-DROP" /var/log/kern.log | \
  awk '{print $11}' | sort | uniq -c | sort -rn | head -10

# Типы атак
sudo grep "PORT-SCAN" /var/log/kern.log | wc -l
sudo grep "SYN-FLOOD" /var/log/kern.log | wc -l
sudo grep "INVALID" /var/log/kern.log | wc -l
```

### 5.3 Статистика firewall

```bash
# Общая статистика
sudo iptables -L -n -v

# Счетчики пакетов
sudo iptables -L -n -v -x

# Сброс счетчиков
sudo iptables -Z
```

### 5.4 Статистика VPN

```bash
# Подключенные клиенты
sudo wg show wg0 peers

# Переданные данные
sudo wg show wg0 transfer

# Последний handshake
sudo wg show wg0 latest-handshakes
```

### 5.5 Fail2ban статистика

```bash
# Общий статус
sudo fail2ban-client status

# Статус конкретной jail
sudo fail2ban-client status sshd

# Заблокированные IP
sudo fail2ban-client status sshd | grep "Banned IP"

# Разблокировать IP
sudo fail2ban-client set sshd unbanip 192.168.1.100
```

### 5.6 Системная статистика

```bash
# Запустить скрипт мониторинга
./monitoring/stats.sh

# Использование CPU
top -bn1 | head -5

# Использование памяти
free -h

# Использование диска
df -h

# Сетевая статистика
vnstat -d

# Процессы
ps aux | grep -E 'wireguard|xrdp|fail2ban'
```

---

## 6. Резервное копирование

### 6.1 Создание бэкапа

```bash
# Автоматический бэкап
sudo ./scripts/auto-backup.sh

# Вручную - правила firewall
sudo iptables-save > ~/firewall-backup.rules

# Вручную - конфигурация WireGuard
sudo cp -r /etc/wireguard ~/wireguard-backup

# Вручную - конфигурация SSH
sudo cp /etc/ssh/sshd_config ~/sshd_config-backup
```

### 6.2 Восстановление из бэкапа

```bash
# Использование скрипта
sudo ./scripts/restore-backup.sh /var/backups/firewall/backup-20260419-020000.tar.gz

# Вручную - firewall
sudo iptables-restore < ~/firewall-backup.rules
sudo netfilter-persistent save

# Вручную - WireGuard
sudo cp -r ~/wireguard-backup/* /etc/wireguard/
sudo systemctl restart wg-quick@wg0
```

### 6.3 Автоматизация бэкапов

```bash
# Настроить cron
sudo crontab -e

# Добавить задачу (каждый день в 2:00)
0 2 * * * /path/to/scripts/auto-backup.sh >> /var/log/backup.log 2>&1

# Проверить задачи cron
sudo crontab -l

# Просмотр логов бэкапа
tail -f /var/log/backup.log
```

### 6.4 Список бэкапов

```bash
# Просмотр бэкапов
ls -lh /var/backups/firewall/

# Размер бэкапов
du -sh /var/backups/firewall/*

# Удалить старые бэкапы (старше 7 дней)
find /var/backups/firewall/ -name "backup-*.tar.gz" -mtime +7 -delete
```

---

## 7. Обслуживание

### 7.1 Обновление системы

```bash
# Обновить список пакетов
sudo apt update

# Обновить пакеты
sudo apt upgrade -y

# Обновить систему
sudo apt dist-upgrade -y

# Удалить ненужные пакеты
sudo apt autoremove -y

# Очистить кэш
sudo apt clean
```

### 7.2 Ротация логов

```bash
# Настроить ротацию для firewall логов
sudo nano /etc/logrotate.d/firewall

# Содержимое:
/var/log/firewall.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0640 root adm
}

# Принудительная ротация
sudo logrotate -f /etc/logrotate.conf
```

### 7.3 Очистка дискового пространства

```bash
# Проверить использование диска
df -h

# Найти большие файлы
sudo du -h / | sort -rh | head -20

# Очистить логи
sudo journalctl --vacuum-time=7d

# Очистить кэш apt
sudo apt clean

# Удалить старые ядра
sudo apt autoremove --purge
```

### 7.4 Проверка безопасности

```bash
# Проверить открытые порты
sudo netstat -tulpn

# Проверить активные соединения
sudo netstat -an | grep ESTABLISHED

# Проверить неудачные попытки входа
sudo grep "Failed password" /var/log/auth.log | tail -20

# Проверить последние входы
last -20
```

---

## 8. Устранение неполадок

### 8.1 Firewall не работает

**Проблема:** Правила не применяются

**Решение:**
```bash
# Проверить статус
sudo systemctl status netfilter-persistent

# Перезапустить
sudo systemctl restart netfilter-persistent

# Применить правила вручную
sudo iptables-restore < /etc/iptables/rules.v4

# Проверить правила
sudo iptables -L -n -v
```

### 8.2 VPN не подключается

**Проблема:** Клиент не может подключиться

**Решение:**
```bash
# Проверить статус WireGuard
sudo systemctl status wg-quick@wg0

# Проверить интерфейс
ip addr show wg0

# Проверить firewall
sudo iptables -L -n -v | grep 51820

# Проверить логи
sudo journalctl -u wg-quick@wg0 -n 50

# Перезапустить WireGuard
sudo wg-quick down wg0 && sudo wg-quick up wg0
```

### 8.3 RDP не работает

**Проблема:** Не могу подключиться через RDP

**Решение:**
```bash
# Проверить статус XRDP
sudo systemctl status xrdp

# Проверить порт
sudo netstat -tulpn | grep 3389

# Проверить firewall (должен быть доступ только из VPN)
sudo iptables -L INPUT -n -v | grep 3389

# Перезапустить XRDP
sudo systemctl restart xrdp

# Проверить логи
sudo tail -f /var/log/xrdp.log
```

### 8.4 Fail2ban не блокирует

**Проблема:** Fail2ban не блокирует атаки

**Решение:**
```bash
# Проверить статус
sudo systemctl status fail2ban

# Проверить конфигурацию
sudo fail2ban-client status

# Проверить логи
sudo tail -f /var/log/fail2ban.log

# Перезапустить
sudo systemctl restart fail2ban

# Проверить jail
sudo fail2ban-client status sshd
```

### 8.5 Высокая нагрузка

**Проблема:** Сервер медленно работает

**Решение:**
```bash
# Проверить нагрузку
top
htop

# Проверить процессы
ps aux | sort -rk 3,3 | head -10

# Проверить память
free -h

# Проверить диск
df -h
iostat

# Проверить сеть
iftop
nethogs

# Проверить логи на атаки
./scripts/analyze-firewall-logs.sh
```

### 8.6 Типовые проблемы

| Проблема | Причина | Решение |
|----------|---------|---------|
| Не могу подключиться по SSH | Firewall блокирует | Проверить правила iptables |
| VPN подключается, но нет интернета | IP forwarding выключен | `sudo sysctl -w net.ipv4.ip_forward=1` |
| RDP доступен из интернета | Неправильные правила firewall | Разрешить только из VPN сети |
| Логи не пишутся | rsyslog не запущен | `sudo systemctl restart rsyslog` |
| Бэкапы не создаются | Cron не настроен | Проверить `sudo crontab -l` |

---

## 9. Контакты и поддержка

**При возникновении проблем:**
1. Проверить логи: `sudo tail -f /var/log/syslog`
2. Проверить статус служб: `sudo systemctl status <service>`
3. Перезапустить службу: `sudo systemctl restart <service>`
4. Восстановить из бэкапа: `sudo ./scripts/restore-backup.sh`

**Полезные команды:**
```bash
# Перезагрузка сервера
sudo reboot

# Проверка всех служб
sudo systemctl list-units --type=service --state=running

# Просмотр всех логов
sudo journalctl -xe
```

---

**Дата:** 19 апреля 2026  
**Версия:** 3.0
