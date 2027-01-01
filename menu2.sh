#!/bin/bash
DOMAIN=$(cat /etc/uzztunnel/domain 2>/dev/null || echo "-")
MYIP=$(curl -s ipv4.icanhazip.com)
OS=$(grep PRETTY_NAME /etc/os-release | cut -d'"' -f2)
RAM=$(free -m | awk '/Mem:/ {print $3"MB / "$2"MB"}')
UPTIME=$(uptime -p | sed 's/up //')

DATA_IP=$(curl -s https://raw.githubusercontent.com/usmunialghazali-ship-it/uzztunnel-script/main/ip.txt | awk -v ip="$MYIP" '$1==ip {print $2" "$3}')
CLIENT=$(echo "$DATA_IP" | awk '{print $1}')
EXP_IP=$(echo "$DATA_IP" | awk '{print $2}')
[[ -z "$CLIENT" ]] && CLIENT="Usmuni"
if [[ -n "$EXP_IP" ]]; then
  SISA=$(( ($(date -d "$EXP_IP" +%s) - $(date +%s)) / 86400 ))
else
  SISA="-"
fi

cek() {
  if systemctl is-active --quiet "$1"; then
    echo -e "\e[32mON\e[0m"
  else
    echo -e "\e[31mOFF\e[0m"
  fi
}

while true; do
  clear
  echo -e "\e[36m====================================================\e[0m"
  echo -e "             \e[1;33mUsmuni_Store\e[0m"
  echo -e "\e[36m====================================================\e[0m"
  echo -e " CLIENTS  : $CLIENT"
  echo -e " OS       : $OS"
  echo -e " RAM      : $RAM"
  echo -e " IP VPS   : $MYIP"
  echo -e " EXPIRED  : $SISA Day"
  echo -e " DOMAIN   : $DOMAIN"
  echo -e " UPTIME   : $UPTIME"
  echo -e "\e[36m====================================================\e[0m"
  echo -e " SERVICE STATUS"
  echo -e " SSH: $(cek ssh)  XRAY: $(cek xray)  NGINX: $(cek nginx)  DROPBEAR: $(cek dropbear)"
  echo -e "\e[36m====================================================\e[0m"
  echo " [1]  SSH/OPENVPN        [6]  ADMIN MENU"
  echo " [2]  XRAY MANAGER       [7]  BOT TELEGRAM"
  echo " [3]  ADD BUG CONFIG     [8]  UPDATE SCRIPT"
  echo " [4]  CHANGE WARNA       [9]  BACKUP & RESTORE"
  echo " [5]  REGISTER IP        [10] FEATURES"
  echo -e "\e[36m====================================================\e[0m"
  echo " [11] REBOOT SYSTEM"
  echo " [0]  EXIT"
  echo -e "\e[36m====================================================\e[0m"
  read -rp " Select menu : " PILIH
  case "$PILIH" in
    1|2) /usr/local/bin/menu ;;
    11) read -rp "Reboot sekarang? (y/n): " Y; [[ "$Y" == "y" ]] && reboot ;;
    0) exit 0 ;;
    *) echo "Menu $PILIH belum dibuat, ini masih percobaan." ;;
  esac
  read -rp "Enter untuk lanjut..."
done
