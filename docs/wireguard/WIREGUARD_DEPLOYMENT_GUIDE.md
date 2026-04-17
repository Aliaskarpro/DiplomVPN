# Руководство по развертыванию WireGuard VPN

## Информация о сервере

**Сервер:** Ubuntu 24.04 LTS на Yandex Cloud  
**Внешний IP:** 94.131.92.101  
**Внутренний IP:** 10.128.0.19  
**VPN подсеть:** 10.9.0.0/24  
**Порт WireGuard:** 51820/UDP  

---

## ЭТАП 1: Удаление OpenVPN и подготовка системы

### 1.1 Остановка и удаление OpenVPN

```bash
# Остановить OpenVPN
sudo systemctl stop openvpn-server@server
sudo systemctl disable openvpn-server@server

# Удалить OpenVPN
sudo apt remove --purge openvpn easy-rsa -y
sudo apt autoremove -y

# Удалить конфигурации OpenVPN
sudo rm -rf /etc/openvpn
sudo rm -rf ~/openvpn-ca
sudo rm -rf ~/openvpn-clients
```

### 1.2 Удаление правил firewall для OpenVPN

```bash
# Удалить правила для порта 1194
sudo iptables -D INPUT -p udp --dport 1194 -j ACCEPT 2>/dev/null

# Удалить правила для tun0
sudo iptables -D FORWARD -i tun0 -o eth0 -j ACCEPT 2>/dev/null
sudo iptables -D FORWARD -i eth0 -o tun0 -m state --state ESTABLISHED,RELATED -j ACCEPT 2>/dev/null

# Удалить NAT для VPN подсети OpenVPN
sudo iptables -t nat -D POSTROUTING -s 10.8.0.0/24 -o eth0 -j MASQUERADE 2>/dev/null

# Сохранить изменения
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

---

## ЭТАП 2: Установка WireGuard

### 2.1 Установка пакетов

```bash
# Обновить систему
sudo apt update && sudo apt upgrade -y

# Установить WireGuard
sudo apt install -y wireguard wireguard-tools

# Проверить установку
wg version
```

### 2.2 Включение IP forwarding

```bash
# Проверить текущее значение
cat /proc/sys/net/ipv4/ip_forward

# Включить IP forwarding (если еще не включен)
sudo sysctl -w net.ipv4.ip_forward=1

# Сделать постоянным
sudo bash -c 'echo "net.ipv4.ip_forward=1" >> /etc/sysctl.conf'
sudo sysctl -p
```

---

## ЭТАП 3: Генерация ключей сервера

### 3.1 Создание директории и генерация ключей

```bash
# Создать директорию для ключей
sudo mkdir -p /etc/wireguard
cd /etc/wireguard

# Генерация приватного ключа сервера
wg genkey | sudo tee /etc/wireguard/server_private.key
sudo chmod 600 /etc/wireguard/server_private.key

# Генерация публичного ключа сервера
sudo cat /etc/wireguard/server_private.key | wg pubkey | sudo tee /etc/wireguard/server_public.key

# Просмотр ключей
echo "Server Private Key:"
sudo cat /etc/wireguard/server_private.key
echo ""
echo "Server Public Key:"
sudo cat /etc/wireguard/server_public.key
```

---

## ЭТАП 4: Создание конфигурации сервера

### 4.1 Создание файла конфигурации

```bash
sudo nano /etc/wireguard/wg0.conf
```

Содержимое файла (замените SERVER_PRIVATE_KEY на ваш приватный ключ):

```ini
[Interface]
# Приватный ключ сервера
PrivateKey = SERVER_PRIVATE_KEY
# IP адрес сервера в VPN сети
Address = 10.9.0.1/24
# Порт WireGuard
ListenPort = 51820
# Сохранение ключей при перезапуске
SaveConfig = false

# Команды при запуске интерфейса
PostUp = iptables -A FORWARD -i wg0 -j ACCEPT; iptables -A FORWARD -o wg0 -j ACCEPT; iptables -t nat -A POSTROUTING -o eth0 -j MASQUERADE
PostDown = iptables -D FORWARD -i wg0 -j ACCEPT; iptables -D FORWARD -o wg0 -j ACCEPT; iptables -t nat -D POSTROUTING -o eth0 -j MASQUERADE

# Клиенты будут добавлены ниже в секциях [Peer]
```

### 4.2 Установка прав доступа

```bash
sudo chmod 600 /etc/wireguard/wg0.conf
```

---

## ЭТАП 5: Настройка firewall для WireGuard

### 5.1 Добавление правил iptables

```bash
# Разрешить входящий UDP на порт 51820
sudo iptables -A INPUT -p udp --dport 51820 -j ACCEPT

# Сохранить правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

---

## ЭТАП 6: Запуск WireGuard сервера

### 6.1 Запуск и включение автозапуска

```bash
# Запустить WireGuard
sudo systemctl start wg-quick@wg0

# Включить автозапуск
sudo systemctl enable wg-quick@wg0

# Проверить статус
sudo systemctl status wg-quick@wg0

# Проверить интерфейс
sudo wg show

# Проверить IP адрес интерфейса
ip addr show wg0
```

---

## ЭТАП 7: Создание клиентских конфигураций

### 7.1 Скрипт для создания клиента

```bash
# Создать директорию для клиентов
mkdir -p ~/wireguard-clients
cd ~/wireguard-clients

# Создать скрипт
nano create-client.sh
```

Содержимое скрипта:

