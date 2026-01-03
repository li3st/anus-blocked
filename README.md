# Hysteria 2 Installation

Quick installation script for Hysteria 2 server with automatic SSL certificates.

## Prerequisites
- Ubuntu/Debian server
- Domain name pointing to your server IP (look for duckdns.org)
- Ports 80 and 443 open

## Installation
```bash
wget https://raw.githubusercontent.com/li3st/anus-blocked/main/install_hysteria.sh
chmod +x install_hysteria.sh
sudo ./install_hysteria.sh <domain> <password> <obfs_password>
```

Example:
```bash
sudo ./install_hysteria.sh vpn.example.com mySecurePass123 obfsPass456
```

The script will output a connection string at the end - save it to connect your clients like Hiddify

# Hysteria 2 Установка

Скрипт автоматической установки с генерацией ssl сертификатов

## Требования
- Ubuntu/Debian сервачок
- Привязанный домен (смотри duckdns.org)
- Порты 80 и 443 открыты

## Установка
```bash
wget https://raw.githubusercontent.com/li3st/anus-blocked/main/install_hysteria.sh
chmod +x install_hysteria.sh
sudo ./install_hysteria.sh <domain> <password> <obfs_password>
```

Пример:
```bash
sudo ./install_hysteria.sh vpn.example.com mySecurePass123 obfsPass456
```

Если все пройдет хорошо, скрипт выдаст строку подключения, которую необходимо засунуть в Hiddify
