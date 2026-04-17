# Руководство администратора по управлению VPN клиентами

## Создание клиентов для сотрудников

### Метод 1: Создание одного клиента

```bash
cd ~/scripts
chmod +x create-vpn-client.sh
./create-vpn-client.sh имя_сотрудника
```

**Пример:**
```bash
./create-vpn-client.sh ivanov
./create-vpn-client.sh petrov
./create-vpn-client.sh sidorov
```

---

### Метод 2: Массовое создание клиентов

**Шаг 1:** Создайте файл со списком сотрудников

```bash
cat > ~/employee-list.txt << 'EOF'
# Список сотрудников для VPN доступа
ivanov
petrov
sidorov
kuznetsov
smirnov
EOF
```

**Шаг 2:** Запустите массовое создание

```bash
cd ~/scripts
chmod +x create-multiple-clients.sh
./create-multiple-clients.sh ~/employee-list.txt
```

---

## Передача конфигурации сотруднику

### Способ 1: Скачивание через SCP (рекомендуется)

Сотрудник выполняет на своем Windows компьютере:

```powershell
scp -i "C:\путь\к\ключу\ssh-key.pem" ali@94.131.92.101:~/openvpn-clients/ivanov.ovpn C:\Users\user\Desktop\
```

### Способ 2: Через email (менее безопасно)

```bash
# Создать архив с паролем
cd ~/openvpn-clients
zip -e ivanov.zip ivanov.ovpn
# Введите надежный пароль

# Отправьте файл ivanov.zip сотруднику
# Пароль передайте отдельным каналом (SMS, мессенджер)
```

### Способ 3: Через веб-сервер (временно)

```bash
# Установить простой веб-сервер
cd ~/openvpn-clients
python3 -m http.server 8000

# Сотрудник скачивает через браузер:
# http://94.131.92.101:8000/ivanov.ovpn

# НЕ ЗАБУДЬТЕ остановить сервер после скачивания (Ctrl+C)
```

**Важно:** Не забудьте открыть порт 8000 в firewall временно:
```bash
sudo iptables -A INPUT -p tcp --dport 8000 -j ACCEPT
# После скачивания удалите правило
```

---

## Просмотр активных клиентов

```bash
# Список подключенных клиентов
sudo cat /var/log/openvpn/server-status.log

# Последние подключения
sudo tail -50 /var/log/openvpn/server.log | grep "Peer Connection Initiated"

# Статистика по клиенту
sudo cat /var/log/openvpn/server-status.log | grep "CLIENT_LIST"
```

---

## Отзыв доступа клиента

Если нужно заблокировать доступ сотрудника:

```bash
cd ~/openvpn-ca/easy-rsa

# Отозвать сертификат
./easyrsa revoke имя_клиента

# Сгенерировать CRL (Certificate Revocation List)
./easyrsa gen-crl

# Скопировать CRL в OpenVPN
sudo cp ~/openvpn-ca/easy-rsa/pki/crl.pem /etc/openvpn/server/

# Добавить в конфигурацию OpenVPN (если еще не добавлено)
echo "crl-verify crl.pem" | sudo tee -a /etc/openvpn/server/server.conf

# Перезапустить OpenVPN
sudo systemctl restart openvpn-server@server
```

---

## Продление срока действия сертификата

По умолчанию сертификаты действительны 825 дней (около 2 лет).

**Проверка срока действия:**
```bash
cd ~/openvpn-ca/easy-rsa
openssl x509 -in pki/issued/ivanov.crt -noout -dates
```

**Создание нового сертификата для сотрудника:**
```bash
# Отозвать старый
./easyrsa revoke ivanov

# Создать новый
./create-vpn-client.sh ivanov
```

---

## Резервное копирование

**Создание бэкапа всех клиентских конфигураций:**

