#Requires -RunAsAdministrator

<#
.SYNOPSIS
    VPN & RDP Admin Panel - Complete Installation Script for Windows
.DESCRIPTION
    One-click installation with security, SSL, and real-time monitoring
.NOTES
    Author: Admin Panel Team
    Version: 2.0.0
#>

#=============================================================================
# Configuration
#=============================================================================

$Config = @{
    AdminUser = "admin"
    AdminPassword = "Admin2026!"
    ServerIP = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.*"} | Select-Object -First 1).IPAddress
    APIPort = 5000
    PanelPort = 80
    SSLPort = 443
    InstallPath = "C:\AdminPanel"
}

#=============================================================================
# Helper Functions
#=============================================================================

function Write-ColorOutput {
    param(
        [string]$Message,
        [string]$Type = "Info"
    )
    
    $color = switch ($Type) {
        "Success" { "Green" }
        "Error" { "Red" }
        "Warning" { "Yellow" }
        "Info" { "Cyan" }
        default { "White" }
    }
    
    $icon = switch ($Type) {
        "Success" { "[OK]" }
        "Error" { "[ERROR]" }
        "Warning" { "[WARN]" }
        "Info" { "[INFO]" }
        default { "[*]" }
    }
    
    Write-Host "$icon $Message" -ForegroundColor $color
}

function Write-Header {
    param([string]$Message)
    Write-Host ""
    Write-Host "============================================" -ForegroundColor Blue
    Write-Host $Message -ForegroundColor Blue
    Write-Host "============================================" -ForegroundColor Blue
    Write-Host ""
}

function Test-Administrator {
    $currentUser = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($currentUser)
    return $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

#=============================================================================
# Installation Steps
#=============================================================================

function Install-Prerequisites {
    Write-Header "Installing Prerequisites"
    
    # Check for Python
    Write-ColorOutput "Checking for Python..." "Info"
    $python = Get-Command python -ErrorAction SilentlyContinue
    
    if (-not $python) {
        Write-ColorOutput "Python not found. Please install Python 3.8+ from python.org" "Error"
        Write-ColorOutput "Download: https://www.python.org/downloads/" "Info"
        exit 1
    }
    
    $pythonVersion = & python --version
    Write-ColorOutput "Found: $pythonVersion" "Success"
    
    # Check for pip
    Write-ColorOutput "Checking for pip..." "Info"
    $pip = Get-Command pip -ErrorAction SilentlyContinue
    
    if (-not $pip) {
        Write-ColorOutput "Installing pip..." "Info"
        & python -m ensurepip --upgrade
    }
    
    Write-ColorOutput "Prerequisites checked" "Success"
}

function New-InstallationDirectory {
    Write-Header "Creating Installation Directory"
    
    if (Test-Path $Config.InstallPath) {
        Write-ColorOutput "Directory already exists: $($Config.InstallPath)" "Warning"
        $response = Read-Host "Do you want to overwrite? (y/n)"
        if ($response -ne 'y') {
            Write-ColorOutput "Installation cancelled" "Error"
            exit 1
        }
        Remove-Item -Path $Config.InstallPath -Recurse -Force
    }
    
    New-Item -ItemType Directory -Path $Config.InstallPath -Force | Out-Null
    New-Item -ItemType Directory -Path "$($Config.InstallPath)\api" -Force | Out-Null
    New-Item -ItemType Directory -Path "$($Config.InstallPath)\public" -Force | Out-Null
    New-Item -ItemType Directory -Path "$($Config.InstallPath)\logs" -Force | Out-Null
    
    Write-ColorOutput "Installation directory created: $($Config.InstallPath)" "Success"
}

function Install-PythonPackages {
    Write-Header "Installing Python Packages"
    
    Set-Location $Config.InstallPath
    
    # Create virtual environment
    Write-ColorOutput "Creating virtual environment..." "Info"
    & python -m venv venv
    
    # Activate virtual environment
    $venvActivate = "$($Config.InstallPath)\venv\Scripts\Activate.ps1"
    & $venvActivate
    
    # Upgrade pip
    Write-ColorOutput "Upgrading pip..." "Info"
    & python -m pip install --upgrade pip
    
    # Install packages
    Write-ColorOutput "Installing required packages..." "Info"
    $packages = @(
        "Flask==3.0.0",
        "flask-cors==4.0.0",
        "Flask-SocketIO==5.3.5",
        "Flask-Limiter==3.5.0",
        "python-socketio==5.10.0",
        "python-engineio==4.8.0",
        "python-dotenv==1.0.0",
        "eventlet==0.33.3",
        "waitress==2.1.2"
    )
    
    foreach ($package in $packages) {
        Write-ColorOutput "Installing $package..." "Info"
        & pip install $package
    }
    
    Write-ColorOutput "Python packages installed" "Success"
}

function Set-FirewallRules {
    Write-Header "Configuring Windows Firewall"
    
    # Remove existing rules
    Write-ColorOutput "Removing old firewall rules..." "Info"
    Get-NetFirewallRule -DisplayName "Admin Panel*" -ErrorAction SilentlyContinue | Remove-NetFirewallRule
    
    # Allow HTTP
    Write-ColorOutput "Adding HTTP rule..." "Info"
    New-NetFirewallRule -DisplayName "Admin Panel - HTTP" `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $Config.PanelPort `
        -Action Allow `
        -Profile Any | Out-Null
    
    # Allow HTTPS
    Write-ColorOutput "Adding HTTPS rule..." "Info"
    New-NetFirewallRule -DisplayName "Admin Panel - HTTPS" `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $Config.SSLPort `
        -Action Allow `
        -Profile Any | Out-Null
    
    # Allow API
    Write-ColorOutput "Adding API rule..." "Info"
    New-NetFirewallRule -DisplayName "Admin Panel - API" `
        -Direction Inbound `
        -Protocol TCP `
        -LocalPort $Config.APIPort `
        -Action Allow `
        -Profile Any | Out-Null
    
    # Allow RDP (if not already allowed)
    $rdpRule = Get-NetFirewallRule -DisplayName "*Remote Desktop*" -ErrorAction SilentlyContinue
    if (-not $rdpRule) {
        Write-ColorOutput "Adding RDP rule..." "Info"
        New-NetFirewallRule -DisplayName "Admin Panel - RDP" `
            -Direction Inbound `
            -Protocol TCP `
            -LocalPort 3389 `
            -Action Allow `
            -Profile Any | Out-Null
    }
    
    Write-ColorOutput "Firewall rules configured" "Success"
}

