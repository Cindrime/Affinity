# Lavoro temporaneo: vettori delle parole del gioco (6 lingue) con un modello di testo. uso: vettori.py modello pezzo pezzi lingue uscita
import sys,json,time,numpy as np,torch
from transformers import AutoTokenizer,AutoModel
from parole import parole
k,p,n,ling,out=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),sys.argv[4].split(','),sys.argv[5]
D=__file__.rsplit('/',1)[0]+'/'
m=json.load(open(D+'modelli.json'))[k]; P=parole() if len(sys.argv)<7 else json.load(open(sys.argv[6]))
N={'it':'italiano','en':'English','es':'español','pt':'português','fr':'français','de':'Deutsch'}
T=[m['t'].format(w=w,n=N[l]) for l in ling for w in P[l]]
a,b=len(T)*p//n,len(T)*(p+1)//n; T=T[a:b]
ultimo='Qwen' in m['id'] or 'harrier' in m['id']; cls='granite' in m['id']
torch.set_num_threads(4)
if m.get('st'):
    from sentence_transformers import SentenceTransformer
    st=SentenceTransformer(m['id'],device='cpu')
else:
    tok=AutoTokenizer.from_pretrained(m['id'])
    mod=AutoModel.from_pretrained(m['id'],dtype=torch.bfloat16 if '4B' in m['id'] else torch.float32).eval()
ordine=sorted(range(len(T)),key=lambda i:len(T[i])); R=None; t0=time.time(); B=128
with torch.inference_mode():
    for q in range(0,len(T),B):
        ii=ordine[q:q+B]; tx=[T[i] for i in ii]
        if m.get('st'): v=torch.tensor(st.encode(tx,batch_size=B,show_progress_bar=False)).float()
        else:
            x=tok(tx,padding=True,return_tensors='pt'); h=mod(**x).last_hidden_state.float(); am=x['attention_mask']
            if ultimo:
                pos=(am*torch.arange(1,am.shape[1]+1)).argmax(1); v=h[torch.arange(len(ii)),pos]
            elif cls: v=h[torch.arange(len(ii)),am.argmax(1)]
            else: v=(h*am[...,None]).sum(1)/am.sum(1,keepdim=True)
        v=torch.nn.functional.normalize(v,dim=1).numpy()
        if R is None: R=np.zeros((len(T),v.shape[1]),np.float16)
        R[ii]=v
        if q//B%100==0: print(q,len(T),round((q+B)/(time.time()-t0),1),'parole/s',flush=True)
np.save(out,R); print('fatto',R.shape,round(time.time()-t0),'s')
