"""Compattazione offline. Nessuna connessione, nessuna modifica del modello sorgente."""
from pathlib import Path
import numpy as np,sqlite3,sys,os,struct,json,hashlib
os.umask(0o077)
src=Path(sys.argv[1]).resolve()
out=Path(sys.argv[2]).resolve()
if not src.is_dir() or out.is_relative_to(Path(__file__).resolve().parents[3]):
 raise SystemExit('Usare una cartella privata esterna')
out.mkdir()
db=sqlite3.connect((src/'tokens.db').as_uri()+'?mode=ro&immutable=1',uri=True)
ids=[set(),set()]
for row in db.execute("select e,d from words"):
 for s,b in zip(ids,row): s.update(struct.unpack('<'+'i'*(len(b)//4),b))
tables=[np.array(sorted(s),dtype='<i4') for s in ids]
lookup=[]
for table in tables:
 assert table[0]>=0
 lut=np.full(int(table[-1])+1,-1,dtype='<i4')
 lut[table]=np.arange(len(table))
 lookup.append(lut)
if list(map(len,tables)) != [83160,24711]:
 raise ValueError('Token inattesi')
def encode(a):
 n,m=a.shape
 scales=np.empty(n,dtype='<f4')
 q=np.empty((n,m),dtype='i1')
 for i in range(0,n,2048):
  x=a[i:i+2048].astype('<f4')
  scales[i:i+2048]=np.maximum(np.abs(x).max(1)/127,1e-12)
  q[i:i+2048]=np.rint(x/scales[i:i+2048,None]).clip(-127,127)
 return 1,scales.tobytes()+q.tobytes()
stats={}
for j,k in enumerate('ed'):
 name=k+'.r8'
 with (src/name).open('rb') as f,(out/name).open('xb') as g:
  while header:=f.read(112):
   key,n,m,d,length=struct.unpack('<96sIIII',header)
   label=key.rstrip(b'\0').decode()
   data=f.read(length);f.seek((-length)%16,1)
   assert len(data)==length and d in (2,4)
   if label in ('embed_tokens.weight','embeddings.tok_embeddings.weight'):
    a=np.frombuffer(data,dtype='<f2').reshape(n,m)[tables[j]]
    n=len(a);data=a.tobytes()
   if d==2 and n>1 and (k=='d' or label.startswith('head.')):
    a=np.frombuffer(data,dtype='<f2').reshape(n,m)
    assert np.isfinite(a).all()
    d,data=encode(a)
   g.write(struct.pack('<96sIIII',key,n,m,d,len(data)));g.write(data);g.write(bytes((-len(data))%16))
 stats[name]=(out/name).stat().st_size
 print(k,stats[name],flush=True)
target=sqlite3.connect(out/'tokens.db')
target.execute(db.execute('select sql from sqlite_schema where name="words"').fetchone()[0])
def rows():
 for l,w,i,e,d in db.execute('select l,w,i,e,d from words order by l,w'):
  yield l,w,i,*(t[np.frombuffer(b,dtype='<i4')].tobytes() for t,b in zip(lookup,(e,d)))
target.executemany('insert into words values(?,?,?,?,?)',rows());target.commit()
assert target.execute('pragma integrity_check').fetchone()==('ok',)
target.close()
stats['tokens.db']=(out/'tokens.db').stat().st_size
print('R9 INT8',stats,sum(stats.values()),flush=True)
if not 815000000 <= sum(stats.values()) <= 825000000:raise ValueError('dimensione')
packed={}
for name in stats:
 with (out/name).open('rb') as f:packed[name]=hashlib.file_digest(f,'sha256').hexdigest()
Path('compact.json').write_text(json.dumps(packed))
