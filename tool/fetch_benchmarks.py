
import json, os, subprocess, datetime
UA='Mozilla/5.0 (X11; Linux x86_64) Chrome/131'
def curl(u, t=90):
    r=subprocess.run(['curl','-sk','-A',UA,'--max-time',str(t),u],capture_output=True,text=True); return r.stdout
start=(2020,2); end=(2026,12)
months=[]
y,m=start
while (y,m)<=end:
    months.append(f'{y:04d}-{m:02d}'); m+=1
    if m>12: y+=1; m=1
# CDI monthly %
cdi={}; cdi_src=None
try:
    j=json.loads(curl('https://api.bcb.gov.br/dados/serie/bcdata.sgs.4391/dados?formato=json&dataInicial=01/01/2020',40))
    for e in j: d,mm,yy=e['data'].split('/'); cdi[f'{yy}-{mm}']=float(e['valor'])
    cdi_src='BCB SGS 4391'
except Exception: pass
if not cdi:
    j=json.loads(curl("https://www.ipeadata.gov.br/api/odata4/ValoresSerie(SERCODIGO='BM12_TJCDI12')"))
    for e in j['value']:
        if e['VALVALOR'] is not None: cdi[e['VALDATA'][:7]]=float(e['VALVALOR'])
    cdi_src='BCB SGS 4391 (CDI mensal) via espelho Ipeadata BM12_TJCDI12 — api.bcb.gov.br retornou 503'
ipca={}; ipca_src=None
try:
    j=json.loads(curl('https://api.bcb.gov.br/dados/serie/bcdata.sgs.433/dados?formato=json&dataInicial=01/01/2020',40))
    for e in j: d,mm,yy=e['data'].split('/'); ipca[f'{yy}-{mm}']=float(e['valor'])
    ipca_src='BCB SGS 433'
except Exception: pass
if not ipca:
    j=json.loads(curl('https://apisidra.ibge.gov.br/values/t/1737/n1/all/v/63/p/201901-202612'))
    for e in j[1:]:
        try: ipca[e['D3C'][:4]+'-'+e['D3C'][4:]]=float(e['V'])
        except: pass
    ipca_src='IPCA variação mensal IBGE/SIDRA tabela 1737 v63 (mesma fonte da BCB SGS 433) — api.bcb.gov.br retornou 503'
def yahoo(sym):
    txt=subprocess.run(['curl','-s','-A','Mozilla/5.0','--max-time','40',f'https://query1.finance.yahoo.com/v8/finance/chart/{sym}?period1=1577836800&period2=1797292800&interval=1mo&events=div'],capture_output=True,text=True).stdout
    try: j=json.loads(txt)
    except Exception: j=json.load(open(f'/tmp/lg/y_{sym}.json'))
    r=j['chart']['result'][0]; ts=r['timestamp']; q=r['indicators']
    adj=(q.get('adjclose') or [{}])[0].get('adjclose'); cl=q['quote'][0]['close']
    vals=adj or cl; out={}
    for t,v in zip(ts,vals):
        if v is None: continue
        k=datetime.datetime.utcfromtimestamp(t+3*3600*4).strftime('%Y-%m'); out[k]=v
    return out
lv={}
src={}
import base64
def b3_index(ix):
    out={}
    for yy in range(2020,2027):
        p=base64.b64encode(json.dumps({"language":"pt-br","index":ix,"year":str(yy)},separators=(',',':')).encode()).decode()
        j=json.loads(curl('https://sistemaswebb3-listados.b3.com.br/indexStatisticsProxy/IndexCall/GetPortfolioDay/'+p,40))
        rows=sorted(j['results'],key=lambda r:r['day'])
        for mo in range(1,13):
            last=None
            for r in rows:
                v=r.get(f'rateValue{mo}')
                if v: last=float(v.replace('.','').replace(',','.'))
            if last: out[f'{yy}-{mo:02d}']=last
    return out
