import gzip, json, numpy as np
import os
A=os.environ.get('ALLUSIVE_RADICE','/home/claude/Affinity').rstrip('/')+'/'
L=['it','en','es','pt','fr','de']
def pul(x): return str(x or '').lower().replace('’',"'").strip()
def vettori(l):
    if l=='it':
        voc=open(A+'apps/gioco/assets/dati/vocabolario.txt',encoding='utf8').read().split('\n')
        V=np.fromfile(A+'apps/gioco/assets/dati/vettori.bin',dtype=np.int8)
        ex=json.load(open(A+'data/affinita/extra.json')); VE=np.fromfile(A+'data/affinita/vettori-extra.bin',dtype=np.int8)
        V=V.reshape(-1,150); VE=VE.reshape(-1,150)
        voc=voc[:len(V)]; voc+=ex[:len(VE)]; V=np.vstack([V,VE[:len(ex)]])
    else:
        voc=open(A+f'data/motore/{l}/vocabolario.txt',encoding='utf8').read().split('\n')
        V=np.fromfile(A+f'data/motore/{l}/vettori.bin',dtype=np.int8).reshape(-1,150); voc=voc[:len(V)]
    V=V.astype(np.float32); n=np.linalg.norm(V,axis=1,keepdims=True); n[n==0]=1; V/=n
    idx={}
    for i,w in enumerate(voc):
        if w and w not in idx: idx[w]=i
    return voc,idx,V
def mira(l): return json.load(gzip.open(A+f'data/affinita/mira-{l}.json.gz'))
def soluzioni():
    cat=json.load(open(A+'apps/gioco/assets/dati/enigmi.json'))
    rev=json.load(open(A+'eco/revisione_catalogo.json'))
    lin=json.load(open(A+'apps/gioco/assets/dati/enigmi_lingue.json'))
    srv=json.load(open('/mnt/project-files/allusive-affinita-mira/server_enigmi.json'))
    sol={}  # id -> {l: parola soluzione}
    for e in cat['enigmi']+cat['classicaExtra']+[r for r in rev if r.get('indizi') and r.get('id')]:
        sol.setdefault(e['id'],{})['it']=pul(e['parola'])
        for l,x in (lin.get(e['id'],{}).get('lingue') or {}).items():
            if x.get('accettate'): sol[e['id']][l]=pul(x['accettate'][0])
    for e in srv:
        d=sol.setdefault(e['id'],{}); d['it']=pul(e['parola'])
        for l,x in (e.get('lingue') or {}).items():
            if x.get('accettate'): d[l]=pul(x['accettate'][0])
    return sol
