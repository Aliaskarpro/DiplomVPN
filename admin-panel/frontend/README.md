# Admin Panel Frontend (React)

Новый фронтенд для админки запускается рядом с legacy-версией, без ломки текущего деплоя.

## Быстрый старт

1. Установите зависимости:
   npm install

2. Создайте файл окружения:
   cp .env.example .env

3. Запустите dev-сервер:
   npm run dev

## Скрипты

- npm run dev - запуск Vite dev server
- npm run build - production build
- npm run preview - локальный preview собранной версии
- npm run lint - линтинг
- npm run typecheck - проверка типов

## Прогресс реализации

- Полностью реализованы разделы Dashboard, VPN, RDP, Security, Users, Settings.
- Все разделы подключены к реальным backend endpoint-ам из текущего Flask API.
- Добавлены управляющие действия: start/stop/restart сервисов, add/delete VPN client, unban IP.
- Реализованы автообновления данных через TanStack Query (polling).

## Что уже работает

- Dashboard: основные и системные метрики.
- VPN: статус, список клиентов, управление сервисом, добавление и удаление клиента по ключу.
- RDP: статус, активные сессии, список пользователей, управление сервисом.
- Security: fail2ban/firewall статистика, banned IPs, firewall rules, unban.
- Users: единый список пользователей с поиском.
- Settings: backend health-check и runtime env конфигурация.
