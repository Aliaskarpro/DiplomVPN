# 🚀 Развертывание на реальном сервере

**Сервер:** 94.131.92.101  
**Пользователь:** ali  
**SSH Key:** keys/ssh-key-1775144646793

---

## 📋 Предварительные требования

### На сервере должны быть установлены:
- ✅ WireGuard (wg-quick@wg0)
- ✅ xRDP
- ✅ Grafana
- ✅ Prometheus + Exporters
- ✅ Fail2ban
- ✅ iptables

### Проверка:
```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101

# Проверить сервисы
sudo systemctl status wg-quick@wg0
sudo systemctl status xrdp
sudo systemctl status grafana-server
sudo systemctl status prometheus
sudo systemctl status fail2ban
```

---

## 🚀 Автоматическое развертывание

### Шаг 1: Сделать скрипт исполняемым
```bash
cd admin-panel
chmod +x deploy-to-server.sh
```

### Шаг 2: Запустить развертывание
```bash
./deploy-to-server.sh
```

Скрипт автоматически:
1. Скопирует файлы на сервер
2. Установит зависимости
3. Настроит права доступа
4. Настроит Nginx
5. Создаст systemd service
6. Настроит Grafana
7. Запустит все сервисы

---

## 🔧 Ручное развертывание

### 1. Копирование файлов
```bash
scp -i keys/ssh-key-1775144646793 -r admin-panel/ ali@94.131.92.101:~/
```

### 2. Подключение к серверу
```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
cd ~/admin-panel
```

### 3. Установка зависимостей
```bash
# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить Python и Nginx
sudo apt install -y python3 python3-pip python3-venv nginx

# Создать виртуальное окружение
python3 -m venv venv
source venv/bin/activate

# Установить Python пакеты
cd api
pip install -r requirements.txt
cd ..
```

### 4. Настройка прав доступа
```bash
sudo nano /etc/sudoers.d/admin-panel
```

Добавить:
```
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
```

```bash
sudo chmod 0440 /etc/sudoers.d/admin-panel
sudo visudo -c
```

### 5. Настройка Nginx
```bash
sudo nano /etc/nginx/sites-available/admin-panel
```

Добавить:
```nginx
server {
    listen 80;
    server_name _;

    # Frontend
    location / {
        root /home/ali/admin-panel;
        index index.html;
        try_files $uri $uri/ /index.html;
    }

    # API
    location /api {
        proxy_pass http://localhost:5000;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
    }

    # Grafana proxy
    location /grafana/ {
        proxy_pass http://localhost:3000/;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
    }
}
```

```bash
sudo ln -s /etc/nginx/sites-available/admin-panel /etc/nginx/sites-enabled/
sudo rm -f /etc/nginx/sites-enabled/default
sudo nginx -t
sudo systemctl restart nginx
```

### 6. Создание systemd service
```bash
sudo nano /etc/systemd/system/admin-panel-api.service
```

Добавить:
```ini
[Unit]
Description=Admin Panel API
After=network.target

[Service]
Type=simple
User=www-data
Group=www-data
WorkingDirectory=/home/ali/admin-panel/api
Environment="PATH=/home/ali/admin-panel/venv/bin"
ExecStart=/home/ali/admin-panel/venv/bin/gunicorn -w 4 -b 0.0.0.0:5000 server:app
Restart=always

[Install]
WantedBy=multi-user.target
```

```bash
sudo systemctl daemon-reload
sudo systemctl enable admin-panel-api
sudo systemctl start admin-panel-api
```

### 7. Настройка Grafana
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

```bash
sudo systemctl restart grafana-server
```

### 8. Установка прав на файлы
```bash
sudo chown -R www-data:www-data /home/ali/admin-panel
sudo chmod -R 755 /home/ali/admin-panel
sudo chmod 644 /etc/wireguard/wg0.conf
```

---

## ✅ Проверка работы

