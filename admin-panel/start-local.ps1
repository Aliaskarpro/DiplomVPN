# Local Development Server for Admin Panel
# Запуск локального сервера для тестирования

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "  Admin Panel - Local Development" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

# Check Python
Write-Host "Проверка Python..." -NoNewline
try {
    $pythonVersion = python --version 2>&1
    Write-Host " OK ($pythonVersion)" -ForegroundColor Green
} catch {
    Write-Host " ОШИБКА" -ForegroundColor Red
    Write-Host "Python не установлен. Установите Python 3.8+ с python.org" -ForegroundColor Yellow
    exit 1
}

# Check if venv exists
if (-not (Test-Path "venv")) {
    Write-Host "Создание виртуального окружения..." -NoNewline
    python -m venv venv
    Write-Host " OK" -ForegroundColor Green
}

# Activate venv
Write-Host "Активация виртуального окружения..." -NoNewline
& "venv\Scripts\Activate.ps1"
Write-Host " OK" -ForegroundColor Green

# Install dependencies
Write-Host "Установка зависимостей..." -NoNewline
Set-Location api
pip install -q -r requirements.txt
Set-Location ..
Write-Host " OK" -ForegroundColor Green

Write-Host ""
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "  Запуск серверов..." -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

# Start API server in background (mock version for local testing)
Write-Host "Запуск API сервера на порту 5000 (MOCK режим)..." -ForegroundColor Yellow
$apiJob = Start-Job -ScriptBlock {
    Set-Location $using:PWD
    & "venv\Scripts\python.exe" "api\server-mock.py"
}

Start-Sleep -Seconds 2

# Check if API started
try {
    $response = Invoke-WebRequest -Uri "http://localhost:5000/api/health" -UseBasicParsing -TimeoutSec 5
    Write-Host "✓ API сервер запущен" -ForegroundColor Green
} catch {
    Write-Host "✗ API сервер не запустился" -ForegroundColor Red
    Write-Host "Проверьте логи:" -ForegroundColor Yellow
    Receive-Job -Job $apiJob
    exit 1
}

# Start frontend server
Write-Host "Запуск Frontend сервера на порту 8080..." -ForegroundColor Yellow
$frontendJob = Start-Job -ScriptBlock {
    Set-Location $using:PWD
    python -m http.server 8080
}

Start-Sleep -Seconds 2

Write-Host ""
Write-Host "=========================================" -ForegroundColor Green
Write-Host "  ✓ Серверы запущены!" -ForegroundColor Green
Write-Host "=========================================" -ForegroundColor Green
Write-Host ""
Write-Host "📊 Admin Panel: http://localhost:8080" -ForegroundColor Cyan
Write-Host "🔌 API Server:  http://localhost:5000/api" -ForegroundColor Cyan
Write-Host ""
Write-Host "Нажмите Ctrl+C для остановки серверов" -ForegroundColor Yellow
Write-Host ""

# Open browser
Start-Process "http://localhost:8080"

# Wait for user to stop
try {
    while ($true) {
        Start-Sleep -Seconds 1
    }
} finally {
    Write-Host ""
    Write-Host "Остановка серверов..." -ForegroundColor Yellow
    Stop-Job -Job $apiJob, $frontendJob
    Remove-Job -Job $apiJob, $frontendJob
    Write-Host "✓ Серверы остановлены" -ForegroundColor Green
}
