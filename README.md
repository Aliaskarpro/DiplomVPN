# 🔐 VPN Firewall Server + Remote Desktop - Дипломный проект

## 📋 Описание проекта

Система межсетевого экранирования с VPN на базе **Ubuntu 24.04 LTS**, **WireGuard** и **удаленным рабочим столом (RDP/XRDP)**.

Проект включает полную настройку firewall с защитой от атак, VPN сервер для безопасного удаленного доступа, удаленный рабочий стол с графическим интерфейсом, и подробную документацию.

**Последнее обновление:** 19 апреля 2026  
**Версия:** 2.0

---

## 🖥️ Информация о сервере

- **Платформа:** Yandex Cloud
- **ОС:** Ubuntu 24.04 LTS
- **Внешний IP:** 94.131.92.101
- **Внутренний IP:** 10.128.0.19/24
- **VPN подсеть:** 10.9.0.0/24
- **VPN протокол:** WireGuard
- **Порт VPN:** 51820/UDP
- **RDP порт:** 3389/TCP (только через VPN)
- **Графическая среда:** XFCE4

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
- Высокая производительность и низкая задержка
- 3 активных клиента (client1, client2, client3)

### ✅ Удаленный рабочий стол (RDP)
- XRDP сервер с графическим интерфейсом XFCE4
- Доступ только через VPN (безопасность)
- Подключение через внутренний IP: 10.128.0.19
- Пользователь ali настроен для доступа
- Firewall защищает от прямого доступа из интернета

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
├── README.md                                   # Главный файл документации
├── .gitignore                                  # Исключения Git
│
├── 📖 docs/                                    # Документация
│   ├── reports/                                # Отчеты и аудиты
│   │   ├── FINAL_AUDIT_REPORT.md              # Финальный аудит
│   │   ├── FULL_COMPLETION_REPORT.md          # Полный отчет
│   │   ├── PROJECT_COMPLETION_SUMMARY.md      # Сводка завершения
│   │   ├── TEST_RESULTS.md                    # Результаты тестов
│   │   └── SERVER_WORK_COMPLETED.md           # Работы на сервере
│   │
│   ├── setup/                                  # Руководства по установке
│   │   ├── DEPLOYMENT_GUIDE.md                # Руководство развертывания
│   │   ├── DEPLOYMENT_SUCCESS_REPORT.md       # Отчет о развертывании
│   │   ├── PRESENTATION_GUIDE.md              # Руководство презентации
│   │   └── QUICK_START.md                     # Быстрый старт
│   │
│   ├── status/                                 # Файлы статуса
│   │   ├── ADMIN_PANEL_COMPLETE.md            # Админ-панель готова
│   │   ├── GRAFANA_COMPLETE_SETUP.md          # Grafana настроена
│   │   ├── INSTALLATION_SUCCESS.md            # Установка успешна
│   │   ├── PRESENTATION_READY.md              # Презентация готова
│   │   ├── WIREGUARD_READY.md                 # WireGuard готов
│   │   └── ... (другие статусы)
│   │
│   ├── wireguard/                              # WireGuard документация
│   │   ├── WIREGUARD_DEPLOYMENT_GUIDE.md      # Руководство развертывания
│   │   ├── WIREGUARD_ADMIN_MANAGEMENT.md      # Управление сервером
│   │   └── VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md  # Инструкция для Windows
│   │
│   ├── guides/                                 # Общие руководства
│   │   ├── ARCHITECTURE.md                    # Архитектура системы
│   │   ├── ROADMAP.md                         # План развития
│   │   ├── TESTING_CHECKLIST.md               # Чеклист тестирования
│   │   ├── QUICK_RDP_GUIDE.md                 # Быстрая инструкция RDP
│   │   └── ДЛЯ_ДРУГА.md                       # Простое объяснение
│   │
│   ├── diploma/                                # Дипломная работа
│   │   ├── TECHNICAL_DOCUMENTATION.md         # Техническая документация
│   │   ├── USER_GUIDE.md                      # Руководство пользователя
│   │   ├── ADMIN_GUIDE.md                     # Руководство администратора
│   │   └── SECURITY_REPORT.md                 # Отчет по безопасности
│   │
│   ├── PLAN.md                                 # План проекта
│   ├── SERVER_TASKS.md                         # Задачи сервера
│   ├── STRUCTURE.md                            # Структура проекта
│   └── CLEANUP_REPORT.md                       # Отчет об очистке
│
├── 🎨 admin-panel/                             # Административная панель
│   ├── index.html                              # Главная страница
│   ├── scripts/admin.js                        # JavaScript логика
│   ├── styles/admin.css                        # Стили
│   ├── api/server.py                           # API сервер
│   └── README.md                               # Документация панели
│
├── 🎬 presentation/                            # Веб-презентация
│   └── web-presentation/                       # Reveal.js презентация
│       ├── index.html                          # Слайды
│       └── styles/custom.css                   # Кастомные стили
│
├── ⚙️ config-server/                           # Конфигурации сервера
│   ├── 01-system-info.conf                    # Информация о системе
│   ├── 02-wireguard-server.conf               # Конфигурация WireGuard
│   ├── 03-iptables-firewall-wireguard.conf    # Правила firewall
│   ├── 04-sysctl-kernel.conf                  # Параметры ядра
│   └── README.md                               # Описание конфигураций
│
├── 👥 wireguard-clients/                       # Клиентские конфигурации
│   ├── client1.conf                            # Конфигурация клиента 1
│   ├── client2.conf                            # Конфигурация клиента 2
│   ├── client3.conf                            # Конфигурация клиента 3
│   └── create-client.sh                        # Скрипт создания клиентов
│
├── 📊 grafana-dashboards/                      # Дашборды Grafana
│   ├── system-monitoring.json                  # Системный мониторинг
│   ├── security-monitoring.json                # Мониторинг безопасности
│   ├── vpn-monitoring.json                     # Мониторинг VPN
│   └── README.md                               # Инструкции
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
└── 📸 images/                                  # Скриншоты (35+ файлов)
    ├── image-1.png
    ├── image-2.png
    └── ...
