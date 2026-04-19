# 🚀 Быстрый старт - Admin Panel

## Установка за 5 минут

### 1. Скачать и установить

```bash
# Перейти в директорию
cd admin-panel

# Сделать скрипт исполняемым
chmod +x install.sh

# Запустить установку
sudo ./install.sh
```

Скрипт автоматически:
- ✅ Обновит систему
- ✅ Установит зависимости
- ✅ Настроит Python окружение
- ✅ Настроит Nginx
- ✅ Создаст systemd service
- ✅ Настроит Grafana
- ✅ Настроит права доступа

### 2. Открыть админку

```
http://your-server-ip/
```

Или локально:
```
http://localhost/
```

### 3. Проверить работу

```bash
# Проверить API
curl http://localhost:5000/api/health

# Проверить статус сервиса
sudo systemctl status admin-panel-api

# Посмотреть логи
sudo journalctl -u admin-panel-api -f
```

---

## 📱 Основные функции

### VPN Управление
1. Перейти в "VPN Управление"
2. Нажать "Добавить клиента"
3. Ввести имя и IP
4. Скопировать конфигурацию

### RDP Управление
1. Перейти в "RDP Управление"
2. Просмотреть активные сессии
3. Управлять пользователями

### Мониторинг
1. Перейти в "Мониторинг"
2. Просмотреть Grafana дашборды
3. Использовать полноэкранный режим

---

## 🔧 Управление

### Запуск/остановка

```bash
# Запустить
sudo systemctl start admin-panel-api

# Остановить
sudo systemctl stop admin-panel-api

# Перезапустить
sudo systemctl restart admin-panel-api

# Статус
sudo systemctl status admin-panel-api
```

### Логи

```bash
# API логи
sudo journalctl -u admin-panel-api -f

# Nginx логи
sudo tail -f /var/log/nginx/access.log
sudo tail -f /var/log/nginx/error.log
```

---

## 🐛 Проблемы?

### API не работает

```bash
# Проверить статус
sudo systemctl status admin-panel-api

# Перезапустить
sudo systemctl restart admin-panel-api

# Посмотреть ошибки
sudo journalctl -u admin-panel-api -n 50
```

### Nginx не работает

```bash
# Проверить конфигурацию
sudo nginx -t

# Перезапустить
sudo systemctl restart nginx

# Посмотреть ошибки
sudo tail -f /var/log/nginx/error.log
```

### Grafana не отображается

```bash
# Проверить Grafana
sudo systemctl status grafana-server

# Перезапустить
sudo systemctl restart grafana-server

# Проверить anonymous access
sudo grep -A 3 "auth.anonymous" /etc/grafana/grafana.ini
```

---

## 📊 Что дальше?

1. **Настроить HTTPS**: Используйте Let's Encrypt
2. **Добавить аутентификацию**: Настройте nginx basic auth
3. **Настроить уведомления**: Email или Telegram
4. **Создать backup**: Регулярное резервное копирование

---

## 🔗 Полезные ссылки

- **Полная документация**: [README.md](README.md)
- **API документация**: [API Endpoints](README.md#-api-endpoints)
- **Troubleshooting**: [README.md#-troubleshooting](README.md#-troubleshooting)

---

**Готово! Админка работает!** 🎉
