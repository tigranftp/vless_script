#!/bin/bash

set -e

URL=$1
PORT=$2

if [ -z "$URL" ] || [ -z "$PORT" ]; then
    echo "Usage: $0 <domain> <port>"
    exit 1
fi

echo "Installing Xray..."

bash -c "$(curl -L https://raw.githubusercontent.com/XTLS/Xray-install/046d9aa2432b3a6241d73c3684ef4e512974b594/install-release.sh)" @ install --version 1.8.1

echo "Generating UUID..."
UUID=$(xray uuid)

echo "Generating Reality keys..."
KEYS=$(xray x25519)

PRIVATE_KEY=$(echo "$KEYS" | grep Private | awk '{print $3}')
PUBLIC_KEY=$(echo "$KEYS" | grep Public | awk '{print $3}')

echo "Generating shortID..."
SHORT_ID=$(openssl rand -hex 8)

CONFIG_PATH="/usr/local/etc/xray/config.json"

echo "Creating config..."

cat > $CONFIG_PATH <<EOF
{
  "log": {
    "loglevel": "info"
  },
  "routing": {
    "rules": [],
    "domainStrategy": "AsIs"
  },
  "inbounds": [
    {
      "port": $PORT,
      "protocol": "vless",
      "tag": "vless_tls",
      "settings": {
        "clients": [
          {
            "id": "$UUID",
            "flow": "xtls-rprx-vision"
          }
        ],
        "decryption": "none"
      },
      "streamSettings": {
        "network": "tcp",
        "security": "reality",
        "realitySettings": {
          "show": false,
          "dest": "$URL:443",
          "xver": 0,
          "serverNames": [
            "$URL"
          ],
          "privateKey": "$PRIVATE_KEY",
          "minClientVer": "",
          "maxClientVer": "",
          "maxTimeDiff": 0,
          "shortIds": [
            "$SHORT_ID"
          ]
        }
      },
      "sniffing": {
        "enabled": true,
        "destOverride": [
          "http",
          "tls"
        ]
      }
    }
  ],
  "outbounds": [
    {
      "protocol": "freedom",
      "tag": "direct"
    },
    {
      "protocol": "blackhole",
      "tag": "block"
    }
  ]
}
EOF

echo "Restarting Xray..."
systemctl restart xray
systemctl enable xray

echo ""
echo "============================="
echo "Xray Reality Installed"
echo "============================="
echo "Domain: $URL"
echo "Port: $PORT"
echo "UUID: $UUID"
echo "PublicKey: $PUBLIC_KEY"
echo "ShortID: $SHORT_ID"
echo "============================="