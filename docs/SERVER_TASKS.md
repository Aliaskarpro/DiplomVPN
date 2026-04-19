# 🔧 Задачи для выполнения на сервере

**Дата:** 19 апреля 2026  
**Сервер:** 94.131.92.101  
**Пользователь:** ali

---

## 📋 Содержание

1. [Подключение к серверу](#1-подключение-к-серверу)
2. [Этап 1: Очистка firewall](#2-этап-1-очистка-firewall)
3. [Этап 2: Настройка логирования](#3-этап-2-настройка-логирования)
4. [Этап 3: Установка Fail2ban](#4-этап-3-установка-fail2ban)
5. [Этап 4: Настройка автоматического бэкапа](#5-этап-4-настройка-автоматического-бэкапа)
6. [Этап 5: Сбор статистики](#6-этап-5-сбор-статистики)
7. [Проверка всех компонентов](#7-проверка-всех-компонентов)

---

## 1. Подключение к серверу

### Команда подключения:
```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
```

### Проверка подключения:
```bash
# После подключения выполните:
whoami
hostname
uptime
```

**Ожидаемый результат:**
```
ali
server-hostname
up 15 days, 3:45
```

---

## 2. Этап 1: Очистка firewall

**Время:** 30 минут  
**Приоритет:** Высокий

### Шаг 1: Просмотр текущих правил

```bash
# Посмотреть все правила с номерами строк
sudo iptables -L INPUT -n -v --line-numbers
```

### Шаг 2: Найти ненужные правила

Ищите правила для портов:
- **1194** (старый OpenVPN)
- **1195** (не используется)
- Дублирующие правила для порта **443**

### Шаг 3: Удалить ненужные правила

```bash
# Удалить правило по номеру строки (замените X на номер)
sudo iptables -D INPUT X

# Пример:
# sudo iptables -D INPUT 5
# sudo iptables -D INPUT 6
```

### Шаг 4: Проверить результат

```bash
# Проверить, что правила удалены
sudo iptables -L INPUT -n -v --line-numbers
```

### Шаг 5: Сохранить изменения

```bash
# Сохранить правила
sudo iptables-save > /etc/iptables/rules.v4

# Или через netfilter-persistent
sudo netfilter-persistent save
```

### Шаг 6: Создать бэкап

```bash
# Создать бэкап текущих правил
sudo iptables-save > ~/firewall-backup-$(date +%Y%m%d).rules
```

### ✅ Проверка:
```bash
# Убедиться, что остались только нужные порты
sudo iptables -L INPUT -n -v | grep -E "22|51820|3389"
```

---

## 3. Этап 2: Настройка логирования

**Время:** 2 часа  
**Приоритет:** Высокий

### Шаг 1: Добавить правила логирования

```bash
# Создать скрипт для добавления правил
cat > ~/add-logging-rules.sh << 'EOF'
#!/bin/bash

# Логирование DROP пакетов
sudo iptables -I INPUT -j LOG --log-prefix "FIREWALL-DROP: " --log-level 4

# Логирование сканирования портов (NULL scan)
sudo iptables -I INPUT -p tcp --tcp-flags ALL NONE -j LOG --log-prefix "PORT-SCAN-NULL: "

# Логирование XMAS scan
sudo iptables -I INPUT -p tcp --tcp-flags ALL ALL -j LOG --log-prefix "PORT-SCAN-XMAS: "

# Логирование FIN scan
sudo iptables -I INPUT -p tcp --tcp-flags FIN,ACK FIN -j LOG --log-prefix "PORT-SCAN-FIN: "

# Логирование SYN flood
sudo iptables -I INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j LOG --log-prefix "SYN-FLOOD: "

# Логирование INVALID пакетов
sudo iptables -I INPUT -m state --state INVALID -j LOG --log-prefix "INVALID-PACKET: "

echo "Правила логирования добавлены"
EOF

# Сделать исполняемым
chmod +x ~/add-logging-rules.sh

# Выполнить
./add-logging-rules.sh
```

### Шаг 2: Сохранить правила

```bash
sudo iptables-save > /etc/iptables/rules.v4
sudo netfilter-persistent save
```

### Шаг 3: Настроить ротацию логов

```bash
# Создать конфиг ротации
sudo nano /etc/logrotate.d/firewall
```

**Содержимое файла:**
```
/var/log/firewall.log {
    daily
    rotate 7
    compress
    delaycompress
    missingok
    notifempty
    create 0640 root adm
}
```

### Шаг 4: Создать скрипт анализа логов

```bash
# Скопировать скрипт на сервер
# (выполнить с локального компьютера)
scp -i keys/ssh-key-1775144646793 scripts/analyze-firewall-logs.sh ali@94.131.92.101:~/

# На сервере сделать исполняемым
chmod +x ~/analyze-firewall-logs.sh
```

### ✅ Проверка:
```bash
# Проверить логирование
sudo tail -f /var/log/kern.log | grep FIREWALL

# С другого компьютера выполнить nmap
# nmap -sS 94.131.92.101

# Должны появиться записи в логах
```

---

## 4. Этап 3: Установка Fail2ban

**Время:** 1.5 часа  
**Приоритет:** Высокий

### Шаг 1: Установка

```bash
# Обновить систему
sudo apt update

# Установить Fail2ban
sudo apt install fail2ban -y
```

### Шаг 2: Создать локальную конфигурацию

```bash
# Создать файл конфигурации
sudo nano /etc/fail2ban/jail.local
```

**Содержимое файла:**
```ini
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3
destemail = admin@example.com
sendername = Fail2Ban

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
bantime = 3600
```

### Шаг 3: Запустить Fail2ban

```bash
# Запустить службу
sudo systemctl start fail2ban

# Включить автозагрузку
sudo systemctl enable fail2ban

# Проверить статус
sudo systemctl status fail2ban
```

### Шаг 4: Настроить защиту RDP (опционально)

```bash
# Создать фильтр для xrdp
sudo nano /etc/fail2ban/filter.d/xrdp.conf
```

**Содержимое:**
```ini
[Definition]
failregex = .*Failed login attempt from <HOST>.*
ignoreregex =
```

**Добавить в jail.local:**
```bash
sudo nano /etc/fail2ban/jail.local
```

**Добавить в конец:**
```ini
[xrdp]
enabled = true
port = 3389
filter = xrdp
logpath = /var/log/xrdp.log
maxretry = 3
bantime = 3600
```

**Перезапустить:**
```bash
sudo systemctl restart fail2ban
```

### ✅ Проверка:
```bash
# Проверить статус
sudo fail2ban-client status

# Проверить SSH jail
sudo fail2ban-client status sshd

# Тест: попробовать неудачный вход 3 раза
# ssh wrong-user@94.131.92.101

# Проверить блокировку
sudo fail2ban-client status sshd
```

---

## 5. Этап 4: Настройка автоматического бэкапа

**Время:** 1 час  
**Приоритет:** Средний

### Шаг 1: Скопировать скрипт на сервер

```bash
# С локального компьютера
scp -i keys/ssh-key-1775144646793 scripts/auto-backup.sh ali@94.131.92.101:~/
scp -i keys/ssh-key-1775144646793 scripts/restore-backup.sh ali@94.131.92.101:~/
```

### Шаг 2: Сделать скрипты исполняемыми

```bash
# На сервере
chmod +x ~/auto-backup.sh
chmod +x ~/restore-backup.sh
```

### Шаг 3: Создать директорию для бэкапов

```bash
sudo mkdir -p /var/backups/firewall
sudo chown ali:ali /var/backups/firewall
```

### Шаг 4: Протестировать скрипт

```bash
# Запустить бэкап вручную
./auto-backup.sh

# Проверить созданный бэкап
ls -lh /var/backups/firewall/
```

### Шаг 5: Настроить автоматический запуск

```bash
# Открыть crontab
sudo crontab -e

# Добавить строку (каждый день в 2:00)
0 2 * * * /home/ali/auto-backup.sh >> /var/log/backup.log 2>&1
```

### Шаг 6: Протестировать восстановление

```bash
# Найти последний бэкап
LATEST_BACKUP=$(ls -t /var/backups/firewall/backup-*.tar.gz | head -1)

# Восстановить (для теста)
./restore-backup.sh $LATEST_BACKUP
```

### ✅ Проверка:
```bash
# Проверить задачи cron
sudo crontab -l

# Проверить логи
tail -f /var/log/backup.log
```

---

## 6. Этап 5: Сбор статистики

**Время:** 1 час  
**Приоритет:** Высокий

### Шаг 1: Скопировать скрипты

```bash
# С локального компьютера
scp -i keys/ssh-key-1775144646793 scripts/collect-statistics.sh ali@94.131.92.101:~/
scp -i keys/ssh-key-1775144646793 scripts/enhanced-stats.sh ali@94.131.92.101:~/
```

### Шаг 2: Сделать исполняемыми

```bash
chmod +x ~/collect-statistics.sh
chmod +x ~/enhanced-stats.sh
```

### Шаг 3: Собрать статистику

```bash
# Запустить сбор статистики
./collect-statistics.sh

# Запустить мониторинг
./enhanced-stats.sh
```

### Шаг 4: Создать директорию для статистики

```bash
mkdir -p ~/docs/statistics
```

### Шаг 5: Собрать данные для отчета

```bash
# Статистика firewall
sudo iptables -L -n -v > ~/docs/statistics/firewall-stats.txt

# Топ атакующих IP
sudo grep "FIREWALL-DROP" /var/log/kern.log | \
  awk '{print $11}' | sort | uniq -c | sort -rn | \
  head -20 > ~/docs/statistics/top-attackers.txt

# Типы атак
echo "Port scans: $(sudo grep "PORT-SCAN" /var/log/kern.log | wc -l)" > ~/docs/statistics/attack-types.txt
echo "SYN floods: $(sudo grep "SYN-FLOOD" /var/log/kern.log | wc -l)" >> ~/docs/statistics/attack-types.txt
echo "INVALID packets: $(sudo grep "INVALID" /var/log/kern.log | wc -l)" >> ~/docs/statistics/attack-types.txt

# VPN статистика
sudo wg show > ~/docs/statistics/vpn-stats.txt

# Fail2ban статистика
sudo fail2ban-client status > ~/docs/statistics/fail2ban-stats.txt
```

### Шаг 6: Скачать статистику на локальный компьютер

```bash
# С локального компьютера
scp -i keys/ssh-key-1775144646793 -r ali@94.131.92.101:~/docs/statistics ./docs/
```

### ✅ Проверка:
```bash
# Проверить созданные файлы
ls -lh ~/docs/statistics/
```

---

## 7. Проверка всех компонентов

**Время:** 30 минут  
**Приоритет:** Критический

### Шаг 1: Проверка Firewall

```bash
# Статус
sudo systemctl status netfilter-persistent

# Правила
sudo iptables -L -n -v

# Логирование
sudo tail -20 /var/log/kern.log | grep FIREWALL
```

**Ожидаемый результат:**
- ✅ Служба активна
- ✅ Правила загружены
- ✅ Логирование работает

### Шаг 2: Проверка VPN

```bash
# Статус WireGuard
sudo systemctl status wg-quick@wg0

# Подключения
sudo wg show

# Интерфейс
ip addr show wg0
```

**Ожидаемый результат:**
- ✅ WireGuard запущен
- ✅ Есть подключенные клиенты (или 0)
- ✅ Интерфейс wg0 существует

### Шаг 3: Проверка RDP

```bash
# Статус XRDP
sudo systemctl status xrdp

# Порт
sudo netstat -tlnp | grep 3389

# Правила firewall для RDP
sudo iptables -L INPUT -n -v | grep 3389
```

**Ожидаемый результат:**
- ✅ XRDP запущен
- ✅ Слушает порт 3389
- ✅ Доступ только из VPN сети

### Шаг 4: Проверка Fail2ban

```bash
# Статус
sudo systemctl status fail2ban

# Активные jails
sudo fail2ban-client status

# SSH jail
sudo fail2ban-client status sshd
```

**Ожидаемый результат:**
- ✅ Fail2ban запущен
- ✅ SSH jail активен
- ✅ Есть заблокированные IP (или 0)

### Шаг 5: Проверка бэкапов

```bash
# Список бэкапов
ls -lh /var/backups/firewall/

# Задачи cron
sudo crontab -l
```

**Ожидаемый результат:**
- ✅ Есть бэкапы
- ✅ Cron задача настроена

### Шаг 6: Общая проверка системы

```bash
# Системная информация
uptime
free -h
df -h

# Сетевая статистика
sudo iptables -L -n -v | head -20

# Процессы
ps aux | grep -E 'wireguard|xrdp|fail2ban'
```

---

## 8. Финальный чек-лист

### ✅ Firewall
- [ ] Удалены ненужные правила (1194, 1195)
- [ ] Настроено логирование атак
- [ ] Правила сохранены
- [ ] Создан бэкап

### ✅ Логирование
- [ ] Добавлены правила логирования
- [ ] Настроена ротация логов
- [ ] Скрипт анализа работает

### ✅ Fail2ban
- [ ] Установлен и запущен
- [ ] Настроена защита SSH
- [ ] Настроена защита RDP (опционально)
- [ ] Проверена блокировка

### ✅ Резервное копирование
- [ ] Скрипты скопированы на сервер
- [ ] Создана директория для бэкапов
- [ ] Настроен cron
- [ ] Протестировано восстановление

### ✅ Статистика
- [ ] Собрана статистика firewall
- [ ] Собрана статистика VPN
- [ ] Собрана статистика Fail2ban
- [ ] Данные скачаны на локальный компьютер

### ✅ Проверка
- [ ] Все службы запущены
- [ ] Логирование работает
- [ ] Бэкапы создаются
- [ ] Статистика собирается

---

## 9. Команды для быстрой проверки

```bash
# Одна команда для проверки всего
cat > ~/check-all.sh << 'EOF'
#!/bin/bash
echo "=== Проверка системы ==="
echo ""
echo "Firewall:"
sudo systemctl status netfilter-persistent | grep Active
echo ""
echo "WireGuard:"
sudo systemctl status wg-quick@wg0 | grep Active
echo ""
echo "XRDP:"
sudo systemctl status xrdp | grep Active
echo ""
echo "Fail2ban:"
sudo systemctl status fail2ban | grep Active
echo ""
echo "Статистика firewall:"
sudo iptables -L -n -v | grep -c DROP
echo ""
echo "VPN подключения:"
sudo wg show | grep peer | wc -l
echo ""
echo "Бэкапы:"
ls -1 /var/backups/firewall/ | wc -l
echo ""
echo "=== Проверка завершена ==="
EOF

chmod +x ~/check-all.sh
./check-all.sh
```

---

## 10. Что делать при проблемах

### Проблема: Firewall не работает
```bash
sudo systemctl restart netfilter-persistent
sudo iptables-restore < /etc/iptables/rules.v4
```

### Проблема: VPN не подключается
```bash
sudo wg-quick down wg0
sudo wg-quick up wg0
sudo systemctl restart wg-quick@wg0
```

### Проблема: RDP не работает
```bash
sudo systemctl restart xrdp
sudo netstat -tlnp | grep 3389
```

### Проблема: Fail2ban не блокирует
```bash
sudo systemctl restart fail2ban
sudo fail2ban-client reload
```

---

**Удачи в выполнении! 🚀**

**При возникновении проблем:**
- Проверьте логи: `sudo tail -f /var/log/syslog`
- Перезапустите службу: `sudo systemctl restart <service>`
- Восстановите из бэкапа: `./restore-backup.sh`
