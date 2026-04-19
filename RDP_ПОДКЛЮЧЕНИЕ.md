# 🖥️ ПОДКЛЮЧЕНИЕ ПО RDP

## ✅ Сервер готов!

Все сервисы запущены и настроены:
- ✅ WireGuard VPN работает
- ✅ xrdp работает
- ✅ Firewall настроен
- ✅ Графическое окружение XFCE настроено

---

## 🔐 ДАННЫЕ ДЛЯ ПОДКЛЮЧЕНИЯ

### Через VPN:
- **IP адрес:** `10.9.0.1`
- **Порт:** `3389` (по умолчанию)
- **Пользователь:** `ali`
- **Пароль:** ваш пароль от пользователя ali

### Напрямую (если VPN не работает):
- **IP адрес:** `94.131.92.101`
- **Порт:** `3389`
- **Пользователь:** `ali`
- **Пароль:** ваш пароль от пользователя ali

---

## 🚀 КАК ПОДКЛЮЧИТЬСЯ

### Вариант 1: Через VPN (рекомендуется)

**1. Подключите VPN:**
```powershell
& "C:\Program Files\WireGuard\wireguard.exe" /installtunnelservice "wireguard-clients\client1-REAL.conf"
```

**2. Проверьте связь:**
```powershell
ping 10.9.0.1
```

**3. Подключитесь по RDP:**
```powershell
mstsc.exe /v:10.9.0.1
```

**4. Введите данные:**
- Пользователь: `ali`
- Пароль: ваш пароль

### Вариант 2: Напрямую (если VPN не работает)

**1. Откройте RDP клиент:**
```powershell
mstsc.exe
```

**2. Введите:**
- Компьютер: `94.131.92.101:3389`
- Пользователь: `ali`
- Пароль: ваш пароль

---

## ❗ ВАЖНО: ПРОБЛЕМА С ПАРОЛЕМ

Если вы видите ошибку **"login failed for user ali"**, это означает:

### Причина:
- Неправильный пароль
- Пароль не установлен
- Проблема с аутентификацией PAM

### Решение:

**На сервере установите/измените пароль:**

```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
sudo passwd ali
```

Введите новый пароль дважды.

**Затем попробуйте подключиться снова.**

---

## 🔍 ДИАГНОСТИКА

### Проверка на сервере:

```bash
# Проверить статус xrdp
sudo systemctl status xrdp
sudo systemctl status xrdp-sesman

# Проверить логи
sudo journalctl -u xrdp -n 20
sudo journalctl -u xrdp-sesman -n 20

# Проверить порт
sudo netstat -tlnp | grep 3389

# Проверить пароль пользователя
sudo passwd -S ali
```

### Проверка на клиенте:

```powershell
# Проверить VPN
ping 10.9.0.1

# Проверить порт RDP
Test-NetConnection -ComputerName 10.9.0.1 -Port 3389
```

---

## 🛠️ ИСПРАВЛЕНИЕ ПРОБЛЕМ

### 1. "login failed for user ali"

**Решение:**
```bash
# На сервере
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
sudo passwd ali
# Введите новый пароль
```

### 2. "Connection refused"

**Проверьте:**
```bash
# xrdp запущен?
sudo systemctl status xrdp

# Порт открыт?
sudo netstat -tlnp | grep 3389

# Firewall разрешает?
sudo iptables -L INPUT -n -v | grep 3389
```

### 3. VPN не работает

**Решение:**
```bash
# На сервере
sudo systemctl restart wg-quick@wg0
sudo wg show
```

### 4. Черный экран после подключения

**Решение:**
```bash
# На сервере установите графическое окружение
sudo apt install xfce4 xfce4-goodies

# Создайте .xsession
echo "xfce4-session" > ~/.xsession
chmod +x ~/.xsession
```

---

## 📋 БЫСТРАЯ КОМАНДА

### Установить/изменить пароль на сервере:

```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101 "sudo passwd ali"
```

### Подключиться по RDP:

```powershell
# Через VPN
mstsc.exe /v:10.9.0.1

# Напрямую
mstsc.exe /v:94.131.92.101:3389
```

---

## ✅ ПРОВЕРКА ГОТОВНОСТИ

Всё готово, если:

1. ✅ `ping 10.9.0.1` работает (через VPN)
2. ✅ `sudo systemctl status xrdp` показывает "active (running)"
3. ✅ `sudo netstat -tlnp | grep 3389` показывает xrdp
4. ✅ `sudo passwd -S ali` показывает "P" (пароль установлен)
5. ✅ Вы знаете правильный пароль для пользователя ali

---

## 🎯 СЛЕДУЮЩИЕ ШАГИ

1. **Установите/измените пароль:**
   ```bash
   ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
   sudo passwd ali
   ```

2. **Подключитесь по RDP:**
   ```powershell
   mstsc.exe /v:10.9.0.1
   ```

3. **Введите:**
   - Пользователь: `ali`
   - Пароль: новый пароль

4. **Готово!** 🎉

---

## 💡 СОВЕТ

Если вы не помните пароль пользователя `ali`, просто установите новый:

```bash
ssh -i keys/ssh-key-1775144646793 ali@94.131.92.101
sudo passwd ali
```

Это безопасно и займет 10 секунд! 🚀
