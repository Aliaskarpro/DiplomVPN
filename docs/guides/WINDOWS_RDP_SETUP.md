# Настройка удаленного рабочего стола Windows через VPN

## Описание

Эта инструкция позволит сотрудникам подключаться к рабочим компьютерам Windows через VPN с использованием Remote Desktop Protocol (RDP).

**Архитектура:**
```
Сотрудник дома → VPN (10.8.0.0/24) → Корпоративная сеть (10.128.0.0/24) → Рабочий компьютер Windows
```

---

## ЧАСТЬ 1: Настройка Windows компьютера (рабочее место)

### 1.1 Включение Remote Desktop на рабочем компьютере

**На компьютере, к которому будут подключаться:**

1. **Открыть настройки системы:**
   - Нажать `Win + I`
   - Перейти в "Система" → "Удаленный рабочий стол"
   - Или: Правой кнопкой на "Этот компьютер" → "Свойства" → "Дополнительные параметры системы"

2. **Включить Remote Desktop:**
   - Переключатель "Удаленный рабочий стол" → Включить
   - Нажать "Подтвердить"

**Через PowerShell (от администратора):**
```powershell
# Включить Remote Desktop
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections" -Value 0

# Разрешить в брандмауэре
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"

# Проверить статус
Get-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections"
```

---

### 1.2 Настройка пользователей для удаленного доступа

**Добавить пользователей, которым разрешен доступ:**

1. **Через GUI:**
   - "Система" → "Удаленный рабочий стол"
   - Нажать "Выбрать пользователей, которые могут удаленно подключаться к этому компьютеру"
   - Нажать "Добавить"
   - Ввести имя пользователя
   - Нажать "ОК"

2. **Через PowerShell:**
```powershell
# Добавить пользователя в группу Remote Desktop Users
Add-LocalGroupMember -Group "Remote Desktop Users" -Member "имя_пользователя"

# Проверить список
Get-LocalGroupMember -Group "Remote Desktop Users"
```

**Примечание:** Администраторы имеют доступ по умолчанию.

---

### 1.3 Узнать IP адрес рабочего компьютера

```powershell
# Узнать IP адрес
ipconfig

# Или только IPv4
(Get-NetIPAddress -AddressFamily IPv4 | Where-Object {$_.InterfaceAlias -notlike "*Loopback*"}).IPAddress
```

**Запишите IP адрес** (например, 10.128.0.50)

---

### 1.4 Настройка брандмауэра Windows

**Проверить, что RDP разрешен в брандмауэре:**

```powershell
# Проверить правила RDP
Get-NetFirewallRule -DisplayGroup "Remote Desktop" | Select-Object DisplayName, Enabled

# Если отключено, включить
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
```

---

## ЧАСТЬ 2: Настройка VPN сервера для RDP

### 2.1 Проверка маршрутизации на VPN сервере

**На сервере Ubuntu проверить:**

```bash
# Проверить IP forwarding
cat /proc/sys/net/ipv4/ip_forward
# Должно быть: 1

# Проверить firewall правила для FORWARD
sudo iptables -L FORWARD -v -n

# Проверить NAT
sudo iptables -t nat -L POSTROUTING -v -n
```

**Результат:** Всё уже настроено! ✅

---

### 2.2 Проверка маршрутов в OpenVPN конфигурации

**На сервере проверить конфигурацию:**

```bash
cat /etc/openvpn/server/server.conf | grep "push.*route"
```

**Должно быть:**
```
push "route 10.128.0.0 255.255.255.0"
```

**Результат:** Уже настроено! ✅

---

## ЧАСТЬ 3: Подключение сотрудника

### 3.1 Подключение к VPN

**Сотрудник на домашнем компьютере:**

1. Установить OpenVPN GUI (если еще не установлен)
2. Импортировать свой файл `.ovpn` (например, oralbayev_b.ovpn)
3. Подключиться к VPN
4. Дождаться зеленой иконки

**Проверить подключение:**
```powershell
# Проверить VPN адрес
ipconfig | Select-String -Pattern "10.8.0"

# Проверить доступ к корпоративной сети
ping 10.128.0.19
```

---

### 3.2 Подключение к рабочему столу через RDP

**Способ 1: Через встроенный клиент Windows**

