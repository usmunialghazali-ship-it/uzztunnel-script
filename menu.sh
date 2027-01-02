#!/bin/bash
B='\033[1;34m'; P='\033[1;35m'; C='\033[1;36m'; W='\033[1;37m'; N='\033[0m'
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
  echo "vmess://$(echo -n "$vmess" | base64 -w 0)"
  read -p "Enter..."
}
create_vless() {
  read -p " Username : " user
  uuid=$(cat /proc/sys/kernel/random/uuid)
  if grep -q "\"email\": \"$user\"" /usr/local/etc/xray/config.json; then echo "User sudah ada!"; return; fi
      sed -i "/#vless/a {\"id\": \"$uuid\", \"email\": \"$user\"}," /usr/local/etc/xray/config.json
  systemctl restart xray
  echo -e "${C}VLESS $user${N}"
  echo "vless://$uuid@$DOM:443?encryption=none&security=tls&type=ws&host=$DOM&path=%2Fvless#$user"
  read -p "Enter..."
}
create_trojan() {
  read -p " Username : " user
  uuid=$(cat /proc/sys/kernel/random/uuid)
  if grep -q "\"email\": \"$user\"" /usr/local/etc/xray/config.json; then echo "User sudah ada!"; return; fi
      sed -i "/#trojan/a {\"password\": \"$uuid\", \"email\": \"$user\"}," /usr/local/etc/xray/config.json
  systemctl restart xray
  echo -e "${C}Trojan $user${N}"
  echo "trojan://$uuid@$DOM:443?security=tls&type=ws&host=$DOM&path=%2Ftrojan#$user"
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
  echo -e "${P}╔══════════════════════════════════════╗${N}"
  echo -e "${P}║${B}           U Z Z T U N N E L          ${P}║${N}"
  echo -e "${P}║${C}      Premium Tunneling Service       ${P}║${N}"
  echo -e "${P}╚══════════════════════════════════════╝${N}"
  echo -e " ${W}Domain${N}  : $DOM"
  echo -e " ${W}IP VPS${N}  : $IP"
  echo -e " ${W}Expired${N} : $EXP"
  echo -e "${B}────────────────────────────────────────${N}"
  echo -e " ${P}[1]${W} Create VMess${N}"
echo -e " ${P}[2]${W} Create VLESS${N}"
echo -e " ${P}[3]${W} Create Trojan${N}"
echo -e " ${P}[4]${W} Create SSH${N}"
echo -e " ${P}[5]${W} Restart Xray${N}"
echo -e " ${P}[6]${W} Restart SSH${N}"
echo -e " ${P}[7]${W} Telegram Bot${N}"
echo -e " ${P}[8]${W} Lock/Unlock Akun${N}"
echo -e " ${P}[0]${W} Exit${N}"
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
0) exit ;;
    *) echo "Pilihan salah"; sleep 1 ;;
  esac
done
