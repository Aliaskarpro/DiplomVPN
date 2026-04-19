# Simple Local Startup Script (No Admin Required)
Write-Host "Starting Admin Panel API (Local Mode)..." -ForegroundColor Green
Write-Host ""

# Check Python
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) {
    Write-Host "[ERROR] Python not found. Please install Python 3.8+" -ForegroundColor Red
    exit 1
}

Write-Host "[OK] Python found: $(python --version)" -ForegroundColor Green

# Check if venv exists
if (-not (Test-Path "venv")) {
    Write-Host "[INFO] Creating virtual environment..." -ForegroundColor Cyan
    python -m venv venv
}

# Activate venv
Write-Host "[INFO] Activating virtual environment..." -ForegroundColor Cyan
& .\venv\Scripts\Activate.ps1

# Install requirements if needed
if (-not (Test-Path "venv\Lib\site-packages\flask")) {
    Write-Host "[INFO] Installing Python packages..." -ForegroundColor Cyan
    pip install -q Flask flask-cors Flask-SocketIO Flask-Limiter python-socketio python-engineio python-dotenv eventlet
}

# Check if API file exists
if (-not (Test-Path "api\server-realtime.py")) {
    Write-Host "[WARN] server-realtime.py not found, using server.py" -ForegroundColor Yellow
    $apiFile = "api\server.py"
} else {
    $apiFile = "api\server-realtime.py"
}

# Start API
Write-Host ""
Write-Host "============================================" -ForegroundColor Blue
Write-Host "Admin Panel API Starting..." -ForegroundColor Blue
Write-Host "============================================" -ForegroundColor Blue
Write-Host ""
Write-Host "API Endpoint: http://localhost:5000/api" -ForegroundColor Cyan
Write-Host "WebSocket: ws://localhost:5000/socket.io" -ForegroundColor Cyan
Write-Host ""
Write-Host "Opening browser in 3 seconds..." -ForegroundColor Yellow
Write-Host "Press Ctrl+C to stop the server" -ForegroundColor Yellow
Write-Host ""

# Open browser after 3 seconds
Start-Sleep -Seconds 3
Start-Process "http://localhost/admin-panel/login.html"

# Start API server
python $apiFile
