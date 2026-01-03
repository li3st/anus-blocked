#!/bin/bash

# Hysteria VPN Server Installation Script
# Usage: ./install_hysteria.sh <domain> <password> <obfs_password>

set -e

# Color codes for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

# Check if script is run as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}Please run as root${NC}"
    exit 1
fi

# Check arguments
if [ "$#" -ne 3 ]; then
    echo -e "${RED}Usage: $0 <domain> <password> <obfs_password>${NC}"
    echo "Example: $0 vpn.example.com mySecurePass123 obfsPass456"
    exit 1
fi

DOMAIN=$1
PASSWORD=$2
OBFS_PASSWORD=$3

echo -e "${GREEN}Starting Hysteria installation for domain: ${DOMAIN}${NC}"

# Update system
echo -e "${YELLOW}Updating system packages...${NC}"
apt-get update
apt-get upgrade -y

# Install required packages
echo -e "${YELLOW}Installing required packages...${NC}"
apt-get install -y curl wget certbot

# Configure Certbot and obtain SSL certificate
echo -e "${YELLOW}Configuring Certbot...${NC}"
if [ ! -d "/etc/letsencrypt/live/${DOMAIN}" ]; then
    echo -e "${YELLOW}Obtaining SSL certificate for ${DOMAIN}...${NC}"
    certbot certonly --standalone --agree-tos --register-unsafely-without-email -d "${DOMAIN}"
    
    if [ $? -ne 0 ]; then
        echo -e "${RED}Failed to obtain SSL certificate. Make sure:${NC}"
        echo "  1. Domain ${DOMAIN} points to this server's IP"
        echo "  2. Port 80 is open and not in use"
        exit 1
    fi
else
    echo -e "${GREEN}SSL certificate already exists for ${DOMAIN}${NC}"
fi

# Set up auto-renewal for certificates
echo -e "${YELLOW}Setting up certificate auto-renewal...${NC}"
(crontab -l 2>/dev/null | grep -v certbot; echo "0 3 * * * certbot renew --quiet --post-hook 'chmod 640 /etc/letsencrypt/live/${DOMAIN}/privkey.pem && chgrp hysteria /etc/letsencrypt/live/${DOMAIN}/privkey.pem && systemctl restart hysteria-server'") | crontab -

# Install Hysteria
echo -e "${YELLOW}Installing Hysteria...${NC}"
bash <(curl -fsSL https://get.hy2.sh/)

# Create config directory
mkdir -p /etc/hysteria

# Fix certificate permissions for Hysteria
echo -e "${YELLOW}Fixing certificate permissions...${NC}"
chmod 755 /etc/letsencrypt/live /etc/letsencrypt/archive
chmod 644 /etc/letsencrypt/live/${DOMAIN}/fullchain.pem
chmod 644 /etc/letsencrypt/archive/${DOMAIN}/fullchain*.pem
# Private key needs special handling - make readable by hysteria user
chmod 640 /etc/letsencrypt/live/${DOMAIN}/privkey.pem
chmod 640 /etc/letsencrypt/archive/${DOMAIN}/privkey*.pem
# Add hysteria user to ssl-cert group if it exists, or adjust ownership
if id "hysteria" &>/dev/null; then
    chgrp hysteria /etc/letsencrypt/live/${DOMAIN}/privkey.pem
    chgrp hysteria /etc/letsencrypt/archive/${DOMAIN}/privkey*.pem
fi

# Generate configuration file
echo -e "${YELLOW}Generating Hysteria configuration...${NC}"
cat > /etc/hysteria/config.yaml << EOF
listen: :443

tls:
  cert: /etc/letsencrypt/live/${DOMAIN}/fullchain.pem
  key: /etc/letsencrypt/live/${DOMAIN}/privkey.pem

auth:
  type: password
  password: ${PASSWORD}

masquerade:
  type: proxy
  proxy:
    url: https://www.bing.com
    rewriteHost: true

obfs:
  type: salamander
  salamander:
    password: ${OBFS_PASSWORD}

quic:
  initStreamReceiveWindow: 8388608
  maxStreamReceiveWindow: 8388608
  initConnReceiveWindow: 20971520
  maxConnReceiveWindow: 20971520

bandwidth:
  up: 1000 mbps
  down: 1000 mbps
EOF

# Enable and start Hysteria service
echo -e "${YELLOW}Starting Hysteria service...${NC}"
systemctl enable hysteria-server
systemctl restart hysteria-server

# Wait for service to start
sleep 2

# Check service status
if systemctl is-active --quiet hysteria-server; then
    echo -e "${GREEN}Hysteria service is running!${NC}"
else
    echo -e "${RED}Hysteria service failed to start. Check logs with: journalctl -u hysteria-server -f${NC}"
    exit 1
fi

# Generate connection string
CONNECTION_STRING="hysteria2://${PASSWORD}@${DOMAIN}:443/?insecure=0&obfs=salamander&obfs-password=${OBFS_PASSWORD}&sni=${DOMAIN}#MyHysteria"

# Output results
echo ""
echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}Installation completed successfully!${NC}"
echo -e "${GREEN}═══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${YELLOW}Connection String:${NC}"
echo "${CONNECTION_STRING}"
echo ""
echo -e "${YELLOW}Configuration file:${NC} /etc/hysteria/config.yaml"
echo -e "${YELLOW}Service status:${NC} systemctl status hysteria-server"
echo -e "${YELLOW}View logs:${NC} journalctl -u hysteria-server -f"
echo ""
echo -e "${GREEN}Save the connection string above to connect your clients!${NC}"
echo ""