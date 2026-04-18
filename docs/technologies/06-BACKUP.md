# 💾 Резервное копирование

**Этап:** 6 - Резервное копирование  
**Приоритет:** Средний  
**Время выполнения:** 3 часа

---

## 📖 Описание

Резервное копирование - важная часть администрирования сервера. Позволяет быстро восстановить систему в случае сбоя или ошибки конфигурации.

---

## 🎯 Цели

1. **Автоматизация бэкапов** - регулярное создание резервных копий
2. **Безопасное хранение** - защита данных бэкапов
3. **Быстрое восстановление** - возможность быстро вернуть систему в рабочее состояние
4. **Документация** - инструкции по созданию и восстановлению

---

## 🔧 Используемые технологии

### 1. rsync - синхронизация файлов

**rsync** - утилита для эффективной синхронизации и передачи файлов.

#### Возможности:
- Инкрементальное копирование
- Сжатие данных
- Сохранение прав доступа
- Удаленное копирование

#### Установка:
```bash
# Обычно уже установлен
sudo apt install rsync
```

#### Основные опции:
```bash
-a  # архивный режим (сохраняет права, время, и т.д.)
-v  # подробный вывод
-z  # сжатие
-h  # человекочитаемый формат
-P  # показывать прогресс
--delete  # удалять файлы, которых нет в источнике
```

### 2. tar - архивация

**tar** - стандартная утилита для создания архивов.

#### Использование:
```bash
# Создание архива
tar -czf archive.tar.gz /path/to/directory

# Распаковка
tar -xzf archive.tar.gz

# Просмотр содержимого
tar -tzf archive.tar.gz
```

### 3. cron - планировщик задач

**cron** - демон для выполнения задач по расписанию.

#### Формат crontab:
```
# ┌───────────── минута (0 - 59)
# │ ┌───────────── час (0 - 23)
# │ │ ┌───────────── день месяца (1 - 31)
# │ │ │ ┌───────────── месяц (1 - 12)
# │ │ │ │ ┌───────────── день недели (0 - 6) (0 = воскресенье)
# │ │ │ │ │
# * * * * * команда
```

#### Примеры:
```bash
# Каждый день в 2:00
0 2 * * * /path/to/backup.sh

# Каждый час
0 * * * * /path/to/script.sh

# Каждый понедельник в 3:00
0 3 * * 1 /path/to/weekly-backup.sh
```

---

## 📋 Задачи этапа

### 6.1 Настройка автоматического бэкапа

#### Задачи:
- [ ] Создать скрипт резервного копирования
- [ ] Настроить cron для автоматического запуска
- [ ] Настроить хранение бэкапов
- [ ] Протестировать восстановление

#### Скрипт резервного копирования:
```bash
#!/bin/bash
# scripts/auto-backup.sh

# Конфигурация
BACKUP_DIR="/var/backups/firewall"
DATE=$(date +%Y%m%d-%H%M%S)
BACKUP_NAME="backup-$DATE"
RETENTION_DAYS=7

# Создать директорию для бэкапов
mkdir -p $BACKUP_DIR

echo "=== Начало резервного копирования ==="
echo "Дата: $(date)"
echo ""

# 1. Бэкап правил iptables
echo "Сохранение правил iptables..."
sudo iptables-save > $BACKUP_DIR/$BACKUP_NAME-iptables.rules
echo "✓ Правила iptables сохранены"

# 2. Бэкап конфигурации WireGuard
echo "Сохранение конфигурации WireGuard..."
sudo cp -r /etc/wireguard $BACKUP_DIR/$BACKUP_NAME-wireguard
echo "✓ Конфигурация WireGuard сохранена"

# 3. Бэкап конфигурации SSH
echo "Сохранение конфигурации SSH..."
sudo cp /etc/ssh/sshd_config $BACKUP_DIR/$BACKUP_NAME-sshd_config
echo "✓ Конфигурация SSH сохранена"

# 4. Бэкап конфигурации Fail2ban
if [ -d "/etc/fail2ban" ]; then
    echo "Сохранение конфигурации Fail2ban..."
    sudo cp -r /etc/fail2ban $BACKUP_DIR/$BACKUP_NAME-fail2ban
    echo "✓ Конфигурация Fail2ban сохранена"
fi

# 5. Бэкап системных настроек
echo "Сохранение системных настроек..."
sudo cp /etc/sysctl.conf $BACKUP_DIR/$BACKUP_NAME-sysctl.conf
echo "✓ Системные настройки сохранены"

# 6. Создать архив
echo "Создание архива..."
cd $BACKUP_DIR
tar -czf $BACKUP_NAME.tar.gz $BACKUP_NAME-*
rm -rf $BACKUP_NAME-*
echo "✓ Архив создан: $BACKUP_NAME.tar.gz"

# 7. Удалить старые бэкапы
echo "Удаление старых бэкапов (старше $RETENTION_DAYS дней)..."
find $BACKUP_DIR -name "backup-*.tar.gz" -mtime +$RETENTION_DAYS -delete
echo "✓ Старые бэкапы удалены"

# 8. Показать размер бэкапа
BACKUP_SIZE=$(du -h $BACKUP_DIR/$BACKUP_NAME.tar.gz | cut -f1)
echo ""
echo "=== Резервное копирование завершено ==="
echo "Файл: $BACKUP_NAME.tar.gz"
echo "Размер: $BACKUP_SIZE"
echo "Путь: $BACKUP_DIR"
echo ""

# 9. Отправить уведомление (опционально)
# echo "Бэкап завершен: $BACKUP_NAME.tar.gz ($BACKUP_SIZE)" | mail -s "Backup Success" admin@example.com
```

