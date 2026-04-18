# 📊 Логирование и мониторинг

**Этап:** 2 - Логирование и мониторинг  
**Приоритет:** Высокий  
**Время выполнения:** 5.5 часов

---

## 📖 Описание

Система логирования и мониторинга позволяет отслеживать работу сервера, фиксировать попытки атак и анализировать безопасность системы. Это критически важный компонент для дипломной работы, так как предоставляет данные для анализа эффективности защиты.

---

## 🎯 Цели

1. **Логирование атак** - запись всех подозрительных действий
2. **Мониторинг системы** - отслеживание состояния сервера
3. **Автоматическая защита** - блокировка атакующих IP (Fail2ban)
4. **Сбор статистики** - данные для отчета и презентации
5. **Анализ безопасности** - выявление уязвимостей

---

## 🔧 Используемые технологии

### 1. Системное логирование (rsyslog)

**rsyslog** - система логирования в Linux, которая собирает и обрабатывает логи от различных служб.

#### Возможности:
- Централизованное хранение логов
- Фильтрация по приоритету
- Ротация логов
- Удаленная отправка логов

#### Конфигурация:
```bash
# Файл конфигурации
/etc/rsyslog.conf

# Директория с логами
/var/log/

# Основные логи:
/var/log/syslog      # Системные события
/var/log/auth.log    # Аутентификация
/var/log/kern.log    # Ядро (iptables)
```

### 2. Fail2ban

**Fail2ban** - система автоматической защиты, которая анализирует логи и блокирует IP-адреса при обнаружении подозрительной активности.

#### Принцип работы:
1. Мониторит логи служб (SSH, RDP, и т.д.)
2. Обнаруживает неудачные попытки входа
3. Автоматически блокирует IP через iptables
4. Разблокирует через заданное время

#### Установка:
```bash
# Установка
sudo apt update
sudo apt install fail2ban -y

# Запуск и автозагрузка
sudo systemctl start fail2ban
sudo systemctl enable fail2ban
```

#### Конфигурация:
```bash
# Основной конфиг
/etc/fail2ban/jail.conf

# Локальные настройки (создать)
/etc/fail2ban/jail.local
```

### 3. Мониторинг системы

#### Инструменты:
- **htop** - интерактивный монитор процессов
- **iotop** - мониторинг дисковой активности
- **nethogs** - мониторинг сетевой активности
- **vnstat** - статистика сетевого трафика

---

## 📋 Задачи этапа

### 2.1 Настройка логирования атак

#### Что нужно сделать:
- [ ] Добавить правила логирования в iptables
- [ ] Настроить логирование заблокированных пакетов
- [ ] Создать скрипт анализа логов
- [ ] Настроить ротацию логов

#### Правила iptables для логирования:
```bash
# Логирование DROP пакетов
sudo iptables -A INPUT -j LOG --log-prefix "FIREWALL-DROP: " --log-level 4
sudo iptables -A INPUT -j DROP

# Логирование сканирования портов (NULL scan)
sudo iptables -A INPUT -p tcp --tcp-flags ALL NONE -j LOG --log-prefix "PORT-SCAN-NULL: "

# Логирование XMAS scan
sudo iptables -A INPUT -p tcp --tcp-flags ALL ALL -j LOG --log-prefix "PORT-SCAN-XMAS: "

# Логирование SYN flood
sudo iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j LOG --log-prefix "SYN-FLOOD: "

# Логирование INVALID пакетов
sudo iptables -A INPUT -m state --state INVALID -j LOG --log-prefix "INVALID-PACKET: "

# Сохранить правила
sudo iptables-save > /etc/iptables/rules.v4
```

#### Скрипт анализа логов:
```bash
#!/bin/bash
# scripts/analyze-firewall-logs.sh

echo "=== Анализ логов firewall ==="
echo ""

echo "Заблокированные пакеты (последние 20):"
sudo grep "FIREWALL-DROP" /var/log/kern.log | tail -20

echo ""
echo "Попытки сканирования портов:"
sudo grep "PORT-SCAN" /var/log/kern.log | tail -10

echo ""
echo "SYN flood атаки:"
sudo grep "SYN-FLOOD" /var/log/kern.log | tail -10

echo ""
echo "Статистика по IP адресам:"
sudo grep "FIREWALL-DROP" /var/log/kern.log | awk '{print $11}' | sort | uniq -c | sort -rn | head -10
```

#### Ротация логов:
```bash
# Создать конфиг ротации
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
```

### 2.2 Установка и настройка Fail2ban

#### Установка:
```bash
sudo apt update
sudo apt install fail2ban -y
```

#### Конфигурация для SSH:
```bash
# Создать локальный конфиг
sudo nano /etc/fail2ban/jail.local

# Содержимое:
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

#### Конфигурация для RDP (xrdp):
```bash
# Создать фильтр для xrdp
sudo nano /etc/fail2ban/filter.d/xrdp.conf

