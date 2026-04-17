# 📁 Структура проекта

## Организация файлов

Проект организован в логичные папки для удобной навигации.

---

## 📂 Корневая директория

```
DiplomVPN/
├── README.md           # Главная страница проекта
├── STRUCTURE.md        # Этот файл (описание структуры)
├── .gitignore          # Игнорируемые файлы Git
│
├── docs/               # 📖 Вся документация
├── config-server/      # ⚙️ Конфигурации сервера
├── wireguard-clients/  # 👥 Клиентские конфигурации
├── monitoring/         # 🛠️ Мониторинг и статистика
├── scripts/            # 🔧 Вспомогательные скрипты
├── keys/               # 🔑 SSH ключи
├── client-configs/     # 📦 Архив старых конфигов
└── images/             # 📸 Скриншоты
```

---

## 📖 docs/ - Документация

### docs/wireguard/ - WireGuard документация (актуальная)

| Файл | Описание |
|------|----------|
| `WIREGUARD_DEPLOYMENT_GUIDE.md` | Полное руководство по развертыванию WireGuard |
| `WIREGUARD_ADMIN_MANAGEMENT.md` | Управление сервером и клиентами |
| `VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md` | Инструкция для пользователей Windows |
| `WIREGUARD_MIGRATION_SUMMARY.md` | Сводка миграции с OpenVPN на WireGuard |

### docs/openvpn/ - OpenVPN документация (архив)

| Файл | Описание |
|------|----------|
| `DEPLOYMENT_GUIDE.md` | Старое руководство по OpenVPN |
| `ADMIN_CLIENT_MANAGEMENT.md` | Управление OpenVPN клиентами |
| `VPN_WINDOWS_CLIENT_SETUP.md` | Инструкция для OpenVPN |
| `EXAMPLE_CLIENT_CREATION.md` | Примеры создания клиентов |

### docs/guides/ - Общие руководства

| Файл | Описание |
|------|----------|
| `ARCHITECTURE.md` | Архитектура системы |
| `ROADMAP.md` | План развития проекта |
| `TESTING_CHECKLIST.md` | Чеклист тестирования |
| `PROJECT_AUDIT.md` | Аудит проекта |
| `ДЛЯ_ДРУГА.md` | Простое объяснение для друга |
| `TROUBLESHOOTING.md` | Решение проблем |
| `INSTALLATION.md` | Инструкции по установке |

---

## ⚙️ config-server/ - Конфигурации сервера

Все конфигурационные файлы сервера Ubuntu.

| Файл | Описание |
|------|----------|
| `01-system-info.conf` | Информация о системе |
| `02-wireguard-server.conf` | Конфигурация WireGuard |
| `03-iptables-firewall-wireguard.conf` | Правила firewall |
| `04-sysctl-kernel.conf` | Параметры ядра Linux |
| `05-network-interfaces.conf` | Сетевые интерфейсы |
| `06-ssh-server.conf` | Конфигурация SSH |
| `07-dns-hosts.conf` | DNS настройки |
| `08-services-status.conf` | Статус сервисов |
| `09-firewall-statistics.conf` | Статистика firewall |
| `README.md` | Описание конфигураций |

---

## 👥 wireguard-clients/ - Клиентские конфигурации

Шаблоны и скрипты для создания клиентов WireGuard.

| Файл | Описание |
|------|----------|
| `client1.conf` | Шаблон конфигурации клиента 1 |
| `client2.conf` | Шаблон конфигурации клиента 2 |
| `client3.conf` | Шаблон конфигурации клиента 3 |
| `create-client.sh` | Скрипт автоматического создания клиентов |

---

## 🛠️ monitoring/ - Мониторинг

Скрипты для мониторинга и сбора статистики.

| Файл | Описание |
|------|----------|
| `stats.sh` | Скрипт сбора полной статистики системы |

**Использование:**
```bash
cd monitoring
chmod +x stats.sh
./stats.sh
# Сохранить в файл
./stats.sh > report_$(date +%Y%m%d).txt
```

---