function New-WindowsService {
    Write-Header "Creating Windows Service"
    
    # Create service wrapper script
    $serviceScript = @"
import sys
import os

# Add virtual environment to path
venv_path = r'$($Config.InstallPath)\venv\Scripts'
if venv_path not in sys.path:
    sys.path.insert(0, venv_path)

# Change to API directory
os.chdir(r'$($Config.InstallPath)\api')

# Import and run the server
from server_realtime import app, socketio

if __name__ == '__main__':
    socketio.run(app, host='0.0.0.0', port=$($Config.APIPort), debug=False)
"@
    
    $serviceScript | Out-File -FilePath "$($Config.InstallPath)\api\service.py" -Encoding UTF8
    
    # Create batch file to run service
    $batchScript = @"
@echo off
cd /d "$($Config.InstallPath)"
call venv\Scripts\activate.bat
python api\service.py
"@
    
    $batchScript | Out-File -FilePath "$($Config.InstallPath)\start-api.bat" -Encoding ASCII
    
    # Create NSSM service (if NSSM is available)
    $nssm = Get-Command nssm -ErrorAction SilentlyContinue
    
    if ($nssm) {
        Write-ColorOutput "Creating service with NSSM..." "Info"
        
        # Remove existing service
        & nssm stop AdminPanelAPI 2>$null
        & nssm remove AdminPanelAPI confirm 2>$null
        
        # Install new service
        & nssm install AdminPanelAPI "$($Config.InstallPath)\start-api.bat"
        & nssm set AdminPanelAPI AppDirectory "$($Config.InstallPath)"
        & nssm set AdminPanelAPI DisplayName "Admin Panel API"
        & nssm set AdminPanelAPI Description "VPN & RDP Admin Panel API with Real-time WebSocket"
        & nssm set AdminPanelAPI Start SERVICE_AUTO_START
        & nssm set AdminPanelAPI AppStdout "$($Config.InstallPath)\logs\api-output.log"
        & nssm set AdminPanelAPI AppStderr "$($Config.InstallPath)\logs\api-error.log"
        
        # Start service
        & nssm start AdminPanelAPI
        
        Write-ColorOutput "Windows service created and started" "Success"
    } else {
        Write-ColorOutput "NSSM not found. Service not created." "Warning"
        Write-ColorOutput "Install NSSM from: https://nssm.cc/download" "Info"
        Write-ColorOutput "Or run manually: $($Config.InstallPath)\start-api.bat" "Info"
    }
}

