import dati from './dimensione_corpo.json' with {type:'json'};
import {leggiRegolaApi} from './regole_api_5a.js';
const regola=leggiRegolaApi('dimensione_corpo',dati);

const rifiuta=()=>Response.json({errore:'corpo_troppo_grande'},{status:413,headers:{'cache-control':'no-store'}});
export async function controllaCorpo(req,cfg=regola) {
  if(!req.body || !/^\/api\/(acc|fb|daily|imbuto|eventi)(\/|$)/.test(new URL(req.url).pathname)) return;
  const max=(cfg===regola?regola:leggiRegolaApi('dimensione_corpo',cfg)).massimoByte;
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
