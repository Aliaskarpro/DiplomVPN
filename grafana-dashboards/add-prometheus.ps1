$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "aliaskarht277353!@"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

Write-Host "Adding Prometheus as data source..." -ForegroundColor Cyan

$datasource = @{
    name = "Prometheus"
    type = "prometheus"
    url = "http://localhost:9090"
    access = "proxy"
    isDefault = $true
    jsonData = @{
        httpMethod = "POST"
    }
} | ConvertTo-Json

try {
    $response = Invoke-RestMethod -Uri "$grafanaUrl/api/datasources" -Method Post -Headers $headers -Body $datasource
    Write-Host "SUCCESS: Prometheus data source added!" -ForegroundColor Green
    Write-Host "ID: $($response.id)" -ForegroundColor Cyan
    Write-Host "Name: $($response.name)" -ForegroundColor Cyan
}
catch {
    if ($_.Exception.Response.StatusCode -eq 409) {
        Write-Host "Prometheus data source already exists" -ForegroundColor Yellow
    } else {
        Write-Host "ERROR: $_" -ForegroundColor Red
    }
}
