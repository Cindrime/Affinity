import regola from './dimensione_corpo.json' with {type:'json'};

const rifiuta=()=>Response.json({errore:'corpo_troppo_grande'},{status:413,headers:{'cache-control':'no-store'}});
export async function controllaCorpo(req,cfg=regola) {
  if(!req.body || !/^\/api\/(acc|fb|daily|imbuto|eventi)(\/|$)/.test(new URL(req.url).pathname)) return;
  const max=cfg?.version===1 && Number.isSafeInteger(cfg.massimoByte) && cfg.massimoByte>0?cfg.massimoByte:4194304;
  if(Number(req.headers.get('content-length'))>max) return rifiuta();
  // La copia lascia intatto il corpo usato dal gestore, anche senza Content-Length.
  const reader=req.clone().body.getReader();
  let n=0;
  try {
    for(;;){
      const {value,done}=await reader.read();
      if(done) return;
      n+=value.byteLength;
      if(n>max){
        void reader.cancel().catch(()=>{});
        void req.body.cancel().catch(()=>{});
        return rifiuta();
      }
    }
  } catch {
    return Response.json({errore:'corpo_non_valido'},{status:400});
  } finally {
    reader.releaseLock();
  }
}
