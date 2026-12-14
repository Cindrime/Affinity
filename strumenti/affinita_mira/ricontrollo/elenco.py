import sys,json,gzip; sys.path.insert(0,'/home/claude/audit')
from carica import *
from knn import stima
sol=soluzioni(); out={}
for l in L:
    voc,idx,V=vettori(l); M=mira(l); S=M['soluzioni']; out[l]={}
    per={}
    for i,d in S.items():
        s=sol.get(i,{}).get(l)
        if s: per.setdefault(s,{}).update(d)
    for s,d in per.items():
        giud=[w for w,v in sorted(d.items(),key=lambda x:-x[1]) if v>=3000]
        k=[]; vic=[]
        if s in idx:
            o=stima(d,s,voc,idx,V,maxidx=60000)
            k=[w for w,_ in sorted(o.items(),key=lambda x:-x[1][0])][:900]
            sims=V[:60000]@V[idx[s]]; vic=[voc[j] for j in np.argsort(-sims)[:800] if voc[j]!=s]
        seen=set(); lst=[]
        for w in giud+k+vic:
            if w and w not in seen and w!=s: seen.add(w); lst.append(w)
        out[l][s]=lst[:2000]
    print(l,len(out[l]),sum(map(len,out[l].values())),flush=True)
json.dump(out,gzip.open('/home/claude/Affinity/strumenti/affinita_mira/ricontrollo/elenco_base.json.gz','wt',encoding='utf8'),ensure_ascii=False)
t=out['it'].get('trattore',[])
print([ (w, w in t) for w in 'agricoltura campo fieno gasolio grano stalla cabina aratro'.split()])
