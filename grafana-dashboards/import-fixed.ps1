$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "aliaskarht277353!@"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

Write-Host "Importing FIXED dashboard with correct Prometheus UID..." -ForegroundColor Cyan

$filePath = Join-Path $PSScriptRoot "fixed-dashboard.json"

if (Test-Path $filePath) {
    try {
        $content = Get-Content $filePath -Raw | ConvertFrom-Json
        
        $payload = @{
            dashboard = $content.dashboard
            overwrite = $true
        } | ConvertTo-Json -Depth 100
        
        $response = Invoke-RestMethod -Uri "$grafanaUrl/api/dashboards/db" -Method Post -Headers $headers -Body $payload
        
        Write-Host "SUCCESS!" -ForegroundColor Green
        Write-Host "Title: $($response.title)" -ForegroundColor Cyan
        Write-Host "URL: $grafanaUrl$($response.url)" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Open this URL now and see REAL DATA!" -ForegroundColor Green
    }
    catch {
        Write-Host "ERROR: $_" -ForegroundColor Red
    }
}
