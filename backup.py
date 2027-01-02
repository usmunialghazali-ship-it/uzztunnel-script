#!/usr/bin/env python3
import tarfile, os, glob, subprocess, datetime
FILES=["/usr/local/etc/xray/config.json","/etc/xray/domain","/etc/xray/users.db","/etc/xray/locked.db","/etc/xray/usage.db","/etc/xray/telegram.conf"]
print("=== BACKUP / RESTORE ===")
print("[1] Backup")
print("[2] Restore")
opt=input("Pilih: ").strip()
if opt=="1":
    name="/root/backup-uzztunnel-"+datetime.datetime.now().strftime("%Y%m%d-%H%M%S")+".tar.gz"
    with tarfile.open(name,"w:gz") as t:
        for f in FILES:
            if os.path.exists(f): t.add(f)
    print("Backup tersimpan:",name)
    print("Catatan: file ini berisi token bot, jangan dibagikan")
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
