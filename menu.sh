#!/bin/bash
DOMAIN=$(cat /etc/uzztunnel/domain)
CONFIG=/usr/local/etc/xray/config.json
DB=/etc/uzztunnel/users.db
touch "$DB"

add_xray() {
  PROTO=$1; TAG=$2; PATH_WS=$3
  read -rp "Username: " USER
  read -rp "Expired (hari): " DAYS
  UUID=$(cat /proc/sys/kernel/random/uuid)
  EXP=$(date -d "+$DAYS days" +%Y-%m-%d)

  if [[ "$PROTO" == "trojan" ]]; then
    CLIENT=$(jq -n --arg p "$UUID" --arg e "$USER" '{password:$p,email:$e}')
  else
    CLIENT=$(jq -n --arg id "$UUID" --arg e "$USER" '{id:$id,email:$e}')
  fi

  jq --arg tag "$TAG" --argjson c "$CLIENT" \
    '(.inbounds[] | select(.tag==$tag) | .settings.clients) += [$c]' \
    "$CONFIG" > /tmp/config.json && mv /tmp/config.json "$CONFIG"

  echo "$PROTO $USER $UUID $EXP" >> "$DB"
  systemctl restart xray

  echo "=== $PROTO ==="
  echo "User: $USER | Exp: $EXP | Host: $DOMAIN | Port: 443 | Path: $PATH_WS"
  if [[ "$PROTO" == "vless" ]]; then
    echo "vless://$UUID@$DOMAIN:443?encryption=none&security=tls&type=ws&host=$DOMAIN&path=%2Fvless#$USER"
  elif [[ "$PROTO" == "trojan" ]]; then
    echo "trojan://$UUID@$DOMAIN:443?security=tls&type=ws&host=$DOMAIN&path=%2Ftrojan#$USER"
  else
    JSON="{\"v\":\"2\",\"ps\":\"$USER\",\"add\":\"$DOMAIN\",\"port\":\"443\",\"id\":\"$UUID\",\"aid\":\"0\",\"net\":\"ws\",\"host\":\"$DOMAIN\",\"path\":\"/vmess\",\"tls\":\"tls\"}"
    echo "vmess://$(echo -n "$JSON"
