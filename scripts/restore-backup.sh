#!/bin/bash
# scripts/restore-backup.sh
# Скрипт восстановления из резервной копии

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
if ls $RESTORE_DIR/backup-*-iptables.rules 1> /dev/null 2>&1; then
    echo "Восстановление правил iptables..."
    sudo iptables-restore < $RESTORE_DIR/backup-*-iptables.rules
    sudo netfilter-persistent save
    echo "✓ Правила iptables восстановлены"
fi

# Восстановить конфигурацию WireGuard
if ls -d $RESTORE_DIR/backup-*-wireguard 1> /dev/null 2>&1; then
    echo "Восстановление конфигурации WireGuard..."
    sudo cp -r $RESTORE_DIR/backup-*-wireguard/* /etc/wireguard/
    sudo systemctl restart wg-quick@wg0
    echo "✓ Конфигурация WireGuard восстановлена"
fi

# Восстановить конфигурацию SSH
if ls $RESTORE_DIR/backup-*-sshd_config 1> /dev/null 2>&1; then
    echo "Восстановление конфигурации SSH..."
    sudo cp $RESTORE_DIR/backup-*-sshd_config /etc/ssh/sshd_config
    sudo systemctl restart sshd
    echo "✓ Конфигурация SSH восстановлена"
fi

# Восстановить конфигурацию Fail2ban
if ls -d $RESTORE_DIR/backup-*-fail2ban 1> /dev/null 2>&1; then
    echo "Восстановление конфигурации Fail2ban..."
    sudo cp -r $RESTORE_DIR/backup-*-fail2ban/* /etc/fail2ban/
    sudo systemctl restart fail2ban
    echo "✓ Конфигурация Fail2ban восстановлена"
fi

# Восстановить системные настройки
if ls $RESTORE_DIR/backup-*-sysctl.conf 1> /dev/null 2>&1; then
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
