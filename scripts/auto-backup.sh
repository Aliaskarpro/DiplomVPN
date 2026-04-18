#!/bin/bash
# scripts/auto-backup.sh
# Скрипт автоматического резервного копирования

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
