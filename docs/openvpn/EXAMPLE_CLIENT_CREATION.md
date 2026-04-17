# Пример создания VPN клиента: kozlov_m

## Описание

Этот документ демонстрирует полный процесс создания VPN клиента для сотрудника.

**Имя клиента:** kozlov_m (Козлов Михаил)  
**Дата создания:** 10 апреля 2026

---

## Шаг 1: Создание клиента на сервере

### Подключение к серверу

```bash
ssh -i "C:\Users\user\Desktop\Firewall\ssh-key-1775144646793" ali@94.131.92.101
```

### Использование скрипта автоматизации

```bash
cd ~/scripts
./create-vpn-client.sh kozlov_m
```

### Ожидаемый вывод

```
[*] Создание VPN клиента: kozlov_m
[*] Создание запроса на сертификат...
No Easy-RSA 'vars' configuration file exists!

Using SSL:
* openssl OpenSSL 3.0.13 30 Jan 2024 (Library: OpenSSL 3.0.13 30 Jan 2024)

Notice
------
Private-Key and Public-Certificate-Request files created.
Your files are:
* req: /home/ali/openvpn-ca/easy-rsa/pki/reqs/kozlov_m.req
* key: /home/ali/openvpn-ca/easy-rsa/pki/private/kozlov_m.key

[*] Подписание сертификата...
No Easy-RSA 'vars' configuration file exists!

Using SSL:
* openssl OpenSSL 3.0.13 30 Jan 2024 (Library: OpenSSL 3.0.13 30 Jan 2024)

Notice
------
Certificate created at:
* /home/ali/openvpn-ca/easy-rsa/pki/issued/kozlov_m.crt

[*] Создание конфигурационного файла kozlov_m.ovpn...

[+] Клиент kozlov_m успешно создан!

Файл конфигурации: /home/ali/openvpn-clients/kozlov_m.ovpn
Размер файла: 8.0K

Для скачивания на Windows выполните:
scp -i "путь_к_ключу" ali@94.131.92.101:~/openvpn-clients/kozlov_m.ovpn C:\Users\user\Desktop\
```

---

## Шаг 2: Проверка созданных файлов

```bash
ls -lh ~/openvpn-clients/kozlov_m.ovpn
ls -lh ~/openvpn-ca/easy-rsa/pki/issued/kozlov_m.crt
ls -lh ~/openvpn-ca/easy-rsa/pki/private/kozlov_m.key
```

### Ожидаемый результат

```
-rw-rw-r-- 1 ali ali 8.0K Apr 10 21:30 /home/ali/openvpn-clients/kozlov_m.ovpn
-rw------- 1 ali ali 4.4K Apr 10 21:30 /home/ali/openvpn-ca/easy-rsa/pki/issued/kozlov_m.crt
-rw------- 1 ali ali 1.7K Apr 10 21:30 /home/ali/openvpn-ca/easy-rsa/pki/private/kozlov_m.key
```

---

## Шаг 3: Скачивание конфигурации на Windows

### На локальном Windows компьютере

```powershell
scp -i "C:\Users\user\Desktop\Firewall\ssh-key-1775144646793" ali@94.131.92.101:~/openvpn-clients/kozlov_m.ovpn C:\Users\user\Desktop\Firewall\
```

### Ожидаемый вывод

```
kozlov_m.ovpn                                                100% 8192   150.2KB/s   00:00
```

---

## Шаг 4: Проверка содержимого файла

### Структура файла kozlov_m.ovpn

```
client
dev tun
proto udp
remote 94.131.92.101 1194
resolv-retry infinite
nobind
persist-key
persist-tun
cipher AES-256-GCM
auth SHA256
compress lz4-v2
verb 3

<ca>
-----BEGIN CERTIFICATE-----
[CA сертификат]
-----END CERTIFICATE-----
</ca>

<cert>
-----BEGIN CERTIFICATE-----
[Клиентский сертификат kozlov_m]
-----END CERTIFICATE-----
</cert>

<key>
-----BEGIN PRIVATE KEY-----
[Приватный ключ kozlov_m]
-----END PRIVATE KEY-----
</key>
```

---

## Шаг 5: Передача файла сотруднику

### Вариант 1: Email (с паролем)

