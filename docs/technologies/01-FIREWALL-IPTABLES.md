# 🛡️ Межсетевой экран (iptables)

**Этап:** 1 - Очистка и оптимизация  
**Приоритет:** Высокий  
**Время выполнения:** 1.5 часа

---

## 📖 Описание технологии

**iptables** — это утилита командной строки для настройки межсетевого экрана (firewall) в Linux. Она позволяет управлять правилами фильтрации пакетов на уровне ядра операционной системы через фреймворк Netfilter.

### Основные возможности:
- Фильтрация входящего и исходящего трафика
- NAT (Network Address Translation)
- Защита от сканирования портов
- Защита от DDoS атак
- Rate limiting (ограничение скорости)
- Логирование подозрительной активности

---

## 🎯 Цели использования в проекте

1. **Защита сервера** от несанкционированного доступа
2. **Фильтрация трафика** - разрешить только необходимые порты
3. **Защита от атак** - блокировка сканирования портов, flood атак
4. **Логирование** - запись всех попыток атак
5. **Rate limiting** - защита от перегрузки

---

## 🔧 Используемые компоненты

### Таблицы iptables:
- **filter** - основная таблица для фильтрации пакетов
- **nat** - для преобразования адресов (NAT)
- **mangle** - для модификации пакетов

### Цепочки (chains):
- **INPUT** - входящий трафик на сервер
- **OUTPUT** - исходящий трафик с сервера
- **FORWARD** - транзитный трафик (для VPN)
- **PREROUTING** - обработка до маршрутизации
- **POSTROUTING** - обработка после маршрутизации

### Действия (targets):
- **ACCEPT** - разрешить пакет
- **DROP** - отбросить пакет без уведомления
- **REJECT** - отклонить пакет с уведомлением
- **LOG** - записать в лог

---

## 📋 Задачи этапа

### 1.1 Очистка firewall правил

#### Что нужно сделать:
- [ ] Удалить правило для порта 1194 (старый OpenVPN)
- [ ] Удалить правило для порта 1195 (не используется)
- [ ] Удалить лишние правила для порта 443
- [ ] Сохранить очищенные правила
- [ ] Обновить документацию firewall

#### Команды:
```bash
# Посмотреть текущие правила с номерами строк
sudo iptables -L INPUT -n -v --line-numbers

# Удалить правило по номеру (например, строка 5)
sudo iptables -D INPUT 5

# Сохранить изменения
sudo iptables-save > /etc/iptables/rules.v4
# или
sudo netfilter-persistent save
```

### 1.2 Оптимизация конфигураций

#### Что нужно сделать:
- [ ] Проверить все конфигурационные файлы
- [ ] Удалить неиспользуемые параметры
- [ ] Добавить комментарии к важным настройкам

---

## 🔐 Правила безопасности

### Базовая политика:
```bash
# Запретить все по умолчанию
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT
```

### Разрешенные порты:
```bash
# SSH (порт 22)
iptables -A INPUT -p tcp --dport 22 -m state --state NEW,ESTABLISHED -j ACCEPT

# WireGuard VPN (порт 51820)
iptables -A INPUT -p udp --dport 51820 -j ACCEPT

# RDP через VPN (порт 3389) - только из VPN сети
iptables -A INPUT -p tcp -s 10.8.0.0/24 --dport 3389 -j ACCEPT
```

### Защита от атак:
```bash
# Защита от сканирования портов
iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP
iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP

# Защита от SYN flood
iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j ACCEPT

# Защита от ICMP flood
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT

# Блокировка INVALID пакетов
iptables -A INPUT -m state --state INVALID -j DROP
```

---

## 📊 Мониторинг и логирование

### Логирование заблокированных пакетов:
```bash
# Логирование DROP пакетов
iptables -A INPUT -j LOG --log-prefix "FIREWALL-DROP: " --log-level 4
iptables -A INPUT -j DROP

# Логирование сканирования портов
iptables -A INPUT -p tcp --tcp-flags ALL NONE -j LOG --log-prefix "PORT-SCAN-NULL: "
```

### Просмотр логов:
```bash
# Просмотр логов firewall
sudo tail -f /var/log/syslog | grep FIREWALL

# Статистика правил
sudo iptables -L -n -v
```

---

## 🧪 Тестирование

### Проверка правил:
```bash
# Список всех правил
sudo iptables -L -n -v

# Проверка конкретной цепочки
sudo iptables -L INPUT -n -v --line-numbers

# Счетчики пакетов
sudo iptables -L -n -v -x
```

### Тестирование с другого компьютера:
```bash
# Сканирование портов
nmap -sS 94.131.92.101

# Проверка конкретного порта
nc -zv 94.131.92.101 22

# Тестирование flood
ping -f 94.131.92.101
```

---

## 📁 Связанные файлы

- `config-server/03-iptables-firewall-wireguard.conf` - текущие правила
- `config-server/03-iptables-firewall.conf` - базовые правила
- `scripts/backup-firewall-config.sh` - скрипт резервного копирования
- `scripts/check-firewall-status.sh` - проверка статуса

---

## 📚 Документация и ресурсы

### Официальная документация:
- [iptables man page](https://linux.die.net/man/8/iptables)
- [Netfilter documentation](https://www.netfilter.org/documentation/)

### Полезные руководства:
- [DigitalOcean: iptables Essentials](https://www.digitalocean.com/community/tutorials/iptables-essentials-common-firewall-rules-and-commands)
- [Ubuntu iptables HowTo](https://help.ubuntu.com/community/IptablesHowTo)

### Инструменты:
- `iptables` - основная утилита
- `iptables-save` - сохранение правил
- `iptables-restore` - восстановление правил
- `netfilter-persistent` - автозагрузка правил

---

## ✅ Критерии готовности

- [ ] Удалены все неиспользуемые правила
- [ ] Правила оптимизированы и прокомментированы
- [ ] Настроено логирование атак
- [ ] Правила сохранены и применяются при загрузке
- [ ] Документация обновлена
- [ ] Проведено тестирование

---

**Следующий этап:** [02-LOGGING-MONITORING.md](./02-LOGGING-MONITORING.md)
