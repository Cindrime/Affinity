# vettori delle parole in più (composti + soluzioni degli enigmi pubblici), stessa riduzione dei vettori già fatti.
# uso: extra.py elenco SRV.json COMPOSTI_DIR USCITA | extra.py unisci k ling cartella_vettori cartella_extra uscita
import sys,json,gzip,glob,unicodedata,numpy as np
from parole import parole
D=__file__.rsplit('/',1)[0]+'/'; L=['it','en','es','pt','fr','de']; nor=lambda s:unicodedata.normalize('NFC',s).strip().lower().replace('’',"'")
if sys.argv[1]=='elenco':
    P=parole(); piu=json.load(gzip.open(D+'composti.json.gz')); E=json.load(open(sys.argv[2]))['enigmi']; o={}
    for l in L:
        s=set(P[l]); c=list(map(nor,json.load(open(f'{sys.argv[3]}/{l}.json'))['voci']))+list(map(nor,piu[l]))
        z=[nor(e['parola']) for e in E if e.get('parola') and e.get('lingua','it')=='it'] if l=='it' else [nor(e['lingue'][l]['accettate'][0]) for e in E if ((e.get('lingue') or {}).get(l) or {}).get('accettate')]
        o[l]=[w for w in dict.fromkeys(z+c) if w and w not in s]; print(l,len(E),len(set(z)),'nuove',len(o[l]))
    json.dump(o,open(sys.argv[4],'w'),ensure_ascii=False)
else:
    k,ling,src,ex,out=sys.argv[2],sys.argv[3].split(','),*sys.argv[4:7]
    leggi=lambda c,p:np.concatenate([np.load(f) for f in sorted(glob.glob(c+f'/**/{p}-{k}-*.npy',recursive=True))])
    R=leggi(src,'v'); s=R[np.random.default_rng(0).choice(len(R),40000,False)].astype(np.float64); mu=s.mean(0); w,U=np.linalg.eigh(np.cov((s-mu).T)); U=U[:,::-1][:,:256]
    P=parole(); o=json.load(open(D+'extra.json')); X=leggi(ex,'x'); assert len(X)==sum(len(o[l]) for l in ling); i=0
    q0=np.load(f'{D}v/{k}-{ling[0]}.npz')['q'][:2000].astype(np.float32); t=(R[:2000]-mu)@U; t/=np.linalg.norm(t,axis=1,keepdims=True); q0/=np.linalg.norm(q0,axis=1,keepdims=True); segni=np.sign((t*q0).sum(0)); print('accordo con i vettori vecchi',float(((t*segni)*q0).sum(1).mean()))
    for l in ling:
        x=((X[i:i+len(o[l])].astype(np.float32)-mu)@U*segni).astype(np.float32); i+=len(o[l]); x/=np.linalg.norm(x,axis=1,keepdims=True)+1e-9; sc=np.abs(x).max(1,keepdims=True); np.savez(f'{out}/x-{k}-{l}.npz',q=np.round(x/sc*127).astype(np.int8))
