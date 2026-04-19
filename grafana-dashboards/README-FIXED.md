# 📊 Исправленные дашборды Grafana (БЕЗ ДУБЛИРОВАНИЯ)

**Дата обновления:** 19 апреля 2026  
**Статус:** ✅ Исправлено и готово к использованию

---

## 🎯 Что исправлено

### ❌ Было (проблемы):
- Дублирование показателей на графиках
- Устаревший тип графиков (graph вместо timeseries)
- Статические данные вместо реальных метрик
- Отсутствие порогов предупреждений
- Плохая читаемость легенд

### ✅ Стало (исправления):
- **Убрано дублирование** - каждая метрика показывается один раз
- **Современные графики** - timeseries с smooth-интерполяцией
- **Реальные метрики Prometheus** - динамические данные
- **Пороги предупреждений** - цветовая индикация состояний
- **Улучшенные легенды** - с расчетами mean, max, last

---

## 📁 Исправленные дашборды

### 1. Мониторинг системы (`system-monitoring-fixed.json`)

**Панели:**
- ✅ **CPU** - График использования процессора (без дублей)
- ✅ **Память** - График RAM с порогами (80%, 90%)
- ✅ **Диск** - Gauge-индикатор заполненности
- ✅ **Сеть** - Двунаправленный график (RX/TX)
- ✅ **Load Average** - Загрузка за 1, 5, 15 минут
- ✅ **Uptime** - Время работы сервера

**Метрики Prometheus:**
```promql
# CPU
100 - (avg by (instance) (rate(node_cpu_seconds_total{mode="idle"}[5m])) * 100)

# Память
(1 - (node_memory_MemAvailable_bytes / node_memory_MemTotal_bytes)) * 100

# Диск
(1 - (node_filesystem_avail_bytes{mountpoint="/"} / node_filesystem_size_bytes{mountpoint="/"})) * 100

# Сеть
rate(node_network_receive_bytes_total{device!~"lo|veth.*"}[5m]) * 8
```

---

### 2. Мониторинг безопасности (`security-monitoring-fixed.json`)

**Панели:**
- ✅ **Заблокированные атаки** - Счетчик с цветовой индикацией
- ✅ **Fail2ban** - Количество заблокированных IP
- ✅ **SSH сессии** - Активные подключения
- ✅ **Взломы** - Должно быть 0 (зеленый)
- ✅ **Входящие соединения** - TCP/UDP трафик
- ✅ **Отброшенные пакеты** - Firewall статистика
- ✅ **История блокировок** - Временная шкала

**Метрики Prometheus:**
```promql
# Заблокированные атаки
sum(increase(node_netstat_Tcp_InSegs[24h]))

# Fail2ban
fail2ban_banned_total

# SSH сессии
node_netstat_Tcp_CurrEstab

# Входящие соединения
rate(node_netstat_Tcp_InSegs[5m])
rate(node_netstat_Udp_InDatagrams[5m])
```

---

### 3. Мониторинг VPN (`vpn-monitoring-fixed.json`)

**Панели:**
- ✅ **Активные подключения** - Количество клиентов
- ✅ **Общий трафик** - Суммарная пропускная способность
- ✅ **Последний Handshake** - Время обмена ключами
- ✅ **VPN трафик** - Двунаправленный график
- ✅ **Трафик по клиентам** - Детализация
- ✅ **Статус клиентов** - Таблица подключений

**Метрики Prometheus:**
```promql
# Активные подключения
count(wireguard_latest_handshake_seconds < 180)

# Общий трафик
sum(rate(wireguard_received_bytes_total[5m]) + rate(wireguard_sent_bytes_total[5m])) * 8

# Последний Handshake
min(time() - wireguard_latest_handshake_seconds)

# Трафик по клиентам
rate(wireguard_received_bytes_total[5m]) * 8
```

---

## 🚀 Быстрый импорт

### Способ 1: Автоматический (PowerShell)

```powershell
cd grafana-dashboards
.\import-fixed-dashboards.ps1
```

**Что делает скрипт:**
1. Подключается к Grafana API
2. Импортирует все 3 исправленных дашборда
3. Перезаписывает старые версии (overwrite: true)
4. Показывает результаты и ссылки

---

### Способ 2: Ручной импорт

