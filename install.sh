#!/bin/bash
set -e

# ===== CEK IP TERDAFTAR =====
MYIP=$(curl -s ipv4.icanhazip.com)
EXP_IP=$(curl -s https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/ip.txt | awk -v ip="$MYIP" '$1==ip {print $3}')
if [[ -z "$EXP_IP" ]]; then
  echo "IP $MYIP belum terdaftar. Hubungi admin."
  exit 1
fi
if [[ "$(date +%F)" > "$EXP_IP" ]]; then
  echo "IP $MYIP sudah expired: $EXP_IP"
  exit 1
fi
echo "IP terdaftar: $MYIP | Expired: $EXP_IP"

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
# Fix mirror Biznet mati, balikin ke mirror resmi Debian
grep -rl "biznetgio" /etc/apt/ 2>/dev/null | xargs -r sed -i 's|mirror.biznetgio.com/ubuntu|archive.ubuntu.com/ubuntu|g; s|mirror.biznetgio.com|deb.debian.org|g'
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
mkdir -p /etc/xray
echo "$DOMAIN" > /etc/xray/domain

cat > /usr/local/etc/xray/config.json <<EOF
{
  "log": {"loglevel": "warning"},
  "inbounds": [
    {"tag":"vless-ws","listen":"127.0.0.1","port":10001,
     "protocol":"vless",
     "settings":{"clients":[
#vless
{"id":"$UUID","email":"default"}
],"decryption":"none"},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/vless"}}},
    {"tag":"vmess-ws","listen":"127.0.0.1","port":10002,
     "protocol":"vmess",
     "settings":{"clients":[
#vmess
{"id":"$UUID","alterId":0,"email":"default"}
]},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/vmess"}}},
    {"tag":"trojan-ws","listen":"127.0.0.1","port":10003,
     "protocol":"trojan",
     "settings":{"clients":[
#trojan
{"password":"$UUID","email":"default"}
]},
     "streamSettings":{"network":"ws","wsSettings":{"path":"/trojan"}}}
  ],
  "outbounds": [{"protocol":"freedom","tag":"direct"}]
}
EOF

cat > /etc/nginx/conf.d/uzztunnel.conf <<EOF
server {
    listen 80;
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
# ===== SSH + DROPBEAR =====
grep -qx "/bin/false" /etc/shells || echo "/bin/false" >> /etc/shells

# OpenSSH port 22
sed -i 's/^#\?Port .*/Port 22/' /etc/ssh/sshd_config
grep -q "^AllowTcpForwarding" /etc/ssh/sshd_config \
  && sed -i 's/^AllowTcpForwarding.*/AllowTcpForwarding yes/' /etc/ssh/sshd_config \
  || echo "AllowTcpForwarding yes" >> /etc/ssh/sshd_config
grep -q "^PasswordAuthentication" /etc/ssh/sshd_config \
  && sed -i 's/^PasswordAuthentication.*/PasswordAuthentication yes/' /etc/ssh/sshd_config \
  || echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config

# Dropbear port 109 & 143
cat > /etc/default/dropbear <<EOF
NO_START=0
DROPBEAR_PORT=109
DROPBEAR_EXTRA_ARGS="-p 143 -b /etc/uzztunnel/banner"
DROPBEAR_BANNER="/etc/uzztunnel/banner"
DROPBEAR_RECEIVE_WINDOW=65536
EOF

cat > /etc/uzztunnel/banner <<EOF
--- UZZ STORE VPN ---
! TERM OF SERVICE !
NO SPAM
NO DDOS
NO HACKING AND CARDING
NO TORRENT!!
NO MULTI LOGIN!!
ORDER / SUPPORT WA: 085964078601
EOF

systemctl enable ssh dropbear
systemctl restart ssh dropbear

echo "SSH aktif: OpenSSH 22, Dropbear 109 & 143"
# ===== MENU =====
wget -O /usr/local/bin/menu https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/menu.sh
chmod +x /usr/local/bin/menu
grep -q UZZ_MENU ~/.bashrc || echo 'if [ -z "$UZZ_MENU" ]; then export UZZ_MENU=1; menu; fi' >> ~/.bashrc

wget -O /usr/local/bin/lock.py https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/lock.py
wget -O /usr/local/bin/delete.py https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/delete.py
wget -O /usr/local/bin/backup.py https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/backup.py
wget -O /usr/local/bin/cek-user https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/cek-user
wget -O /usr/local/bin/cek-iplimit https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/cek-iplimit
wget -O /usr/local/bin/cek-online https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/cek-online
chmod +x /usr/local/bin/cek-user /usr/local/bin/cek-iplimit /usr/local/bin/cek-online
(crontab -l 2>/dev/null | grep -vE "cek-user|cek-iplimit|backup.py --auto"; echo "* * * * * python3 /usr/local/bin/cek-user >> /var/log/cek-user.log 2>&1"; echo "* * * * * python3 /usr/local/bin/cek-iplimit >> /var/log/cek-iplimit.log 2>&1"; echo "0 0 * * * python3 /usr/local/bin/backup.py --auto >> /var/log/backup-uzztunnel.log 2>&1") | crontab -
# ===== TELEGRAM BOT =====
wget -O /usr/local/bin/tgbot.py https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/tgbot.py
wget -O /etc/systemd/system/tgbot.service https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/tgbot.service
chmod +x /usr/local/bin/tgbot.py
mkdir -p /etc/xray
if [ ! -f /etc/xray/telegram.conf ]; then
 read -p "Token Bot Telegram: " TGTOKEN
 read -p "ID Telegram Admin: " TGADMIN
 printf "TOKEN=%s\nADMIN=%s\n" "$TGTOKEN" "$TGADMIN" > /etc/xray/telegram.conf
 chmod 600 /etc/xray/telegram.conf
fi
systemctl daemon-reload
systemctl enable --now tgbot
echo "Install selesai. Ketik: menu"
