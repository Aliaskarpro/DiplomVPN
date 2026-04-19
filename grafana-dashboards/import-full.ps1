$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "aliaskarht277353!@"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

# Delete old simple dashboards
Write-Host "Deleting old dashboards..." -ForegroundColor Yellow
try {
    Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/uid/ede13dc6-6525-452f-97f1-dd1767d54b54" -Method Delete -Headers $headers -ErrorAction SilentlyContinue
    Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/uid/2879fe67-35a5-4bcb-bcf4-03ee2379553c" -Method Delete -Headers $headers -ErrorAction SilentlyContinue
    Write-Host "Old dashboards deleted" -ForegroundColor Green
} catch {
    Write-Host "No old dashboards to delete" -ForegroundColor Gray
}

Write-Host ""
Write-Host "Importing full dashboards..." -ForegroundColor Cyan

$dashboards = @("full-system-dashboard.json", "full-security-dashboard.json")

foreach ($dashboard in $dashboards) {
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
            
            Write-Host "  SUCCESS: $($response.title)" -ForegroundColor Green
            Write-Host "  URL: $grafanaUrl$($response.url)" -ForegroundColor Cyan
            Write-Host ""
        }
        catch {
            Write-Host "  ERROR: $_" -ForegroundColor Red
            Write-Host ""
        }
    }
}

Write-Host "========================================" -ForegroundColor Cyan
Write-Host "DONE! Full dashboards imported!" -ForegroundColor Green
Write-Host "Open: $grafanaUrl/dashboards" -ForegroundColor Cyan
Write-Host "========================================" -ForegroundColor Cyan
