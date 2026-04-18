#!/bin/bash
# scripts/analyze-firewall-logs.sh
# Скрипт анализа логов firewall

echo "=== Анализ логов firewall ==="
echo "Дата: $(date)"
echo ""

echo "=== Заблокированные пакеты (последние 20) ==="
sudo grep "FIREWALL-DROP" /var/log/kern.log | tail -20
echo ""

echo "=== Попытки сканирования портов ==="
sudo grep "PORT-SCAN" /var/log/kern.log | tail -10
echo ""

echo "=== SYN flood атаки ==="
sudo grep "SYN-FLOOD" /var/log/kern.log | tail -10
echo ""

echo "=== Статистика по IP адресам (топ-10) ==="
sudo grep "FIREWALL-DROP" /var/log/kern.log | awk '{print $11}' | sort | uniq -c | sort -rn | head -10
echo ""

echo "=== INVALID пакеты ==="
sudo grep "INVALID" /var/log/kern.log | tail -10
echo ""

echo "=== Общая статистика ==="
echo "Всего заблокировано пакетов: $(sudo grep "FIREWALL-DROP" /var/log/kern.log | wc -l)"
echo "Попыток сканирования портов: $(sudo grep "PORT-SCAN" /var/log/kern.log | wc -l)"
echo "SYN flood атак: $(sudo grep "SYN-FLOOD" /var/log/kern.log | wc -l)"
echo "INVALID пакетов: $(sudo grep "INVALID" /var/log/kern.log | wc -l)"
echo ""

echo "=== Анализ завершен ==="