function New-StartupScript {
    Write-Header "Creating Startup Script"
    
    $startScript = @"
# Admin Panel Startup Script
Write-Host "Starting Admin Panel API..." -ForegroundColor Green

Set-Location "$($Config.InstallPath)"

# Activate virtual environment
& .\venv\Scripts\Activate.ps1

# Start API server
Write-Host "API Server starting on port $($Config.APIPort)..." -ForegroundColor Cyan
python api\server-realtime.py

Write-Host "Press any key to exit..." -ForegroundColor Yellow
`$null = `$Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
"@
    
    $startScript | Out-File -FilePath "$($Config.InstallPath)\Start-AdminPanel.ps1" -Encoding UTF8
    
    Write-ColorOutput "Startup script created: Start-AdminPanel.ps1" "Success"
}

function Show-Summary {
    Write-Header "Installation Complete!"
    
    Write-Host ""
    Write-ColorOutput "Admin Panel is now installed!" "Success"
    Write-Host ""
    Write-ColorOutput "Access Information:" "Info"
    Write-Host "  Panel URL: http://$($Config.ServerIP):$($Config.PanelPort)" -ForegroundColor White
    Write-Host "  Username: $($Config.AdminUser)" -ForegroundColor White
    Write-Host "  Password: $($Config.AdminPassword)" -ForegroundColor White
    Write-Host ""
    Write-ColorOutput "API Information:" "Info"
    Write-Host "  API Endpoint: http://$($Config.ServerIP):$($Config.APIPort)/api" -ForegroundColor White
    Write-Host "  WebSocket: ws://$($Config.ServerIP):$($Config.APIPort)/socket.io" -ForegroundColor White
    Write-Host ""
    Write-ColorOutput "Installation Path:" "Info"
    Write-Host "  $($Config.InstallPath)" -ForegroundColor White
    Write-Host ""
    Write-ColorOutput "Useful Commands:" "Info"
    Write-Host "  Start API: .\Start-AdminPanel.ps1" -ForegroundColor White
    Write-Host "  View logs: Get-Content $($Config.InstallPath)\logs\api-output.log -Tail 50 -Wait" -ForegroundColor White
    Write-Host "  Check firewall: Get-NetFirewallRule -DisplayName 'Admin Panel*'" -ForegroundColor White
    Write-Host ""
    Write-ColorOutput "Security Reminders:" "Warning"
    Write-Host "  1. Change the default admin password immediately" -ForegroundColor Yellow
    Write-Host "  2. Setup SSL certificate for production use" -ForegroundColor Yellow
    Write-Host "  3. Review firewall rules regularly" -ForegroundColor Yellow
    Write-Host "  4. Keep Python packages updated" -ForegroundColor Yellow
    Write-Host ""
    Write-ColorOutput "Next Steps:" "Info"
    Write-Host "  1. Copy your API files to: $($Config.InstallPath)\api\" -ForegroundColor White
    Write-Host "  2. Copy your web files to: $($Config.InstallPath)\public\" -ForegroundColor White
    Write-Host "  3. Run: .\Start-AdminPanel.ps1" -ForegroundColor White
    Write-Host ""
    Write-ColorOutput "Installation completed successfully!" "Success"
    Write-Host ""
}

#=============================================================================
# Main Installation Flow
#=============================================================================

function Start-Installation {
    Clear-Host
    Write-Header "VPN & RDP Admin Panel - Complete Installation"
    
    Write-ColorOutput "This script will install and configure:" "Info"
    Write-Host "  * Python API with real-time WebSocket support" -ForegroundColor White
    Write-Host "  * Windows Firewall rules" -ForegroundColor White
    Write-Host "  * Windows Service (if NSSM is available)" -ForegroundColor White
    Write-Host "  * Startup scripts" -ForegroundColor White
    Write-Host ""
    
    # Check administrator
    if (-not (Test-Administrator)) {
        Write-ColorOutput "This script must be run as Administrator!" "Error"
        Write-ColorOutput "Right-click PowerShell and select 'Run as Administrator'" "Info"
        exit 1
    }
    
    # Confirm installation
    $response = Read-Host "Do you want to continue? (y/n)"
    if ($response -ne 'y') {
        Write-ColorOutput "Installation cancelled" "Error"
        exit 1
    }
    
    # Start installation
    Write-Host ""
    Write-Header "Starting Installation..."
    Start-Sleep -Seconds 2
    
    try {
        Install-Prerequisites
        New-InstallationDirectory
        Install-PythonPackages
        Set-FirewallRules
        New-WindowsService
        New-StartupScript
        
        # Show summary
        Show-Summary
        
    } catch {
        Write-ColorOutput "Installation failed: $_" "Error"
        Write-ColorOutput "Please check the error and try again" "Warning"
        exit 1
    }
}

# Run installation
Start-Installation
