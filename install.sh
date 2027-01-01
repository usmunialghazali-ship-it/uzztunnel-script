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