### 1. Проверить сервисы
```bash
# API
sudo systemctl status admin-panel-api

# Nginx
sudo systemctl status nginx

# Grafana
sudo systemctl status grafana-server
```

### 2. Проверить логи
```bash
# API логи
sudo journalctl -u admin-panel-api -f

# Nginx логи
sudo tail -f /var/log/nginx/error.log
sudo tail -f /var/log/nginx/access.log
```

### 3. Тестировать endpoints
```bash
# Health check
curl http://localhost:5000/api/health

# Dashboard
curl http://localhost:5000/api/dashboard

# VPN status
curl http://localhost:5000/api/vpn/status
```

### 4. Проверить с локальной машины
```bash
cd admin-panel
chmod +x test-real-server.sh
./test-real-server.sh
```

---

## 🌐 Доступ

После успешного развертывания:

- **Admin Panel:** http://94.131.92.101/
- **API:** http://94.131.92.101:5000/api
- **Grafana:** http://94.131.92.101:3000

---

## 🔥 Настройка Firewall

### Открыть необходимые порты:
```bash
sudo ufw allow 22/tcp    # SSH
sudo ufw allow 80/tcp    # HTTP
sudo ufw allow 443/tcp   # HTTPS
sudo ufw allow 3000/tcp  # Grafana
sudo ufw allow 5000/tcp  # API
sudo ufw enable
```

---

## 🐛 Troubleshooting

### API не отвечает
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

### Nginx ошибки
```bash
# Проверить конфигурацию
sudo nginx -t

# Посмотреть логи
sudo tail -f /var/log/nginx/error.log

# Перезапустить
sudo systemctl restart nginx
```

### Grafana не отображается
```bash
# Проверить Grafana
sudo systemctl status grafana-server

# Проверить anonymous access
sudo grep -A 3 "auth.anonymous" /etc/grafana/grafana.ini

# Перезапустить
sudo systemctl restart grafana-server
```

### Ошибки прав доступа
```bash
# Проверить sudoers
sudo visudo -c

# Проверить права на файлы
ls -la /home/ali/admin-panel
ls -la /etc/wireguard/wg0.conf

# Исправить права
sudo chown -R www-data:www-data /home/ali/admin-panel
sudo chmod 644 /etc/wireguard/wg0.conf
```

### VPN команды не работают
```bash
# Проверить WireGuard
sudo systemctl status wg-quick@wg0
sudo wg show wg0

# Проверить права в sudoers
sudo cat /etc/sudoers.d/admin-panel | grep wg

# Попробовать вручную
sudo systemctl restart wg-quick@wg0
```

---

## 📊 Мониторинг

### Проверка работы в реальном времени:
```bash
# Следить за API логами
sudo journalctl -u admin-panel-api -f

# Следить за Nginx логами
sudo tail -f /var/log/nginx/access.log

# Проверить использование ресурсов
htop
```

---

## 🔄 Обновление

### Обновить код на сервере:
```bash
# На локальной машине
cd admin-panel
./deploy-to-server.sh

# Или вручную
scp -i keys/ssh-key-1775144646793 -r . ali@94.131.92.101:~/admin-panel/

# На сервере
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
sudo systemctl restart admin-panel-api
sudo systemctl restart nginx
```

---

## ✅ Чек-лист развертывания

- [ ] Скопированы файлы на сервер
- [ ] Установлены зависимости
- [ ] Создано виртуальное окружение
- [ ] Установлены Python пакеты
- [ ] Настроены права sudoers
- [ ] Настроен Nginx
- [ ] Создан systemd service
- [ ] Настроен Grafana anonymous access
- [ ] Установлены права на файлы
- [ ] Открыты порты в firewall
- [ ] Проверена работа API
- [ ] Проверена работа Frontend
- [ ] Проверена работа Grafana
- [ ] Протестированы все endpoints

---

## 🎉 Готово!

После выполнения всех шагов админка будет доступна по адресу:

**http://94.131.92.101/**

Все функции будут работать с реальными данными с сервера!
