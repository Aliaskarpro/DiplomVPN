# Контекст рабочего места для ИИ-агента

## 1. Корень проекта

Рабочий каталог проекта:
- `c:/Users/workb/Downloads/edu/али/DiplomVPN`

Основные директории:
- `admin-panel/` — админка (frontend + api)
- `config-server/` — серверные конфиги (firewall, wireguard, sysctl, ssh)
- `docs/` — документация по запуску, архитектуре, отчетам
- `scripts/` — автоматизация серверных задач
- `monitoring/` — скрипты сбора метрик
- `grafana-dashboards/` — дашборды Grafana
- `wireguard-clients/` — клиентские конфиги WireGuard
- `keys/` — SSH-ключи

## 2. Ключевые подмодули

### 2.1 Admin Panel

Путь:
- `admin-panel/`

Состав:
- `admin-panel/frontend/` — Vite + React + TypeScript
- `admin-panel/api/` — Flask API (gunicorn в проде)

Полезные файлы:
- `admin-panel/nginx-admin-panel.conf` — проксирование frontend/api/grafana
- `admin-panel/README.md` — инструкции по деплою админки

### 2.2 Системные конфиги

Путь:
- `config-server/`

Содержит готовые конфиги по шагам:
- system info
- wireguard
- iptables/firewall
- sysctl
- network
- ssh
- dns/hosts

## 3. Операционные команды

### 3.1 Локальный frontend

Из `admin-panel/frontend/`:
- `npm install`
- `npm run dev`
- `npm run build`

### 3.2 Локальный backend

Из `admin-panel/api/`:
- `pip install -r requirements.txt`
- `python server.py`

### 3.3 Быстрый запуск серверных сервисов

Согласно `docs/ЗАПУСК_СЕРВЕРА.md`:
- `sudo bash scripts/start-all-services.sh`

Отдельно:
- `sudo bash scripts/fix-vpn-server.sh`
- `sudo bash scripts/start-xrdp.sh`

## 4. Что важно знать ИИ-агенту

- Проект про VPN + RDP + мониторинг (Grafana/Prometheus).
- Основной рабочий фокус обычно в:
  - `admin-panel/frontend/src/features/*`
  - `admin-panel/api/*`
  - `scripts/*`
- При проблемах с iframe Grafana учитывай ограничения X-Frame-Options и CORS.
- Если `scp` падает с `Received message too long`, это часто из-за вывода shell при non-interactive сессии.

## 5. Навигация по документации

Рекомендуемый старт:
1. `README.md`
2. `docs/ЗАПУСК_СЕРВЕРА.md`
3. `docs/IMPLEMENTATION_COMPLETE.md`
4. `docs/FINAL_CHECKLIST.md`
5. `admin-panel/README.md`

## 6. Безопасность

- Не печатать приватные ключи и токены в терминал.
- Секреты хранить в root-only файлах на сервере.
- Перед изменениями в firewall/wireguard проверять наличие резервного SSH-канала.
