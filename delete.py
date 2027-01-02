#!/usr/bin/env python3
import re, os, shutil, subprocess, pwd
CFG="/usr/local/etc/xray/config.json"
text=open(CFG).read()
users=sorted(set(re.findall(r'"email":\s*"([^"]+)"', text)))
ssh=[p.pw_name for p in pwd.getpwall() if p.pw_uid>=1000 and p.pw_name!="nobody"]
print("=== DELETE USER ===")
print("Xray :", ", ".join(users) if users else "-")
print("SSH  :", ", ".join(ssh) if ssh else "-")
user=input("Username yang dihapus (kosong=batal): ").strip()
if not user:
    raise SystemExit("Batal")
if user in ("default","root","Usmuni"):
    raise SystemExit("User ini dilindungi")
if user not in users and user not in ssh:
    raise SystemExit("User tidak ditemukan")
if input(f"Yakin hapus {user}? [y/N]: ").lower()!="y":
    raise SystemExit("Batal")
shutil.copy(CFG, CFG+".bak")
lines=[l for l in text.splitlines(True) if f'"email": "{user}"' not in l and f'"email":"{user}"' not in l]
open(CFG,"w").write("".join(lines))
r=subprocess.run(["xray","run","-test","-config",CFG],capture_output=True,text=True)
if r.returncode!=0:
    shutil.copy(CFG+".bak",CFG)
    raise SystemExit("Config rusak, dibatalkan:\n"+r.stdout+r.stderr)
if user in ssh:
    subprocess.run(["userdel","-f",user])
subprocess.run(["systemctl","restart","xray"])
print(f"User {user} berhasil dihapus")
