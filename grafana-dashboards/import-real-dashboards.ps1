$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "aliaskarht277353!@"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Importing REAL-TIME dashboards..." -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

$dashboard = "real-system-dashboard.json"
$filePath = Join-Path $PSScriptRoot $dashboard

if (Test-Path $filePath) {
    Write-Host "Importing: $dashboard" -ForegroundColor Yellow
    
    try {
        $content = Get-Content $filePath -Raw | ConvertFrom-Json
        
        $payload = @{
            dashboard = $content.dashboard
            overwrite = $true
        } | ConvertTo-Json -Depth 100
        
        $response = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/db" -Method Post -Headers $headers -Body $payload
        
        Write-Host "SUCCESS: $($response.title)" -ForegroundColor Green
        Write-Host "URL: $grafanaUrl$($response.url)" -ForegroundColor Cyan
        Write-Host ""
    }
    catch {
        Write-Host "ERROR: $_" -ForegroundColor Red
        Write-Host ""
    }
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "Importing Node Exporter Full dashboard..." -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
Write-Host ""

# Import Node Exporter Full dashboard (ID: 1860)
$nodeExporterDashboard = @{
    dashboard = @{
        id = $null
        uid = $null
        title = "Node Exporter Full"
    }
    overwrite = $true
    inputs = @(
        @{
            name = "DS_PROMETHEUS"
            type = "datasource"
            pluginId = "prometheus"
            value = "prometheus"
        }
    )
    folderId = 0
} | ConvertTo-Json -Depth 10

try {
    # Download dashboard from Grafana.com
    $dashboardJson = Invoke-RestMethod -Uri "https://grafana.com/api/dashboards/1860/revisions/latest/download"
    
    $importPayload = @{
        dashboard = $dashboardJson
        overwrite = $true
        inputs = @(
            @{
                name = "DS_PROMETHEUS"
                type = "datasource"
                pluginId = "prometheus"
                value = "prometheus"
            }
        )
    } | ConvertTo-Json -Depth 100
    
    $response = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/import" -Method Post -Headers $headers -Body $importPayload
    
    Write-Host "SUCCESS: Node Exporter Full imported!" -ForegroundColor Green
    Write-Host "URL: $grafanaUrl$($response.importedUrl)" -ForegroundColor Cyan
    Write-Host ""
}
catch {
    Write-Host "ERROR importing Node Exporter: $_" -ForegroundColor Red
    Write-Host ""
}

Write-Host "========================================" -ForegroundColor Green
Write-Host "DONE! Real-time dashboards ready!" -ForegroundColor Green
Write-Host "Open: $grafanaUrl/dashboards" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Green
