# 🔐 VPN Firewall Server - Дипломный проект

## 📋 Описание проекта

Система межсетевого экранирования с VPN на базе **Ubuntu 24.04 LTS** и **WireGuard**.

Проект включает полную настройку firewall с защитой от атак, VPN сервер для безопасного удаленного доступа, и подробную документацию.

---

## 🖥️ Информация о сервере

- **Платформа:** Yandex Cloud
- **ОС:** Ubuntu 24.04 LTS
- **Внешний IP:** 94.131.92.101
- **Внутренний IP:** 10.128.0.19/24
- **VPN подсеть:** 10.9.0.0/24
- **VPN протокол:** WireGuard
- **Порт VPN:** 51820/UDP

---

## 🎯 Реализованные компоненты

### ✅ Firewall (iptables)
- Политика DROP по умолчанию
- Stateful inspection (connection tracking)
- Защита от сканирования портов
- Защита от DDoS атак
- Rate limiting для ICMP
- NAT/Masquerading для локальной сети

### ✅ VPN (WireGuard)
- Современное шифрование (ChaCha20-Poly1305)
- Аутентификация криптографическими ключами
- Автоматическое переподключение
- Поддержка всех платформ (Windows, Linux, macOS, Android, iOS)
- В 3-5 раз быстрее OpenVPN

### ✅ Безопасность
- SSH доступ только по ключам
- Блокировка фрагментированных пакетов
- Фильтрация INVALID пакетов
- Защита от XMAS/NULL scan
- Изоляция сетей

---

## 📁 Структура проекта

```
.
├── README.md                                   # Этот файл
│
├── 📖 docs/                                    # Документация
│   ├── wireguard/                              # WireGuard документация
│   │   ├── WIREGUARD_DEPLOYMENT_GUIDE.md      # Руководство по развертыванию
│   │   ├── WIREGUARD_ADMIN_MANAGEMENT.md      # Руководство администратора
│   │   ├── VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md  # Инструкция для Windows
│   │   └── WIREGUARD_MIGRATION_SUMMARY.md     # Сводка миграции
│   │
│   ├── openvpn/                                # OpenVPN документация (архив)
│   │   ├── DEPLOYMENT_GUIDE.md                # Старое руководство
│   │   ├── ADMIN_CLIENT_MANAGEMENT.md         # Управление клиентами
│   │   └── VPN_WINDOWS_CLIENT_SETUP.md        # Инструкция для Windows
│   │
│   └── guides/                                 # Общие руководства
│       ├── ARCHITECTURE.md                     # Архитектура системы
│       ├── ROADMAP.md                          # План развития
│       ├── TESTING_CHECKLIST.md               # Чеклист тестирования
│       ├── PROJECT_AUDIT.md                    # Аудит проекта
│       └── ДЛЯ_ДРУГА.md                        # Простое объяснение
│
├── ⚙️ config-server/                           # Конфигурации сервера
│   ├── 01-system-info.conf                    # Информация о системе
│   ├── 02-wireguard-server.conf               # Конфигурация WireGuard
│   ├── 03-iptables-firewall-wireguard.conf    # Правила firewall
│   ├── 04-sysctl-kernel.conf                  # Параметры ядра
│   ├── 05-network-interfaces.conf             # Сетевые интерфейсы
│   ├── 06-ssh-server.conf                     # Конфигурация SSH
│   ├── 07-dns-hosts.conf                      # DNS настройки
│   ├── 08-services-status.conf                # Статус сервисов
│   ├── 09-firewall-statistics.conf            # Статистика firewall
│   └── README.md                               # Описание конфигураций
│
├── 👥 wireguard-clients/                       # Клиентские конфигурации
│   ├── client1.conf                            # Шаблон клиента 1
│   ├── client2.conf                            # Шаблон клиента 2
│   ├── client3.conf                            # Шаблон клиента 3
│   └── create-client.sh                        # Скрипт создания клиентов
│
├── 🛠️ monitoring/                              # Мониторинг и статистика
│   └── stats.sh                                # Скрипт сбора статистики
│
├── 🔧 scripts/                                 # Вспомогательные скрипты
│   ├── setup-rdp.ps1                           # Настройка RDP
│   └── upload-to-github.ps1                    # Загрузка на GitHub
│
├── 🔑 keys/                                    # SSH ключи
│   ├── ssh-key-1775144646793                   # Приватный ключ
│   └── ssh-key-1775144646793.pub               # Публичный ключ
│
├── 📦 client-configs/                          # Клиентские конфиги (архив)
│   ├── client1.ovpn                            # OpenVPN конфиг 1
│   ├── ivanov_a.ovpn                           # OpenVPN конфиг 2
│   └── oralbayev_b.ovpn                        # OpenVPN конфиг 3
│
└── 📸 images/                                  # Скриншоты (35 файлов)
    ├── image-1.png
    ├── image-2.png
    └── ...
```

