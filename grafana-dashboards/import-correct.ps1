$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "aliaskarht277353!@"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

$dashboards = @("dashboard-system.json", "dashboard-security.json")

Write-Host "Importing dashboards to Grafana..."

foreach ($dashboard in $dashboards) {
    $filePath = Join-Path $PSScriptRoot $dashboard
    
    if (Test-Path $filePath) {
        Write-Host "Importing: $dashboard"
        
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
}

Write-Host "DONE! Dashboards available at: $grafanaUrl/dashboards" -ForegroundColor Green
