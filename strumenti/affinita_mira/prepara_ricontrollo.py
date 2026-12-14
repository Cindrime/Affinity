import sys,json,collections; sys.path.insert(0,'/home/claude/audit')
from carica import *
from knn import stima
P='/mnt/project-files/allusive-affinita-mira/'
sol=soluzioni()
punti=collections.defaultdict(dict)
for r in open(P+'punteggi_tutti.jsonl'):
    if r.strip():
        d=json.loads(r); punti[d['s']][d['w']]=d['v'] if 'v' in d else sum(a*b for a,b in zip([0.542,0.385,0.010,0.063],d['c']))
no=set()
for r in open(P+'verifica_no.jsonl'):
    if r.strip(): d=json.loads(r); no.add((d['s'],d['w']))
# 1. verifica di tutte le coppie >= 50 non già dette «no»
ver={s:[w for w,v in m.items() if v>=50 and (s,w) not in no] for s,m in punti.items()}
ver={s:ws for s,ws in ver.items() if ws}
json.dump(ver,open('/home/claude/prep/verifica_tutte.json','w'),ensure_ascii=False)
print('verifica',sum(map(len,ver.values())),'soluzioni',len(ver))
# soluzioni italiane usate dagli enigmi
solit=sorted({d['it'] for d in sol.values() if d.get('it') in punti})
# 2. buchi italiani: vicine per vettori/kNN delle parole giudicate
voc,idx,V=vettori('it')
buchi={}
for s in solit:
    o=stima({w:int(v*100) for w,v in punti[s].items()},s,voc,idx,V)
    c=[w for w,(e,cf,cs,n) in sorted(o.items(),key=lambda x:-x[1][0]) if e>=45 and idx[w]<50000][:120]
    if c: buchi[s]=c
json.dump(buchi,open('/home/claude/prep/buchi_it.json','w'),ensure_ascii=False)
print('buchi it',sum(map(len,buchi.values())))
# 3. altre lingue: vicine della soluzione straniera non coperte -> parole da ritradurre in italiano
M={l:mira(l) for l in L[1:]}
estere={}; coppie={}
for l in L[1:]:
    voc,idx,V=vettori(l); S=M[l]['soluzioni']; parole=set(); cp={}
    for i,d in S.items():
        s=sol.get(i,{}).get(l); si=sol.get(i,{}).get('it')
        if not s or s not in idx or si not in punti: continue
        sims=V[:30000]@V[idx[s]]
        top=[voc[j] for j in np.argsort(-sims)[:160] if voc[j]!=s and voc[j] not in d][:100]
        cp.setdefault(si,set()).update(top); parole.update(top)
    estere[l]=sorted(parole); coppie[l]={k:sorted(v) for k,v in cp.items()}
    print(l,'parole da ritradurre',len(parole))
json.dump(estere,open('/home/claude/prep/estere.json','w'),ensure_ascii=False)
json.dump(coppie,open('/home/claude/prep/coppie_estere.json','w'),ensure_ascii=False)
