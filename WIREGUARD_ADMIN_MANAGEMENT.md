# Руководство администратора по управлению WireGuard VPN

## Содержание

1. [Управление сервером](#управление-сервером)
2. [Управление клиентами](#управление-клиентами)
3. [Мониторинг и диагностика](#мониторинг-и-диагностика)
4. [Безопасность](#безопасность)
5. [Резервное копирование](#резервное-копирование)
6. [Устранение неполадок](#устранение-неполадок)

---

## Управление сервером

### Запуск и остановка сервиса

```bash
# Запустить WireGuard
sudo systemctl start wg-quick@wg0

# Остановить WireGuard
sudo systemctl stop wg-quick@wg0

# Перезапустить WireGuard
sudo systemctl restart wg-quick@wg0

# Проверить статус
sudo systemctl status wg-quick@wg0

# Включить автозапуск
sudo systemctl enable wg-quick@wg0

# Отключить автозапуск
sudo systemctl disable wg-quick@wg0
```

### Просмотр конфигурации

```bash
# Просмотреть конфигурацию сервера
sudo cat /etc/wireguard/wg0.conf

# Просмотреть текущее состояние
sudo wg show

# Подробная информация
sudo wg show wg0

# Показать только peers
sudo wg show wg0 peers

# Показать endpoints
sudo wg show wg0 endpoints

# Показать трафик
sudo wg show wg0 transfer
```

### Редактирование конфигурации

```bash
# Редактировать конфигурацию
sudo nano /etc/wireguard/wg0.conf

# После изменений перезапустить сервис
sudo systemctl restart wg-quick@wg0
```

---

## Управление клиентами

### Создание нового клиента

```bash
# Перейти в директорию с клиентами
cd ~/wireguard-clients

# Создать нового клиента
./create-client.sh client_name

# Пример
./create-client.sh laptop_john
./create-client.sh phone_mary
./create-client.sh office_pc
```

Скрипт выведет:
- Конфигурационный файл `.conf`
- IP адрес клиента
- Секцию [Peer] для добавления в конфигурацию сервера
- QR код (если установлен qrencode)

### Добавление клиента на сервер

1. Скопируйте секцию [Peer] из вывода скрипта
2. Добавьте в конфигурацию сервера:

```bash
sudo nano /etc/wireguard/wg0.conf
```

3. Вставьте в конец файла:

```ini
# client_name
[Peer]
PublicKey = CLIENT_PUBLIC_KEY
PresharedKey = CLIENT_PRESHARED_KEY
AllowedIPs = 10.9.0.X/32
```

4. Перезапустите WireGuard:

```bash
sudo systemctl restart wg-quick@wg0
```

### Добавление клиента без перезапуска

```bash
# Добавить peer динамически
sudo wg set wg0 peer CLIENT_PUBLIC_KEY \
  preshared-key <(echo "PRESHARED_KEY") \
  allowed-ips 10.9.0.X/32

# Проверить
sudo wg show wg0
```

**Внимание:** Динамически добавленные peers не сохранятся после перезапуска. Добавьте их в конфигурацию.

### Удаление клиента

#### Временное отключение (без перезапуска)

```bash
# Удалить peer
sudo wg set wg0 peer CLIENT_PUBLIC_KEY remove

# Проверить
sudo wg show wg0
```

#### Постоянное удаление

1. Откройте конфигурацию:

```bash
sudo nano /etc/wireguard/wg0.conf
```

2. Удалите секцию [Peer] клиента
3. Перезапустите WireGuard:

```bash
sudo systemctl restart wg-quick@wg0
```

### Блокировка клиента

Если нужно временно заблокировать клиента без удаления конфигурации:

```bash
# Закомментируйте секцию [Peer] в конфигурации
sudo nano /etc/wireguard/wg0.conf

# Добавьте # перед каждой строкой:
# # client_name
# [Peer]
# PublicKey = ...
# PresharedKey = ...
# AllowedIPs = ...

# Перезапустите
sudo systemctl restart wg-quick@wg0
```

### Список всех клиентов

```bash
# Просмотреть всех peers
sudo wg show wg0 peers

# Подробная информация о каждом peer
sudo wg show wg0

# Список IP адресов клиентов
sudo wg show wg0 allowed-ips
```

### Передача конфигурации клиенту

#### Метод 1: Файл .conf

```bash
# Скопировать файл на локальную машину через SCP
scp ali@94.131.92.101:~/wireguard-clients/client_name.conf .

# Или просмотреть содержимое и скопировать вручную
cat ~/wireguard-clients/client_name.conf
```

#### Метод 2: QR код (для мобильных устройств)

```bash
# Установить qrencode (если еще не установлен)
sudo apt install qrencode

# Создать QR код
qrencode -t ansiutf8 < ~/wireguard-clients/client_name.conf

# Или сохранить в PNG
qrencode -o ~/wireguard-clients/client_name.png < ~/wireguard-clients/client_name.conf
```

Клиент может отсканировать QR код в приложении WireGuard на Android/iOS.

---

## Мониторинг и диагностика

### Проверка статуса сервера

```bash
# Статус сервиса
sudo systemctl status wg-quick@wg0

# Информация о WireGuard
sudo wg show

# Проверка интерфейса
ip addr show wg0

# Проверка маршрутов
ip route | grep wg0

# Проверка что порт слушается
sudo netstat -tulpn | grep 51820
```

### Просмотр подключенных клиентов

```bash
# Список всех peers
sudo wg show wg0

# Последний handshake (обмен ключами)
sudo wg show wg0 latest-handshakes

# Endpoints клиентов
sudo wg show wg0 endpoints

# Трафик по каждому клиенту
sudo wg show wg0 transfer
```

### Интерпретация вывода

```bash
sudo wg show wg0
```

Пример вывода:
```
interface: wg0
  public key: SERVER_PUBLIC_KEY
  private key: (hidden)
  listening port: 51820

peer: CLIENT_PUBLIC_KEY
  preshared key: (hidden)
  endpoint: 203.0.113.45:54321
  allowed ips: 10.9.0.2/32
  latest handshake: 1 minute, 23 seconds ago
  transfer: 15.23 MiB received, 42.67 MiB sent
```

- **endpoint:** IP и порт клиента
- **latest handshake:** Время последнего обмена ключами (должно быть < 3 минут)
- **transfer:** Объем переданных данных

### Просмотр логов

```bash
# Логи systemd
sudo journalctl -u wg-quick@wg0 -f

# Последние 50 строк
sudo journalctl -u wg-quick@wg0 -n 50

# Логи за сегодня
sudo journalctl -u wg-quick@wg0 --since today

# Логи за последний час
sudo journalctl -u wg-quick@wg0 --since "1 hour ago"
```

### Мониторинг трафика в реальном времени

```bash
# Установить iftop (если еще не установлен)
sudo apt install iftop

# Мониторинг трафика на wg0
sudo iftop -i wg0

# Мониторинг с nethogs
sudo apt install nethogs
sudo nethogs wg0
```

### Проверка firewall

```bash
# Проверить правила для WireGuard
sudo iptables -L -v -n | grep 51820

# Проверить FORWARD правила
sudo iptables -L FORWARD -v -n | grep wg0

# Проверить NAT
sudo iptables -t nat -L POSTROUTING -v -n | grep 10.9.0
```

### Тестирование подключения

```bash
# Ping клиента из сервера
ping 10.9.0.2

# Traceroute
traceroute 10.9.0.2

# Проверка доступности порта клиента (если есть открытые порты)
nc -zv 10.9.0.2 22
```

---

## Безопасность

### Ротация ключей сервера

**Внимание:** Это отключит всех клиентов. Нужно будет обновить все клиентские конфигурации.

```bash
# Создать резервную копию
sudo cp /etc/wireguard/wg0.conf /etc/wireguard/wg0.conf.backup
sudo cp /etc/wireguard/server_private.key /etc/wireguard/server_private.key.backup
sudo cp /etc/wireguard/server_public.key /etc/wireguard/server_public.key.backup

# Остановить WireGuard
sudo systemctl stop wg-quick@wg0

# Сгенерировать новые ключи
wg genkey | sudo tee /etc/wireguard/server_private.key
sudo cat /etc/wireguard/server_private.key | wg pubkey | sudo tee /etc/wireguard/server_public.key

# Обновить конфигурацию
sudo nano /etc/wireguard/wg0.conf
# Замените PrivateKey на новый

# Запустить WireGuard
sudo systemctl start wg-quick@wg0

# Обновить все клиентские конфигурации с новым PublicKey сервера
```

### Ротация ключей клиента

```bash
# Создать новую конфигурацию для клиента
cd ~/wireguard-clients
./create-client.sh client_name_new

# Удалить старую секцию [Peer] из конфигурации сервера
sudo nano /etc/wireguard/wg0.conf

# Добавить новую секцию [Peer]
# Перезапустить WireGuard
sudo systemctl restart wg-quick@wg0

# Передать новую конфигурацию клиенту
```

### Аудит безопасности

```bash
# Проверить права доступа к конфигурации
ls -la /etc/wireguard/

# Должно быть:
# -rw------- (600) для wg0.conf
# -rw------- (600) для ключей

# Исправить права при необходимости
sudo chmod 600 /etc/wireguard/wg0.conf
sudo chmod 600 /etc/wireguard/*.key

# Проверить владельца
sudo chown root:root /etc/wireguard/wg0.conf
sudo chown root:root /etc/wireguard/*.key
```

### Ограничение доступа клиентов

По умолчанию клиенты могут общаться друг с другом. Чтобы изолировать клиентов:

```bash
# Добавить правила iptables
sudo iptables -I FORWARD -i wg0 -o wg0 -j DROP

# Сохранить правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

Теперь клиенты могут подключаться только к серверу и локальной сети, но не друг к другу.

---

## Резервное копирование

### Создание резервной копии

```bash
# Создать директорию для бэкапов
mkdir -p ~/wireguard-backups

# Дата для имени файла
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

# Резервная копия конфигурации сервера
sudo cp /etc/wireguard/wg0.conf ~/wireguard-backups/wg0.conf.$TIMESTAMP

# Резервная копия ключей
sudo cp /etc/wireguard/server_private.key ~/wireguard-backups/server_private.key.$TIMESTAMP
sudo cp /etc/wireguard/server_public.key ~/wireguard-backups/server_public.key.$TIMESTAMP

# Резервная копия клиентских конфигураций
tar -czf ~/wireguard-backups/clients.$TIMESTAMP.tar.gz ~/wireguard-clients/

# Резервная копия firewall правил
sudo iptables-save > ~/wireguard-backups/iptables.$TIMESTAMP.txt

# Список бэкапов
ls -lh ~/wireguard-backups/
```

### Автоматическое резервное копирование

```bash
# Создать скрипт
nano ~/wireguard-backups/backup.sh
```

Содержимое:

```bash
#!/bin/bash
BACKUP_DIR=~/wireguard-backups
TIMESTAMP=$(date +%Y%m%d_%H%M%S)

mkdir -p $BACKUP_DIR

sudo cp /etc/wireguard/wg0.conf $BACKUP_DIR/wg0.conf.$TIMESTAMP
sudo cp /etc/wireguard/server_private.key $BACKUP_DIR/server_private.key.$TIMESTAMP
sudo cp /etc/wireguard/server_public.key $BACKUP_DIR/server_public.key.$TIMESTAMP
tar -czf $BACKUP_DIR/clients.$TIMESTAMP.tar.gz ~/wireguard-clients/
sudo iptables-save > $BACKUP_DIR/iptables.$TIMESTAMP.txt

# Удалить бэкапы старше 30 дней
find $BACKUP_DIR -type f -mtime +30 -delete

echo "[+] Резервная копия создана: $TIMESTAMP"
```

```bash
chmod +x ~/wireguard-backups/backup.sh

# Добавить в crontab (ежедневно в 2:00)
crontab -e

# Добавить строку:
0 2 * * * ~/wireguard-backups/backup.sh >> ~/wireguard-backups/backup.log 2>&1
```

### Восстановление из резервной копии

```bash
# Остановить WireGuard
sudo systemctl stop wg-quick@wg0

# Восстановить конфигурацию
sudo cp ~/wireguard-backups/wg0.conf.TIMESTAMP /etc/wireguard/wg0.conf

# Восстановить ключи
sudo cp ~/wireguard-backups/server_private.key.TIMESTAMP /etc/wireguard/server_private.key
sudo cp ~/wireguard-backups/server_public.key.TIMESTAMP /etc/wireguard/server_public.key

# Установить права
sudo chmod 600 /etc/wireguard/wg0.conf
sudo chmod 600 /etc/wireguard/*.key

# Запустить WireGuard
sudo systemctl start wg-quick@wg0

# Проверить статус
sudo systemctl status wg-quick@wg0
```

---

## Устранение неполадок

### WireGuard не запускается

```bash
# Проверить логи
sudo journalctl -u wg-quick@wg0 -n 50

# Проверить синтаксис конфигурации
sudo wg-quick up wg0

# Проверить права доступа
ls -la /etc/wireguard/

# Проверить что интерфейс не существует
ip addr show wg0

# Если существует - удалить
sudo ip link delete wg0
```

### Клиент не может подключиться

```bash
# Проверить что порт слушается
sudo netstat -tulpn | grep 51820

# Проверить firewall
sudo iptables -L -v -n | grep 51820

# Проверить логи
sudo journalctl -u wg-quick@wg0 -f

# Проверить что публичный ключ клиента есть в конфигурации
sudo grep "CLIENT_PUBLIC_KEY" /etc/wireguard/wg0.conf
```

### Клиент подключен, но нет интернета

```bash
# Проверить IP forwarding
cat /proc/sys/net/ipv4/ip_forward
# Должно быть: 1

# Проверить NAT правила
sudo iptables -t nat -L POSTROUTING -v -n | grep 10.9.0

# Проверить FORWARD правила
sudo iptables -L FORWARD -v -n | grep wg0

# Проверить маршруты
ip route | grep wg0

# Ping клиента
ping 10.9.0.X
```

### Медленная скорость

```bash
# Проверить MTU
ip addr show wg0

# Уменьшить MTU в конфигурации клиента
# Добавить в секцию [Interface]:
# MTU = 1420

# Проверить загрузку CPU
top

# Проверить загрузку сети
sudo iftop -i wg0
```

### Клиент периодически отключается

```bash
# Проверить последний handshake
sudo wg show wg0 latest-handshakes

# Если > 3 минут - проблема с keepalive
# Убедитесь что в конфигурации клиента есть:
# PersistentKeepalive = 25

# Проверить логи на клиенте
# Windows: C:\Program Files\WireGuard\log.bin
```

### Конфликт IP адресов

```bash
# Проверить все используемые IP
sudo wg show wg0 allowed-ips

# Убедитесь что каждый клиент имеет уникальный IP
# Если есть дубликаты - измените в конфигурации
```

---

## Полезные команды

### Быстрая справка

```bash
# Статус
sudo wg show

# Перезапуск
sudo systemctl restart wg-quick@wg0

# Логи
sudo journalctl -u wg-quick@wg0 -f

# Список клиентов
sudo wg show wg0 peers

# Трафик
sudo wg show wg0 transfer

# Добавить peer
sudo wg set wg0 peer PUBLIC_KEY allowed-ips 10.9.0.X/32

# Удалить peer
sudo wg set wg0 peer PUBLIC_KEY remove
```

---

## Контакты и поддержка

**Администратор:** ali  
**Сервер:** 94.131.92.101  
**SSH:** ssh -i ssh-key ali@94.131.92.101  

**Документация:**
- WIREGUARD_DEPLOYMENT_GUIDE.md - Руководство по развертыванию
- VPN_WINDOWS_CLIENT_SETUP_WIREGUARD.md - Инструкция для пользователей Windows
- ARCHITECTURE.md - Архитектура системы

**Официальная документация WireGuard:**
- https://www.wireguard.com/
- https://git.zx2c4.com/wireguard-tools/about/src/man/wg.8

---

**Версия документа:** 1.0  
**Дата:** 17 апреля 2026  
**Статус:** Продакшен