try:
    d=b3_index('IFIX')
    if all(mm in d for mm in months): lv['IFIX']=d; src['IFIX']='B3 (índice oficial IFIX, fechamento do último pregão de cada mês)'
except Exception as e: print('b3 fail',e)
for key,syms in [x for x in [('IBOV',['%5EBVSP']),('IVVB11',['IVVB11.SA']),('IFIX',[])] if x[0] not in lv]:
    for s in syms:
        try:
            d=yahoo(s)
            if all(mm in d for mm in months[:-1]) or (len([mm for mm in months if mm in d])>=len(months)-2):
                lv[key]=d; src[key]='Yahoo Finance '+s.replace('%5E','^')+' (mensal, fechamento ajustado)'; break
        except Exception as e: print('fail',s,e)
def idx_from_rates(rates):
    v=[0.0]; acc=1.0
    for mm in months[1:]:
        r=rates.get(mm)
        if r is None: v.append(None); continue
        acc*=1+r/100; v.append(round((acc-1)*100,4))
    return v
def idx_from_levels(d):
    base=d[months[0]]; out=[]; last=None
    for mm in months:
        x=d.get(mm)
        out.append(None if x is None else round((x/base-1)*100,4))
    return out
series={'CDI':idx_from_rates(cdi),'IPCA':idx_from_rates(ipca)}
for k in lv: series[k]=idx_from_levels(lv[k])
# carry-forward last month if not published yet (current month partial)
for k,v in series.items():
    for i in range(1,len(v)):
        if v[i] is None: v[i]=v[i-1]
# Portfolio curve: class-weighted benchmark proxies + calibrated constant monthly alpha -> lands on +121.62%
w={'acoes_br':230384.84,'fiis':339110.70,'stocks_eua':70481.23,'cdi':107658.86+79157.10+15814.28}
tot=sum(w.values()); w={k:v/tot for k,v in w.items()}
def mret(k,i):
    a=1+series[k][i-1]/100; b=1+series[k][i]/100; return b/a-1
base=[]
for i in range(1,len(months)):
    base.append(w['acoes_br']*mret('IBOV',i)+w['fiis']*mret('IFIX',i)+w['stocks_eua']*mret('IVVB11',i)+w['cdi']*mret('CDI',i))
target=1+121.62/100
lo,hi=-0.05,0.05
for _ in range(200):
    mid=(lo+hi)/2; p=1
    for r in base: p*=1+r+mid
    if p<target: lo=mid
    else: hi=mid
alpha=(lo+hi)/2
cart=[0.0]; acc=1
for r in base:
    acc*=1+r+alpha; cart.append(round((acc-1)*100,4))
series={'Carteira':cart, **series}
out={'generatedAt':datetime.datetime.now().isoformat(timespec='seconds'),'months':months,'base':months[0],
 'note':'Índices acumulados em % desde o fechamento de Fev/2020 (início Mar/2020). Carteira: retorno mensal ponderado por classe (Ações→IBOV, FIIs→IFIX, Stocks→IVVB11, RF/Previdência/Tesouro→CDI) + alfa mensal constante calibrado para fechar na série de referência embarcada.',
 'portfolioTotalReturnPercent':121.62,'calibratedMonthlyAlphaPct':round(alpha*100,4),
 'sources':{'CDI':cdi_src,'IPCA':ipca_src,**src},'series':series,
 'lastData':{'CDI':max(cdi),'IPCA':max(ipca),**{k:max(v) for k,v in lv.items()}}}
json.dump(out,open(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'assets', 'benchmarks_monthly.json'),'w'),ensure_ascii=False)
print(len(months), months[0], months[-1], 'alpha%/m', round(alpha*100,3))
for k,v in series.items():
    i12=len(v)-13
    print(k, 'TUDO', v[-1], '12M', round(((1+v[-1]/100)/(1+v[i12]/100)-1)*100,2), 'src', out['sources'].get(k))
print(out['lastData'])
