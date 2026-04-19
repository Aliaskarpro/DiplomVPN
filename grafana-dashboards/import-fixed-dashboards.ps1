# Скрипт для импорта исправленных дашбордов в Grafana
# Убирает дублирование и улучшает визуализацию

$GRAFANA_URL = "http://localhost:3000"
$GRAFANA_USER = "admin"
$GRAFANA_PASS = "admin"

# Создаем базовую аутентификацию
$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes("${GRAFANA_USER}:${GRAFANA_PASS}"))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

Write-Host "=== Импорт исправленных дашбордов в Grafana ===" -ForegroundColor Cyan
Write-Host ""

# Массив дашбордов для импорта
$dashboards = @(
    @{
        file = "system-monitoring-fixed.json"
        name = "Мониторинг системы"
    },
    @{
        file = "security-monitoring-fixed.json"
        name = "Мониторинг безопасности"
    },
    @{
        file = "vpn-monitoring-fixed.json"
        name = "Мониторинг VPN"
    }
)

$successCount = 0
$failCount = 0

foreach ($dashboard in $dashboards) {
    Write-Host "Импорт: $($dashboard.name)..." -NoNewline
    
    try {
        # Читаем файл дашборда
        $dashboardJson = Get-Content -Path $dashboard.file -Raw | ConvertFrom-Json
        
        # Подготавливаем данные для импорта
        $importData = @{
            dashboard = $dashboardJson.dashboard
            overwrite = $true
            inputs = @()
        } | ConvertTo-Json -Depth 100
        
        # Отправляем запрос на импорт
        $response = Invoke-RestMethod -Uri "$GRAFANA_URL/api/dashboards/db" `
            -Method Post `
            -Headers $headers `
            -Body $importData `
            -ErrorAction Stop
        
        Write-Host " ✓ Успешно" -ForegroundColor Green
        Write-Host "  URL: $GRAFANA_URL$($response.url)" -ForegroundColor Gray
        $successCount++
    }
    catch {
        Write-Host " ✗ Ошибка" -ForegroundColor Red
        Write-Host "  Детали: $($_.Exception.Message)" -ForegroundColor Gray
        $failCount++
    }
    
    Write-Host ""
}

Write-Host "=== Результаты ===" -ForegroundColor Cyan
Write-Host "Успешно импортировано: $successCount" -ForegroundColor Green
Write-Host "Ошибок: $failCount" -ForegroundColor $(if ($failCount -gt 0) { "Red" } else { "Gray" })
Write-Host ""

if ($successCount -gt 0) {
    Write-Host "Откройте Grafana: $GRAFANA_URL" -ForegroundColor Yellow
    Write-Host "Логин: $GRAFANA_USER" -ForegroundColor Gray
    Write-Host "Пароль: $GRAFANA_PASS" -ForegroundColor Gray
}
