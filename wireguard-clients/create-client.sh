#!/bin/bash
# Скрипт для создания клиентских конфигураций WireGuard

CLIENT_NAME=$1

if [ -z "$CLIENT_NAME" ]; then
    echo "Использование: $0 <имя_клиента>"
    echo "Пример: $0 client1"
    exit 1
fi

# Генерация ключей клиента
CLIENT_PRIVATE_KEY=$(wg genkey)
CLIENT_PUBLIC_KEY=$(echo "$CLIENT_PRIVATE_KEY" | wg pubkey)
CLIENT_PRESHARED_KEY=$(wg genpsk)

# Получить публичный ключ сервера
SERVER_PUBLIC_KEY=$(sudo cat /etc/wireguard/server_public.key 2>/dev/null)

if [ -z "$SERVER_PUBLIC_KEY" ]; then
    echo "Ошибка: Не найден публичный ключ сервера"
    echo "Сначала создайте ключи сервера:"
    echo "  wg genkey | sudo tee /etc/wireguard/server_private.key"
    echo "  sudo cat /etc/wireguard/server_private.key | wg pubkey | sudo tee /etc/wireguard/server_public.key"
    exit 1
fi

# Определить следующий доступный IP
LAST_IP=$(sudo wg show wg0 allowed-ips 2>/dev/null | awk '{print $2}' | cut -d'/' -f1 | cut -d'.' -f4 | sort -n | tail -1)
if [ -z "$LAST_IP" ]; then
    CLIENT_IP="10.9.0.2"
else
    CLIENT_IP="10.9.0.$((LAST_IP + 1))"
fi

# Создать конфигурацию клиента
cat > ${CLIENT_NAME}.conf <<EOF
[Interface]
PrivateKey = ${CLIENT_PRIVATE_KEY}
Address = ${CLIENT_IP}/32
DNS = 8.8.8.8, 8.8.4.4

[Peer]
PublicKey = ${SERVER_PUBLIC_KEY}
PresharedKey = ${CLIENT_PRESHARED_KEY}
Endpoint = 94.131.92.101:51820
AllowedIPs = 0.0.0.0/0, ::/0
PersistentKeepalive = 25
EOF

echo "╔════════════════════════════════════════════════════════════╗"
echo "║         КОНФИГУРАЦИЯ КЛИЕНТА СОЗДАНА                      ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "[+] Файл конфигурации: ${CLIENT_NAME}.conf"
echo "[+] IP адрес клиента: ${CLIENT_IP}"
echo "[+] Публичный ключ клиента: ${CLIENT_PUBLIC_KEY}"
echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ДОБАВЬТЕ СЛЕДУЮЩИЕ СТРОКИ В /etc/wireguard/wg0.conf      ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "# ${CLIENT_NAME}"
echo "[Peer]"
echo "PublicKey = ${CLIENT_PUBLIC_KEY}"
echo "PresharedKey = ${CLIENT_PRESHARED_KEY}"
echo "AllowedIPs = ${CLIENT_IP}/32"
echo ""
echo "╔════════════════════════════════════════════════════════════╗"
echo "║  ПОСЛЕ ДОБАВЛЕНИЯ ПЕРЕЗАПУСТИТЕ WIREGUARD                 ║"
echo "╚════════════════════════════════════════════════════════════╝"
echo ""
echo "sudo systemctl restart wg-quick@wg0"
echo ""

# Создать QR код для мобильных устройств (если установлен qrencode)
if command -v qrencode &> /dev/null; then
    echo "╔════════════════════════════════════════════════════════════╗"
    echo "║  QR КОД ДЛЯ МОБИЛЬНЫХ УСТРОЙСТВ                          ║"
    echo "╚════════════════════════════════════════════════════════════╝"
    echo ""
    qrencode -t ansiutf8 < ${CLIENT_NAME}.conf
    echo ""
    echo "Отсканируйте QR код в приложении WireGuard на Android/iOS"
else
    echo "Для создания QR кода установите: sudo apt install qrencode"
fi