```powershell
# Создать защищенный архив
Compress-Archive -Path "C:\Users\user\Desktop\Firewall\kozlov_m.ovpn" -DestinationPath "C:\Users\user\Desktop\Firewall\kozlov_m.zip"

# Установить пароль на архив (использовать 7-Zip или WinRAR)
# Пароль передать отдельно через SMS или мессенджер
```

### Вариант 2: Корпоративный мессенджер

Отправить файл напрямую через защищенный корпоративный канал.

### Вариант 3: Лично

Скопировать на USB флешку и передать лично.

---

## Шаг 6: Инструкция для сотрудника

Вместе с файлом `kozlov_m.ovpn` отправить сотруднику инструкцию:

**VPN_WINDOWS_CLIENT_SETUP.md**

### Краткая инструкция:

1. **Скачать OpenVPN GUI:**
   - https://community.openvpn.net/openvpn/wiki/Downloads
   - Выбрать: Windows 64-bit MSI installer

2. **Установить программу:**
   - Запустить установщик
   - Следовать инструкциям

3. **Импортировать конфигурацию:**
   - Правой кнопкой на иконку OpenVPN в трее
   - "Импорт конфигурации..."
   - Выбрать файл `kozlov_m.ovpn`

4. **Подключиться:**
   - Правой кнопкой на иконку OpenVPN
   - Выбрать "kozlov_m" → "Подключиться"

5. **Проверить:**
   ```powershell
   ping 10.8.0.1
   ping 10.128.0.19
   ```

---

## Шаг 7: Проверка подключения на сервере

### После того как сотрудник подключился

```bash
# Проверить список подключенных клиентов
sudo cat /var/log/openvpn/server-status.log | grep CLIENT_LIST

# Посмотреть логи подключения
sudo tail -30 /var/log/openvpn/server.log | grep kozlov_m
```

### Ожидаемый результат

```
CLIENT_LIST,kozlov_m,XXX.XXX.XXX.XXX:XXXXX,10.8.0.X,,XXXX,XXXX,2026-04-10 XX:XX:XX
```

---

## Шаг 8: Документирование

### Добавить в таблицу клиентов

| Клиент | ФИО | Дата создания | IP адрес | Статус |
|--------|-----|---------------|----------|--------|
| kozlov_m | Козлов Михаил | 10.04.2026 | 10.8.0.X | Активен |

### Сохранить информацию

```bash
# На сервере создать файл с информацией о клиентах
cat >> ~/vpn-clients-registry.txt << EOF
Клиент: kozlov_m
ФИО: Козлов Михаил
Дата создания: 10.04.2026
Сертификат действителен до: 12.07.2028
Статус: Активен
---
EOF
```

---

## Резервное копирование

### Создать бэкап после создания клиента

```bash
tar -czf ~/backups/vpn-backup-kozlov_m-$(date +%Y%m%d).tar.gz \
  ~/openvpn-clients/kozlov_m.ovpn \
  ~/openvpn-ca/easy-rsa/pki/issued/kozlov_m.crt \
  ~/openvpn-ca/easy-rsa/pki/private/kozlov_m.key
```

---

## Отзыв доступа (при необходимости)

### Если нужно заблокировать клиента

```bash
cd ~/openvpn-ca/easy-rsa

# Отозвать сертификат
./easyrsa revoke kozlov_m

# Сгенерировать CRL
./easyrsa gen-crl

# Скопировать CRL в OpenVPN
sudo cp pki/crl.pem /etc/openvpn/server/

# Добавить в конфигурацию (если еще не добавлено)
echo "crl-verify crl.pem" | sudo tee -a /etc/openvpn/server/server.conf

# Перезапустить OpenVPN
sudo systemctl restart openvpn-server@server
```

---

## Заключение

Клиент `kozlov_m` успешно создан и готов к использованию.

**Файлы:**
- Конфигурация: ~/openvpn-clients/kozlov_m.ovpn
- Сертификат: ~/openvpn-ca/easy-rsa/pki/issued/kozlov_m.crt
- Приватный ключ: ~/openvpn-ca/easy-rsa/pki/private/kozlov_m.key

**Следующие шаги:**
1. Передать файл kozlov_m.ovpn сотруднику
2. Отправить инструкцию VPN_WINDOWS_CLIENT_SETUP.md
3. Помочь с подключением при необходимости
4. Проверить подключение на сервере

---

**Дата:** 10 апреля 2026  
**Статус:** ✅ Готово