#### Сделать скрипт исполняемым:
```bash
chmod +x scripts/auto-backup.sh
```

#### Настройка cron:
```bash
# Открыть crontab
sudo crontab -e

# Добавить задачу (каждый день в 2:00)
0 2 * * * /path/to/scripts/auto-backup.sh >> /var/log/backup.log 2>&1

# Или каждые 6 часов
0 */6 * * * /path/to/scripts/auto-backup.sh >> /var/log/backup.log 2>&1
```

### 6.2 Скрипт восстановления

```bash
#!/bin/bash
# scripts/restore-backup.sh

# Проверка аргументов
if [ $# -eq 0 ]; then
    echo "Использование: $0 <файл-бэкапа>"
    echo "Пример: $0 /var/backups/firewall/backup-20260419-020000.tar.gz"
    exit 1
fi

BACKUP_FILE=$1
RESTORE_DIR="/tmp/restore-$(date +%Y%m%d-%H%M%S)"

# Проверка существования файла
if [ ! -f "$BACKUP_FILE" ]; then
    echo "Ошибка: Файл $BACKUP_FILE не найден"
    exit 1
fi

echo "=== Начало восстановления из бэкапа ==="
echo "Файл: $BACKUP_FILE"
echo ""

# Создать временную директорию
mkdir -p $RESTORE_DIR

# Распаковать архив
echo "Распаковка архива..."
tar -xzf $BACKUP_FILE -C $RESTORE_DIR
echo "✓ Архив распакован"

# Восстановить правила iptables
if [ -f "$RESTORE_DIR/backup-*-iptables.rules" ]; then
    echo "Восстановление правил iptables..."
    sudo iptables-restore < $RESTORE_DIR/backup-*-iptables.rules
    sudo netfilter-persistent save
    echo "✓ Правила iptables восстановлены"
fi

# Восстановить конфигурацию WireGuard
if [ -d "$RESTORE_DIR/backup-*-wireguard" ]; then
    echo "Восстановление конфигурации WireGuard..."
    sudo cp -r $RESTORE_DIR/backup-*-wireguard/* /etc/wireguard/
    sudo systemctl restart wg-quick@wg0
    echo "✓ Конфигурация WireGuard восстановлена"
fi

# Восстановить конфигурацию SSH
if [ -f "$RESTORE_DIR/backup-*-sshd_config" ]; then
    echo "Восстановление конфигурации SSH..."
    sudo cp $RESTORE_DIR/backup-*-sshd_config /etc/ssh/sshd_config
    sudo systemctl restart sshd
    echo "✓ Конфигурация SSH восстановлена"
fi

# Восстановить конфигурацию Fail2ban
if [ -d "$RESTORE_DIR/backup-*-fail2ban" ]; then
    echo "Восстановление конфигурации Fail2ban..."
    sudo cp -r $RESTORE_DIR/backup-*-fail2ban/* /etc/fail2ban/
    sudo systemctl restart fail2ban
    echo "✓ Конфигурация Fail2ban восстановлена"
fi

# Восстановить системные настройки
if [ -f "$RESTORE_DIR/backup-*-sysctl.conf" ]; then
    echo "Восстановление системных настроек..."
    sudo cp $RESTORE_DIR/backup-*-sysctl.conf /etc/sysctl.conf
    sudo sysctl -p
    echo "✓ Системные настройки восстановлены"
fi

# Очистка
echo "Очистка временных файлов..."
rm -rf $RESTORE_DIR
echo "✓ Временные файлы удалены"

echo ""
echo "=== Восстановление завершено ==="
echo "Проверьте работу всех служб:"
echo "  sudo systemctl status wg-quick@wg0"
echo "  sudo systemctl status sshd"
echo "  sudo systemctl status fail2ban"
echo "  sudo iptables -L -n -v"
echo ""
```

#### Сделать скрипт исполняемым:
```bash
chmod +x scripts/restore-backup.sh
```

### 6.3 Удаленное резервное копирование