1. **Откройте Grafana**
   ```
   http://localhost:3000
   ```

2. **Войдите**
   - Логин: `admin`
   - Пароль: `admin`

3. **Импортируйте дашборды**
   - Dashboards → Import
   - Upload JSON file
   - Выберите файл:
     - `system-monitoring-fixed.json`
     - `security-monitoring-fixed.json`
     - `vpn-monitoring-fixed.json`
   - Import

---

## 🔧 Требования

### Prometheus Exporters

Для работы дашбордов нужны exporters:

#### 1. Node Exporter (системные метрики)

```bash
# Скачать
wget https://github.com/prometheus/node_exporter/releases/download/v1.7.0/node_exporter-1.7.0.linux-amd64.tar.gz
tar xvfz node_exporter-1.7.0.linux-amd64.tar.gz
sudo cp node_exporter-1.7.0.linux-amd64/node_exporter /usr/local/bin/

# Создать пользователя
sudo useradd -rs /bin/false node_exporter

# Создать systemd service
sudo tee /etc/systemd/system/node_exporter.service > /dev/null <<EOF
[Unit]
Description=Node Exporter
After=network.target

[Service]
User=node_exporter
Group=node_exporter
Type=simple
ExecStart=/usr/local/bin/node_exporter

[Install]
WantedBy=multi-user.target
EOF

# Запустить
sudo systemctl daemon-reload
sudo systemctl enable --now node_exporter

# Проверить
curl http://localhost:9100/metrics
```

#### 2. WireGuard Exporter (VPN метрики)

```bash
# Скачать
wget https://github.com/MindFlavor/prometheus_wireguard_exporter/releases/download/3.6.6/prometheus_wireguard_exporter-3.6.6-x86_64-unknown-linux-musl.tar.gz
tar xvfz prometheus_wireguard_exporter-3.6.6-x86_64-unknown-linux-musl.tar.gz
sudo cp prometheus_wireguard_exporter /usr/local/bin/

# Создать systemd service
sudo tee /etc/systemd/system/wireguard_exporter.service > /dev/null <<EOF
[Unit]
Description=WireGuard Exporter
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/prometheus_wireguard_exporter -n /etc/wireguard/wg0.conf

[Install]
WantedBy=multi-user.target
EOF

# Дать права на чтение конфига
sudo chmod 644 /etc/wireguard/wg0.conf

# Запустить
sudo systemctl daemon-reload
sudo systemctl enable --now wireguard_exporter

# Проверить
curl http://localhost:9586/metrics
```

#### 3. Fail2ban Exporter (опционально)

```bash
# Установить через pip
sudo pip3 install fail2ban-exporter

# Создать systemd service
sudo tee /etc/systemd/system/fail2ban_exporter.service > /dev/null <<EOF
[Unit]
Description=Fail2ban Exporter
After=network.target

[Service]
Type=simple
ExecStart=/usr/local/bin/fail2ban-exporter

[Install]
WantedBy=multi-user.target
EOF

# Запустить
sudo systemctl daemon-reload
sudo systemctl enable --now fail2ban_exporter

# Проверить
curl http://localhost:9191/metrics
```

---

### Настройка Prometheus

Добавьте exporters в `/etc/prometheus/prometheus.yml`:

```yaml
scrape_configs:
  # Node Exporter (системные метрики)
  - job_name: 'node'
    static_configs:
      - targets: ['localhost:9100']
  
  # WireGuard Exporter (VPN метрики)
  - job_name: 'wireguard'
    static_configs:
      - targets: ['localhost:9586']
  
  # Fail2ban Exporter (опционально)
  - job_name: 'fail2ban'
    static_configs:
      - targets: ['localhost:9191']
```

Перезапустите Prometheus:
```bash
sudo systemctl restart prometheus
```

Проверьте targets:
```
http://localhost:9090/targets
```

Все targets должны быть **UP** (зеленые).

---

## 🎨 Кастомизация

### Изменить интервал обновления

В JSON файле найдите:
```json
"refresh": "30s"
```

Измените на:
- `"10s"` - каждые 10 секунд
- `"1m"` - каждую минуту
- `"5m"` - каждые 5 минут

### Изменить пороги предупреждений

