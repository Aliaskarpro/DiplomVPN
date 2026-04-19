# 🎛️ VPN & RDP Admin Panel - Полная документация

**Дата создания:** 19 апреля 2026  
**Статус:** ✅ Готово к использованию  
**Версия:** 1.0.0

---

## 📋 Содержание

1. [Обзор](#обзор)
2. [Возможности](#возможности)
3. [Архитектура](#архитектура)
4. [Установка](#установка)
5. [Использование](#использование)
6. [API](#api)
7. [Интеграция с Grafana](#интеграция-с-grafana)
8. [Безопасность](#безопасность)
9. [Troubleshooting](#troubleshooting)

---

## 🎯 Обзор

Веб-админка для управления VPN (WireGuard) и удаленным рабочим столом (xRDP) с интеграцией Grafana для мониторинга в реальном времени.

### Технологии:
- **Frontend**: HTML5, CSS3, JavaScript (Vanilla)
- **Backend**: Python 3, Flask
- **Веб-сервер**: Nginx
- **Мониторинг**: Grafana + Prometheus
- **VPN**: WireGuard
- **RDP**: xRDP

### Структура проекта:
```
admin-panel/
├── index.html              # Главная страница
├── styles/
│   └── admin.css          # Стили
├── scripts/
│   └── admin.js           # JavaScript логика
├── api/
│   ├── server.py          # Flask API сервер
│   └── requirements.txt   # Python зависимости
├── install.sh             # Скрипт установки
├── README.md              # Полная документация
├── QUICK_START.md         # Быстрый старт
└── package.json           # NPM конфигурация
```

---

## ✨ Возможности

### 📊 Дашборд
- ✅ Статистика в реальном времени
- ✅ VPN подключения (количество активных клиентов)
- ✅ RDP сессии (активные подключения)
- ✅ Заблокированные атаки (Fail2ban + Firewall)
- ✅ Общее количество пользователей
- ✅ Встроенные Grafana дашборды
- ✅ Лог активности (последние события)
- ✅ Автообновление каждые 30 секунд

### 🔐 VPN Управление (WireGuard)
- ✅ Запуск/остановка/перезапуск сервера
- ✅ Просмотр статуса сервера (online/offline)
- ✅ Список всех VPN клиентов
- ✅ Добавление новых клиентов
- ✅ Удаление клиентов
- ✅ Информация о клиентах:
  - Имя клиента
  - IP адрес
  - Публичный ключ
  - Последний handshake
  - Трафик RX/TX
  - Статус (online/offline)
- ✅ Генерация конфигурации для клиента
- ✅ Мониторинг трафика в реальном времени

### 🖥️ RDP Управление (xRDP)
- ✅ Запуск/остановка/перезапуск сервера
- ✅ Просмотр статуса сервера
- ✅ Список активных RDP сессий
- ✅ Завершение сессий
- ✅ Информация о сессиях:
  - Пользователь
  - IP адрес
  - Время подключения
  - Длительность сессии
  - Статус
- ✅ Управление RDP пользователями
- ✅ Добавление/удаление пользователей
- ✅ Просмотр последнего входа

### 📈 Мониторинг
- ✅ Встроенные Grafana дашборды:
  - Мониторинг системы (CPU, RAM, Disk, Network)
  - Мониторинг безопасности (Fail2ban, Firewall)
  - Мониторинг VPN (трафик, подключения)
- ✅ Полноэкранный режим для графиков
- ✅ Настраиваемый интервал обновления
- ✅ Прямая ссылка на Grafana

### 🛡️ Безопасность
- ✅ Статистика Fail2ban:
  - Заблокированные IP (всего)
  - Активные баны
- ✅ Статистика Firewall:
  - Отброшенные пакеты
  - Активные правила
- ✅ Просмотр списка заблокированных IP
- ✅ Просмотр правил firewall
- ✅ Встроенный дашборд безопасности

### 👥 Управление пользователями
- ✅ Единый список всех пользователей
- ✅ Управление доступом к VPN
- ✅ Управление доступом к RDP
- ✅ Роли и права доступа
- ✅ Статус пользователей (активен/неактивен)
- ✅ Добавление/редактирование/удаление

### ⚙️ Настройки
- ✅ Настройки сервера (IP, порты)
- ✅ Настройки Grafana (URL)
- ✅ Настройки API (endpoint)
- ✅ Настройки уведомлений
- ✅ Email уведомления
- ✅ Уведомления о событиях

---

## 🏗️ Архитектура

### Frontend (Client-Side)
```
Browser
  ↓
index.html (UI)
  ↓
admin.js (Logic)
  ↓
API Calls (Fetch)
```

### Backend (Server-Side)
```
Nginx (Reverse Proxy)
  ↓
Flask API (Python)
  ↓
System Commands (subprocess)
  ↓
WireGuard / xRDP / iptables / fail2ban
```

### Мониторинг
```
Prometheus Exporters
  ↓
Prometheus (Metrics DB)
  ↓
Grafana (Visualization)
  ↓
Admin Panel (Embedded iframes)
```

### Поток данных:
1. **Пользователь** открывает админку в браузере
2. **Frontend** загружает данные через API
3. **API** выполняет команды на сервере
4. **Сервер** возвращает результаты
5. **Frontend** обновляет UI
6. **Grafana** отображает метрики в реальном времени

---

## 🚀 Установка

### Автоматическая установка (рекомендуется)

```bash
cd admin-panel
chmod +x install.sh
sudo ./install.sh
```

### Ручная установка

#### 1. Установить зависимости
```bash
sudo apt update && sudo apt upgrade -y
sudo apt install python3 python3-pip python3-venv nginx -y
```

#### 2. Создать виртуальное окружение
```bash
python3 -m venv venv
source venv/bin/activate
```

#### 3. Установить Python пакеты
```bash
cd api
pip install -r requirements.txt
cd ..
```

#### 4. Настроить права доступа
```bash
sudo nano /etc/sudoers.d/admin-panel
# Добавить содержимое из install.sh
sudo chmod 0440 /etc/sudoers.d/admin-panel
```

#### 5. Настроить Nginx
```bash
sudo nano /etc/nginx/sites-available/admin-panel
# Добавить конфигурацию из install.sh
sudo ln -s /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

#### 6. Создать systemd service
```bash
sudo nano /etc/systemd/system/admin-panel-api.service
# Добавить конфигурацию из install.sh
sudo systemctl daemon-reload
sudo systemctl enable admin-panel-api
sudo systemctl start admin-panel-api
```

#### 7. Настроить Grafana
```bash
sudo nano /etc/grafana/grafana.ini
# Включить anonymous access
sudo systemctl restart grafana-server
```

---

## 📱 Использование

### Доступ к админке

```
http://your-server-ip/
```

### Навигация

**Боковое меню:**
- 🏠 **Дашборд** - Общая статистика и Grafana дашборды
- 🔐 **VPN Управление** - Управление WireGuard клиентами
- 🖥️ **RDP Управление** - Управление xRDP сессиями
- 📊 **Мониторинг** - Полноэкранный Grafana
- 👥 **Пользователи** - Управление пользователями
- 🛡️ **Безопасность** - Fail2ban и Firewall статистика
- ⚙️ **Настройки** - Конфигурация системы

### Основные операции

#### Добавить VPN клиента:
1. Перейти в "VPN Управление"
2. Нажать кнопку "Добавить клиента"
3. Ввести имя клиента и IP адрес
4. Нажать "Создать"
5. Скопировать сгенерированную конфигурацию
6. Отправить конфигурацию клиенту

#### Управление VPN сервером:
1. Перейти в "VPN Управление"
2. В разделе "Статус сервера" использовать кнопки:
   - **Запустить** - запустить WireGuard
   - **Остановить** - остановить WireGuard
   - **Перезапустить** - перезапустить WireGuard

#### Просмотр активных RDP сессий:
1. Перейти в "RDP Управление"
2. В таблице "Активные RDP сессии" просмотреть:
   - Пользователя
   - IP адрес
   - Время подключения
   - Длительность
3. Нажать "Завершить сессию" для отключения

#### Мониторинг в реальном времени:
1. Перейти в "Мониторинг"
2. Выбрать интервал обновления (10s, 30s, 1m, 5m)
3. Просмотреть Grafana дашборды
4. Использовать кнопку "Развернуть" для полноэкранного режима
5. Нажать "Открыть Grafana" для перехода в Grafana

---

## 🔌 API

### Base URL
```
http://your-server-ip:5000/api
```

### Endpoints

#### Dashboard
```http
GET /api/dashboard
```
**Response:**
```json
{
  "vpnConnections": 4,
  "rdpSessions": 2,
  "blockedAttacks": 8247,
  "totalUsers": 12,
  "timestamp": "2026-04-19T10:30:00"
}
```

#### VPN Status
```http
GET /api/vpn/status
```
**Response:**
```json
{
  "status": "online",
  "service": "wg-quick@wg0"
}
```

#### VPN Clients
```http
GET /api/vpn/clients
```
**Response:**
```json
[
  {
    "name": "client1",
    "publicKey": "ABC123...XYZ",
    "ip": "10.0.0.2",
    "endpoint": "192.168.1.100:51820",
    "lastHandshake": "30 секунд назад",
    "rxTx": "1.2 GB / 850 MB",
    "status": "online"
  }
]
```

#### Add VPN Client
```http
POST /api/vpn/clients
Content-Type: application/json

{
  "name": "client1",
  "ip": "10.0.0.2",
  "email": "client@example.com"
}
```
**Response:**
```json
{
  "success": true,
  "message": "Client client1 added successfully",
  "publicKey": "ABC123...",
  "privateKey": "XYZ789..."
}
```

#### Delete VPN Client
```http
DELETE /api/vpn/clients/:publicKey
```

#### Control VPN
```http
POST /api/vpn/control/:action
```
Actions: `start`, `stop`, `restart`

#### RDP Status
```http
GET /api/rdp/status
```

#### RDP Sessions
```http
GET /api/rdp/sessions
```

#### RDP Users
```http
GET /api/rdp/users
```

#### Control RDP
```http
POST /api/rdp/control/:action
```
Actions: `start`, `stop`, `restart`

#### Security - Fail2ban
```http
GET /api/security/fail2ban
```

#### Security - Firewall
```http
GET /api/security/firewall
```

#### Health Check
```http
GET /api/health
```

---

## 📊 Интеграция с Grafana

### Настройка Grafana

1. **Включить anonymous access**:
```bash
sudo nano /etc/grafana/grafana.ini
```

Найти и изменить:
```ini
[auth.anonymous]
enabled = true
org_name = Main Org.
org_role = Viewer
```

2. **Перезапустить Grafana**:
```bash
sudo systemctl restart grafana-server
```

### Встраивание дашбордов

В `index.html` используются iframe:

```html
<iframe src="http://localhost:3000/d/system/monitoring-sistemy?orgId=1&refresh=30s&kiosk=tv" 
        frameborder="0"></iframe>
```

**Параметры URL:**
- `orgId=1` - ID организации
- `refresh=30s` - Интервал обновления
- `kiosk=tv` - Режим киоска (без меню)

### Получение ссылок на дашборды

1. Открыть дашборд в Grafana
2. Нажать Share → Link
3. Скопировать URL
4. Добавить параметры: `?orgId=1&refresh=30s&kiosk=tv`
5. Использовать в iframe

---

## 🔒 Безопасность

### Рекомендации по безопасности

#### 1. Использовать HTTPS

```bash
# Установить Certbot
sudo apt install certbot python3-certbot-nginx

# Получить сертификат
sudo certbot --nginx -d your-domain.com

# Автообновление
sudo certbot renew --dry-run
```

#### 2. Ограничить доступ по IP

В `/etc/nginx/sites-available/admin-panel`:
```nginx
location / {
    allow 192.168.1.0/24;  # Разрешить локальную сеть
    allow 10.0.0.0/24;     # Разрешить VPN сеть
    deny all;              # Запретить остальным
}
```

#### 3. Добавить Basic Authentication

```bash
# Установить утилиту
sudo apt install apache2-utils

# Создать пользователя
sudo htpasswd -c /etc/nginx/.htpasswd admin

# Добавить в Nginx конфигурацию
auth_basic "Admin Panel";
auth_basic_user_file /etc/nginx/.htpasswd;
```

#### 4. Настроить Firewall

```bash
# Разрешить только необходимые порты
sudo ufw allow 22/tcp   # SSH
sudo ufw allow 80/tcp   # HTTP
sudo ufw allow 443/tcp  # HTTPS
sudo ufw enable
```

#### 5. Регулярные обновления

```bash
# Обновлять систему
sudo apt update && sudo apt upgrade -y

# Обновлять Python пакеты
source venv/bin/activate
pip install --upgrade -r api/requirements.txt
```

#### 6. Мониторинг логов

```bash
# Настроить logrotate
sudo nano /etc/logrotate.d/admin-panel

# Мониторить подозрительную активность
sudo tail -f /var/log/nginx/access.log | grep -v "200"
```

---

## 🐛 Troubleshooting

### API не отвечает

**Проблема:** API возвращает ошибку или не отвечает

**Решение:**
```bash
# Проверить статус
sudo systemctl status admin-panel-api

# Посмотреть логи
sudo journalctl -u admin-panel-api -n 50

# Перезапустить
sudo systemctl restart admin-panel-api

# Проверить порт
sudo netstat -tulpn | grep 5000
```

### Ошибки прав доступа

**Проблема:** "Permission denied" при выполнении команд

**Решение:**
```bash
# Проверить sudoers
sudo visudo -c
sudo cat /etc/sudoers.d/admin-panel

# Проверить права на файлы
ls -la /etc/wireguard/
ls -la /etc/xrdp/

# Дать права на чтение WireGuard конфига
sudo chmod 644 /etc/wireguard/wg0.conf

# Проверить пользователя API
ps aux | grep gunicorn
```

### Grafana не отображается

**Проблема:** Iframe с Grafana пустой или показывает ошибку

**Решение:**
```bash
# Проверить Grafana
sudo systemctl status grafana-server

# Проверить anonymous access
sudo grep -A 3 "auth.anonymous" /etc/grafana/grafana.ini

# Должно быть:
# enabled = true
# org_name = Main Org.
# org_role = Viewer

# Перезапустить Grafana
sudo systemctl restart grafana-server

# Проверить доступность
curl http://localhost:3000/api/health
```

### CORS ошибки

**Проблема:** "CORS policy" ошибка в консоли браузера

**Решение:**
```python
# В api/server.py должно быть:
from flask_cors import CORS
CORS(app)

# Или с настройками:
CORS(app, resources={r"/api/*": {"origins": "*"}})
```

### Nginx ошибки

**Проблема:** 502 Bad Gateway или 404 Not Found

**Решение:**
```bash
# Проверить конфигурацию
sudo nginx -t

# Проверить логи
sudo tail -f /var/log/nginx/error.log

# Проверить, что API запущен
curl http://localhost:5000/api/health

# Перезапустить Nginx
sudo systemctl restart nginx
```

### VPN команды не работают

**Проблема:** Не удается запустить/остановить VPN

**Решение:**
```bash
# Проверить WireGuard
sudo systemctl status wg-quick@wg0

# Проверить конфигурацию
sudo wg show wg0

# Проверить права в sudoers
sudo cat /etc/sudoers.d/admin-panel | grep wg

# Попробовать вручную
sudo systemctl restart wg-quick@wg0
```

---

## 📊 Производительность

### Оптимизация

#### 1. Кэширование API ответов
```python
from flask_caching import Cache

cache = Cache(app, config={'CACHE_TYPE': 'simple'})

@app.route('/api/dashboard')
@cache.cached(timeout=30)
def get_dashboard_data():
    # ...
```

#### 2. Использование Gunicorn workers
```bash
# Увеличить количество workers
gunicorn -w 8 -b 0.0.0.0:5000 server:app
```

#### 3. Nginx кэширование
```nginx
proxy_cache_path /var/cache/nginx levels=1:2 keys_zone=api_cache:10m;

location /api {
    proxy_cache api_cache;
    proxy_cache_valid 200 30s;
    # ...
}
```

---

## 🔄 Обновление

```bash
# Остановить сервисы
sudo systemctl stop admin-panel-api

# Обновить код
git pull origin main

# Обновить зависимости
source venv/bin/activate
pip install --upgrade -r api/requirements.txt

# Перезапустить
sudo systemctl start admin-panel-api
sudo systemctl restart nginx
```

---

## 📝 Changelog

### Version 1.0.0 (2026-04-19)
- ✅ Первый релиз
- ✅ VPN управление (WireGuard)
- ✅ RDP управление (xRDP)
- ✅ Интеграция Grafana
- ✅ Мониторинг безопасности
- ✅ REST API
- ✅ Автоматическая установка

---

## 🤝 Поддержка

Если возникли проблемы:
1. Проверьте [Troubleshooting](#troubleshooting)
2. Посмотрите логи: `sudo journalctl -u admin-panel-api -f`
3. Проверьте статус: `sudo systemctl status admin-panel-api nginx grafana-server`

---

## 📄 Лицензия

MIT License

---

## ✅ Чек-лист готовности

- [x] Frontend создан (HTML, CSS, JS)
- [x] Backend API создан (Python Flask)
- [x] Интеграция с WireGuard
- [x] Интеграция с xRDP
- [x] Интеграция с Grafana
- [x] Мониторинг безопасности
- [x] Автоматическая установка
- [x] Документация
- [x] Systemd service
- [x] Nginx конфигурация
- [x] Права доступа настроены

---

**Админка полностью готова к использованию!** 🎉

**Установка:** `sudo ./install.sh`  
**Доступ:** `http://your-server-ip/`  
**API:** `http://your-server-ip:5000/api/`  
**Grafana:** `http://your-server-ip:3000/`
