import {erroreRotta} from './errore_rotta.js';
// Protezione locale per istanza del Worker. Nessuna scrittura persistente.
export function creaLimite() {
  let minuto=-1;
  const conteggi=new Map();
  return (req,ora=Date.now())=>{
    const p=new URL(req.url).pathname;
    const gruppo=p==="/api/eventi"?"eventi":p.startsWith("/daily/scheda/")?"daily":null;
    if (!gruppo) return;
    const finestra=Math.floor(ora/60000);
    if (finestra!==minuto) {
      conteggi.clear();
      minuto=finestra;
    }
    const chiave=gruppo+":"+(req.headers.get("cf-connecting-ip")||"anonimo");
    const n=conteggi.get(chiave)||0;
    if (n>=60 || (!n && conteggi.size>=10000)) {
      return erroreRotta(429, {
        "Retry-After":String(60-Math.floor(ora%60000/1000)),
        "Cache-Control":"no-store"
      }, req);
    }
    conteggi.set(chiave,n+1);
  };
}
export const limitaPubbliche=creaLimite();
