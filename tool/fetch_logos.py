
import json, os, hashlib, subprocess, sys
ROOT=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT=os.path.join(ROOT, 'assets', 'logos')
os.makedirs(OUT, exist_ok=True)
s=json.load(open(os.path.join(ROOT, 'assets', 'initial_snapshot.json')))
UA='Mozilla/5.0 (X11; Linux x86_64) AppleWebKit/537.36 Chrome/131 Safari/537.36'
def get(url):
    tmp='/tmp/lg/dl'
    r=subprocess.run(['curl','-sL','-A',UA,'--max-time','25','-o',tmp,'-w','%{http_code}',url],capture_output=True,text=True)
    if r.stdout.strip()!='200' or not os.path.exists(tmp): return None
    b=open(tmp,'rb').read(); os.remove(tmp); return b
def kind(b):
    if not b or len(b)<200: return None
    if b[:8]==b'\x89PNG\r\n\x1a\n': return 'png'
    h=b[:400].lower()
    if (b'<svg' in h or (h.lstrip().startswith(b'<?xml') and b'<svg' in b[:2000].lower())) and b'<html' not in h: return 'svg'
    return None
res={}
for p in s['positions']:
    t=p['ticker']; c=p['assetClass']
    if c in ('renda_fixa','previdencia','tesouro','cripto'): continue
    if c=='stocks_eua':
        srcs=[f'https://financialmodelingprep.com/image-stock/{t}.png', f'https://assets.parqet.com/logos/symbol/{t}?format=png', f'https://financialmodelingprep.com/image-stock/{t.replace("-",".")}.png']
    else:
        srcs=[f'https://icons.brapi.dev/icons/{t}.svg', f'https://financialmodelingprep.com/image-stock/{t}.SA.png', f'https://assets.parqet.com/logos/symbol/{t}.SA?format=png']
    got=None
    for u in srcs:
        b=get(u); k=kind(b)
        if k:
            got=(u,k,b); break
    if got:
        u,k,b=got
        fn=f'{t}.{k}'
        for ext in ('png','svg'):
            if os.path.exists(f'{OUT}/{t}.{ext}'): os.remove(f'{OUT}/{t}.{ext}')
        open(f'{OUT}/{fn}','wb').write(b)
        res[t]={'file':fn,'src':u,'bytes':len(b),'md5':hashlib.md5(b).hexdigest()[:8]}
    else:
        res[t]=None
for t,v in res.items(): print(t, v)
json.dump(res, open('/tmp/lg/logo_sources.json','w'), indent=1)
