# API Testing Script
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "  API Testing - Admin Panel" -ForegroundColor Cyan
Write-Host "=========================================" -ForegroundColor Cyan
Write-Host ""

$baseUrl = "http://localhost:5000/api"
$passed = 0
$failed = 0

function Test-Endpoint {
    param(
        [string]$Name,
        [string]$Url,
        [string]$Method = "GET",
        [object]$Body = $null
    )
    
    Write-Host "Testing: $Name..." -NoNewline
    
    try {
        if ($Method -eq "GET") {
            $response = Invoke-RestMethod -Uri $Url -Method $Method -ErrorAction Stop
        }
        else {
            $jsonBody = $Body | ConvertTo-Json
            $response = Invoke-RestMethod -Uri $Url -Method $Method -Body $jsonBody -ContentType "application/json" -ErrorAction Stop
        }
        
        Write-Host " PASS" -ForegroundColor Green
        $script:passed++
        return $response
    }
    catch {
        Write-Host " FAIL" -ForegroundColor Red
        $script:failed++
        return $null
    }
}

Write-Host "1. Health Check" -ForegroundColor Yellow
$health = Test-Endpoint "Health Check" "$baseUrl/health"
if ($health) { Write-Host "  Status: $($health.status)" -ForegroundColor Gray }
Write-Host ""

Write-Host "2. Dashboard" -ForegroundColor Yellow
$dashboard = Test-Endpoint "Dashboard Stats" "$baseUrl/dashboard"
if ($dashboard) {
    Write-Host "  VPN: $($dashboard.vpnConnections) | RDP: $($dashboard.rdpSessions) | Attacks: $($dashboard.blockedAttacks)" -ForegroundColor Gray
}
Write-Host ""

Write-Host "3. VPN Management" -ForegroundColor Yellow
Test-Endpoint "VPN Status" "$baseUrl/vpn/status" | Out-Null
$vpnClients = Test-Endpoint "VPN Clients" "$baseUrl/vpn/clients"
if ($vpnClients) { Write-Host "  Clients: $($vpnClients.Count)" -ForegroundColor Gray }
Write-Host ""

Write-Host "4. RDP Management" -ForegroundColor Yellow
Test-Endpoint "RDP Status" "$baseUrl/rdp/status" | Out-Null
Test-Endpoint "RDP Sessions" "$baseUrl/rdp/sessions" | Out-Null
Test-Endpoint "RDP Users" "$baseUrl/rdp/users" | Out-Null
Write-Host ""

Write-Host "5. Security" -ForegroundColor Yellow
Test-Endpoint "Fail2ban" "$baseUrl/security/fail2ban" | Out-Null
Test-Endpoint "Firewall" "$baseUrl/security/firewall" | Out-Null
Write-Host ""

Write-Host "=========================================" -ForegroundColor Cyan
Write-Host "Passed: $passed | Failed: $failed" -ForegroundColor $(if ($failed -eq 0) { "Green" } else { "Red" })
Write-Host "=========================================" -ForegroundColor Cyan
