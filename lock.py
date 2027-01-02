import re,os,subprocess
cfg='/usr/local/etc/xray/config.json'
lk='/etc/xray/locked.txt'
os.makedirs('/etc/xray',exist_ok=True)
L=open(cfg).read().splitlines()
K=open(lk).read().splitlines() if os.path.exists(lk) else []
p=None; A={}
for i,l in enumerate(L):
 t=l.strip()
 if t in ('#vmess','#vless','#trojan'): p=t[1:]
 m=re.search(r'"email":\s*"([^"]+)"',l)
 if m and p: A[m.group(1)]=(p,i)
print('AKTIF:',', '.join(A) or '-')
print('TERKUNCI:',', '.join(re.search(r'"email":\s*"([^"]+)"',e).group(1) for e in K) or '-')
u=input('Username lock/unlock: ').strip()
if u in A:
 p,i=A[u]; K.append(p+'\t'+L[i].strip()); del L[i]; print(u,'DIKUNCI')
else:
 e=[x for x in K if re.search(r'"email":\s*"'+re.escape(u)+r'"',x)]
 if not e: print('User tidak ditemukan'); raise SystemExit
 p,l=e[0].split('\t',1); K.remove(e[0])
 j=[n for n,x in enumerate(L) if x.strip()=='#'+p][0]
 L.insert(j+1,l); print(u,'DIBUKA')
open(lk,'w').write(('\n'.join(K)+'\n') if K else '')
open(cfg,'w').write('\n'.join(L)+'\n')
subprocess.run(['systemctl','restart','xray'])
