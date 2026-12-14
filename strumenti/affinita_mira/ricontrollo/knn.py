import sys; sys.path.insert(0,'/home/claude/audit')
from carica import *
def stima(d, s, voc, idx, V, maxidx=40000, k=8, conf_min=0.55):
    """d: parola->centesimi giudicate. Ritorna dict parola->(stima, conf, vicini) per parole non giudicate vicine."""
    J=[w for w in d if w in idx]; 
    if s not in idx or not J: return {}
    JI=np.array([idx[w] for w in J]); JV=V[JI]; jv=np.array([d[w] for w in J])/100
    # candidati: vicini di soluzione e delle giudicate alte
    sims_s=V[:maxidx]@V[idx[s]]
    cand=set(np.argsort(-sims_s)[:600].tolist())
    alte=[i for i,w in zip(JI,J) if d[w]>=6000]
    if alte:
        S=V[:maxidx]@V[np.array(alte)].T
        for c in range(S.shape[1]): cand.update(np.argsort(-S[:,c])[:25].tolist())
    out={}
    cand=[c for c in cand if voc[c] not in d and voc[c]!=s]
    if not cand: return out
    C=V[np.array(cand)]@JV.T  # cand x judged
    for r,c in enumerate(cand):
        top=np.argsort(-C[r])[:k]; cs=C[r][top]
        if cs[0]<conf_min: continue
        wts=np.clip(cs-0.3,0,None)**2
        if wts.sum()==0: continue
        e=float((wts*jv[top]).sum()/wts.sum())
        out[voc[c]]=(e, float(cs[0]), float(sims_s[c]), [(J[t],int(d[J[t]]/100),round(float(C[r][t]),2)) for t in top[:3]])
    return out
