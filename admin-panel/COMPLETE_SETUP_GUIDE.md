# 🚀 VPN & RDP Admin Panel - Полное руководство по установке

**Версия:** 2.0.0  
**Дата:** 19 апреля 2026  
**Статус:** Production Ready ✅

---

## 📋 Содержание

1. [Обзор системы](#обзор-системы)
2. [Требования](#требования)
3. [Установка на Linux](#установка-на-linux)
4. [Установка на Windows](#установка-на-windows)
5. [Конфигурация](#конфигурация)
6. [Безопасность](#безопасность)
7. [Использование](#использование)
8. [Troubleshooting](#troubleshooting)

---

## 🎯 Обзор системы

### Возможности

✅ **Real-time мониторинг** через WebSocket  
✅ **Управление VPN** (WireGuard)  
✅ **Управление RDP** (xRDP)  
✅ **Защита от brute-force** атак  
✅ **Rate limiting** для API  
✅ **SSL/TLS** поддержка  
✅ **Firewall** интеграция  
✅ **Fail2ban** мониторинг  
✅ **Автоматическое развертывание**  

### Архитектура

```
┌─────────────────┐
│   Web Browser   │
│   (Frontend)    │
└────────┬────────┘
         │ HTTPS
         ▼
┌─────────────────┐
│  Nginx Proxy    │
│  (Reverse Proxy)│
└────────┬────────┘
         │
         ├─── HTTP ──────► Static Files
         │
         ├─── /api/ ─────► Flask API
         │
         └─── /socket.io/► WebSocket
                           │
                           ▼
                    ┌──────────────┐
                    │  Python API  │
                    │  + SocketIO  │
                    └──────┬───────┘
                           │
         ┌─────────────────┼─────────────────┐
         │                 │                 │
         ▼                 ▼                 ▼
    ┌────────┐      ┌──────────┐     ┌──────────┐
    │WireGuard│      │   xRDP   │     │ iptables │
    └────────┘      └──────────┘     └──────────┘
```

---

## 💻 Требования

### Linux (Ubuntu 20.04+)

- **OS:** Ubuntu 20.04 LTS или новее
- **RAM:** Минимум 2GB
- **CPU:** 2 ядра
- **Disk:** 10GB свободного места
- **Network:** Статический IP или домен
- **Права:** Root доступ

### Windows Server (2019+)

- **OS:** Windows Server 2019 или новее
- **RAM:** Минимум 4GB
- **CPU:** 2 ядра
- **Disk:** 20GB свободного места
- **Network:** Статический IP
- **Права:** Administrator

### Программное обеспечение

- Python 3.8+
- pip
- virtualenv
- Nginx (Linux) или IIS (Windows)
- WireGuard
- xRDP (Linux) или RDP (Windows)

---

## 🐧 Установка на Linux

### Метод 1: Автоматическая установка (Рекомендуется)

```bash
# 1. Скачайте скрипт установки
wget https://your-server.com/install-complete.sh

# 2. Сделайте его исполняемым
chmod +x install-complete.sh

# 3. Запустите установку
sudo ./install-complete.sh
```

**Скрипт автоматически:**
- Установит все зависимости
- Настроит Python окружение
- Сконфигурирует Nginx
- Настроит Firewall (UFW)
- Установит Fail2ban
- Создаст systemd сервис
- Настроит SSL (опционально)

### Метод 2: Ручная установка

#### Шаг 1: Установка зависимостей

```bash
# Обновите систему
sudo apt update && sudo apt upgrade -y

# Установите необходимые пакеты
sudo apt install -y \
    python3 \
    python3-pip \
    python3-venv \
    nginx \
    ufw \
    fail2ban \
    certbot \
    python3-certbot-nginx \
    wireguard \
    xrdp \
    git \
    curl \
    wget
```

#### Шаг 2: Создание Python окружения

```bash
# Создайте директорию
sudo mkdir -p /opt/admin-panel
cd /opt/admin-panel

# Создайте виртуальное окружение
python3 -m venv venv

# Активируйте окружение
source venv/bin/activate

# Установите Python пакеты
pip install --upgrade pip
pip install Flask==3.0.0 \
            flask-cors==4.0.0 \
            Flask-SocketIO==5.3.5 \
            Flask-Limiter==3.5.0 \
            python-socketio==5.10.0 \
            python-engineio==4.8.0 \
            python-dotenv==1.0.0 \
            eventlet==0.33.3 \
            gunicorn==21.2.0
```

#### Шаг 3: Копирование файлов

```bash
# Скопируйте API файлы
sudo cp server-realtime.py /opt/admin-panel/api/

# Скопируйте frontend файлы
sudo mkdir -p /opt/admin-panel/public
sudo cp index.html login.html /opt/admin-panel/public/
sudo cp -r scripts styles /opt/admin-panel/public/
```

#### Шаг 4: Настройка Nginx

```bash
# Создайте конфигурацию
sudo nano /etc/nginx/sites-available/admin-panel

# Вставьте конфигурацию (см. nginx-admin-panel.conf)

# Активируйте сайт
sudo ln -s /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/

# Проверьте конфигурацию
sudo nginx -t

# Перезапустите Nginx
sudo systemctl restart nginx
```

#### Шаг 5: Настройка Firewall

```bash
# Сбросьте UFW
sudo ufw --force reset

# Установите политики по умолчанию
sudo ufw default deny incoming
sudo ufw default allow outgoing

# Разрешите необходимые порты
sudo ufw allow 22/tcp comment 'SSH'
sudo ufw allow 80/tcp comment 'HTTP'
sudo ufw allow 443/tcp comment 'HTTPS'
sudo ufw allow 51820/udp comment 'WireGuard'
sudo ufw allow from 10.9.0.0/24 to any port 3389 proto tcp comment 'RDP from VPN'

# Включите UFW
sudo ufw --force enable

# Проверьте статус
sudo ufw status verbose
```

#### Шаг 6: Настройка Fail2ban

```bash
# Создайте конфигурацию
sudo nano /etc/fail2ban/jail.local

# Вставьте конфигурацию:
[DEFAULT]
bantime = 3600
findtime = 600
maxretry = 5

[sshd]
enabled = true
port = 22
maxretry = 3
bantime = 7200

[nginx-http-auth]
enabled = true
port = http,https
logpath = /var/log/nginx/error.log
maxretry = 3

# Перезапустите Fail2ban
sudo systemctl restart fail2ban
sudo systemctl enable fail2ban
```

#### Шаг 7: Создание systemd сервиса

```bash
# Создайте файл сервиса
sudo nano /etc/systemd/system/admin-panel-api.service

# Вставьте конфигурацию:
[Unit]
Description=VPN & RDP Admin Panel API
After=network.target

[Service]
Type=simple
User=root
WorkingDirectory=/opt/admin-panel
Environment="PATH=/opt/admin-panel/venv/bin"
ExecStart=/opt/admin-panel/venv/bin/python3 /opt/admin-panel/api/server-realtime.py
Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target

# Перезагрузите systemd
sudo systemctl daemon-reload

# Запустите сервис
sudo systemctl start admin-panel-api
sudo systemctl enable admin-panel-api

# Проверьте статус
sudo systemctl status admin-panel-api
```

#### Шаг 8: Настройка sudoers

```bash
# Создайте файл sudoers
sudo visudo -f /etc/sudoers.d/admin-panel

# Добавьте правила:
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl start wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active wg-quick@wg0
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl start xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active xrdp
root ALL=(ALL) NOPASSWD: /usr/bin/wg show*
root ALL=(ALL) NOPASSWD: /usr/bin/wg set*
root ALL=(ALL) NOPASSWD: /usr/bin/wg-quick save*
root ALL=(ALL) NOPASSWD: /usr/sbin/iptables*
root ALL=(ALL) NOPASSWD: /usr/bin/fail2ban-client*
```

#### Шаг 9: Настройка SSL (Опционально)

```bash
# Если у вас есть домен
sudo certbot --nginx -d yourdomain.com

# Автоматическое обновление
sudo certbot renew --dry-run
```

---

## 🪟 Установка на Windows

### Метод 1: Автоматическая установка (Рекомендуется)

```powershell
# 1. Откройте PowerShell как Administrator

# 2. Разрешите выполнение скриптов
Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser

# 3. Запустите установку
.\Install-AdminPanel.ps1
```

### Метод 2: Ручная установка

#### Шаг 1: Установка Python

1. Скачайте Python 3.8+ с [python.org](https://www.python.org/downloads/)
2. Установите с опцией "Add Python to PATH"
3. Проверьте установку:

```powershell
python --version
pip --version
```

#### Шаг 2: Создание окружения

```powershell
# Создайте директорию
New-Item -ItemType Directory -Path "C:\AdminPanel" -Force
Set-Location "C:\AdminPanel"

# Создайте виртуальное окружение
python -m venv venv

# Активируйте окружение
.\venv\Scripts\Activate.ps1

# Установите пакеты
pip install --upgrade pip
pip install Flask==3.0.0 `
            flask-cors==4.0.0 `
            Flask-SocketIO==5.3.5 `
            Flask-Limiter==3.5.0 `
            python-socketio==5.10.0 `
            python-engineio==4.8.0 `
            python-dotenv==1.0.0 `
            eventlet==0.33.3 `
            waitress==2.1.2
```

#### Шаг 3: Настройка Firewall

```powershell
# Разрешите HTTP
New-NetFirewallRule -DisplayName "Admin Panel - HTTP" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 80 `
    -Action Allow

# Разрешите HTTPS
New-NetFirewallRule -DisplayName "Admin Panel - HTTPS" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 443 `
    -Action Allow

# Разрешите API
New-NetFirewallRule -DisplayName "Admin Panel - API" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 5000 `
    -Action Allow
```

#### Шаг 4: Создание Windows Service (с NSSM)

```powershell
# Скачайте NSSM с https://nssm.cc/download

# Установите сервис
nssm install AdminPanelAPI "C:\AdminPanel\venv\Scripts\python.exe" "C:\AdminPanel\api\server-realtime.py"

# Настройте сервис
nssm set AdminPanelAPI AppDirectory "C:\AdminPanel"
nssm set AdminPanelAPI DisplayName "Admin Panel API"
nssm set AdminPanelAPI Description "VPN & RDP Admin Panel API"
nssm set AdminPanelAPI Start SERVICE_AUTO_START

# Запустите сервис
nssm start AdminPanelAPI
```

---

## ⚙️ Конфигурация

### API Configuration

Создайте файл `.env` в `/opt/admin-panel/api/`:

```env
# Server Configuration
SERVER_IP=94.131.92.101
API_PORT=5000
DEBUG=False

# Security
SECRET_KEY=your-secret-key-here
MAX_LOGIN_ATTEMPTS=5
LOCKOUT_DURATION=300
SESSION_TIMEOUT=3600

# Real-time Updates
REALTIME_UPDATE_INTERVAL=5

# WireGuard
WIREGUARD_CONFIG=/etc/wireguard/wg0.conf
WIREGUARD_CLIENTS_DIR=/etc/wireguard/clients

# Logging
LOG_LEVEL=INFO
LOG_FILE=/var/log/admin-panel/api.log
```

### Frontend Configuration

Обновите `scripts/admin.js`:

```javascript
const CONFIG = {
    serverIP: '94.131.92.101',  // Ваш IP
    apiEndpoint: 'http://94.131.92.101:5000/api',
    wsEndpoint: 'ws://94.131.92.101:5000',
    refreshInterval: 30000
};
```

---

## 🔒 Безопасность

### 1. Изменение пароля администратора

```python
# В server-realtime.py измените:
users = {
    'admin': hash_password('YourNewPassword123!'),
    'operator': hash_password('OperatorPassword123!')
}
```

### 2. Настройка SSL/TLS

```bash
# Получите сертификат Let's Encrypt
sudo certbot --nginx -d yourdomain.com

# Автоматическое обновление
sudo crontab -e
# Добавьте:
0 0 * * * certbot renew --quiet
```

### 3. Усиление Firewall

```bash
# Ограничьте доступ к API только с определенных IP
sudo ufw allow from 192.168.1.0/24 to any port 5000

# Ограничьте SSH
sudo ufw limit 22/tcp
```

### 4. Мониторинг безопасности

```bash
# Проверка заблокированных IP
sudo fail2ban-client status sshd

# Проверка логов
sudo tail -f /var/log/auth.log
sudo tail -f /var/log/nginx/error.log
```

---

## 📱 Использование

### Вход в систему

1. Откройте браузер
2. Перейдите на `http://your-server-ip`
3. Введите учетные данные:
   - **Username:** admin
   - **Password:** Admin2026!

### Управление VPN

1. Перейдите в раздел "VPN Управление"
2. Просмотрите активные подключения
3. Добавьте нового клиента:
   - Нажмите "Добавить клиента"
   - Введите имя и IP
   - Скачайте конфигурацию

### Управление RDP

1. Перейдите в раздел "RDP Управление"
2. Просмотрите активные сессии
3. Управляйте пользователями

### Real-time мониторинг

- Статистика обновляется автоматически каждые 5 секунд
- WebSocket соединение показывает live данные
- Уведомления о событиях в реальном времени

---

## 🔧 Troubleshooting

### API не запускается

```bash
# Проверьте логи
sudo journalctl -u admin-panel-api -f

# Проверьте порт
sudo netstat -tulpn | grep 5000

# Перезапустите сервис
sudo systemctl restart admin-panel-api
```

### Nginx ошибки

```bash
# Проверьте конфигурацию
sudo nginx -t

# Проверьте логи
sudo tail -f /var/log/nginx/error.log

# Перезапустите Nginx
sudo systemctl restart nginx
```

### WebSocket не подключается

```bash
# Проверьте firewall
sudo ufw status

# Проверьте Nginx конфигурацию для WebSocket
sudo nano /etc/nginx/sites-available/admin-panel

# Убедитесь что есть:
location /socket.io/ {
    proxy_http_version 1.1;
    proxy_set_header Upgrade $http_upgrade;
    proxy_set_header Connection "upgrade";
}
```

### Ошибки авторизации

```bash
# Проверьте сессии
# В Python API:
print(active_sessions)

# Очистите кэш браузера
# Проверьте cookies
```

---

## 📊 Мониторинг

### Проверка статуса сервисов

```bash
# API
sudo systemctl status admin-panel-api

# Nginx
sudo systemctl status nginx

# WireGuard
sudo systemctl status wg-quick@wg0

# xRDP
sudo systemctl status xrdp

# Fail2ban
sudo systemctl status fail2ban
```

### Просмотр логов

```bash
# API логи
sudo journalctl -u admin-panel-api -f

# Nginx логи
sudo tail -f /var/log/nginx/admin-panel-access.log
sudo tail -f /var/log/nginx/admin-panel-error.log

# System логи
sudo tail -f /var/log/syslog
```

---

## 🆘 Поддержка

### Полезные команды

```bash
# Перезапуск всех сервисов
sudo systemctl restart admin-panel-api nginx

# Проверка портов
sudo netstat -tulpn | grep -E '80|443|5000|51820|3389'

# Проверка процессов
ps aux | grep python
ps aux | grep nginx

# Проверка дискового пространства
df -h

# Проверка памяти
free -h

# Проверка CPU
top
```

### Резервное копирование

```bash
# Создайте backup
sudo tar -czf admin-panel-backup-$(date +%Y%m%d).tar.gz \
    /opt/admin-panel \
    /etc/nginx/sites-available/admin-panel \
    /etc/systemd/system/admin-panel-api.service

# Восстановление
sudo tar -xzf admin-panel-backup-YYYYMMDD.tar.gz -C /
```

---

## 📚 Дополнительные ресурсы

- [Flask Documentation](https://flask.palletsprojects.com/)
- [Socket.IO Documentation](https://socket.io/docs/)
- [Nginx Documentation](https://nginx.org/en/docs/)
- [WireGuard Documentation](https://www.wireguard.com/quickstart/)
- [Fail2ban Documentation](https://www.fail2ban.org/)

---

## ✅ Чеклист установки

- [ ] Python 3.8+ установлен
- [ ] Все зависимости установлены
- [ ] API сервер запущен
- [ ] Nginx настроен и работает
- [ ] Firewall настроен
- [ ] Fail2ban активен
- [ ] SSL сертификат установлен (опционально)
- [ ] Пароль администратора изменен
- [ ] WebSocket подключение работает
- [ ] VPN управление работает
- [ ] RDP управление работает
- [ ] Real-time обновления работают

---

**Версия документа:** 2.0.0  
**Последнее обновление:** 19 апреля 2026  
**Статус:** ✅ Production Ready
