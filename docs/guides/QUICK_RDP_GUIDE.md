# Быстрая инструкция: Удаленный рабочий стол через VPN

## Для администратора (5 минут)

### Шаг 1: Включить RDP на рабочем компьютере

```powershell
# Запустить PowerShell от администратора
Set-ItemProperty -Path 'HKLM:\System\CurrentControlSet\Control\Terminal Server' -Name "fDenyTSConnections" -Value 0
Enable-NetFirewallRule -DisplayGroup "Remote Desktop"
```

### Шаг 2: Узнать IP адрес рабочего компьютера

```powershell
ipconfig
```

Запишите IP (например, 10.128.0.50)

### Шаг 3: Добавить пользователя для RDP

```powershell
Add-LocalGroupMember -Group "Remote Desktop Users" -Member "имя_пользователя"
```

---

## Для сотрудника (2 минуты)

### Шаг 1: Подключиться к VPN

1. Запустить OpenVPN GUI
2. Правой кнопкой → Выбрать свое имя → "Подключиться"
3. Дождаться зеленой иконки ✅

### Шаг 2: Подключиться к рабочему столу

1. Нажать `Win + R`
2. Ввести `mstsc`
3. Ввести IP: `10.128.0.50`
4. Ввести логин и пароль
5. Нажать "Подключить"

**Готово!** Вы видите свой рабочий стол 🎉

---

## Проверка

### Проверить VPN:
```powershell
ping 10.8.0.1
ping 10.128.0.50
```

### Проверить RDP:
```powershell
Test-NetConnection -ComputerName 10.128.0.50 -Port 3389
```

---

## Таблица рабочих мест

| Сотрудник | VPN файл | Рабочий ПК IP | Логин |
|-----------|----------|---------------|-------|
| Оралбаев Б. | oralbayev_b.ovpn | 10.128.0.50 | oralbayev |
| Иванов А. | ivanov_a.ovpn | 10.128.0.51 | ivanov |

---

**Полная инструкция:** WINDOWS_RDP_SETUP.md
