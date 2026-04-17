# Скрипт настройки Remote Desktop
# Запустить PowerShell от имени АДМИНИСТРАТОРА!

Write-Host "=== Настройка Remote Desktop ===" -ForegroundColor Green

# 1. Включить Remote Desktop
Write-Host "`n[1/4] Включение Remote Desktop..." -ForegroundColor Yellow
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections" -Value 0
Write-Host "✓ Remote Desktop включен" -ForegroundColor Green

# 2. Включить правила брандмауэра
Write-Host "`n[2/4] Настройка брандмауэра..." -ForegroundColor Yellow
Enable-NetFirewallRule -DisplayGroup "Удаленный рабочий стол"
Write-Host "✓ Брандмауэр настроен" -ForegroundColor Green

# 3. Добавить текущего пользователя в группу Remote Desktop Users
Write-Host "`n[3/4] Добавление пользователя..." -ForegroundColor Yellow
$currentUser = $env:USERNAME
try {
    Add-LocalGroupMember -Group "Remote Desktop Users" -Member $currentUser -ErrorAction Stop
    Write-Host "✓ Пользователь $currentUser добавлен" -ForegroundColor Green
} catch {
    Write-Host "! Пользователь $currentUser уже в группе или является администратором" -ForegroundColor Cyan
}

# 4. Показать информацию для подключения
Write-Host "`n[4/4] Информация для подключения:" -ForegroundColor Yellow
Write-Host "================================" -ForegroundColor Cyan

$hostname = $env:COMPUTERNAME
$username = $env:USERNAME
$ipAddresses = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.InterfaceAlias -notlike "*Loopback*" -and $_.IPAddress -notlike "169.254.*"}).IPAddress

Write-Host "Имя компьютера: $hostname" -ForegroundColor White
Write-Host "Пользователь: $username" -ForegroundColor White
Write-Host "IP адреса:" -ForegroundColor White
foreach ($ip in $ipAddresses) {
    Write-Host "  - $ip" -ForegroundColor White
}

Write-Host "`n================================" -ForegroundColor Cyan
Write-Host "✓ Настройка завершена!" -ForegroundColor Green
Write-Host "`nДля подключения используйте:" -ForegroundColor Yellow
Write-Host "  mstsc /v:$($ipAddresses[0])" -ForegroundColor White
