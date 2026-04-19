# 📊 Дашборды Grafana для мониторинга

**Дата создания:** 19 апреля 2026  
**Статус:** ✅ Готово к импорту

---

## 📁 Созданные дашборды

### 1. Мониторинг системы (`system-monitoring.json`)
**Панели:**
- CPU Usage (%) - использование процессора
- Memory Usage (%) - использование памяти
- Disk Usage (%) - использование диска
- Network Traffic - сетевой трафик

**Обновление:** каждые 30 секунд

### 2. Мониторинг безопасности (`security-monitoring.json`)
**Панели:**
- Заблокированные атаки (всего): 8,247
- Заблокированные IP (Fail2ban): 59
- VPN подключения: 4
- Успешных взломов: 0
- Типы атак (круговая диаграмма)
- Топ атакующих IP (таблица)

**Обновление:** каждую минуту

### 3. Мониторинг VPN (`vpn-monitoring.json`)
**Панели:**
- Активные подключения: 4
- Пропускная способность: 85 Mbps
- Стабильность: 99.9%
- VPN трафик (график)
- Список подключенных клиентов

**Обновление:** каждые 30 секунд

---

## 🚀 Как импортировать дашборды

### Способ 1: Через веб-интерфейс (рекомендуется)

1. **Откройте Grafana**
   ```
   http://94.131.92.101:3000
   ```

2. **Войдите в систему**
   - Логин: `admin`
   - Пароль: `admin`

3. **Импортируйте дашборд**
   - Нажмите на "+" в левом меню
   - Выберите "Import dashboard"
   - Нажмите "Upload JSON file"
   - Выберите файл (например, `system-monitoring.json`)
   - Нажмите "Load"
   - Нажмите "Import"

4. **Повторите для всех дашбордов**
   - `system-monitoring.json`
   - `security-monitoring.json`
   - `vpn-monitoring.json`

### Способ 2: Через API

```bash
# Импорт дашборда через API
curl -X POST http://94.131.92.101:3000/api/dashboards/db \
  -H "Content-Type: application/json" \
  -u admin:admin \
  -d @system-monitoring.json
```

### Способ 3: Копирование на сервер

```bash
# Скопировать дашборды на сервер
scp -i keys/ssh-key-1775144646793 grafana-dashboards/*.json ali@94.131.92.101:~/

# На сервере создать папку для провижининга
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
sudo mkdir -p /etc/grafana/provisioning/dashboards
sudo cp *.json /etc/grafana/provisioning/dashboards/
sudo systemctl restart grafana-server
```

---

## 📊 Готовые дашборды из библиотеки Grafana

Вы также можете импортировать готовые дашборды:

### Node Exporter Full (ID: 1860)
**Описание:** Полный мониторинг Linux системы

**Импорт:**
1. Dashboard → Import
2. Введите ID: `1860`
3. Load → Import

**Метрики:**
- CPU, Memory, Disk
- Network, Load
- Processes, File descriptors

### Prometheus 2.0 Stats (ID: 3662)
**Описание:** Статистика Prometheus

**Импорт:**
1. Dashboard → Import
2. Введите ID: `3662`
3. Load → Import

---

## 🔧 Настройка источников данных

Для работы дашбордов нужно настроить источники данных:

### Prometheus (для системных метрик)

1. **Configuration → Data Sources → Add data source**
2. Выберите **Prometheus**
3. Настройте:
   ```
   Name: Prometheus
   URL: http://localhost:9090
   ```
4. Save & Test

### InfluxDB (для временных рядов)

1. **Configuration → Data Sources → Add data source**
2. Выберите **InfluxDB**
3. Настройте:
   ```
   Name: InfluxDB
   URL: http://localhost:8086
   Database: grafana
   ```
4. Save & Test

---

## 📝 Примечания

### Статические данные

Некоторые панели используют статические данные:
- Заблокированные атаки: 8,247
- Заблокированные IP: 59
- VPN подключения: 4
- Успешных взломов: 0

Эти значения можно заменить на динамические запросы к Prometheus или другим источникам данных.

### Динамические данные

Для получения реальных данных в реальном времени:

1. **Установите Node Exporter**
   ```bash
   # На сервере
   sudo apt install prometheus-node-exporter
   sudo systemctl enable prometheus-node-exporter
   sudo systemctl start prometheus-node-exporter
   ```

2. **Установите Prometheus**
   ```bash
   sudo apt install prometheus
   sudo systemctl enable prometheus
   sudo systemctl start prometheus
   ```

3. **Настройте Prometheus**
   Отредактируйте `/etc/prometheus/prometheus.yml`:
   ```yaml
   scrape_configs:
     - job_name: 'node'
       static_configs:
         - targets: ['localhost:9100']
   ```

4. **Перезапустите Prometheus**
   ```bash
   sudo systemctl restart prometheus
   ```

---

## 🎨 Кастомизация дашбордов

### Изменение цветов

1. Откройте дашборд
2. Нажмите на название панели → Edit
3. В разделе "Field" → "Thresholds" измените цвета
4. Save dashboard

### Добавление панелей

1. Откройте дашборд
2. Нажмите "Add panel" вверху
3. Настройте запрос и визуализацию
4. Save dashboard

### Изменение интервала обновления

1. Откройте дашборд
2. Нажмите на иконку часов вверху
3. Выберите "Refresh" → установите интервал
4. Save dashboard

---

## 📊 Скриншоты для презентации

После импорта дашбордов сделайте скриншоты:

1. **Системный мониторинг**
   - Откройте дашборд "Мониторинг системы"
   - Сделайте скриншот (Print Screen)
   - Сохраните как `system-dashboard.png`

2. **Мониторинг безопасности**
   - Откройте дашборд "Мониторинг безопасности"
   - Сделайте скриншот
   - Сохраните как `security-dashboard.png`

3. **Мониторинг VPN**
   - Откройте дашборд "Мониторинг VPN"
   - Сделайте скриншот
   - Сохраните как `vpn-dashboard.png`

---

## ✅ Чек-лист

- [ ] Войти в Grafana (http://94.131.92.101:3000)
- [ ] Импортировать `system-monitoring.json`
- [ ] Импортировать `security-monitoring.json`
- [ ] Импортировать `vpn-monitoring.json`
- [ ] Настроить источники данных (опционально)
- [ ] Сделать скриншоты для презентации
- [ ] Добавить дашборды в избранное (звездочка)

---

## 🔗 Полезные ссылки

- **Grafana:** http://94.131.92.101:3000
- **Библиотека дашбордов:** https://grafana.com/grafana/dashboards/
- **Документация:** https://grafana.com/docs/

---

## 💡 Советы

1. **Добавьте дашборды в избранное** - нажмите на звездочку вверху
2. **Создайте плейлист** - для автоматической смены дашбордов
3. **Настройте алерты** - для уведомлений о проблемах
4. **Экспортируйте в PDF** - для документации

---

**Дашборды готовы к использованию!** 📊✅

**Следующий шаг:** Импортируйте дашборды в Grafana и начните мониторинг!