---

## 🚀 Быстрый старт

### Для администратора

1. **Подключитесь к серверу:**
```bash
ssh -i ssh-key ali@94.131.92.101
```

2. **Проверьте статус WireGuard:**
```bash
sudo systemctl status wg-quick@wg0
sudo wg show
```

3. **Создайте нового клиента:**
```bash
cd ~/wireguard-clients
./create-client.sh имя_клиента
```

4. **Добавьте клиента в конфигурацию:**
```bash
sudo nano /etc/wireguard/wg0.conf
# Добавьте секцию [Peer] из вывода скрипта
sudo systemctl restart wg-quick@wg0
```

### Для пользователя (Windows)

1. Скачайте WireGuard: https://www.wireguard.com/install/
2. Получите файл конфигурации от администратора (например, `client1.conf`)
3. Импортируйте файл в WireGuard
4. Нажмите "Activate"
5. Готово! Вы подключены к VPN

**Подробная инструкция:** [VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md](VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md)

---

## 📚 Документация

### Основные руководства

| Документ | Описание | Для кого |
|----------|----------|----------|
| [docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md](docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md) | Полное руководство по развертыванию | Администратор |
| [docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md](docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md) | Управление сервером и клиентами | Администратор |
| [docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md](docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md) | Инструкция по подключению | Пользователь |
| [docs/guides/ARCHITECTURE.md](docs/guides/ARCHITECTURE.md) | Архитектура системы | Все |
| [docs/wireguard/WIREGUARD_MIGRATION_SUMMARY.md](docs/wireguard/WIREGUARD_MIGRATION_SUMMARY.md) | Сводка миграции с OpenVPN | Администратор |
| [docs/guides/ДЛЯ_ДРУГА.md](docs/guides/ДЛЯ_ДРУГА.md) | Простое объяснение проекта | Все |

### Конфигурации

Все конфигурационные файлы сервера находятся в папке [config-server/](config-server/)

---

## 🔧 Основные команды

### Управление WireGuard

```bash
# Запустить
sudo systemctl start wg-quick@wg0

# Остановить
sudo systemctl stop wg-quick@wg0

# Перезапустить
sudo systemctl restart wg-quick@wg0

# Статус
sudo systemctl status wg-quick@wg0

# Информация о подключениях
sudo wg show
```

### Управление Firewall

```bash
# Просмотр правил
sudo iptables -L -v -n

# Просмотр NAT
sudo iptables -t nat -L -v -n

# Сохранить правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

### Мониторинг

```bash
# Логи WireGuard
sudo journalctl -u wg-quick@wg0 -f

# Подключенные клиенты
sudo wg show wg0

# Трафик по клиентам
sudo wg show wg0 transfer

