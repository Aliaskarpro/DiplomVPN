#!/bin/bash

# Test Real Server Connectivity
# Проверка подключения к реальному серверу

SERVER_IP="94.131.92.101"
API_URL="http://${SERVER_IP}:5000/api"
GRAFANA_URL="http://${SERVER_IP}:3000"

echo "========================================="
echo "  Testing Real Server Connectivity"
echo "========================================="
echo ""

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

passed=0
failed=0

test_endpoint() {
    local name="$1"
    local url="$2"
    
    echo -n "Testing: $name... "
    
    if curl -s -f -m 5 "$url" > /dev/null 2>&1; then
        echo -e "${GREEN}PASS${NC}"
        ((passed++))
        return 0
    else
        echo -e "${RED}FAIL${NC}"
        ((failed++))
        return 1
    fi
}

echo -e "${YELLOW}1. API Server Tests${NC}"
echo "-----------------------------------"
test_endpoint "Health Check" "${API_URL}/health"
test_endpoint "Dashboard" "${API_URL}/dashboard"
test_endpoint "VPN Status" "${API_URL}/vpn/status"
test_endpoint "VPN Clients" "${API_URL}/vpn/clients"
test_endpoint "RDP Status" "${API_URL}/rdp/status"
test_endpoint "RDP Sessions" "${API_URL}/rdp/sessions"
test_endpoint "Security Fail2ban" "${API_URL}/security/fail2ban"
test_endpoint "Security Firewall" "${API_URL}/security/firewall"
echo ""

echo -e "${YELLOW}2. Grafana Tests${NC}"
echo "-----------------------------------"
test_endpoint "Grafana Health" "${GRAFANA_URL}/api/health"
test_endpoint "Grafana Login" "${GRAFANA_URL}/login"
echo ""

echo -e "${YELLOW}3. Frontend Tests${NC}"
echo "-----------------------------------"
test_endpoint "Admin Panel" "http://${SERVER_IP}/"
test_endpoint "CSS File" "http://${SERVER_IP}/styles/admin.css"
test_endpoint "JS File" "http://${SERVER_IP}/scripts/admin.js"
echo ""

echo "========================================="
echo -e "Results: ${GREEN}Passed: $passed${NC} | ${RED}Failed: $failed${NC}"
echo "========================================="
echo ""

if [ $failed -eq 0 ]; then
    echo -e "${GREEN}✓ All tests passed!${NC}"
    exit 0
else
    echo -e "${RED}✗ Some tests failed${NC}"
    echo ""
    echo "Troubleshooting:"
    echo "1. Check if services are running on server"
    echo "2. Check firewall rules"
    echo "3. Check nginx configuration"
    exit 1
fi
