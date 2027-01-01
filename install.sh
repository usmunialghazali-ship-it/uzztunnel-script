#!/bin/bash
set -e

if [[ $EUID -ne 0 ]]; then
  echo "Jalankan sebagai root: sudo bash install.sh"
  exit 1
fi

source /etc/os-release
case "$ID" in
  ubuntu|debian)
    echo "OS terdeteksi: $PRETTY_NAME"
    ;;
  *)
    echo "OS $ID belum didukung. Pakai Ubuntu/Debian."
    exit 1
    ;;
esac

read -rp "Masukkan domain/subdomain VPS: " DOMAIN
if [[ -z "$DOMAIN" ]]; then
  echo "Domain tidak boleh kosong."
  exit 1
fi

mkdir -p /etc/uzztunnel
echo "$DOMAIN" > /etc/uzztunnel/domain

export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y curl wget unzip zip jq socat cron \
  nginx dropbear openvpn easy-rsa iptables-persistent \
  net-tools dnsutils lsof psmisc uuid-runtime

systemctl enable nginx cron
echo "Paket dasar selesai untuk domain: $DOMAIN"
# ===== XRAY + SSL =====
bash -c "$(curl -L https://github.com/XTLS/Xray-install/raw/main/install-release.sh)" @ install

systemctl stop nginx || true
curl -s https://get.acme.sh | sh -s email="admin@$DOMAIN"
~/.acme.sh/acme.sh --set-default-ca --server letsencrypt
~/.acme.sh/acme.sh --issue -d "$DOMAIN" --standalone --force
~/.acme.sh/acme.sh --installcert -d "$DOMAIN" \
  --fullchainpath /etc/uzztunnel/cert.pem \
  --keypath /etc/uzztunnel/key.pem \
  --reloadcmd "systemctl restart nginx"

UUID=$(cat /proc/sys/kernel/random/uuid)
echo "$UUID" > /etc/uzztunnel/uuid

cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": {"loglevel": "warning"},
  "inbounds": [
    {"tag":"vless-ws","listen":"127.0.0.1","port":10001,"protocol":"vless",
     "settings":{"clients":[{"id":"$UUID","email":"default"}],"decryption":"none"},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/vless"}}},
    {"tag":"vmess-ws","listen":"127.0.0.1","port":10002,"protocol":"vmess",
     "settings":{"clients":[{"id":"$UUID","email":"default"}]},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/vmess"}}},
    {"tag":"trojan-ws","listen":"127.0.0.1","port":10003,"protocol":"trojan",
     "settings":{"clients":[{"password":"$UUID","email":"default"}]},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/trojan"}}}
  ],
  "outbounds": [{"protocol":"freedom","tag":"direct"}]
}
EOF

cat > /etc/nginx/conf.d/uzztunnel.conf <<EOF
server {
    listen 80;
    server_name $DOMAIN;
    return 301 https://\$host\$request_uri;
}
server {
    listen 443 ssl http2;
    server_name $DOMAIN;
    ssl_certificate /etc/uzztunnel/cert.pem;
    ssl_certificate_key /etc/uzztunnel/key.pem;

    location /vless {
        proxy_pass http://127.0.0.1:10001;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
    }
    location /vmess {
        proxy_pass http://127.0.0.1:10002;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
    }
    location /trojan {
        proxy_pass http://127.0.0.1:10003;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_set_header Host \$host;
    }
    location / { return 200 "UzzTunnel"; }
}
EOF

rm -f /etc/nginx/sites-enabled/default
nginx -t
systemctl enable xray nginx
systemctl restart xray nginx

echo "Xray aktif: VLESS/VMess/Trojan WS TLS port 443"
echo "UUID default: $UUID"