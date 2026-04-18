# Техническая документация

**Проект:** Разработка и внедрение системы защиты сервера  
**Дата:** 19 апреля 2026  
**Версия:** 3.0

---

## 1. Введение

### 1.1 Цели и задачи проекта

**Цель:** Разработка и внедрение комплексной системы защиты сервера с использованием межсетевого экрана и VPN технологий для обеспечения безопасного удаленного доступа.

**Задачи:**
1. Настройка межсетевого экрана (iptables) для защиты от несанкционированного доступа
2. Развертывание VPN сервера (WireGuard) для безопасного удаленного подключения
3. Настройка удаленного рабочего стола (XRDP) с доступом только через VPN
4. Реализация системы логирования и мониторинга атак
5. Тестирование безопасности и производительности системы
6. Создание документации и руководств

### 1.2 Актуальность темы

В современном мире киберугрозы постоянно растут. По данным исследований:
- Количество кибератак увеличивается на 30% ежегодно
- 43% атак направлены на малый и средний бизнес
- Средний ущерб от успешной атаки составляет $200,000

Необходимость защиты серверов и обеспечения безопасного удаленного доступа становится критически важной задачей для любой организации.

### 1.3 Область применения

Разработанная система может применяться:
- В корпоративных сетях для защиты серверов
- Для организации безопасного удаленного доступа сотрудников
- В образовательных учреждениях
- Для защиты домашних серверов и NAS
- В малом и среднем бизнесе

---

## 2. Архитектура системы

### 2.1 Общая схема

```
┌─────────────────────────────────────────────┐
│              ИНТЕРНЕТ                       │
│         (Потенциальные угрозы)              │
└────────────────┬────────────────────────────┘
                 │
                 │ SSH (22), WireGuard (51820)
                 │
┌────────────────▼────────────────────────────┐
│         УРОВЕНЬ 1: FIREWALL                 │
│           (iptables/Netfilter)              │
│  ┌──────────────────────────────────────┐   │
│  │ • Фильтрация портов                  │   │
│  │ • Защита от сканирования             │   │
│  │ • Rate limiting                      │   │
│  │ • Блокировка INVALID пакетов         │   │
│  │ • Логирование атак                   │   │
│  └──────────────────────────────────────┘   │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│      УРОВЕНЬ 2: VPN ШИФРОВАНИЕ              │
│           (WireGuard)                       │
│  ┌──────────────────────────────────────┐   │
│  │ • ChaCha20-Poly1305 шифрование       │   │
│  │ • Curve25519 обмен ключами           │   │
│  │ • VPN сеть: 10.8.0.0/24              │   │
│  │ • Туннелирование трафика             │   │
│  └──────────────────────────────────────┘   │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│    УРОВЕНЬ 3: КОНТРОЛЬ ДОСТУПА              │
│           (Fail2ban)                        │
│  ┌──────────────────────────────────────┐   │
│  │ • Анализ логов                       │   │
│  │ • Автоматическая блокировка          │   │
│  │ • Защита SSH, RDP                    │   │
│  └──────────────────────────────────────┘   │
└────────────────┬────────────────────────────┘
                 │
┌────────────────▼────────────────────────────┐
│      УРОВЕНЬ 4: ПРИЛОЖЕНИЯ                  │
│           (XRDP, Services)                  │
│  ┌──────────────────────────────────────┐   │
│  │ • Удаленный рабочий стол (RDP)       │   │
│  │ • Доступ только через VPN            │   │
│  │ • Аутентификация пользователей       │   │
│  └──────────────────────────────────────┘   │
└─────────────────────────────────────────────┘
```

### 2.2 Компоненты системы

| Компонент | Технология | Назначение |
|-----------|-----------|------------|
| Межсетевой экран | iptables/Netfilter | Фильтрация трафика, защита от атак |
| VPN сервер | WireGuard | Безопасное удаленное подключение |
| Удаленный рабочий стол | XRDP | Графический доступ к серверу |
| Система логирования | rsyslog | Запись событий безопасности |
| Автоматическая защита | Fail2ban | Блокировка атакующих IP |
| Мониторинг | Custom scripts | Отслеживание состояния системы |

### 2.3 Взаимодействие компонентов

1. **Входящий трафик** → Firewall проверяет и фильтрует
2. **Разрешенный трафик** → VPN шифрует соединение
3. **VPN туннель** → Предоставляет доступ к внутренним сервисам
4. **RDP сервис** → Доступен только через VPN
5. **Логирование** → Записывает все события
6. **Fail2ban** → Анализирует логи и блокирует атаки