1. **Открыть "Подключение к удаленному рабочему столу":**
   - Нажать `Win + R`
   - Ввести `mstsc`
   - Нажать Enter

2. **Ввести параметры подключения:**
   - Компьютер: `10.128.0.50` (IP рабочего компьютера)
   - Имя пользователя: `имя_пользователя`
   - Нажать "Подключить"

3. **Ввести пароль:**
   - Ввести пароль пользователя
   - Нажать "ОК"

4. **Подтвердить сертификат:**
   - Если появится предупреждение о сертификате
   - Поставить галочку "Больше не выводить запрос"
   - Нажать "Да"

**Способ 2: Через командную строку**

```powershell
# Подключиться к удаленному рабочему столу
mstsc /v:10.128.0.50

# С указанием пользователя
mstsc /v:10.128.0.50 /u:имя_пользователя
```

**Способ 3: Создать ярлык RDP**

1. Создать файл `Рабочий_компьютер.rdp` с содержимым:
```
full address:s:10.128.0.50
username:s:имя_пользователя
screen mode id:i:2
use multimon:i:0
desktopwidth:i:1920
desktopheight:i:1080
session bpp:i:32
compression:i:1
keyboardhook:i:2
audiocapturemode:i:0
videoplaybackmode:i:1
connection type:i:7
networkautodetect:i:1
bandwidthautodetect:i:1
displayconnectionbar:i:1
enableworkspacereconnect:i:0
disable wallpaper:i:0
allow font smoothing:i:0
allow desktop composition:i:0
disable full window drag:i:1
disable menu anims:i:1
disable themes:i:0
disable cursor setting:i:0
bitmapcachepersistenable:i:1
audiomode:i:0
redirectprinters:i:1
redirectcomports:i:0
redirectsmartcards:i:1
redirectclipboard:i:1
redirectposdevices:i:0
autoreconnection enabled:i:1
authentication level:i:2
prompt for credentials:i:0
negotiate security layer:i:1
remoteapplicationmode:i:0
alternate shell:s:
shell working directory:s:
gatewayhostname:s:
gatewayusagemethod:i:4
gatewaycredentialssource:i:4
gatewayprofileusagemethod:i:0
promptcredentialonce:i:0
gatewaybrokeringtype:i:0
use redirection server name:i:0
rdgiskdcproxy:i:0
kdcproxyname:s:
```

2. Двойной клик на файл для подключения

---

## ЧАСТЬ 4: Инструкция для сотрудников

### Краткая инструкция для пользователя

**Шаг 1: Подключиться к VPN**
1. Запустить OpenVPN GUI
2. Правой кнопкой на иконку → Выбрать свое имя → "Подключиться"
3. Дождаться зеленой иконки

**Шаг 2: Подключиться к рабочему столу**
1. Нажать `Win + R`
2. Ввести `mstsc`
3. Ввести IP: `10.128.0.50`
4. Ввести логин и пароль
5. Нажать "Подключить"

**Шаг 3: Работать**
- Вы увидите рабочий стол своего рабочего компьютера
- Можете работать как обычно

**Шаг 4: Отключиться**
1. Закрыть окно RDP (или "Пуск" → "Выход")
2. Отключиться от VPN (правой кнопкой на OpenVPN → "Отключиться")

---

## ЧАСТЬ 5: Настройка нескольких рабочих мест

### Таблица рабочих компьютеров

| Сотрудник | VPN клиент | Рабочий компьютер | IP адрес | Имя пользователя |
|-----------|------------|-------------------|----------|------------------|
| Оралбаев Б. | oralbayev_b | PC-OFFICE-01 | 10.128.0.50 | oralbayev |
| Иванов А. | ivanov_a | PC-OFFICE-02 | 10.128.0.51 | ivanov |
| Петров С. | petrov_s | PC-OFFICE-03 | 10.128.0.52 | petrov |

### Создание персональных RDP файлов

**Для каждого сотрудника создать файл:**

```powershell
# Для Оралбаева
@"
full address:s:10.128.0.50
username:s:oralbayev
"@ | Out-File -FilePath "C:\VPN-Configs\oralbayev_rdp.rdp" -Encoding ASCII

# Для Иванова
@"
full address:s:10.128.0.51
username:s:ivanov
"@ | Out-File -FilePath "C:\VPN-Configs\ivanov_rdp.rdp" -Encoding ASCII
```

