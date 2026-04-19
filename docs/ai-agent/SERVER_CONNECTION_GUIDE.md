# Сервер и подключение для ИИ-агента

## 1. Целевой сервер

- Public IP: `94.131.92.101`
- Основной SSH-пользователь: `ali`
- SSH-порт: `22`
- Grafana: `http://94.131.92.101:3000`

## 2. SSH-ключ

Локальный путь к ключу:
- `keys/ssh-key-1775144646793`

Проверка ключа:
- `ssh-keygen -l -f keys/ssh-key-1775144646793.pub`

## 3. Базовое подключение

Из корня проекта:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101`

Быстрая проверка соединения:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "whoami && hostname && pwd"`

Ожидаемо:
- пользователь `ali`
- домашний каталог `/home/ali`

## 4. Права и sudo

На сервере пользователь `ali` имеет sudo-доступ (проверка):
- `sudo -n true && echo OK`

Проверка сервисов:
- `sudo systemctl is-active grafana-server`
- `sudo systemctl is-active admin-panel-api`
- `sudo systemctl is-active wg-quick@wg0`
- `sudo systemctl is-active xrdp`

## 5. Где находится админка на сервере

- ` /home/ali/admin-panel `

Проверка:
- `ls -la /home/ali/admin-panel`
- `ls -la /home/ali/admin-panel/api`
- `ls -la /home/ali/admin-panel/frontend`

## 6. Настроенный Grafana API key для админки

Уже настроено:
- root-only env-файл: `/etc/admin-panel/api.env`
- systemd drop-in: `/etc/systemd/system/admin-panel-api.service.d/grafana-env.conf`
- сервис использует `EnvironmentFile=/etc/admin-panel/api.env`

Проверка (без вывода ключа):
- `sudo systemctl show admin-panel-api -p EnvironmentFiles --no-pager`
- `sudo grep -E "^GRAFANA_URL=" /etc/admin-panel/api.env`
- `sudo systemctl restart admin-panel-api && sudo systemctl is-active admin-panel-api`

Важно:
- Не выводить строку `GRAFANA_API_KEY` в лог.

## 7. Админ-пароль Grafana

После ротации хранится в root-only файле:
- `/etc/admin-panel/grafana-admin.txt`

Рекомендация:
- Читать только при необходимости и не копировать в публичные документы.

## 8. Частые проблемы и решения

### 8.1 `Please login as the user "NONE" rather than the user "root"`

Причина:
- root-логин запрещен настройками SSH.

Решение:
- использовать пользователя `ali`.

### 8.2 `Permission denied (publickey)`

Проверить:
- правильный ключ
- правильный пользователь
- команду из раздела 3

### 8.3 `scp: Received message too long`

Причина:
- удаленный shell печатает лишний текст в non-interactive режиме.

Решение:
- очистить вывод из `~/.bashrc` для non-interactive shell
- использовать упаковку в tar и передачу через ssh
- либо использовать sftp/rsync

## 9. Рабочие команды обслуживания

Проверка URL после деплоя:
- UI админки: `http://94.131.92.101/`
- API health через Nginx: `http://94.131.92.101/api/health`
- API напрямую (gunicorn): `http://94.131.92.101:5000/` и `http://94.131.92.101:5000/api/health`

Полный старт сервисов на сервере:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "cd /home/ali/admin-panel && sudo bash /home/ali/admin-panel/scripts/start-all-services.sh"`

Проверка WireGuard:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "sudo systemctl status wg-quick@wg0 --no-pager && sudo wg show"`

Проверка XRDP:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "sudo systemctl status xrdp --no-pager"`

Проверка API админки:
- `ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "sudo systemctl status admin-panel-api --no-pager"`

## 10. Мини-чеклист для ИИ-агента перед изменениями на сервере

1. Проверить SSH-доступ под `ali`.
2. Убедиться, что есть sudo.
3. Сделать бэкап изменяемых конфигов.
4. Внести изменения.
5. Перезапустить нужный сервис.
6. Проверить статус и health endpoint.
7. Не оставить секреты в терминальных логах.