# Содержимое:
[Definition]
failregex = .*Failed login attempt from <HOST>.*
ignoreregex =

# Добавить в jail.local:
[xrdp]
enabled = true
port = 3389
filter = xrdp
logpath = /var/log/xrdp.log
maxretry = 3
bantime = 3600
```

#### Управление Fail2ban:
```bash
# Статус
sudo fail2ban-client status

# Статус конкретной jail
sudo fail2ban-client status sshd

# Разблокировать IP
sudo fail2ban-client set sshd unbanip 192.168.1.100

# Перезагрузка
sudo systemctl restart fail2ban
```

### 2.3 Мониторинг системы

#### Улучшение скрипта stats.sh:
```bash
#!/bin/bash
# monitoring/stats.sh - улучшенная версия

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
vnstat -d
echo ""

# Firewall статистика
echo "=== Firewall статистика ==="
sudo iptables -L -n -v | head -20
echo ""

# VPN подключения
echo "=== WireGuard подключения ==="
sudo wg show
echo ""

# Fail2ban статистика
echo "=== Fail2ban статистика ==="
sudo fail2ban-client status
echo ""

# Последние атаки
echo "=== Последние заблокированные IP ==="
sudo grep "FIREWALL-DROP" /var/log/kern.log | tail -10 | awk '{print $11}' | sort | uniq -c
echo ""

echo "======================================"
echo "Отчет сгенерирован: $(date)"
echo "======================================"
```

#### Автоматическая генерация отчетов:
```bash
# Создать скрипт генерации отчета
sudo nano /usr/local/bin/generate-report.sh

#!/bin/bash
REPORT_DIR="/var/reports"
REPORT_FILE="$REPORT_DIR/report-$(date +%Y%m%d-%H%M%S).txt"

mkdir -p $REPORT_DIR
/path/to/monitoring/stats.sh > $REPORT_FILE

# Добавить в cron (каждый день в 23:00)
sudo crontab -e
0 23 * * * /usr/local/bin/generate-report.sh
```

---

## 📊 Сбор статистики для диплома

### Данные для сбора:
1. **Количество заблокированных пакетов**
2. **Типы атак** (сканирование портов, flood, и т.д.)
3. **IP адреса атакующих**
4. **Статистика VPN подключений**
5. **Производительность системы**

### Скрипт сбора статистики:
```bash
#!/bin/bash
# scripts/collect-statistics.sh

OUTPUT_FILE="docs/statistics/stats-$(date +%Y%m%d).md"

cat > $OUTPUT_FILE << EOF
# Статистика безопасности

**Дата:** $(date)

## Firewall статистика

### Заблокированные пакеты:
\`\`\`
$(sudo iptables -L -n -v | grep DROP)
\`\`\`

### Топ-10 атакующих IP:
\`\`\`
$(sudo grep "FIREWALL-DROP" /var/log/kern.log | awk '{print $11}' | sort | uniq -c | sort -rn | head -10)
\`\`\`

## Fail2ban статистика

\`\`\`
$(sudo fail2ban-client status)
\`\`\`

## VPN статистика

\`\`\`
$(sudo wg show)
\`\`\`

## Системная нагрузка

\`\`\`
$(uptime)
$(free -h)
\`\`\`
EOF

echo "Статистика сохранена в $OUTPUT_FILE"
```

---

## 🧪 Тестирование

### Проверка логирования:
```bash
# Просмотр логов в реальном времени
sudo tail -f /var/log/kern.log | grep FIREWALL

# Тест с другого компьютера
nmap -sS your-server-ip
```

### Проверка Fail2ban:
```bash
# Попытка неудачного входа по SSH (3 раза)
ssh wrong-user@your-server-ip

# Проверка блокировки
sudo fail2ban-client status sshd
```

---

## 📁 Связанные файлы

- `monitoring/stats.sh` - скрипт мониторинга
- `scripts/analyze-firewall-logs.sh` - анализ логов
- `scripts/collect-statistics.sh` - сбор статистики
- `/etc/fail2ban/jail.local` - конфигурация Fail2ban
- `/var/log/kern.log` - логи firewall

---

## 📚 Документация

- [Fail2ban documentation](https://www.fail2ban.org/wiki/index.php/Main_Page)
- [rsyslog documentation](https://www.rsyslog.com/doc/)
- [iptables logging](https://www.frozentux.net/iptables-tutorial/iptables-tutorial.html#LOGTARGET)

---

## ✅ Критерии готовности

- [ ] Настроено логирование iptables
- [ ] Установлен и настроен Fail2ban
- [ ] Создан скрипт анализа логов
- [ ] Настроена ротация логов
- [ ] Улучшен скрипт мониторинга
- [ ] Настроен автоматический сбор статистики
- [ ] Проведено тестирование

---

**Предыдущий этап:** [01-FIREWALL-IPTABLES.md](./01-FIREWALL-IPTABLES.md)  
**Следующий этап:** [03-SECURITY-TESTING.md](./03-SECURITY-TESTING.md)
