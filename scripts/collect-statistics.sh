#!/bin/bash
# scripts/collect-statistics.sh
# Скрипт сбора статистики для диплома

OUTPUT_DIR="docs/statistics"
OUTPUT_FILE="$OUTPUT_DIR/stats-$(date +%Y%m%d-%H%M%S).md"

mkdir -p $OUTPUT_DIR

cat > $OUTPUT_FILE << 'EOF'
# Статистика безопасности

**Дата:** $(date)

## Firewall статистика

### Правила iptables:
```
$(sudo iptables -L -n -v)
```

### Заблокированные пакеты:
```
$(sudo iptables -L -n -v | grep DROP)
```

### Топ-10 атакующих IP:
```
$(sudo grep "FIREWALL-DROP" /var/log/kern.log 2>/dev/null | awk '{print $11}' | sort | uniq -c | sort -rn | head -10)
```

## Fail2ban статистика

```
$(sudo fail2ban-client status 2>/dev/null || echo "Fail2ban не установлен")
```

## VPN статистика

```
$(sudo wg show 2>/dev/null || echo "WireGuard не запущен")
```

## Системная нагрузка

### Uptime:
```
$(uptime)
```

### Память:
```
$(free -h)
```

### Диск:
```
$(df -h)
```

## Сетевая статистика

```
$(vnstat -d 2>/dev/null || echo "vnstat не установлен")
```

EOF

# Обработать переменные в файле
eval "cat > $OUTPUT_FILE << 'EVALEOF'
$(cat $OUTPUT_FILE)
EVALEOF"

echo "Статистика сохранена в $OUTPUT_FILE"
