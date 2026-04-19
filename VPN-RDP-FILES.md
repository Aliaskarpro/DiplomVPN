# 📁 ФАЙЛЫ VPN + RDP

## 🎯 Главные файлы

### 1. `НАЧАТЬ_ЗДЕСЬ.md` ⭐
**Начните с этого файла!**
- Краткая инструкция в 2 шага
- Решение проблемы с VPN
- Быстрый запуск

### 2. `start-vpn-and-rdp.ps1` ⭐
**Главный скрипт для Windows**
- Автоматическое подключение VPN
- Проверка связи
- Запуск RDP клиента

**Использование:**
```powershell
.\start-vpn-and-rdp.ps1
```

### 3. `scripts/fix-vpn-server.sh` ⭐
**Скрипт исправления сервера**
- Включает IP forwarding
- Настраивает firewall
- Перезапускает WireGuard

**Использование:**
```bash
sudo bash scripts/fix-vpn-server.sh
```

---

## 📚 Дополнительные файлы

### 4. `VPN-RDP-QUICK-START.md`
**Подробная инструкция**
- Диагностика проблем
- Ручное подключение
- Частые проблемы и решения
- Проверка статуса

### 5. `scripts/diagnose-vpn-server.sh`
**Диагностика сервера**
- Проверка всех компонентов VPN
- Детальный отчет
- Рекомендации по исправлению

**Использование:**
```bash
bash scripts/diagnose-vpn-server.sh
```

---

## 🗂️ Конфигурационные файлы

### 6. `wireguard-clients/client1-REAL.conf`
**Конфигурация VPN клиента**
- Приватный ключ клиента
- IP адрес: 10.9.0.2
- Сервер: 94.131.92.101:51820

### 7. `config-server/02-wireguard-server.conf`
**Шаблон конфигурации сервера**
- Настройки WireGuard сервера
- Примеры клиентов
- Команды управления

---

## 🚀 БЫСТРЫЙ СТАРТ

### Первое подключение:

**1. На сервере:**
```bash
ssh root@94.131.92.101
cd /root/diploma-project
sudo bash scripts/fix-vpn-server.sh
```

**2. На клиенте:**
```powershell
cd C:\path\to\project
.\start-vpn-and-rdp.ps1
```

### Последующие подключения:

**Только на клиенте:**
```powershell
.\start-vpn-and-rdp.ps1
```

---

## 🔧 КОМАНДЫ

### Отключить VPN:
```powershell
& "C:\Program Files\WireGuard\wireguard.exe" /uninstalltunnelservice "client1-REAL"
```

### Проверить статус VPN (Windows):
```powershell
Get-NetAdapter | Where-Object { $_.InterfaceDescription -like '*WireGuard*' }
```

### Проверить статус VPN (Linux):
```bash
sudo wg show
sudo systemctl status wg-quick@wg0
```

### Проверить связь:
```powershell
ping 10.9.0.1
```

---

## 📊 СТРУКТУРА ПРОЕКТА

```
project/
├── НАЧАТЬ_ЗДЕСЬ.md                    # ⭐ Начните здесь
├── start-vpn-and-rdp.ps1              # ⭐ Главный скрипт Windows
├── VPN-RDP-QUICK-START.md             # Подробная инструкция
├── VPN-RDP-FILES.md                   # Этот файл
│
├── scripts/
│   ├── fix-vpn-server.sh              # ⭐ Исправление сервера
│   └── diagnose-vpn-server.sh         # Диагностика сервера
│
├── wireguard-clients/
│   ├── client1-REAL.conf              # Конфигурация клиента
│   ├── client2-REAL.conf
│   └── client3-REAL.conf
│
└── config-server/
    └── 02-wireguard-server.conf       # Шаблон сервера
```

---

## ❓ КАКОЙ ФАЙЛ ИСПОЛЬЗОВАТЬ?

### Хочу быстро подключиться:
→ `НАЧАТЬ_ЗДЕСЬ.md` + `start-vpn-and-rdp.ps1`

### VPN не работает:
→ `scripts/fix-vpn-server.sh` на сервере

### Нужна диагностика:
→ `scripts/diagnose-vpn-server.sh` на сервере

### Хочу понять детали:
→ `VPN-RDP-QUICK-START.md`

### Нужна ручная настройка:
→ `VPN-RDP-QUICK-START.md` (раздел "Ручное подключение")

---

## 🎯 ЦЕЛЬ КАЖДОГО ФАЙЛА

| Файл | Цель | Платформа |
|------|------|-----------|
| `НАЧАТЬ_ЗДЕСЬ.md` | Быстрый старт | Инструкция |
| `start-vpn-and-rdp.ps1` | Автоматическое подключение | Windows |
| `fix-vpn-server.sh` | Исправить сервер | Linux |
| `diagnose-vpn-server.sh` | Диагностика | Linux |
| `VPN-RDP-QUICK-START.md` | Полная документация | Инструкция |
| `client1-REAL.conf` | Конфигурация клиента | WireGuard |

---

## 💡 РЕКОМЕНДАЦИИ

1. **Первый раз:** Читайте `НАЧАТЬ_ЗДЕСЬ.md`
2. **Проблемы:** Смотрите `VPN-RDP-QUICK-START.md`
3. **Автоматизация:** Используйте `start-vpn-and-rdp.ps1`
4. **Диагностика:** Запускайте `diagnose-vpn-server.sh`

---

## 🆘 ПОДДЕРЖКА

Если ничего не помогает:

1. Запустите диагностику:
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