#### Копирование на удаленный сервер:
```bash
#!/bin/bash
# scripts/remote-backup.sh

BACKUP_DIR="/var/backups/firewall"
REMOTE_USER="backup-user"
REMOTE_HOST="backup-server.com"
REMOTE_DIR="/backups/firewall"

# Последний бэкап
LATEST_BACKUP=$(ls -t $BACKUP_DIR/backup-*.tar.gz | head -1)

if [ -z "$LATEST_BACKUP" ]; then
    echo "Ошибка: Бэкапы не найдены"
    exit 1
fi

echo "Отправка бэкапа на удаленный сервер..."
echo "Файл: $LATEST_BACKUP"

# Копирование через rsync
rsync -avz -e "ssh -i /path/to/key" \
    $LATEST_BACKUP \
    $REMOTE_USER@$REMOTE_HOST:$REMOTE_DIR/

if [ $? -eq 0 ]; then
    echo "✓ Бэкап успешно отправлен"
else
    echo "✗ Ошибка при отправке бэкапа"
    exit 1
fi
```

---

## 📊 Список файлов для бэкапа

### Критически важные:
- `/etc/iptables/rules.v4` - правила firewall
- `/etc/wireguard/` - конфигурация VPN
- `/etc/ssh/sshd_config` - конфигурация SSH
- `/etc/fail2ban/` - конфигурация Fail2ban
- `/etc/sysctl.conf` - системные параметры

### Важные:
- `/etc/hosts` - DNS записи
- `/etc/network/interfaces` - сетевые интерфейсы
- `/etc/crontab` - задачи cron
- `/var/log/` - логи (выборочно)

### Опционально:
- Домашние директории пользователей
- Базы данных (если есть)
- Веб-сервер конфигурация (если есть)

---

## 🧪 Тестирование восстановления

### Процедура тестирования:
```bash
# 1. Создать бэкап
sudo ./scripts/auto-backup.sh

# 2. Изменить конфигурацию (для теста)
sudo iptables -A INPUT -p tcp --dport 9999 -j ACCEPT

# 3. Проверить изменение
sudo iptables -L -n -v | grep 9999

# 4. Восстановить из бэкапа
sudo ./scripts/restore-backup.sh /var/backups/firewall/backup-*.tar.gz

# 5. Проверить восстановление
sudo iptables -L -n -v | grep 9999
# Правило должно исчезнуть
```

---

## 📁 Структура бэкапов

```
/var/backups/firewall/
├── backup-20260419-020000.tar.gz
├── backup-20260420-020000.tar.gz
├── backup-20260421-020000.tar.gz
└── backup-20260422-020000.tar.gz

Каждый архив содержит:
├── backup-YYYYMMDD-HHMMSS-iptables.rules
├── backup-YYYYMMDD-HHMMSS-wireguard/
├── backup-YYYYMMDD-HHMMSS-sshd_config
├── backup-YYYYMMDD-HHMMSS-fail2ban/
└── backup-YYYYMMDD-HHMMSS-sysctl.conf
```

---

## 📚 Документация по бэкапу

### 6.2 Документация

**Файл:** `docs/guides/BACKUP_GUIDE.md`

```markdown
# Руководство по резервному копированию

## Создание бэкапа

### Вручную:
```bash
sudo /path/to/scripts/auto-backup.sh
```

### Автоматически:
Бэкапы создаются автоматически каждый день в 2:00

## Восстановление из бэкапа

### Список доступных бэкапов:
```bash
ls -lh /var/backups/firewall/
```

### Восстановление:
```bash
sudo /path/to/scripts/restore-backup.sh /var/backups/firewall/backup-YYYYMMDD-HHMMSS.tar.gz
```

## Проверка бэкапов

### Просмотр содержимого:
```bash
tar -tzf /var/backups/firewall/backup-YYYYMMDD-HHMMSS.tar.gz
```

### Проверка размера:
```bash
du -h /var/backups/firewall/
```

## Удаленное копирование

### Отправка на удаленный сервер:
```bash
sudo /path/to/scripts/remote-backup.sh
```
```

---

## ✅ Чек-лист

- [ ] Создан скрипт резервного копирования
- [ ] Создан скрипт восстановления
- [ ] Настроен cron для автоматического запуска
- [ ] Настроено хранение бэкапов
- [ ] Настроено удаление старых бэкапов
- [ ] Протестировано восстановление
- [ ] Создана документация
- [ ] Настроено удаленное копирование (опционально)

---

## 📚 Полезные ресурсы

- [rsync documentation](https://rsync.samba.org/documentation.html)
- [tar manual](https://www.gnu.org/software/tar/manual/)
- [cron documentation](https://man7.org/linux/man-pages/man5/crontab.5.html)

---

**Предыдущий этап:** [05-VISUALIZATION-PRESENTATION.md](./05-VISUALIZATION-PRESENTATION.md)  
**Следующий этап:** [07-FINAL-CHECK.md](./07-FINAL-CHECK.md)