---

## 3. Межсетевой экран (iptables)

### 3.1 Описание технологии

**iptables** - утилита для управления межсетевым экраном в Linux, работающая с фреймворком Netfilter на уровне ядра.

**Основные возможности:**
- Фильтрация пакетов по IP, портам, протоколам
- NAT (Network Address Translation)
- Защита от различных типов атак
- Логирование событий безопасности
- Rate limiting (ограничение скорости)

### 3.2 Реализованные правила

#### Базовая политика:
```bash
# Запретить все по умолчанию
iptables -P INPUT DROP
iptables -P FORWARD DROP
iptables -P OUTPUT ACCEPT
```

#### Разрешенные соединения:
```bash
# Loopback интерфейс
iptables -A INPUT -i lo -j ACCEPT

# Установленные соединения
iptables -A INPUT -m state --state ESTABLISHED,RELATED -j ACCEPT

# SSH (порт 22)
iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --set
iptables -A INPUT -p tcp --dport 22 -m state --state NEW -m recent --update --seconds 60 --hitcount 4 -j DROP
iptables -A INPUT -p tcp --dport 22 -j ACCEPT

# WireGuard VPN (порт 51820)
iptables -A INPUT -p udp --dport 51820 -j ACCEPT

# RDP через VPN (только из VPN сети)
iptables -A INPUT -p tcp -s 10.8.0.0/24 --dport 3389 -j ACCEPT
```

### 3.3 Защита от атак

#### Защита от сканирования портов:
```bash
# NULL scan
iptables -A INPUT -p tcp --tcp-flags ALL NONE -j LOG --log-prefix "PORT-SCAN-NULL: "
iptables -A INPUT -p tcp --tcp-flags ALL NONE -j DROP

# XMAS scan
iptables -A INPUT -p tcp --tcp-flags ALL ALL -j LOG --log-prefix "PORT-SCAN-XMAS: "
iptables -A INPUT -p tcp --tcp-flags ALL ALL -j DROP

# FIN scan
iptables -A INPUT -p tcp --tcp-flags FIN,ACK FIN -j LOG --log-prefix "PORT-SCAN-FIN: "
iptables -A INPUT -p tcp --tcp-flags FIN,ACK FIN -j DROP
```

#### Защита от flood атак:
```bash
# SYN flood
iptables -A INPUT -p tcp --syn -m limit --limit 1/s --limit-burst 3 -j ACCEPT
iptables -A INPUT -p tcp --syn -j LOG --log-prefix "SYN-FLOOD: "
iptables -A INPUT -p tcp --syn -j DROP

# ICMP flood
iptables -A INPUT -p icmp --icmp-type echo-request -m limit --limit 1/s -j ACCEPT
iptables -A INPUT -p icmp --icmp-type echo-request -j DROP
```

#### Блокировка INVALID пакетов:
```bash
iptables -A INPUT -m state --state INVALID -j LOG --log-prefix "INVALID-PACKET: "
iptables -A INPUT -m state --state INVALID -j DROP
```

### 3.4 Конфигурационные файлы

**Расположение:** `/etc/iptables/rules.v4`

**Автозагрузка:** через `netfilter-persistent`

```bash
# Сохранение правил
sudo iptables-save > /etc/iptables/rules.v4

# Восстановление правил
sudo iptables-restore < /etc/iptables/rules.v4

# Автозагрузка при старте
sudo systemctl enable netfilter-persistent
```

---

## 4. VPN сервер (WireGuard)

### 4.1 Описание технологии

**WireGuard** - современный VPN протокол, разработанный с акцентом на простоту, производительность и безопасность.

**Преимущества:**
- Высокая производительность (быстрее OpenVPN в 3-4 раза)
- Современная криптография (ChaCha20, Poly1305, Curve25519)
- Простота настройки (минимальная конфигурация)
- Меньше кода = меньше уязвимостей (~4000 строк против ~100000 у OpenVPN)
- Встроен в ядро Linux с версии 5.6

### 4.2 Архитектура VPN