```bash
#!/bin/bash

CLIENT_NAME=$1

if [ -z "$CLIENT_NAME" ]; then
    echo "Использование: $0 <имя_клиента>"
    exit 1
fi

# Генерация ключей клиента
CLIENT_PRIVATE_KEY=$(wg genkey)
CLIENT_PUBLIC_KEY=$(echo "$CLIENT_PRIVATE_KEY" | wg pubkey)
CLIENT_PRESHARED_KEY=$(wg genpsk)

# Получить публичный ключ сервера
SERVER_PUBLIC_KEY=$(sudo cat /etc/wireguard/server_public.key)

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

echo "[+] Конфигурация клиента создана: ${CLIENT_NAME}.conf"
echo "[+] IP адрес клиента: ${CLIENT_IP}"
echo ""
echo "Добавьте следующие строки в /etc/wireguard/wg0.conf на сервере:"
echo ""
echo "# ${CLIENT_NAME}"
echo "[Peer]"
echo "PublicKey = ${CLIENT_PUBLIC_KEY}"
echo "PresharedKey = ${CLIENT_PRESHARED_KEY}"
echo "AllowedIPs = ${CLIENT_IP}/32"
echo ""
```

```bash
chmod +x create-client.sh
```

### 7.2 Создание клиентов

```bash
# Создать первого клиента
./create-client.sh client1

# Создать второго клиента
./create-client.sh client2

# Создать третьего клиента
./create-client.sh client3
```

### 7.3 Добавление клиентов на сервер

После создания каждого клиента, добавьте секцию [Peer] в конфигурацию сервера:

```bash
sudo nano /etc/wireguard/wg0.conf
```

Добавьте в конец файла секции для каждого клиента (скрипт выведет готовые строки).

### 7.4 Перезапуск WireGuard

```bash
# Перезапустить WireGuard для применения изменений
sudo systemctl restart wg-quick@wg0

# Проверить подключенных клиентов
sudo wg show
```

---

## ЭТАП 8: Проверка и мониторинг

### 8.1 Проверка статуса

```bash
# Статус сервиса
sudo systemctl status wg-quick@wg0

# Информация о WireGuard
sudo wg show

# Подробная информация
sudo wg show wg0

# Проверка интерфейса
ip addr show wg0

# Проверка маршрутов
ip route | grep wg0
```

### 8.2 Просмотр логов

```bash
# Логи systemd
sudo journalctl -u wg-quick@wg0 -f

# Последние 50 строк
sudo journalctl -u wg-quick@wg0 -n 50
```

### 8.3 Проверка firewall

```bash
# Проверить правила для WireGuard
sudo iptables -L -v -n | grep 51820
sudo iptables -L FORWARD -v -n | grep wg0
sudo iptables -t nat -L POSTROUTING -v -n | grep wg0
```

---

## ЭТАП 9: Подключение клиентов

### 9.1 Windows

1. Скачать WireGuard для Windows: https://www.wireguard.com/install/
2. Установить программу
3. Нажать "Add Tunnel" → "Add empty tunnel" или импортировать файл .conf
4. Скопировать содержимое файла client1.conf
5. Нажать "Activate"

### 9.2 Linux

```bash
# Установить WireGuard
sudo apt install wireguard

# Скопировать конфигурацию
sudo cp client1.conf /etc/wireguard/wg0.conf
sudo chmod 600 /etc/wireguard/wg0.conf

# Запустить
sudo wg-quick up wg0

# Проверить
sudo wg show
```

### 9.3 macOS

1. Установить WireGuard из App Store
2. Импортировать файл client1.conf
3. Активировать туннель

### 9.4 Android/iOS

1. Установить WireGuard из Google Play / App Store
2. Создать QR код на сервере:
```bash
sudo apt install qrencode
qrencode -t ansiutf8 < client1.conf
```
3. Отсканировать QR код в приложении

---

## ЭТАП 10: Управление клиентами

### 10.1 Просмотр подключенных клиентов

```bash
sudo wg show wg0
```

### 10.2 Удаление клиента

```bash
# Удалить секцию [Peer] из конфигурации
sudo nano /etc/wireguard/wg0.conf

# Перезапустить WireGuard
sudo systemctl restart wg-quick@wg0
```

### 10.3 Временное отключение клиента

```bash
# Удалить peer без перезапуска
sudo wg set wg0 peer <CLIENT_PUBLIC_KEY> remove
```

---

## Преимущества WireGuard над OpenVPN

✅ **Производительность:** В 3-5 раз быстрее OpenVPN  
✅ **Простота:** Всего ~4000 строк кода против ~400,000 у OpenVPN  
✅ **Безопасность:** Современная криптография (Curve25519, ChaCha20, Poly1305)  
✅ **Легкость:** Меньше нагрузка на CPU и память  
✅ **Роуминг:** Автоматическое переподключение при смене сети  
✅ **Батарея:** Меньше расход батареи на мобильных устройствах  

---

## Параметры безопасности

- **Шифрование:** ChaCha20 для симметричного шифрования
- **Аутентификация:** Poly1305 для аутентификации
- **Обмен ключами:** Curve25519 для ECDH
- **Хеширование:** BLAKE2s
- **Pre-shared keys:** Дополнительный уровень защиты

---

## Устранение неполадок

### Клиент не подключается

```bash
# Проверить firewall
sudo iptables -L -v -n | grep 51820

# Проверить что порт слушается
sudo netstat -tulpn | grep 51820

# Проверить логи
sudo journalctl -u wg-quick@wg0 -n 50
```

### Нет доступа к интернету через VPN

```bash
# Проверить IP forwarding
cat /proc/sys/net/ipv4/ip_forward

# Проверить NAT правила
sudo iptables -t nat -L POSTROUTING -v -n
```

---

**Дата развертывания:** 17 апреля 2026  
**Версия WireGuard:** 1.0.20210914  
**Статус:** Готов к продакшену
