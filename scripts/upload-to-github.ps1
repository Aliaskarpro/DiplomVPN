# Скрипт для загрузки файлов на GitHub
# Выполнить в PowerShell с правами администратора

Write-Host "=== Загрузка файлов на GitHub ===" -ForegroundColor Green

# Проверка наличия Git
if (!(Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "Git не установлен. Установка..." -ForegroundColor Yellow
    
    # Скачать Git
    $gitUrl = "https://github.com/git-for-windows/git/releases/download/v2.44.0.windows.1/Git-2.44.0-64-bit.exe"
    $gitInstaller = "$env:TEMP\GitInstaller.exe"
    
    Write-Host "Скачивание Git..."
    Invoke-WebRequest -Uri $gitUrl -OutFile $gitInstaller
    
    Write-Host "Установка Git..."
    Start-Process -FilePath $gitInstaller -Args "/VERYSILENT /NORESTART" -Wait
    
    Write-Host "Git установлен. Перезапустите PowerShell и запустите скрипт снова." -ForegroundColor Green
    exit
}

# Переход в папку проекта
$projectPath = "C:\Users\user\Desktop\Firewall"
Set-Location $projectPath

Write-Host "Текущая папка: $projectPath" -ForegroundColor Cyan

# Инициализация Git репозитория
if (!(Test-Path ".git")) {
    Write-Host "Инициализация Git репозитория..." -ForegroundColor Yellow
    git init
}

# Добавление remote
$repoUrl = "https://github.com/baltabekpro/DiplomVPN.git"
Write-Host "Добавление remote репозитория..." -ForegroundColor Yellow

$remotes = git remote
if ($remotes -notcontains "origin") {
    git remote add origin $repoUrl
} else {
    git remote set-url origin $repoUrl
}

# Создание .gitignore
if (!(Test-Path ".gitignore")) {
    @"
# Игнорировать временные файлы
*.tmp
*.log
~*
.DS_Store
Thumbs.db

# Игнорировать приватные ключи
*.key
*.pem
ssh-key-*
"@ | Out-File -FilePath ".gitignore" -Encoding UTF8
}

# Добавление всех файлов
Write-Host "Добавление файлов..." -ForegroundColor Yellow
git add .

# Проверка статуса
Write-Host "`nФайлы для загрузки:" -ForegroundColor Cyan
git status

# Commit
Write-Host "`nСоздание commit..." -ForegroundColor Yellow
git commit -m "Добавлена полная документация по развертыванию VPN и Firewall системы"

# Push
Write-Host "`nЗагрузка на GitHub..." -ForegroundColor Yellow
Write-Host "Введите ваши учетные данные GitHub когда появится запрос" -ForegroundColor Yellow

git branch -M main
git push -u origin main

Write-Host "`n=== Загрузка завершена! ===" -ForegroundColor Green
Write-Host "Репозиторий: https://github.com/baltabekpro/DiplomVPN" -ForegroundColor Cyan