Найдите секцию `thresholds`:
```json
"thresholds": {
  "mode": "absolute",
  "steps": [
    {"value": 0, "color": "green"},
    {"value": 80, "color": "yellow"},
    {"value": 90, "color": "red"}
  ]
}
```

Измените значения `value` на нужные.

### Добавить новую панель

1. Откройте дашборд в Grafana
2. Нажмите "Add panel"
3. Настройте запрос Prometheus
4. Выберите тип визуализации
5. Save dashboard
6. Export JSON для сохранения

---

## 🐛 Troubleshooting

### Нет данных на графиках

**Проблема:** Графики пустые или показывают "No data"

**Решение:**
1. Проверьте Prometheus:
   ```bash
   systemctl status prometheus
   curl http://localhost:9090/api/v1/query?query=up
   ```

2. Проверьте exporters:
   ```bash
   systemctl status node_exporter
   systemctl status wireguard_exporter
   curl http://localhost:9100/metrics
   curl http://localhost:9586/metrics
   ```

3. Проверьте targets в Prometheus:
   ```
   http://localhost:9090/targets
   ```
   Все должны быть UP.

4. Проверьте Data Source в Grafana:
   - Configuration → Data Sources → Prometheus
   - Test connection
   - Должно быть "Data source is working"

---

### Ошибка импорта дашборда

**Проблема:** "Dashboard import failed"

**Решение:**
1. Проверьте Grafana:
   ```bash
   systemctl status grafana-server
   ```

2. Проверьте логин/пароль:
   - По умолчанию: admin/admin
   - Измените в скрипте если нужно

3. Попробуйте ручной импорт через UI

4. Проверьте формат JSON:
   ```bash
   cat system-monitoring-fixed.json | jq .
   ```

---

### WireGuard метрики не работают

**Проблема:** VPN дашборд пустой

**Решение:**
1. Дайте права на чтение конфига:
   ```bash
   sudo chmod 644 /etc/wireguard/wg0.conf
   ```

2. Перезапустите exporter:
   ```bash
   sudo systemctl restart wireguard_exporter
   ```

3. Проверьте метрики:
   ```bash
   curl http://localhost:9586/metrics | grep wireguard
   ```

4. Проверьте, что WireGuard работает:
   ```bash
   sudo wg show
   ```

---

## 📊 Сравнение: До и После

| Параметр | До (старые) | После (fixed) |
|----------|-------------|---------------|
| Дублирование | ❌ Есть | ✅ Нет |
| Тип графиков | graph (устарел) | timeseries (современный) |
| Данные | Статические | Динамические (Prometheus) |
| Пороги | Нет | Есть (цветовая индикация) |
| Легенды | Простые | С расчетами (mean, max) |
| Интерполяция | Линейная | Smooth (плавная) |
| Единицы | Не везде | Правильные (%, bps, s) |
| Фильтры | Нет | Есть (lo, veth исключены) |

---

## ✅ Чек-лист установки

- [ ] Установить Node Exporter
- [ ] Установить WireGuard Exporter
- [ ] Установить Fail2ban Exporter (опционально)
- [ ] Настроить Prometheus (добавить targets)
- [ ] Перезапустить Prometheus
- [ ] Проверить targets (все UP)
- [ ] Импортировать исправленные дашборды
- [ ] Проверить, что данные отображаются
- [ ] Сделать скриншоты для презентации

---

## 🔗 Полезные ссылки

- **Node Exporter:** https://github.com/prometheus/node_exporter
- **WireGuard Exporter:** https://github.com/MindFlavor/prometheus_wireguard_exporter
- **Prometheus:** https://prometheus.io/docs/
- **Grafana Dashboards:** https://grafana.com/grafana/dashboards/

---

## 💡 Рекомендации

1. **Используйте исправленные дашборды** (`*-fixed.json`)
2. **Настройте alerting** для критических метрик
3. **Создайте плейлист** для автоматической смены дашбордов
4. **Экспортируйте в PDF** для документации
5. **Добавьте в избранное** (звездочка) для быстрого доступа

---

**Дашборды исправлены и готовы к использованию!** 📊✅

**Следующий шаг:** Запустите `.\import-fixed-dashboards.ps1` и наслаждайтесь мониторингом без дублирования!
