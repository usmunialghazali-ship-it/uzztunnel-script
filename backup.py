#!/usr/bin/env python3
import tarfile, os, glob, subprocess, datetime
FILES=["/usr/local/etc/xray/config.json","/etc/xray/domain","/etc/xray/users.db","/etc/xray/locked.db","/etc/xray/usage.db","/etc/xray/telegram.conf"]
def kirim_telegram(path):
    conf={}
    try:
        for line in open("/etc/xray/telegram.conf"):
            if "=" in line:
                k,v=line.strip().split("=",1); conf[k]=v.strip().strip('"').strip("'")
    except: pass
    if not conf.get("TOKEN") or not conf.get("ADMIN"):
        print("Telegram belum disetting, backup hanya di VPS"); return
    r=subprocess.run(["curl","-s","-F","chat_id="+conf["ADMIN"],"-F","document=@"+path,"-F","caption=Backup UZZTUNNEL "+os.path.basename(path),"https://api.telegram.org/bot"+conf["TOKEN"]+"/sendDocument"],capture_output=True,text=True)
    print("Terkirim ke Telegram" if '"ok":true' in r.stdout else "Gagal kirim ke Telegram")
print("=== BACKUP / RESTORE ===")
print("[1] Backup")
print("[2] Restore")
import sys; opt="1" if "--auto" in sys.argv else input("Pilih: ").strip()
if opt=="1":
    name="/root/backup-uzztunnel-"+datetime.datetime.now().strftime("%Y%m%d-%H%M%S")+".tar.gz"
    with tarfile.open(name,"w:gz") as t:
        for f in FILES:
            if os.path.exists(f): t.add(f)
    print("Backup tersimpan:",name)
    kirim_telegram(name)
elif opt=="2":
    lst=sorted(glob.glob("/root/backup-uzztunnel-*.tar.gz"))
    if not lst: raise SystemExit("Tidak ada file backup di /root")
    for i,f in enumerate(lst,1): print(i,f)
    n=input("Nomor backup: ").strip()
    if not n.isdigit() or not 1<=int(n)<=len(lst): raise SystemExit("Batal")
    if input("Restore akan menimpa data sekarang. Yakin? [y/N]: ").lower()!="y": raise SystemExit("Batal")
    with tarfile.open(lst[int(n)-1]) as t: t.extractall("/")
    subprocess.run(["systemctl","restart","xray"])
    print("Restore selesai, Xray direstart")
else:
    print("Batal")
