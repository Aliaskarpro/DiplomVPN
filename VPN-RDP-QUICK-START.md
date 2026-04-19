# 🚀 БЫСТРЫЙ ЗАПУСК VPN + RDP

## Проблема
VPN подключен, но трафик не проходит (получено 0 Б).

## Причина
На сервере не настроен IP forwarding или firewall блокирует трафик.

---

## ✅ РЕШЕНИЕ

### На СЕРВЕРЕ (Linux):

```bash
# 1. Исправить конфигурацию VPN
cd /path/to/project
sudo bash scripts/fix-vpn-server.sh
```

Этот скрипт автоматически:
- ✓ Включит IP forwarding
- ✓ Настроит firewall правила
- ✓ Настроит NAT/MASQUERADE
- ✓ Перезапустит WireGuard
- ✓ Сохранит все настройки

### На КЛИЕНТЕ (Windows):

```powershell
# 2. Запустить VPN и RDP
.\start-vpn-and-rdp.ps1
```

Этот скрипт автоматически:
- ✓ Проверит WireGuard
- ✓ Отключит старые туннели
- ✓ Подключит VPN
- ✓ Проверит связь с сервером
- ✓ Запустит RDP клиент

---

## 🔍 ДИАГНОСТИКА

### Если VPN не работает:

**На сервере:**
```bash
# Проверить статус
sudo systemctl status wg-quick@wg0

# Проверить IP forwarding
cat /proc/sys/net/ipv4/ip_forward
# Должно быть: 1

# Проверить клиентов
sudo wg show

# Полная диагностика
bash scripts/diagnose-vpn-server.sh
```

**На клиенте:**
```powershell
# Проверить интерфейс
Get-NetAdapter | Where-Object { $_.InterfaceDescription -like '*WireGuard*' }

# Проверить IP
Get-NetIPAddress -InterfaceAlias "*client1*"

# Пинг сервера
ping 10.9.0.1
```

---

## 📋 ПОШАГОВАЯ ИНСТРУКЦИЯ

### Шаг 1: Исправить сервер
```bash
ssh root@94.131.92.101
cd /root/diploma-project  # или где находится проект
sudo bash scripts/fix-vpn-server.sh
```

### Шаг 2: Подключиться с клиента
```powershell
# В PowerShell на Windows
cd C:\path\to\project
.\start-vpn-and-rdp.ps1
```

### Шаг 3: Проверить подключение
```powershell
# Должен отвечать
ping 10.9.0.1
```

### Шаг 4: Подключиться по RDP
Скрипт автоматически запустит RDP клиент.

**Данные для входа:**
- IP: `10.9.0.1`
- Пользователь: `root`
- Пароль: ваш пароль от сервера

---

## 🛠️ РУЧНОЕ ПОДКЛЮЧЕНИЕ

### Если скрипт не работает:

**1. Подключить VPN вручную:**
```powershell
& "C:\Program Files\WireGuard\wireguard.exe" /installtunnelservice "C:\path\to\wireguard-clients\client1-REAL.conf"
```

**2. Проверить подключение:**
```powershell
ping 10.9.0.1
```

**3. Запустить RDP:**
```powershell
mstsc.exe /v:10.9.0.1
```

---

## 🔧 ОТКЛЮЧЕНИЕ VPN

```powershell
& "C:\Program Files\WireGuard\wireguard.exe" /uninstalltunnelservice "client1-REAL"
```

---

## ❓ ЧАСТЫЕ ПРОБЛЕМЫ

### 1. VPN подключен, но ping не работает
**Решение:** Запустите на сервере `sudo bash scripts/fix-vpn-server.sh`

### 2. "Туннель уже существует"
**Решение:** 
```powershell
& "C:\Program Files\WireGuard\wireguard.exe" /uninstalltunnelservice "client1-REAL"
```
Затем подключитесь заново.

### 3. RDP не подключается
**Проверьте:**
- VPN работает: `ping 10.9.0.1`
- xrdp запущен на сервере: `sudo systemctl status xrdp`
- Firewall разрешает RDP: `sudo iptables -L | grep 3389`

### 4. IP forwarding не работает
**На сервере:**
```bash
sudo sysctl -w net.ipv4.ip_forward=1
echo "net.ipv4.ip_forward=1" | sudo tee -a /etc/sysctl.conf
```

---

## 📊 ПРОВЕРКА СТАТУСА

### На сервере:
```bash
# Статус WireGuard
sudo systemctl status wg-quick@wg0

# Подключенные клиенты
sudo wg show

# IP forwarding
cat /proc/sys/net/ipv4/ip_forward

# Firewall
sudo iptables -L -n -v | grep -E "51820|wg0"
```

### На клиенте:
```powershell
# Статус VPN
Get-NetAdapter | Where-Object { $_.InterfaceDescription -like '*WireGuard*' }

# IP адрес
Get-NetIPAddress -InterfaceAlias "*client1*"

# Проверка связи
Test-Connection -ComputerName 10.9.0.1 -Count 4
```

---

## 🎯 БЫСТРАЯ ПРОВЕРКА

**Все работает, если:**
1. ✅ `sudo wg show` показывает вашего клиента
2. ✅ `cat /proc/sys/net/ipv4/ip_forward` возвращает `1`
3. ✅ `ping 10.9.0.1` с клиента работает
4. ✅ RDP подключается к `10.9.0.1`

---

## 📞 ПОДДЕРЖКА

Если проблемы остались:

1. Запустите диагностику на сервере:
   ```bash
   bash scripts/diagnose-vpn-server.sh
   ```

2. Проверьте логи:
   ```bash
   sudo journalctl -u wg-quick@wg0 -n 50
   ```

3. Проверьте конфигурацию:
   ```bash
   sudo cat /etc/wireguard/wg0.conf
   ```
