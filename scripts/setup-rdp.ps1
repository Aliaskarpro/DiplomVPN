# 1. Включить Remote Desktop
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name 'fDenyTSConnections' -Value 0

# 2. Разрешить в брандмауэре
Enable-NetFirewallRule -DisplayGroup 'Remote Desktop'

# 3. Добавить пользователя
Add-LocalGroupMember -Group 'Remote Desktop Users' -Member 'user' -ErrorAction SilentlyContinue

# 4. Показать информацию
Write-Host '=== Информация для подключения ===' -ForegroundColor Green
Write-Host 'Компьютер:' $env:COMPUTERNAME
Write-Host 'Пользователь:' $env:USERNAME
Write-Host 'IP адреса:'
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.InterfaceAlias -notlike '*Loopback*' -and $_.IPAddress -notlike '169.254.*'}).IPAddress
Write-Host 'Готово!' -ForegroundColor Green
