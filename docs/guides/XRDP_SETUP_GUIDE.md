# Руководство по установке XRDP (Удаленный рабочий стол) на Ubuntu Server

## Информация о сервере
- IP адрес: 94.131.92.101
- Внутренний IP: 10.128.0.19
- SSH ключ: `C:\Users\user\Desktop\Firewall\ssh-key-1775144646793`
- Пользователь SSH: ali

## Шаг 1: Подключение к серверу

```powershell
ssh -i "C:\Users\user\Desktop\Firewall\ssh-key-1775144646793" ali@94.131.92.101
```

## Шаг 2: Обновление системы

```bash
sudo apt update
sudo apt upgrade -y
```

## Шаг 3: Установка графического окружения XFCE4

```bash
sudo apt install -y xfce4 xfce4-goodies
```

## Шаг 4: Установка XRDP сервера

```bash
sudo apt install -y xrdp
```

## Шаг 5: Настройка XRDP для работы с XFCE4

```bash
sudo tee /etc/xrdp/startwm.sh > /dev/null << 'EOF'
#!/bin/sh
if test -r /etc/profile; then
    . /etc/profile
fi
if test -r ~/.profile; then
    . ~/.profile
fi
startxfce4
EOF

sudo chmod +x /etc/xrdp/startwm.sh
```

## Шаг 6: Включение и запуск XRDP

```bash
sudo systemctl enable xrdp
sudo systemctl start xrdp
sudo systemctl status xrdp
```

## Шаг 7: Создание пользователя для удаленного доступа

```bash
# Создать пользователя
sudo adduser oralbayev

# Установить пароль: VpnPass2026!
# При запросе других данных можно просто нажимать Enter

# Добавить пользователя в группу sudo (опционально)
sudo usermod -aG sudo oralbayev
```

## Шаг 8: Настройка файрвола (iptables)

```bash
# Разрешить RDP порт 3389
sudo iptables -I INPUT 1 -p tcp --dport 3389 -j ACCEPT

# Сохранить правила
sudo iptables-save | sudo tee /etc/iptables/rules.v4
```

## Шаг 9: Настройка Yandex Cloud Security Group

В консоли Yandex Cloud (https://console.cloud.yandex.ru/):

1. Перейти в Compute Cloud → Ваша ВМ
2. Найти раздел "Сетевые интерфейсы" → Security Groups
3. Добавить правило для входящего трафика:
   - Протокол: TCP
   - Порт: 3389
   - CIDR: 0.0.0.0/0 (или ваш IP для безопасности)
4. Сохранить изменения

## Шаг 10: Подключение с Windows клиента

### Способ 1: Через встроенный клиент Windows

1. Нажмите Win + R
2. Введите: `mstsc`
3. В поле "Компьютер" введите: `94.131.92.101`
4. Нажмите "Подключить"
5. Введите учетные данные:
   - Имя пользователя: `oralbayev`
   - Пароль: `VpnPass2026!`

### Способ 2: Через PowerShell

```powershell
mstsc /v:94.131.92.101
```

## Проверка работы

После подключения вы должны увидеть рабочий стол XFCE4.

## Устранение неполадок

### Проверка статуса XRDP
```bash
sudo systemctl status xrdp
```

### Просмотр логов XRDP
```bash
sudo tail -50 /var/log/xrdp.log
sudo tail -50 /var/log/xrdp-sesman.log
```

### Перезапуск XRDP
```bash
sudo systemctl restart xrdp
```

### Проверка открытых портов
```bash
sudo netstat -tlnp | grep 3389
```

### Проверка правил файрвола
```bash
sudo iptables -L INPUT -n -v | grep 3389
```

## Безопасность

Для повышения безопасности рекомендуется:

1. Ограничить доступ по IP в Security Group (вместо 0.0.0.0/0 указать ваш IP)
2. Использовать сложные пароли
3. Настроить fail2ban для защиты от брутфорса
4. Использовать VPN для доступа к RDP

## Учетные данные

- Сервер: 94.131.92.101:3389
- Пользователь: oralbayev
- Пароль: VpnPass2026!
