# ============================================
# СКРИПТ ЗАПУСКА VPN И УДАЛЕННОГО РАБОЧЕГО СТОЛА
# ============================================

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  VPN + RDP ПОДКЛЮЧЕНИЕ" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# ============================================
# ШАГ 1: ПРОВЕРКА WIREGUARD
# ============================================
Write-Host "[1/5] Проверка WireGuard..." -ForegroundColor Yellow

$wgPath = "C:\Program Files\WireGuard\wireguard.exe"
if (-not (Test-Path $wgPath)) {
    Write-Host "ОШИБКА: WireGuard не установлен!" -ForegroundColor Red
    Write-Host "Скачайте с: https://www.wireguard.com/install/" -ForegroundColor Yellow
    exit 1
}
Write-Host "✓ WireGuard установлен" -ForegroundColor Green

# ============================================
# ШАГ 2: ОТКЛЮЧЕНИЕ СУЩЕСТВУЮЩИХ ТУННЕЛЕЙ
# ============================================
Write-Host ""
Write-Host "[2/5] Отключение существующих туннелей..." -ForegroundColor Yellow

try {
    & $wgPath /uninstalltunnelservice "client1-REAL" 2>$null
    Start-Sleep -Seconds 2
    Write-Host "✓ Существующие туннели отключены" -ForegroundColor Green
} catch {
    Write-Host "! Туннели не были активны" -ForegroundColor Gray
}

# ============================================
# ШАГ 3: ПОДКЛЮЧЕНИЕ VPN
# ============================================
Write-Host ""
Write-Host "[3/5] Подключение к VPN..." -ForegroundColor Yellow

$configPath = Join-Path $PSScriptRoot "wireguard-clients\client1-REAL.conf"

if (-not (Test-Path $configPath)) {
    Write-Host "ОШИБКА: Конфигурация не найдена: $configPath" -ForegroundColor Red
    exit 1
}

try {
    & $wgPath /installtunnelservice $configPath
    Start-Sleep -Seconds 3
    Write-Host "✓ VPN туннель создан" -ForegroundColor Green
} catch {
    Write-Host "ОШИБКА при создании туннеля: $_" -ForegroundColor Red
    exit 1
}

# ============================================
# ШАГ 4: ПРОВЕРКА ПОДКЛЮЧЕНИЯ
# ============================================
Write-Host ""
Write-Host "[4/5] Проверка подключения..." -ForegroundColor Yellow

# Проверка интерфейса
$vpnInterface = Get-NetAdapter | Where-Object { $_.Name -like "*client1*" -or $_.InterfaceDescription -like "*WireGuard*" }

if ($vpnInterface) {
    Write-Host "✓ VPN интерфейс активен: $($vpnInterface.Name)" -ForegroundColor Green
    Write-Host "  Статус: $($vpnInterface.Status)" -ForegroundColor Gray
} else {
    Write-Host "⚠ VPN интерфейс не найден" -ForegroundColor Yellow
}

# Проверка IP адреса
Write-Host ""
Write-Host "Проверка IP адреса VPN..." -ForegroundColor Gray
$vpnIP = (Get-NetIPAddress -InterfaceAlias "*client1*" -AddressFamily IPv4 -ErrorAction SilentlyContinue).IPAddress

if ($vpnIP) {
    Write-Host "✓ VPN IP адрес: $vpnIP" -ForegroundColor Green
} else {
    Write-Host "⚠ VPN IP адрес не назначен" -ForegroundColor Yellow
}

# Пинг сервера через VPN
Write-Host ""
Write-Host "Проверка связи с сервером..." -ForegroundColor Gray
$pingResult = Test-Connection -ComputerName 10.9.0.1 -Count 2 -Quiet -ErrorAction SilentlyContinue

if ($pingResult) {
    Write-Host "✓ Сервер VPN доступен (10.9.0.1)" -ForegroundColor Green
} else {
    Write-Host "✗ Сервер VPN недоступен (10.9.0.1)" -ForegroundColor Red
    Write-Host ""
    Write-Host "ДИАГНОСТИКА ПРОБЛЕМЫ:" -ForegroundColor Yellow
    Write-Host "1. Проверьте, что на сервере запущен WireGuard:" -ForegroundColor Gray
    Write-Host "   sudo systemctl status wg-quick@wg0" -ForegroundColor Gray
    Write-Host ""
    Write-Host "2. Проверьте, что ваш клиент добавлен на сервере:" -ForegroundColor Gray
    Write-Host "   sudo wg show" -ForegroundColor Gray
    Write-Host ""
    Write-Host "3. Проверьте firewall на сервере:" -ForegroundColor Gray
    Write-Host "   sudo iptables -L -n -v | grep 51820" -ForegroundColor Gray
    Write-Host ""
    Write-Host "4. Проверьте IP forwarding на сервере:" -ForegroundColor Gray
    Write-Host "   cat /proc/sys/net/ipv4/ip_forward" -ForegroundColor Gray
    Write-Host "   (должно быть 1)" -ForegroundColor Gray
    Write-Host ""
    
    $continue = Read-Host "Продолжить подключение RDP? (y/n)"
    if ($continue -ne "y") {
        exit 1
    }
}

# ============================================
# ШАГ 5: ПОДКЛЮЧЕНИЕ RDP
# ============================================
Write-Host ""
Write-Host "[5/5] Запуск удаленного рабочего стола..." -ForegroundColor Yellow

# IP адрес сервера через VPN
$serverIP = "10.9.0.1"

Write-Host ""
Write-Host "Подключение к: $serverIP" -ForegroundColor Cyan
Write-Host "Пользователь: root" -ForegroundColor Gray
Write-Host ""

# Запуск RDP
try {
    Start-Process "mstsc.exe" -ArgumentList "/v:$serverIP"
    Write-Host "✓ RDP клиент запущен" -ForegroundColor Green
} catch {
    Write-Host "ОШИБКА при запуске RDP: $_" -ForegroundColor Red
    exit 1
}

Write-Host ""
Write-Host "========================================" -ForegroundColor Cyan
Write-Host "  ПОДКЛЮЧЕНИЕ ЗАВЕРШЕНО" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Для отключения VPN выполните:" -ForegroundColor Yellow
Write-Host '  & "C:\Program Files\WireGuard\wireguard.exe" /uninstalltunnelservice client1-REAL' -ForegroundColor Gray
Write-Host ""
Write-Host "Для просмотра статуса VPN:" -ForegroundColor Yellow
Write-Host '  Get-NetAdapter | Where-Object { $_.InterfaceDescription -like "*WireGuard*" }' -ForegroundColor Gray
Write-Host ""