```
Клиент (10.8.0.2)                    Сервер (10.8.0.1)
┌──────────────────┐                 ┌──────────────────┐
│  WireGuard       │                 │  WireGuard       │
│  Interface       │                 │  Interface       │
│  wg0             │                 │  wg0             │
│                  │                 │                  │
│  Private Key     │◄───────────────►│  Private Key     │
│  Public Key      │  Handshake     │  Public Key      │
│                  │  (Curve25519)  │                  │
└────────┬─────────┘                 └─────────┬────────┘
         │                                     │
         │  Encrypted Tunnel                  │
         │  (ChaCha20-Poly1305)               │
         │═════════════════════════════════════│
         │                                     │
         │  Plaintext Data                    │
         └─────────────────────────────────────┘
```

### 4.3 Настройка сервера

**Конфигурация:** `/etc/wireguard/wg0.conf`

```ini
[Interface]
Address = 10.8.0.1/24
ListenPort = 51820
PrivateKey = [SERVER_PRIVATE_KEY]

# Включить IP forwarding
PostUp = sysctl -w net.ipv4.ip_forward=1
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT
PostUp = iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE

PostDown = iptables -D FORWARD -i wg0 -j ACCEPT
PostDown = iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

# Клиент 1
[Peer]
PublicKey = [CLIENT1_PUBLIC_KEY]
AllowedIPs = 10.8.0.2/32

# Клиент 2
[Peer]
PublicKey = [CLIENT2_PUBLIC_KEY]
AllowedIPs = 10.8.0.3/32
```

### 4.4 Управление клиентами

**Создание нового клиента:**
```bash
# Генерация ключей
wg genkey | tee client_private.key | wg pubkey > client_public.key

# Создание конфигурации клиента
cat > client.conf << EOF
[Interface]
PrivateKey = [CLIENT_PRIVATE_KEY]
Address = 10.8.0.X/24
DNS = 8.8.8.8

[Peer]
PublicKey = [SERVER_PUBLIC_KEY]
Endpoint = SERVER_IP:51820
AllowedIPs = 0.0.0.0/0
PersistentKeepalive = 25
EOF
```

**Скрипт автоматизации:** `scripts/create-vpn-client.sh`

---

## 5. Удаленный рабочий стол (XRDP)

### 5.1 Описание технологии

**XRDP** - открытая реализация Microsoft RDP (Remote Desktop Protocol) для Linux систем.

**Возможности:**
- Графический удаленный доступ
- Поддержка Windows RDP клиентов
- Передача звука
- Перенаправление дисков
- Буфер обмена

### 5.2 Интеграция с VPN

**Принцип работы:**
1. Клиент подключается к VPN (получает IP 10.8.0.X)
2. Через VPN туннель подключается к RDP (10.8.0.1:3389)
3. Firewall разрешает RDP только из VPN сети
4. Без VPN доступ к RDP заблокирован

**Правило firewall:**
```bash
# Разрешить RDP только из VPN сети
iptables -A INPUT -p tcp -s 10.8.0.0/24 --dport 3389 -j ACCEPT

# Заблокировать RDP из интернета
iptables -A INPUT -p tcp --dport 3389 -j DROP
```

### 5.3 Настройка безопасности

**Конфигурация:** `/etc/xrdp/xrdp.ini`

```ini
[Globals]
# Использовать только безопасные методы шифрования
crypt_level=high
security_layer=negotiate

# Ограничить количество подключений
max_bpp=32
fork=true
```

---

## 6. Логирование и мониторинг

### 6.1 Система логирования

**rsyslog** - система логирования событий в Linux.

**Конфигурация логирования iptables:**
```bash
# Логирование в отдельный файл
# /etc/rsyslog.d/10-firewall.conf
:msg, contains, "FIREWALL" /var/log/firewall.log
& stop
```

**Типы логируемых событий:**
- Заблокированные пакеты (DROP)
- Попытки сканирования портов
- SYN flood атаки
- INVALID пакеты
- Подозрительная активность

### 6.2 Fail2ban

**Fail2ban** - система автоматической защиты от атак методом блокировки IP адресов.

**Принцип работы:**
1. Мониторит логи служб (SSH, RDP, и т.д.)
2. Обнаруживает неудачные попытки входа
3. Автоматически блокирует IP через iptables
4. Разблокирует через заданное время

**Конфигурация:** `/etc/fail2ban/jail.local`

```ini
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 3

[sshd]
enabled = true
port = 22
filter = sshd
logpath = /var/log/auth.log
maxretry = 3
```

### 6.3 Мониторинг системы