# Сетевые интерфейсы
ip addr show
```

---

## 🛡️ Безопасность

### Реализованная защита

✅ Firewall с политикой DROP по умолчанию  
✅ Stateful inspection (conntrack)  
✅ Защита от сканирования портов  
✅ Rate limiting для ICMP (защита от ping flood)  
✅ Блокировка фрагментированных пакетов  
✅ Фильтрация INVALID пакетов  
✅ SSH только по ключам (отключен вход по паролю)  
✅ VPN с современным шифрованием  
✅ Pre-shared keys для дополнительной защиты  

### Заблокированные атаки

- Port scanning (XMAS, NULL, FIN scans)
- Фрагментированные пакеты
- INVALID пакеты
- ICMP flood
- Spoofing атаки

**Результат:** 267,791+ заблокированных пакетов

---

## 📊 Статистика

### Производительность WireGuard

- **Скорость:** В 3-5 раз быстрее OpenVPN
- **Latency:** <1ms дополнительной задержки
- **CPU:** ~10% от нагрузки OpenVPN
- **Память:** ~50MB (против 100-150MB у OpenVPN)
- **Код:** 4,000 строк (против 400,000 у OpenVPN)

### Криптография

- **Шифрование:** ChaCha20
- **Аутентификация:** Poly1305
- **Обмен ключами:** Curve25519 (ECDH)
- **Хеширование:** BLAKE2s

---

## 🌐 Поддерживаемые платформы

| Платформа | Поддержка | Установка |
|-----------|-----------|-----------|
| **Windows** | ✅ | [Скачать](https://www.wireguard.com/install/) |
| **Linux** | ✅ | `sudo apt install wireguard` |
| **macOS** | ✅ | [App Store](https://apps.apple.com/us/app/wireguard/id1451685025) |
| **Android** | ✅ | [Google Play](https://play.google.com/store/apps/details?id=com.wireguard.android) |
| **iOS** | ✅ | [App Store](https://apps.apple.com/us/app/wireguard/id1441195209) |

---

## 🔄 Резервное копирование

### Создание бэкапа

```bash
# Создать директорию
mkdir -p ~/wireguard-backups

# Резервная копия
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
sudo cp /etc/wireguard/wg0.conf ~/wireguard-backups/wg0.conf.$TIMESTAMP
sudo cp /etc/wireguard/server_private.key ~/wireguard-backups/server_private.key.$TIMESTAMP
tar -czf ~/wireguard-backups/clients.$TIMESTAMP.tar.gz ~/wireguard-clients/
sudo iptables-save > ~/wireguard-backups/iptables.$TIMESTAMP.txt
```

### Восстановление

```bash
sudo systemctl stop wg-quick@wg0
sudo cp ~/wireguard-backups/wg0.conf.TIMESTAMP /etc/wireguard/wg0.conf
sudo chmod 600 /etc/wireguard/wg0.conf
sudo systemctl start wg-quick@wg0
```

---

## 🐛 Устранение неполадок

### WireGuard не запускается

```bash
# Проверить логи
sudo journalctl -u wg-quick@wg0 -n 50

# Проверить конфигурацию
sudo wg-quick up wg0

# Проверить права
ls -la /etc/wireguard/
```

### Клиент не подключается

```bash
# Проверить порт
sudo netstat -tulpn | grep 51820

# Проверить firewall
sudo iptables -L -v -n | grep 51820

# Проверить логи
sudo journalctl -u wg-quick@wg0 -f
```

### Нет интернета через VPN

```bash
# Проверить IP forwarding
cat /proc/sys/net/ipv4/ip_forward  # Должно быть: 1

# Проверить NAT
sudo iptables -t nat -L POSTROUTING -v -n

# Ping клиента
ping 10.9.0.X
```

**Подробнее:** [WIREGUARD_ADMIN_MANAGEMENT.md](WIREGUARD_ADMIN_MANAGEMENT.md#устранение-неполадок)

---

## 📞 Контакты

**Администратор:** ali  
**Сервер:** 94.131.92.101  
**SSH порт:** 22  
**VPN порт:** 51820 (UDP)  

---

## 📝 Лицензия

Этот проект создан в рамках дипломной работы.

---

## 🙏 Благодарности

- **WireGuard** - за отличный VPN протокол
- **Yandex Cloud** - за предоставление инфраструктуры
- **Ubuntu** - за стабильную операционную систему

---

## 📅 История версий

### v1.0 (17 апреля 2026)
- ✅ Миграция с OpenVPN на WireGuard
- ✅ Настройка firewall (iptables)
- ✅ Создание документации
- ✅ Создание клиентских конфигураций
- ✅ Тестирование и развертывание

---

**Дата создания:** 17 апреля 2026  
**Версия:** 1.0  
**Статус:** Продакшен ✅
