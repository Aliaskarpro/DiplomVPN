# Быстрый старт: Создание VPN клиентов для сотрудников

## Для администратора (5 минут)

### 1. Создать клиента на сервере

```bash
ssh -i "путь_к_ключу" ali@94.131.92.101
cd ~/scripts
./create-vpn-client.sh имя_сотрудника
```

**Пример:**
```bash
./create-vpn-client.sh ivanov
```

### 2. Скачать конфигурацию

На вашем Windows компьютере:

```powershell
scp -i "C:\Users\user\Desktop\Firewall\ssh-key-1775144646793" ali@94.131.92.101:~/openvpn-clients/ivanov.ovpn C:\Users\user\Desktop\
```

### 3. Передать файл сотруднику

Отправьте файл `ivanov.ovpn` сотруднику безопасным способом.

---

## Для сотрудника (10 минут)

### 1. Скачать OpenVPN GUI

https://community.openvpn.net/openvpn/wiki/Downloads

Выбрать: **Windows 64-bit MSI installer**

### 2. Установить OpenVPN GUI

- Запустить скачанный файл
- Нажать "Да" → "Next" → "Install"
- Дождаться завершения

### 3. Импортировать конфигурацию

- Найти иконку OpenVPN в трее (правый нижний угол)
- Правой кнопкой → "Импорт конфигурации..."
- Выбрать файл `ivanov.ovpn`

### 4. Подключиться

- Правой кнопкой на иконку OpenVPN
- Выбрать "ivanov" → "Подключиться"
- Дождаться зеленой иконки

### 5. Проверить

Открыть PowerShell:

```powershell
ping 10.8.0.1
ping 10.128.0.19
```

Должны приходить ответы ✅

---

## Массовое создание (для нескольких сотрудников)

### 1. Создать список на сервере

```bash
ssh -i "путь_к_ключу" ali@94.131.92.101

cat > ~/employee-list.txt << 'EOF'
ivanov
petrov
sidorov
kuznetsov
smirnov
EOF
```

### 2. Запустить массовое создание

```bash
cd ~/scripts
./create-multiple-clients.sh ~/employee-list.txt
```

### 3. Скачать все конфигурации

На Windows:

```powershell
scp -i "C:\Users\user\Desktop\Firewall\ssh-key-1775144646793" ali@94.131.92.101:~/openvpn-clients/*.ovpn C:\Users\user\Desktop\VPN-Configs\
```

---

## Проверка активных подключений

```bash
ssh -i "путь_к_ключу" ali@94.131.92.101
sudo cat /var/log/openvpn/server-status.log | grep CLIENT_LIST
```

---

## Отзыв доступа

```bash
ssh -i "путь_к_ключу" ali@94.131.92.101
cd ~/openvpn-ca/easy-rsa
./easyrsa revoke имя_сотрудника
./easyrsa gen-crl
sudo cp pki/crl.pem /etc/openvpn/server/
sudo systemctl restart openvpn-server@server
```

---

## Полезные команды

**Список всех клиентов:**
```bash
ls -lh ~/openvpn-clients/
```

**Статус VPN сервера:**
```bash
sudo systemctl status openvpn-server@server
```

**Логи подключений:**
```bash
sudo tail -50 /var/log/openvpn/server.log
```

**Резервная копия:**
```bash
tar -czf ~/vpn-backup-$(date +%Y%m%d).tar.gz ~/openvpn-clients ~/openvpn-ca/easy-rsa/pki
```

---

## Документация

- **Для сотрудников:** VPN_WINDOWS_CLIENT_SETUP.md
- **Для администратора:** ADMIN_CLIENT_MANAGEMENT.md
- **Полное руководство:** VERIFIED_DEPLOYMENT.md

---

**Сервер:** 94.131.92.101:1194  
**Дата:** 10 апреля 2026