## 🔧 scripts/ - Вспомогательные скрипты

PowerShell скрипты для автоматизации.

| Файл | Описание |
|------|----------|
| `setup-rdp.ps1` | Настройка RDP |
| `RDP_SETUP_COMMANDS.ps1` | Команды для RDP |
| `upload-to-github.ps1` | Загрузка на GitHub |

---

## 🔑 keys/ - SSH ключи

SSH ключи для доступа к серверу.

| Файл | Описание |
|------|----------|
| `ssh-key-1775144646793` | Приватный SSH ключ |
| `ssh-key-1775144646793.pub` | Публичный SSH ключ |

**⚠️ Важно:** Приватные ключи не должны попадать в публичный доступ!

---

## 📦 client-configs/ - Архив конфигураций

Старые клиентские конфигурации OpenVPN (архив).

| Файл | Описание |
|------|----------|
| `client1.ovpn` | OpenVPN конфигурация клиента 1 |
| `ivanov_a.ovpn` | OpenVPN конфигурация для Иванова |
| `oralbayev_b.ovpn` | OpenVPN конфигурация для Оралбаева |

---

## 📸 images/ - Скриншоты

Скриншоты для документации (35 файлов).

```
images/
├── image-1.png
├── image-2.png
├── ...
└── image-35.png
```

---

## 🎯 Быстрая навигация

### Для администратора:
1. Начните с [README.md](../README.md)
2. Изучите [docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md](docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md)
3. Используйте [docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md](docs/wireguard/WIREGUARD_ADMIN_MANAGEMENT.md)
4. Проверьте [config-server/](config-server/)

### Для пользователя:
1. Прочитайте [docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md](docs/wireguard/VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md)
2. Получите конфигурацию от администратора
3. Подключитесь!

### Для друга:
1. Откройте [docs/guides/ДЛЯ_ДРУГА.md](docs/guides/ДЛЯ_ДРУГА.md)
2. Узнайте что это за проект
3. Попробуйте подключиться!

---

## 📊 Статистика проекта

- **Всего файлов:** ~100
- **Документация:** 25+ файлов
- **Конфигурации:** 9 файлов
- **Скрипты:** 4 файла
- **Скриншоты:** 35 изображений
- **Клиентские конфиги:** 6 файлов

---

## 🔄 История изменений

### v1.1 (17 апреля 2026)
- ✅ Реорганизована структура проекта
- ✅ Файлы перемещены в логичные папки
- ✅ Очищен корень проекта
- ✅ Обновлена документация

### v1.0 (17 апреля 2026)
- ✅ Миграция с OpenVPN на WireGuard
- ✅ Создана полная документация
- ✅ Настроен firewall
- ✅ Загружено на GitHub

---

## 💡 Советы по навигации

### Поиск файлов

**Windows (PowerShell):**
```powershell
# Найти все .md файлы
Get-ChildItem -Recurse -Filter "*.md"

# Найти файл по имени
Get-ChildItem -Recurse -Filter "*wireguard*"

# Поиск текста в файлах
Select-String -Path "docs\**\*.md" -Pattern "WireGuard"
```

**Linux/macOS:**
```bash
# Найти все .md файлы
find . -name "*.md"

# Найти файл по имени
find . -name "*wireguard*"

# Поиск текста в файлах
grep -r "WireGuard" docs/
```

### Просмотр структуры

**Windows:**
```powershell
tree /F
```

**Linux/macOS:**
```bash
tree
# или
ls -R
```

---

## 📞 Нужна помощь?

- **Общие вопросы:** Смотрите [README.md](../README.md)
- **Установка:** [docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md](docs/wireguard/WIREGUARD_DEPLOYMENT_GUIDE.md)
- **Проблемы:** [docs/guides/TROUBLESHOOTING.md](docs/guides/TROUBLESHOOTING.md)
- **Архитектура:** [docs/guides/ARCHITECTURE.md](docs/guides/ARCHITECTURE.md)

---

**Дата обновления:** 17 апреля 2026  
**Версия:** 1.1  
**Статус:** Организовано ✅