```

---

## 🚀 Быстрый старт

### Для администратора

1. **Подключитесь к серверу:**
```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
```

2. **Проверьте статус WireGuard:**
```bash
sudo systemctl status wg-quick@wg0
sudo wg show
```

3. **Проверьте статус XRDP:**
```bash
sudo systemctl status xrdp
```

4. **Создайте нового клиента:**
```bash
cd ~/wireguard-clients
./create-client.sh имя_клиента
```

### Для пользователя (Windows)

#### Шаг 1: Подключение к VPN

1. Скачайте WireGuard: https://www.wireguard.com/install/
2. Получите файл конфигурации от администратора (например, `client1-REAL.conf`)
3. Импортируйте файл в WireGuard
4. Нажмите "Activate"
5. Проверьте подключение: `ping 10.9.0.1`

#### Шаг 2: Подключение к удаленному рабочему столу

1. Убедитесь, что VPN активен
2. Откройте "Подключение к удаленному рабочему столу" (Win+R → mstsc)
3. Введите: `10.128.0.19`
4. Логин: `ali`
5. Пароль: `VpnPass2026!`

**Важно:** RDP работает только через внутренний IP (10.128.0.19). Внешний IP (94.131.92.101) заблокирован для RDP в целях безопасности.

**Подробные инструкции:**
- VPN: [docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md](docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md)
- RDP: [docs/guides/QUICK_RDP_GUIDE.md](docs/guides/QUICK_RDP_GUIDE.md)

---

## 📚 Документация

### Основные руководства

| Документ | Описание | Для кого |
|----------|----------|----------|
| [docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md](docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md) | Полное руководство по развертыванию | Администратор |
| [docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md](docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md) | Управление сервером и клиентами | Администратор |
| [docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md](docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md) | Инструкция по подключению к VPN | Пользователь |
| [docs/guides/QUICK_RDP_GUIDE.md](docs/guides/QUICK_RDP_GUIDE.md) | Быстрая инструкция по RDP | Пользователь |
| [docs/guides/WINDOWS_RDP_SETUP.md](docs/guides/WINDOWS_RDP_SETUP.md) | Подробная настройка RDP | Администратор |
| [docs/guides/RDP_VPN_ONLY_SETUP.md](docs/guides/RDP_VPN_ONLY_SETUP.md) | Настройка RDP только через VPN | Администратор |
| [docs/guides/ARCHITECTURE.md](docs/guides/ARCHITECTURE.md) | Архитектура системы | Все |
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

### Управление XRDP

```bash
# Запустить
sudo systemctl start xrdp

# Остановить
sudo systemctl stop xrdp

# Перезапустить
sudo systemctl restart xrdp

# Статус
sudo systemctl status xrdp

# Логи
sudo tail -50 /var/log/xrdp-sesman.log
```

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

- **Скорость:** Высокая пропускная способность
- **Latency:** <1ms дополнительной задержки
- **CPU:** Минимальная нагрузка
- **Память:** ~50MB
- **Код:** 4,000 строк кода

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

### v2.0 (19 апреля 2026)
- ✅ Добавлен удаленный рабочий стол (XRDP + XFCE4)
- ✅ Настроена безопасность RDP (доступ только через VPN)
- ✅ Обновлена документация
- ✅ Проверена синхронность с сервером
- ✅ Добавлены инструкции по RDP

### v1.0 (17 апреля 2026)
- ✅ Развертывание WireGuard VPN
- ✅ Настройка firewall (iptables)
- ✅ Создание документации
- ✅ Создание клиентских конфигураций
- ✅ Тестирование и развертывание

---
Т
**Дата создания:** 17 апреля 2026  
**Версия:** 1.0  
**Статус:** Продакшен ✅
