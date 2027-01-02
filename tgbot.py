import json,os,re,subprocess,time,urllib.request,uuid,base64,datetime
C=dict(l.split('=',1) for l in open('/etc/xray/telegram.conf').read().splitlines())
TOKEN,ADMIN=C['TOKEN'],int(C['ADMIN'])
DOM=open('/etc/xray/domain').read().strip()
CFG='/usr/local/etc/xray/config.json'; DB='/etc/xray/users.db'
def api(m,**d):
 r=urllib.request.Request(f'https://api.telegram.org/bot{TOKEN}/{m}',data=json.dumps(d).encode(),headers={'Content-Type':'application/json'})
 return json.load(urllib.request.urlopen(r,timeout=40))
def send(cid,t): api('sendMessage',chat_id=cid,text=t)
def exp(d): return str(datetime.date.today()+datetime.timedelta(days=int(d)))
def save(p,u,i,e):
 open(DB,'a').write(f"{p}:{u}:{i}:{e}:0:0\n")
def insert(marker,line):
 s=open(CFG).read(); open(CFG,'w').write(s.replace(marker,marker+'\n'+line,1))
def restart(): subprocess.run(['systemctl','restart','xray'])
def exists(u):
 return os.path.exists(DB) and any(l.split(':')[1]==u for l in open(DB) if ':' in l)
def create(p,u,d):
 if not re.fullmatch(r'[A-Za-z0-9_-]+',u): return 'Username hanya huruf/angka/-/_'
 if exists(u): return 'User sudah ada'
 i=str(uuid.uuid4()); e=exp(d)
 if p=='vmess':
  insert('#vmess',f'{{"id": "{i}","alterId":0,"email":"{u}"}},')
  v=json.dumps({"v":"2","ps":u,"add":DOM,"port":"443","id":i,"aid":"0","net":"ws","type":"none","host":DOM,"path":"/vmess","tls":"tls"})
  link='vmess://'+base64.b64encode(v.encode()).decode()
 elif p=='vless':
  insert('#vless',f'{{"id": "{i}", "email": "{u}"}},')
  link=f'vless://{i}@{DOM}:443?encryption=none&security=tls&type=ws&host={DOM}&path=%2Fvless#{u}'
 else:
  insert('#trojan',f'{{"password": "{i}", "email": "{u}"}},')
  link=f'trojan://{i}@{DOM}:443?security=tls&type=ws&host={DOM}&path=%2Ftrojan#{u}'
 link80='vmess://'+base64.b64encode(v.replace('"443"','"80"').replace('"tls": "tls"','"tls": ""').encode()).decode() if p=='vmess' else link.replace(':443?',':80?').replace('security=tls','security=none')
 save(p,u,i,e); restart()
 return f'{p.upper()} {u}\nExp: {e}\nPort 443 (TLS):\n{link}\n\nPort 80 (Non-TLS):\n{link80}'
def ssh(u,pw,d):
 if exists(u): return 'User sudah ada'
 e=exp(d)
 subprocess.run(['useradd','-e',e,'-s','/bin/false','-M',u])
 subprocess.run(['chpasswd'],input=f'{u}:{pw}'.encode())
 save('ssh',u,'-',e)
 return f'SSH {u}\nPass: {pw}\nHost: {DOM}\nExp: {e}'
def lst():
 return open(DB).read() if os.path.exists(DB) and os.path.getsize(DB) else 'Belum ada user'
def dele(u):
 if os.path.exists(DB):
  ls=[l for l in open(DB) if not (':' in l and l.split(':')[1]==u)]
  open(DB,'w').writelines(ls)
 s=open(CFG).read()
 s='\n'.join(l for l in s.splitlines() if f'"email": "{u}"' not in l and f'"email":"{u}"' not in l)
 open(CFG,'w').write(s+'\n')
 subprocess.run(['userdel','-f',u],stderr=subprocess.DEVNULL)
 restart(); return f'User {u} dihapus'
HELP='Perintah:\n/vmess user hari\n/vless user hari\n/trojan user hari\n/ssh user pass hari\n/list\n/del user'
off=0
while True:
 try:
  for up in api('getUpdates',offset=off,timeout=30).get('result',[]):
   off=up['update_id']+1; m=up.get('message') or {}
   if m.get('from',{}).get('id')!=ADMIN: continue
   cid=m['chat']['id']; t=(m.get('text') or '').split()
   if not t: continue
   c,a=t[0].lower(),t[1:]
   try:
    if c in ('/start','/menu'): r=HELP
    elif c in ('/vmess','/vless','/trojan'): r=create(c[1:],a[0],a[1]) if len(a)>=2 and a[1].isdigit() else 'Format: '+c+' user hari'+chr(10)+'Contoh: '+c+' budi 30'
    elif c=='/ssh': r=ssh(a[0],a[1],a[2]) if len(a)>=3 and a[2].isdigit() else 'Format: /ssh user pass hari'+chr(10)+'Contoh: /ssh budi 1234 30'
    elif c=='/list': r=lst()
    elif c=='/del': r=dele(a[0]) if len(a)>=1 else 'Format: /del user'+chr(10)+'Contoh: /del budi'
    else: r=HELP
   except Exception as ex: r=f'Error: {ex}'
   send(cid,r)
 except Exception: time.sleep(5)
