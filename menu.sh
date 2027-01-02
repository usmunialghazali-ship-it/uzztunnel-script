#!/bin/bash
B='\033[1;34m'; P='\033[1;35m'; C='\033[1;36m'; W='\033[1;37m'; N='\033[0m'
R='\033[1;31m'; G='\033[1;32m'; Y='\033[1;33m'
IP=$(curl -s ipv4.icanhazip.com)
DOM=$(cat /etc/xray/domain 2>/dev/null)
EXP=$(curl -s https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/ip.txt | grep -w "$IP" | awk '{print $3}')

create_vmess() {
  read -p " Username : " user
  uuid=$(cat /proc/sys/kernel/random/uuid)
    if grep -q "\"email\": \"$user\"" /usr/local/etc/xray/config.json; then echo "User sudah ada!"; return; fi
        sed -i '/#vmess$/a {"id": "'$uuid'","alterId":0,"email":"'$user'"},' /usr/local/etc/xray/config.json
  systemctl restart xray
  vmess=$(cat <<EOF
{"v":"2","ps":"$user","add":"$DOM","port":"443","id":"$uuid","aid":"0","net":"ws","type":"none","host":"$DOM","path":"/vmess","tls":"tls"}
EOF
)
  echo -e "${C}VMess $user${N}"
  echo "Port 443 (TLS):"
  echo "vmess://$(echo -n "$vmess" | base64 -w 0)"
  echo "Port 80 (Non-TLS):"
  vmess80=$(echo "$vmess" | sed 's/"port":"443"/"port":"80"/;s/"tls":"tls"/"tls":""/')
  echo "vmess://$(echo -n "$vmess80" | base64 -w 0)"
  read -p "Enter..."
}
create_vless() {
  read -p " Username : " user
  uuid=$(cat /proc/sys/kernel/random/uuid)
  if grep -q "\"email\": \"$user\"" /usr/local/etc/xray/config.json; then echo "User sudah ada!"; return; fi
      sed -i "/#vless/a {\"id\": \"$uuid\", \"email\": \"$user\"}," /usr/local/etc/xray/config.json
  systemctl restart xray
  echo -e "${C}VLESS $user${N}"
  echo "Port 443 (TLS):"
  echo "vless://$uuid@$DOM:443?encryption=none&security=tls&type=ws&host=$DOM&path=%2Fvless#$user"
  echo "Port 80 (Non-TLS):"
  echo "vless://$uuid@$DOM:80?encryption=none&security=none&type=ws&host=$DOM&path=%2Fvless#$user"
  read -p "Enter..."
}
create_trojan() {
  read -p " Username : " user
  uuid=$(cat /proc/sys/kernel/random/uuid)
  if grep -q "\"email\": \"$user\"" /usr/local/etc/xray/config.json; then echo "User sudah ada!"; return; fi
      sed -i "/#trojan/a {\"password\": \"$uuid\", \"email\": \"$user\"}," /usr/local/etc/xray/config.json
  systemctl restart xray
  echo -e "${C}Trojan $user${N}"
  echo "Port 443 (TLS):"
  echo "trojan://$uuid@$DOM:443?security=tls&type=ws&host=$DOM&path=%2Ftrojan#$user"
  echo "Port 80 (Non-TLS):"
  echo "trojan://$uuid@$DOM:80?security=none&type=ws&host=$DOM&path=%2Ftrojan#$user"
  read -p "Enter..."
}

create_ssh() {
  read -p " Username : " user
  read -p " Password : " pass
  read -p " Masa aktif (hari) : " days
  exp=$(date -d "+$days days" +%Y-%m-%d)
  useradd -e "$exp" -s /bin/false -M "$user"
  echo "$user:$pass" | chpasswd
  echo -e "${C}SSH $user / $pass expired $exp${N}"
  echo "Host: $DOM Port: 22,80,443"
  read -p "Enter..."
}

bot_menu(){
 clear
 echo -e " ${P}[1]${W} Start Bot${N}"
 echo -e " ${P}[2]${W} Stop Bot${N}"
 echo -e " ${P}[3]${W} Restart Bot${N}"
 echo -e " ${P}[4]${W} Status Bot${N}"
 echo -e " ${P}[5]${W} Log Bot${N}"
 echo -e " ${P}[0]${W} Kembali${N}"
 read -p " Pilih menu : " b
 case $b in
  1) systemctl start tgbot ;;
  2) systemctl stop tgbot ;;
  3) systemctl restart tgbot ;;
  4) systemctl status tgbot --no-pager ;;
  5) journalctl -u tgbot -n 30 --no-pager ;;
 esac
 read -p " Enter untuk kembali..."
}
while true; do
  clear
  line=$(printf '═%.0s' $(seq 1 42))
  echo -e "${P}╔${line}╗${N}"
  printf "${P}║${N} ${C}%-40s${N} ${P}║${N}\n" "        U Z Z T U N N E L"
  printf "${P}║${N} ${Y}%-40s${N} ${P}║${N}\n" "     Premium Tunneling Service"
  echo -e "${P}╠${line}╣${N}"
  printf "${P}║${N} ${G}%-40s${N} ${P}║${N}\n" "Domain  : $DOM"
  printf "${P}║${N} ${C}${C}%-40s${N}${N} ${P}║${N}\n" "IP VPS  : $IP"
  printf "${P}║${N} ${R}%-40s${N} ${P}║${N}\n" "Expired : $EXP"
  echo -e "${P}╠${line}╣${N}"
  printf "${P}║${N} ${Y}%-40s${N} ${P}║${N}\n" "[1] Create VMess"
  printf "${P}║${N} ${Y}%-40s${N} ${P}║${N}\n" "[2] Create VLESS"
  printf "${P}║${N} ${Y}%-40s${N} ${P}║${N}\n" "[3] Create Trojan"
  printf "${P}║${N} ${Y}%-40s${N} ${P}║${N}\n" "[4] Create SSH"
  printf "${P}║${N} ${G}%-40s${N} ${P}║${N}\n" "[5] Restart Xray"
  printf "${P}║${N} ${G}%-40s${N} ${P}║${N}\n" "[6] Restart SSH"
  printf "${P}║${N} ${C}%-40s${N} ${P}║${N}\n" "[7] Telegram Bot"
  printf "${P}║${N} ${C}%-40s${N} ${P}║${N}\n" "[8] Lock/Unlock Akun"
  printf "${P}║${N} ${R}%-40s${N} ${P}║${N}\n" "[9] Delete User"
  printf "${P}║${N} ${C}%-40s${N} ${P}║${N}\n" "[10] Backup/Restore"
  printf "${P}║${N} ${C}%-40s${N} ${P}║${N}\n" "[11] Check User Online"
  printf "${P}║${N} ${R}%-40s${N} ${P}║${N}\n" "[0] Exit"
  echo -e "${P}╚${line}╝${N}"
  read -p " Pilih menu : " opt
  case $opt in
    1) create_vmess ;;
    2) create_vless ;;
    3) create_trojan ;;
    4) create_ssh ;;
    5) systemctl restart xray; echo "Xray restarted"; sleep 1 ;;
    6) systemctl restart ssh; echo "SSH restarted"; sleep 1 ;;
    7) bot_menu ;;
    8) python3 /usr/local/bin/lock.py; read -p "Enter..." ;;
    9) python3 /usr/local/bin/delete.py; read -p "Enter..." ;;
    10) python3 /usr/local/bin/backup.py; read -p "Enter..." ;;
    11) clear; cek-online; read -p "Enter..." ;;
0) exit ;;
    *) echo "Pilihan salah"; sleep 1 ;;
  esac
done
