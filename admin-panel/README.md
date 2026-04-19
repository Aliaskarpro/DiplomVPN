# 🎛️ VPN & RDP Admin Panel

Веб-админка для управления VPN (WireGuard) и удаленным рабочим столом (xRDP) с интеграцией Grafana в реальном времени.

![Admin Panel](https://img.shields.io/badge/Status-Ready-success)
![Version](https://img.shields.io/badge/Version-1.0.0-blue)

---

## 🎯 Возможности

### 📊 Дашборд
- **Статистика в реальном времени**: VPN подключения, RDP сессии, заблокированные атаки
- **Интеграция Grafana**: Встроенные дашборды мониторинга
- **Лог активности**: История событий и действий
- **Автообновление**: Данные обновляются каждые 30 секунд

### 🔐 Управление VPN (WireGuard)
- ✅ Запуск/остановка/перезапуск сервера
- ✅ Просмотр списка клиентов
- ✅ Добавление новых клиентов
- ✅ Удаление клиентов
- ✅ Мониторинг трафика (RX/TX)
- ✅ Статус подключений в реальном времени
- ✅ Информация о последнем handshake

### 🖥️ Управление RDP (xRDP)
- ✅ Запуск/остановка/перезапуск сервера
- ✅ Просмотр активных сессий
- ✅ Завершение сессий
- ✅ Управление пользователями
- ✅ Добавление/удаление пользователей
- ✅ Мониторинг длительности сессий

### 📈 Мониторинг
- ✅ Встроенные Grafana дашборды
- ✅ Системные метрики (CPU, RAM, Disk, Network)
- ✅ Метрики безопасности (Fail2ban, Firewall)
- ✅ VPN метрики (трафик, подключения)
- ✅ Полноэкранный режим для графиков

### 🛡️ Безопасность
- ✅ Статистика Fail2ban
- ✅ Статистика Firewall
- ✅ Список заблокированных IP
- ✅ Мониторинг атак

### 👥 Управление пользователями
- ✅ Единый список пользователей
- ✅ Управление доступом к VPN
- ✅ Управление доступом к RDP
- ✅ Роли и права доступа

---

## 🚀 Быстрая установка

### 1. Установка зависимостей

```bash
# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить Python и pip
sudo apt install python3 python3-pip python3-venv -y

# Установить Node.js (для фронтенда, опционально)
curl -fsSL https://deb.nodesource.com/setup_18.x | sudo -E bash -
sudo apt install nodejs -y
```

### 2. Клонирование и настройка

```bash
# Перейти в директорию проекта
cd admin-panel

# Создать виртуальное окружение Python
python3 -m venv venv
source venv/bin/activate

# Установить зависимости API
cd api
pip install -r requirements.txt
cd ..
```

### 3. Настройка прав доступа

```bash
# Создать sudoers файл для API
sudo tee /etc/sudoers.d/admin-panel > /dev/null <<EOF
# Admin Panel API permissions
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl start wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active wg-quick@wg0
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl start xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl stop xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl restart xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/systemctl is-active xrdp
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg show *
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg set *
www-data ALL=(ALL) NOPASSWD: /usr/bin/wg-quick save *
www-data ALL=(ALL) NOPASSWD: /usr/sbin/iptables -L *
www-data ALL=(ALL) NOPASSWD: /usr/bin/fail2ban-client status *
EOF

# Установить права
sudo chmod 0440 /etc/sudoers.d/admin-panel

# Проверить синтаксис
sudo visudo -c
```

### 4. Запуск API сервера

```bash
# Запуск в режиме разработки
cd api
python3 server.py

# Или запуск с Gunicorn (production)
gunicorn -w 4 -b 0.0.0.0:5000 server:app
```

### 5. Настройка веб-сервера (Nginx)

```bash
# Установить Nginx
sudo apt install nginx -y

# Создать конфигурацию
sudo tee /etc/nginx/sites-available/admin-panel > /dev/null <<'EOF'
server {
    listen 80;
    server_name _;

    # Frontend
    location / {
        root /path/to/admin-panel;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # API
    location /api {
        proxy_pass http://localhost:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
    }

    # Grafana proxy
    location /grafana/ {
        proxy_pass http://localhost:3000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
EOF

# Активировать конфигурацию
sudo ln -s /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
sudo nginx -t
sudo systemctl restart nginx
```

### 6. Создать systemd service для API

```bash
sudo tee /etc/systemd/system/admin-panel-api.service > /dev/null <<EOF
[Unit]
Description=Admin Panel API
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=/path/to/admin-panel/api
Environment="PATH=/path/to/admin-panel/venv/bin"
ExecStart=/path/to/admin-panel/venv/bin/gunicorn -w 4 -b 0.0.0.0:5000 server:app
Restart=always

[Install]
WantedBy=multi-user.target
EOF

# Запустить сервис
sudo systemctl daemon-reload
sudo systemctl enable admin-panel-api
sudo systemctl start admin-panel-api
sudo systemctl status admin-panel-api
```

---

## 🔧 Конфигурация

### Настройка подключения к серверу

Отредактируйте `scripts/admin.js`:

```javascript
const CONFIG = {
    serverIP: '94.131.92.101',           // IP вашего сервера
    grafanaURL: 'http://localhost:3000', // URL Grafana
    apiEndpoint: 'http://localhost:5000/api', // API endpoint
    refreshInterval: 30000 // Интервал обновления (мс)
};
```

### Настройка Grafana

1. **Включить anonymous access** (для встраивания):

```bash
sudo nano /etc/grafana/grafana.ini
```

Найдите и измените:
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

3. **Получить ссылки на дашборды**:
- Откройте дашборд в Grafana
- Нажмите Share → Link
- Добавьте параметры: `?orgId=1&refresh=30s&kiosk=tv`
- Используйте эту ссылку в iframe

---

## 📱 Использование

### Доступ к админке

```
http://your-server-ip/
```

Или локально:
```
http://localhost/
```

### Навигация

**Боковое меню:**
- 🏠 **Дашборд** - Общая статистика и Grafana
- 🔐 **VPN Управление** - Управление WireGuard
- 🖥️ **RDP Управление** - Управление xRDP
- 📊 **Мониторинг** - Полноэкранный Grafana
- 👥 **Пользователи** - Управление пользователями
- 🛡️ **Безопасность** - Fail2ban и Firewall
- ⚙️ **Настройки** - Конфигурация

### Основные операции

#### Добавить VPN клиента:
1. VPN Управление → "Добавить клиента"
2. Введите имя и IP адрес
3. Нажмите "Создать"
4. Скопируйте конфигурацию клиента

#### Управление VPN сервером:
1. VPN Управление
2. Используйте кнопки: Запустить / Остановить / Перезапустить

#### Просмотр активных RDP сессий:
1. RDP Управление
2. Таблица "Активные RDP сессии"
3. Кнопка "Завершить сессию" для отключения

#### Мониторинг в реальном времени:
1. Мониторинг
2. Выберите интервал обновления
3. Используйте полноэкранный режим для графиков

---

## 🔌 API Endpoints

### Dashboard
```
GET /api/dashboard
```
Возвращает общую статистику

### VPN
```
GET  /api/vpn/status          # Статус сервера
GET  /api/vpn/clients         # Список клиентов
POST /api/vpn/clients         # Добавить клиента
DELETE /api/vpn/clients/:key  # Удалить клиента
POST /api/vpn/control/:action # start/stop/restart
```

### RDP
```
GET  /api/rdp/status          # Статус сервера
GET  /api/rdp/sessions        # Активные сессии
GET  /api/rdp/users           # Список пользователей
POST /api/rdp/control/:action # start/stop/restart
```

### Security
```
GET /api/security/fail2ban    # Статистика Fail2ban
GET /api/security/firewall    # Статистика Firewall
```

### Health
```
GET /api/health               # Проверка работоспособности
```

---

## 🎨 Кастомизация

### Изменить цветовую схему

Отредактируйте `styles/admin.css`:

```css
:root {
    --primary: #4f46e5;        /* Основной цвет */
    --success: #10b981;        /* Успех */
    --danger: #ef4444;         /* Опасность */
    --warning: #f59e0b;        /* Предупреждение */
    /* ... */
}
```

### Добавить новую страницу

1. Добавьте пункт в меню (`index.html`):
```html
<a href="#mypage" class="nav-item" data-page="mypage">
    <i class="fas fa-star"></i>
    <span>Моя страница</span>
</a>
```

2. Добавьте контент страницы:
```html
<div id="page-mypage" class="page">
    <h2>Моя страница</h2>
    <!-- Ваш контент -->
</div>
```

3. Добавьте обработчик в `scripts/admin.js`:
```javascript
case 'mypage':
    await loadMyPageData();
    break;
```

---

## 🐛 Troubleshooting

### API не отвечает

```bash
# Проверить статус
sudo systemctl status admin-panel-api

# Посмотреть логи
sudo journalctl -u admin-panel-api -f

# Перезапустить
sudo systemctl restart admin-panel-api
```

### Ошибки прав доступа

```bash
# Проверить sudoers
sudo visudo -c

# Проверить права на файлы
ls -la /etc/wireguard/
ls -la /etc/xrdp/

# Дать права на чтение конфига WireGuard
sudo chmod 644 /etc/wireguard/wg0.conf
```

### Grafana не отображается

```bash
# Проверить Grafana
sudo systemctl status grafana-server

# Проверить anonymous access
sudo grep -A 3 "auth.anonymous" /etc/grafana/grafana.ini

# Перезапустить Grafana
sudo systemctl restart grafana-server
```

### CORS ошибки

Убедитесь, что в `api/server.py` включен CORS:
```python
from flask_cors import CORS
CORS(app)
```

---

## 🔒 Безопасность

### Рекомендации:

1. **Используйте HTTPS**:
```bash
sudo apt install certbot python3-certbot-nginx
sudo certbot --nginx -d your-domain.com
```

2. **Ограничьте доступ по IP**:
```nginx
location / {
    allow 192.168.1.0/24;
    deny all;
}
```

3. **Добавьте аутентификацию**:
```bash
sudo apt install apache2-utils
sudo htpasswd -c /etc/nginx/.htpasswd admin
```

В Nginx:
```nginx
location / {
    auth_basic "Admin Panel";
    auth_basic_user_file /etc/nginx/.htpasswd;
}
```

4. **Используйте firewall**:
```bash
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
```

---

## 📊 Скриншоты

### Дашборд
![Dashboard](screenshots/dashboard.png)

### VPN Управление
![VPN Management](screenshots/vpn.png)

### RDP Управление
![RDP Management](screenshots/rdp.png)

### Мониторинг
![Monitoring](screenshots/monitoring.png)

---

## 🔄 Обновление

```bash
# Остановить сервисы
sudo systemctl stop admin-panel-api
sudo systemctl stop nginx

# Обновить код
git pull origin main

# Обновить зависимости
source venv/bin/activate
pip install -r api/requirements.txt

# Запустить сервисы
sudo systemctl start admin-panel-api
sudo systemctl start nginx
```

---

## 📝 TODO

- [ ] Добавить аутентификацию пользователей
- [ ] Реализовать WebSocket для real-time обновлений
- [ ] Добавить экспорт логов
- [ ] Добавить backup/restore конфигураций
- [ ] Мобильная версия
- [ ] Dark mode
- [ ] Уведомления (email, Telegram)
- [ ] Двухфакторная аутентификация

---

## 🤝 Поддержка

Если возникли проблемы:
1. Проверьте логи: `sudo journalctl -u admin-panel-api -f`
2. Проверьте статус сервисов: `sudo systemctl status admin-panel-api nginx grafana-server`
3. Проверьте права доступа: `sudo visudo -c`

---

## 📄 Лицензия

MIT License

---

## ✅ Чек-лист установки

- [ ] Установлены зависимости (Python, pip, nginx)
- [ ] Создано виртуальное окружение
- [ ] Установлены Python пакеты
- [ ] Настроены права sudoers
- [ ] Запущен API сервер
- [ ] Настроен Nginx
- [ ] Создан systemd service
- [ ] Настроен Grafana anonymous access
- [ ] Проверена работа API (`curl http://localhost:5000/api/health`)
- [ ] Открыта админка в браузере
- [ ] Проверена интеграция с Grafana

---

**Админка готова к использованию!** 🎉

**Доступ:** `http://your-server-ip/`

**API:** `http://your-server-ip:5000/api/`

**Grafana:** `http://your-server-ip:3000/`
