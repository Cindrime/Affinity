# unisce i pezzi di un modello, riduce a 256 numeri (PCA comune alle lingue) e scrive int8 per lingua
import sys,glob,numpy as np
from parole import parole
k,ling,src,out=sys.argv[1],sys.argv[2].split(','),sys.argv[3],sys.argv[4]
P=parole(); R=np.concatenate([np.load(f) for f in sorted(glob.glob(src+f'/**/v-{k}-*.npy',recursive=True))])
assert len(R)==sum(len(P[l]) for l in ling),(R.shape,)
assert np.isfinite(R).all()
s=R[np.random.default_rng(0).choice(len(R),40000,False)].astype(np.float64); mu=s.mean(0); w,U=np.linalg.eigh(np.cov((s-mu).T)); U=U[:,::-1][:,:256]
print(k,R.shape,'varianza tenuta',w[::-1][:256].sum()/w.sum())
i=0
for l in ling:
    x=(R[i:i+len(P[l])].astype(np.float32)-mu.astype(np.float32))@U.astype(np.float32); i+=len(P[l])
    x/=np.linalg.norm(x,axis=1,keepdims=True)+1e-9
    sc=np.abs(x).max(1,keepdims=True)
    np.savez(f'{out}/{k}-{l}.npz',q=np.round(x/sc*127).astype(np.int8))
