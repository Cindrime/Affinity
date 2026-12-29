import json,sqlite3,hashlib,struct,sys,os
from pathlib import Path
import numpy as np
import torch
from safetensors import safe_open
from transformers import AutoTokenizer
torch.set_num_threads(2)
N=dict(it="italiano",en="English",es="español",pt="português",fr="français",de="Deutsch")
# Il build resta offline, in una cartella privata esterna al checkout.
os.environ["HF_HUB_OFFLINE"]="1"
os.environ["TOKENIZERS_PARALLELISM"]="false"
root=Path(os.environ["R8_ORIGINAL"]).resolve()
release=os.getenv("R8_RELEASE","r8")
digests={"r8":"0c5aabc982f7c777a7cd2b0df7140e9b502fecb441959ef469aaf39b0ed9f9c8",
         "r9":"8079056ea689049a4426a26f060edbe631b9850bb054fdc54c1b272524845462"}
if release not in digests: raise SystemExit("Versione sconosciuta")
files=["parole.json"]
for k in "ed":
 files.append(f"m_{release}_{k}.pt")
 for name in ("config.json","model.safetensors","rotazione.pt","tokenizer.json","tokenizer_config.json"):
  files.append(f"modello_{release}_{k}/"+name)
files.append(f"modello_{release}_d/chat_template.jinja")
manifest=""
for name in sorted(files):
 with (root/name).open("rb") as f:
  manifest+=hashlib.file_digest(f,"sha256").hexdigest()+"  "+name+"\n"
if hashlib.sha256(manifest.encode("ascii")).hexdigest()!=digests[release]:
 raise SystemExit("Checkpoint non valido")
app=Path(__file__).resolve().parents[3]
if Path.cwd().resolve().is_relative_to(app):
 raise SystemExit("Lavorare fuori dal repository")
os.umask(0o077)
out=Path('mobile' if release=='r8' else 'mobile-r9')
out.mkdir()
parole=json.loads((root/'parole.json').read_bytes())
def put(f,key,t,q=False):
 a=t.detach().cpu().numpy()
 n,m=(a.shape if a.ndim==2 else (1,a.size))
 if q and a.ndim==2:
  scales=np.maximum(np.abs(a).max(axis=1).astype('f')/127,1e-12)
  data=scales.tobytes()+np.rint(a.astype('f')/scales[:,None]).clip(-127,127).astype('i1').tobytes()
  kind=1
 elif a.dtype==np.float16:
  kind=2
  data=a.tobytes()
 else:
  kind=4
  data=a.astype('<f4').tobytes()
 f.write(struct.pack('<96sIIII',key.encode(),n,m,kind,len(data)))
 f.write(data); f.write(bytes((-len(data))%16))
if 'weights' in sys.argv:
 for k in 'ed':
  c=torch.load(root/f'm_{release}_{k}.pt',map_location='cpu',weights_only=True)
  d=root/f'modello_{release}_{k}'
  r=torch.load(d/'rotazione.pt',map_location='cpu',weights_only=True)
  with (out/f'{k}.r8').open('wb') as f:
   with safe_open(d/'model.safetensors',framework='pt') as a:
    for key in a.keys():put(f,key,a.get_tensor(key))
   put(f,'mu',r['mu'].float());put(f,'rot',r['rot'].float().T.contiguous())
   for key,t in c['m'].items():put(f,'head.'+key,t)
  print(k,'done',flush=True)
if 'int8' in sys.argv:
 k='d';d=root/f'modello_{release}_{k}'
 with (out/'q.r8').open('wb') as f, safe_open(d/'model.safetensors',framework='pt') as a:
  for key in a.keys():put(f,key,a.get_tensor(key),True)
if 'tokens' in sys.argv:
 db=sqlite3.connect(out/'tokens.db')
 db.execute('create table words(l text,w text,i int,e blob,d blob,primary key(l,w)) without rowid')
 toks=[AutoTokenizer.from_pretrained(root/f'modello_{release}_{k}',local_files_only=True) for k in 'ed']

 cat=json.loads((app/'data/affinita/stima/catalogo.json').read_text())
 for l,name in N.items():
  ix={w:i for i,w in enumerate(parole[l])}
  voc=app/('apps/gioco/assets/dati' if l=='it' else 'data/motore/'+l)/'vocabolario.txt'
  words=set(voc.read_text().splitlines())|set(ix)|set(json.loads((app/f'data/composti/{l}.json').read_text())['voci'])
  words.update(x.get(l) for x in cat.values())
  words=sorted(w for w in words if w and len(w)<=64)
  for i in range(0,len(words),1024):
   chunk=words[i:i+1024]
   encoded=[tok([w+' ('+name+')' for w in chunk],return_attention_mask=False)['input_ids'] for tok in toks]
   db.executemany('insert into words values(?,?,?,?,?)',[(l,w,ix.get(w,-1),*(np.asarray(x[j][:32],dtype='<i4').tobytes() for x in encoded)) for j,w in enumerate(chunk)])
  db.commit()
  print(l,len(words),flush=True)
 db.close()
if 'verify' in sys.argv:
 if release!='r9' or not {'weights','tokens'} <= set(sys.argv): raise SystemExit("Richiesto R9 completo")
 from reference import reference
 reference(root,release,Path.cwd(),N)
 reference(root,release,Path.cwd(),N,selective=True)
 packed={}
 for name in ('e.r8','d.r8','tokens.db'):
  with (out/name).open('rb') as f: packed[name]=hashlib.file_digest(f,'sha256').hexdigest()
 Path('packed.json').write_text(json.dumps(packed))
