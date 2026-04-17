# Конфигурация сервера VPN/Firewall

## Описание

Эта папка содержит полную конфигурацию сервера межсетевого экранирования с VPN на базе Ubuntu 24.04 LTS.

## Информация о сервере

- **Hostname:** compute-vm-4-4-20-ssd-1775144711102
- **OS:** Ubuntu 24.04.4 LTS (Noble)
- **Kernel:** Linux 6.8.0-107-generic
- **Внешний IP:** 94.131.92.101
- **Внутренний IP:** 10.128.0.19/24
- **VPN сеть:** 10.9.0.0/24 (WireGuard)

## Структура файлов

### 01-system-info.conf
Общая информация о системе:
- Версия ОС и ядра
- Сетевые адреса
- Интерфейсы
- Маршрутизация

### 02-wireguard-server.conf
Конфигурация WireGuard сервера:
- Порт и протокол (51820/UDP)
- Криптографические ключи
- VPN подсеть (10.9.0.0/24)
- Шифрование (ChaCha20-Poly1305)
- Управление peers

### 03-iptables-firewall-wireguard.conf
Правила iptables firewall (с WireGuard):
- Политики по умолчанию (DROP)
- Правила INPUT/FORWARD/OUTPUT
- NAT и Masquerading для WireGuard
- Защита от атак
- Rate limiting

### 04-sysctl-kernel.conf
Параметры ядра Linux:
- IP forwarding
- TCP оптимизация
- Connection tracking
- Сетевая безопасность
- Защита от атак

### 05-network-interfaces.conf
Конфигурация сетевых интерфейсов:
- eth0 (физический)
- wg0 (WireGuard VPN интерфейс)
- lo (loopback)
- Таблица маршрутизации

### 06-ssh-server.conf
Конфигурация SSH сервера:
- Порт 22
- Аутентификация только по ключам
- Отключен вход по паролю
- Безопасность

### 07-dns-hosts.conf
DNS и hosts конфигурация:
- systemd-resolved
- DNS серверы (8.8.8.8, 8.8.4.4)
- Файл hosts
- DNS для WireGuard клиентов

### 08-services-status.conf
Статус всех системных сервисов:
- WireGuard (wg-quick@wg0)
- SSH
- Сетевые сервисы
- Системные сервисы
- Слушающие порты

### 09-firewall-statistics.conf
Статистика firewall и безопасности:
- Connection tracking
- Заблокированные пакеты
- VPN статистика
- Сетевая активность
- Рекомендации по мониторингу

## Использование

### Просмотр конфигураций
Все файлы можно открыть в любом текстовом редакторе:
```bash
cat config-server/01-system-info.conf
```

### Применение конфигураций на сервере

**ВНИМАНИЕ:** Эти файлы предназначены для документации. Для применения изменений на сервере используйте соответствующие команды.

#### WireGuard
```bash
sudo nano /etc/wireguard/wg0.conf
sudo systemctl restart wg-quick@wg0
sudo wg show
```

#### Firewall (iptables)
```bash
sudo iptables-restore < /etc/iptables/rules.v4
sudo iptables-save > /etc/iptables/rules.v4
```

#### Kernel параметры (sysctl)
```bash
sudo nano /etc/sysctl.conf
sudo sysctl -p
```

#### SSH
```bash
sudo nano /etc/ssh/sshd_config
sudo systemctl restart ssh
```

## Резервное копирование

Эти файлы являются резервной копией конфигурации сервера на дату: **17 апреля 2026**

### Создание архива
```bash
tar -czf server-config-backup-$(date +%Y%m%d).tar.gz config-server/ wireguard-clients/
```

### Восстановление
```bash
tar -xzf server-config-backup-YYYYMMDD.tar.gz
```

## Безопасность

### Уровень защиты: ВЫСОКИЙ

✅ Firewall активен (iptables)  
✅ Политика DROP по умолчанию  
✅ Stateful inspection (conntrack)  
✅ Защита от сканирования портов  
✅ Rate limiting для ICMP  
✅ SSH только по ключам  
✅ WireGuard VPN с шифрованием ChaCha20-Poly1305  
✅ IP forwarding включен  
✅ NAT/Masquerading работает  

### Заблокированные атаки
- Фрагментированные пакеты
- INVALID пакеты
- XMAS scan (все TCP флаги)
- NULL scan (нет TCP флагов)
- ICMP flood (rate limit)

**Результат:** 267,791 заблокированных пакетов

## Мониторинг

### Проверка firewall
```bash
sudo iptables -L -v -n
sudo iptables -t nat -L -v -n
```

### Проверка VPN
```bash
sudo systemctl status wg-quick@wg0
sudo wg show
sudo wg show wg0
```

### Проверка сети
```bash
ip addr show
ip route show
sudo netstat -tulpn
```

### Проверка логов
```bash
sudo tail -100 /var/log/auth.log
sudo journalctl -u wg-quick@wg0 -f
```

## Контакты

**Администратор:** ali  
**SSH доступ:** ssh -i ssh-key ali@94.131.92.101  
**Порт SSH:** 22  
**Порт VPN:** 51820 (UDP)  

## Дополнительная документация

Смотрите также:
- WIREGUARD_DEPLOYMENT_GUIDE.md - Полное руководство по развертыванию WireGuard
- WIREGUARD_ADMIN_MANAGEMENT.md - Управление WireGuard клиентами
- VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md - Инструкция для пользователей Windows
- ARCHITECTURE.md - Архитектура системы

---

**Дата создания:** 17 апреля 2026  
**Версия:** 1.0  
**Статус:** Продакшен
