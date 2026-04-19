# Start Simple Web Server for Admin Panel
Write-Host "Starting Web Server..." -ForegroundColor Green
Write-Host ""

$port = 8080
$path = Get-Location

Write-Host "============================================" -ForegroundColor Blue
Write-Host "Admin Panel Web Server" -ForegroundColor Blue
Write-Host "============================================" -ForegroundColor Blue
Write-Host ""
Write-Host "Web Server: http://localhost:$port" -ForegroundColor Cyan
Write-Host "Login Page: http://localhost:$port/login.html" -ForegroundColor Cyan
Write-Host "Main Panel: http://localhost:$port/index.html" -ForegroundColor Cyan
Write-Host ""
Write-Host "API Server: http://localhost:5000/api" -ForegroundColor Yellow
Write-Host ""
Write-Host "Opening browser in 2 seconds..." -ForegroundColor Green
Write-Host "Press Ctrl+C to stop" -ForegroundColor Yellow
Write-Host ""

# Open browser
Start-Sleep -Seconds 2
Start-Process "http://localhost:$port/login.html"

# Start Python HTTP server
python -m http.server $port
