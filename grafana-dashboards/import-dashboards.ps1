# Импорт дашбордов в Grafana
$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "admin"

# Создаем credentials
$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

# Список дашбордов
$dashboards = @(
    "system-monitoring.json",
    "security-monitoring.json",
    "vpn-monitoring.json"
)

Write-Host "🚀 Начинаем импорт дашбордов в Grafana..." -ForegroundColor Cyan
Write-Host ""

foreach ($dashboard in $dashboards) {
    $filePath = Join-Path $PSScriptRoot $dashboard
    
    if (Test-Path $filePath) {
        Write-Host "📊 Импортируем: $dashboard" -ForegroundColor Yellow
        
        try {
            $content = Get-Content $filePath -Raw | ConvertFrom-Json
            
            # Оборачиваем в нужный формат для API
            $payload = @{
                dashboard = $content.dashboard
                overwrite = $true
            } | ConvertTo-Json -Depth 100
            
            $response = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/db" -Method Post -Headers $headers -Body $payload
            
            Write-Host "   ✅ Успешно импортирован: $($response.title)" -ForegroundColor Green
            Write-Host "   📍 URL: $grafanaUrl$($response.url)" -ForegroundColor Gray
            Write-Host ""
        }
        catch {
            Write-Host "   ❌ Ошибка при импорте: $_" -ForegroundColor Red
            Write-Host ""
        }
    }
    else {
        Write-Host "   ⚠️  Файл не найден: $filePath" -ForegroundColor Red
        Write-Host ""
    }
}

Write-Host "✅ Импорт завершен!" -ForegroundColor Green
Write-Host ""
Write-Host "🌐 Откройте Grafana: $grafanaUrl/dashboards" -ForegroundColor Cyan