**Скрипты мониторинга:**
- `monitoring/stats.sh` - общая статистика
- `scripts/analyze-firewall-logs.sh` - анализ логов firewall
- `scripts/collect-statistics.sh` - сбор статистики для отчетов

**Метрики:**
- Системная нагрузка (CPU, RAM, Disk)
- Сетевая активность
- Количество заблокированных пакетов
- VPN подключения
- Fail2ban блокировки

### 6.4 Анализ логов

**Просмотр логов firewall:**
```bash
# Все заблокированные пакеты
sudo grep "FIREWALL-DROP" /var/log/kern.log

# Попытки сканирования
sudo grep "PORT-SCAN" /var/log/kern.log

# Топ атакующих IP
sudo grep "FIREWALL-DROP" /var/log/kern.log | \
  awk '{print $11}' | sort | uniq -c | sort -rn | head -10
```

---

## 7. Требования к системе

### 7.1 Аппаратные требования

**Минимальные:**
- CPU: 1 ядро, 1 GHz
- RAM: 512 MB
- Диск: 10 GB
- Сеть: 10 Mbps

**Рекомендуемые:**
- CPU: 2 ядра, 2 GHz
- RAM: 2 GB
- Диск: 20 GB SSD
- Сеть: 100 Mbps

### 7.2 Программные требования

**Операционная система:**
- Ubuntu 20.04 LTS или новее
- Debian 10 или новее
- Другие Linux дистрибутивы с ядром 5.6+

**Необходимое ПО:**
- iptables
- WireGuard
- XRDP
- rsyslog
- Fail2ban (опционально)

### 7.3 Сетевые требования

- Статический IP адрес (или DDNS)
- Открытые порты:
  - 22/tcp (SSH)
  - 51820/udp (WireGuard)
- Поддержка UDP протокола провайдером

---

## 8. Развертывание

### 8.1 Подготовка сервера

```bash
# Обновление системы
sudo apt update && sudo apt upgrade -y

# Установка необходимых пакетов
sudo apt install -y iptables iptables-persistent \
  wireguard wireguard-tools xrdp \
  rsyslog fail2ban
```

### 8.2 Установка компонентов

**Последовательность установки:**
1. Настройка firewall (iptables)
2. Установка WireGuard
3. Установка XRDP
4. Настройка логирования
5. Установка Fail2ban
6. Тестирование

### 8.3 Настройка системы

**Включение IP forwarding:**
```bash
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
sudo sysctl -p
```

**Автозагрузка служб:**
```bash
sudo systemctl enable netfilter-persistent
sudo systemctl enable wg-quick@wg0
sudo systemctl enable xrdp
sudo systemctl enable fail2ban
```

### 8.4 Проверка работоспособности

```bash
# Проверка firewall
sudo iptables -L -n -v

# Проверка WireGuard
sudo wg show

# Проверка XRDP
sudo systemctl status xrdp

# Проверка Fail2ban
sudo fail2ban-client status
```

---

## 9. Конфигурационные файлы

### 9.1 Список конфигураций

| Файл | Назначение |
|------|-----------|
| `/etc/iptables/rules.v4` | Правила firewall |
| `/etc/wireguard/wg0.conf` | Конфигурация WireGuard |
| `/etc/ssh/sshd_config` | Конфигурация SSH |
| `/etc/xrdp/xrdp.ini` | Конфигурация XRDP |
| `/etc/fail2ban/jail.local` | Конфигурация Fail2ban |
| `/etc/sysctl.conf` | Системные параметры ядра |

### 9.2 Резервное копирование

**Скрипт автоматического бэкапа:** `scripts/auto-backup.sh`

**Что копируется:**
- Правила iptables
- Конфигурация WireGuard
- Конфигурация SSH
- Конфигурация Fail2ban
- Системные настройки

**Расписание:** Ежедневно в 2:00 (через cron)

---

## 10. Заключение

Разработанная система обеспечивает:
- ✅ Защиту от несанкционированного доступа
- ✅ Безопасное удаленное подключение через VPN
- ✅ Защиту от различных типов атак
- ✅ Логирование и мониторинг безопасности
- ✅ Автоматическую защиту от атак
- ✅ Возможность безопасного удаленного управления

Система готова к промышленной эксплуатации и может быть адаптирована под различные требования.

---

**Дата:** 19 апреля 2026  
**Версия:** 3.0  
**Автор:** [Ваше имя]