---

## ЧАСТЬ 6: Безопасность

### 6.1 Рекомендации по безопасности

✅ **Обязательно:**
- Использовать сложные пароли для Windows учетных записей
- Включить Network Level Authentication (NLA)
- Регулярно обновлять Windows
- Использовать VPN для всех RDP подключений
- Не открывать RDP порт (3389) в интернет напрямую

❌ **Не делать:**
- Не использовать простые пароли
- Не отключать брандмауэр
- Не открывать порт 3389 в интернет без VPN
- Не использовать учетную запись Administrator для RDP

---

### 6.2 Включение Network Level Authentication (NLA)

**На рабочем компьютере:**

```powershell
# Включить NLA (рекомендуется)
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name "UserAuthentication" -Value 1

# Проверить
Get-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server\WinStations\RDP-Tcp' -Name "UserAuthentication"
```

---

### 6.3 Ограничение доступа по IP (опционально)

**Разрешить RDP только с VPN подсети:**

```powershell
# Удалить существующие правила RDP
Remove-NetFirewallRule -DisplayGroup "Remote Desktop"

# Создать новое правило только для VPN подсети
New-NetFirewallRule -DisplayName "Remote Desktop - VPN Only" `
    -Direction Inbound `
    -Protocol TCP `
    -LocalPort 3389 `
    -RemoteAddress 10.8.0.0/24 `
    -Action Allow `
    -Profile Any
```

---

## ЧАСТЬ 7: Устранение проблем

### Проблема: Не могу подключиться к RDP

**Решение:**

1. **Проверить VPN подключение:**
   ```powershell
   ping 10.8.0.1
   ping 10.128.0.50
   ```

2. **Проверить, что RDP включен на рабочем компьютере:**
   ```powershell
   Get-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections"
   # Должно быть: 0
   ```

3. **Проверить брандмауэр:**
   ```powershell
   Get-NetFirewallRule -DisplayGroup "Remote Desktop" | Select-Object DisplayName, Enabled
   ```

4. **Проверить, что компьютер включен:**
   ```powershell
   Test-Connection -ComputerName 10.128.0.50 -Count 2
   ```

---

### Проблема: Медленное подключение

**Решение:**

1. **Снизить качество графики в RDP:**
   - В окне подключения нажать "Показать параметры"
   - Вкладка "Взаимодействие"
   - Выбрать "Модем (56 Кбит/с)"

2. **Отключить обои и эффекты:**
   - Убрать галочки:
     - Фоновый рисунок рабочего стола
     - Композиция рабочего стола
     - Показывать содержимое окна при перетаскивании

3. **Использовать меньшее разрешение:**
   - Вкладка "Экран"
   - Уменьшить разрешение до 1280x720

---

### Проблема: "Учетные данные не работают"

**Решение:**

1. **Проверить формат имени пользователя:**
   - Правильно: `имя_пользователя`
   - Или: `КОМПЬЮТЕР\имя_пользователя`
   - Или: `домен\имя_пользователя` (если в домене)

2. **Проверить, что пользователь в группе Remote Desktop Users:**
   ```powershell
   Get-LocalGroupMember -Group "Remote Desktop Users"
   ```

---

## ЧАСТЬ 8: Мониторинг подключений

### На рабочем компьютере

**Посмотреть активные RDP сессии:**

```powershell
# Список активных сессий
query session

# Или
qwinsta

# Детальная информация
Get-Process -Name "rdpclip" -IncludeUserName
```

---

### На VPN сервере

**Посмотреть подключенных VPN клиентов:**

```bash
# Список подключенных
sudo cat /var/log/openvpn/server-status.log | grep CLIENT_LIST

# Логи подключений
sudo tail -50 /var/log/openvpn/server.log
```

---

## Заключение

Теперь сотрудники могут:
1. ✅ Подключаться к VPN из дома
2. ✅ Получать доступ к своим рабочим компьютерам через RDP
3. ✅ Работать удаленно безопасно

**Безопасность обеспечивается:**
- Шифрованием VPN (AES-256-GCM)
- Сертификатной аутентификацией VPN
- Паролями Windows
- Network Level Authentication
- Закрытым портом RDP от интернета

---

**Дата создания:** 10 апреля 2026  
**Версия:** 1.0  
**Статус:** ✅ Готово к использованию
