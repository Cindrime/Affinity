import {readFileSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {orariQualificazioni} from '../eco/qualificazioni.js';
import {FESTE,istanza} from '../eco/temi_feste.js';
const leggi=p=>JSON.parse(readFileSync(new URL('../'+p,import.meta.url)));
export function data(s){
  if(!/^\d{4}-\d{2}-\d{2}$/.test(s)||!Number.isFinite(Date.parse(s))||new Date(s).toISOString().slice(0,10)!==s)
    throw Error('Data non valida '+s);
  return Date.parse(s);
}
export function intervallo(a,b,anno){
  if(data(a)>data(b)||Number(a.slice(0,4))!==anno||Number(b.slice(0,4))>anno+1) throw Error('Intervallo incoerente');
}
export function verifica(){
  const stagioni=leggi('apps/gioco/assets/dati/stagioni.json');
  const anno=new Date(data(stagioni.inizio)).getUTCFullYear();
  if(anno!==2026||!Number.isInteger(stagioni.giorni)||stagioni.giorni<1)throw Error('Stagione inattesa');
  const eventi=leggi('eco/eventi_5a.json').eventi;
  for(const e of eventi){
    const y=Number(e.dal.slice(0,4));
    if(y<anno||y>anno+1)throw Error(e.id);
    intervallo(e.dal,e.al,y);
  }
  let fasce=0;
  for(const y of [anno,anno+1]){
    for(const f of FESTE){
      const x=istanza(f,y);
      intervallo(x.inizio,x.fine,y);
      if(!(Date.parse(x.al)>Date.parse(x.dal)))throw Error(x.id);
    }
    for(let t=Date.UTC(y,0,1,12);t<Date.UTC(y+1,0,1);t+=86400000){
      if(new Date(t).getUTCDay()!==1)continue;
      const lista=orariQualificazioni(t);
      if(lista.length!==4)throw Error('Fasce incomplete');
      let prima=t;
      for(const q of lista){
        const ora=Date.parse(q.inizio);
        if(!(ora>prima&&ora<t+7*86400000)||q.fascia!=='qual'+q.inizio.slice(0,10).replaceAll('-',''))throw Error(q.fascia);
        prima=ora;
        fasce++;
      }
    }
  }
  return {fasce,eventi:eventi.length,festivita:FESTE.length*2};
}
if(process.argv[1]&&import.meta.url===pathToFileURL(process.argv[1]).href)console.log(verifica());
