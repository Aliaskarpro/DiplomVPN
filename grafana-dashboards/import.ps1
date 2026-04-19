$grafanaUrl = "http://94.131.92.101:3000"
$username = "admin"
$password = "admin"

$base64AuthInfo = [Convert]::ToBase64String([Text.Encoding]::ASCII.GetBytes(("{0}:{1}" -f $username, $password)))
$headers = @{
    "Authorization" = "Basic $base64AuthInfo"
    "Content-Type" = "application/json"
}

$dashboards = @("system-monitoring.json", "security-monitoring.json", "vpn-monitoring.json")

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
            
            Write-Host "Success: $($response.title)"
            Write-Host "URL: $grafanaUrl$($response.url)"
        }
        catch {
            Write-Host "Error: $_"
        }
    }
}

Write-Host "Done! Open: $grafanaUrl/dashboards"