```bash
# Создать архив
cd ~
tar -czf vpn-clients-backup-$(date +%Y%m%d).tar.gz \
  openvpn-clients/ \
  openvpn-ca/easy-rsa/pki/

# Проверить архив
ls -lh vpn-clients-backup-*.tar.gz

# Скачать на локальный компьютер
# На Windows выполнить:
# scp -i "путь\к\ключу" ali@94.131.92.101:~/vpn-clients-backup-*.tar.gz C:\Backups\
```

**Восстановление из бэкапа:**

```bash
cd ~
tar -xzf vpn-clients-backup-20260410.tar.gz
```

---

## Мониторинг и статистика

**Скрипт для мониторинга:**

```bash
cat > ~/check-vpn-clients.sh << 'EOF'
#!/bin/bash
echo "=== VPN Server Status ==="
sudo systemctl status openvpn-server@server | grep Active

echo ""
echo "=== Connected Clients ==="
sudo cat /var/log/openvpn/server-status.log | grep "^CLIENT_LIST" | awk -F',' '{print $2, $3, $4}'

echo ""
echo "=== Total Clients ==="
ls -1 ~/openvpn-clients/*.ovpn 2>/dev/null | wc -l
EOF

chmod +x ~/check-vpn-clients.sh
```

**Использование:**
```bash
~/check-vpn-clients.sh
```

---

## Устранение проблем

### Клиент не может подключиться

1. **Проверить статус сервера:**
   ```bash
   sudo systemctl status openvpn-server@server
   ```

2. **Проверить логи:**
   ```bash
   sudo tail -50 /var/log/openvpn/server.log
   ```

3. **Проверить firewall:**
   ```bash
   sudo iptables -L -n | grep 1194
   ```

4. **Проверить порт:**
   ```bash
   sudo ss -tulpn | grep 1194
   ```

### Клиент подключается, но нет доступа к ресурсам

1. **Проверить IP forwarding:**
   ```bash
   cat /proc/sys/net/ipv4/ip_forward
   # Должно быть: 1
   ```

2. **Проверить NAT:**
   ```bash
   sudo iptables -t nat -L POSTROUTING -n
   ```

3. **Проверить маршруты на клиенте:**
   ```powershell
   # На Windows клиенте
   route print
   ```

---

## Безопасность

**Рекомендации:**

✅ Используйте уникальные имена для каждого сотрудника
✅ Регулярно проверяйте список активных клиентов
✅ Отзывайте сертификаты уволенных сотрудников
✅ Делайте резервные копии конфигураций
✅ Храните приватные ключи в безопасности
✅ Используйте сложные пароли для архивов

❌ Не используйте один сертификат для нескольких сотрудников
❌ Не передавайте конфигурации по незащищенным каналам
❌ Не храните конфигурации в публичных местах

---

## Список созданных клиентов

Для просмотра всех созданных клиентов:

```bash
# Список файлов конфигураций
ls -lh ~/openvpn-clients/

# Список сертификатов
ls -lh ~/openvpn-ca/easy-rsa/pki/issued/

# Детальная информация
cd ~/openvpn-ca/easy-rsa
./easyrsa show-cert имя_клиента
```

---

## Автоматизация

**Создание задачи для автоматического бэкапа (cron):**

```bash
# Открыть crontab
crontab -e

# Добавить строку (бэкап каждый день в 2:00 ночи)
0 2 * * * tar -czf ~/backups/vpn-backup-$(date +\%Y\%m\%d).tar.gz ~/openvpn-clients ~/openvpn-ca/easy-rsa/pki

# Создать директорию для бэкапов
mkdir -p ~/backups
```

---

## Контакты

**Сервер VPN:**
- IP: 94.131.92.101
- Порт: 1194 (UDP)
- Протокол: OpenVPN 2.6.19

**Администратор:**
- Пользователь: ali
- Hostname: compute-vm-4-4-20-ssd-1775144711102

---

**Дата создания:** 10 апреля 2026  
**Версия:** 1.0
