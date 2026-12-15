// node tool/interruttori_6b.mjs > interruttori.json
import * as registro from '../eco/interruttori.js';
import {readFileSync,readdirSync} from 'node:fs';
import {pathToFileURL} from 'node:url';
import {INTERRUTTORI, SEZIONI} from '../eco/interruttori.js';
import {PREDEFINITE} from '../eco/pubblicita.js';

const leggi=p=>readFileSync(new URL('../'+p,import.meta.url),'utf8');
export function elenco(){
  const dati=new Map();
  function aggiungi(nome,valore,dove,file,ancora){
    const src=leggi(file), indice=src.indexOf(ancora);
    if(indice<0) throw Error('Rivedere '+nome+' in '+file);
    dati.set(nome,{nome,valore,dove,file,riga:src.slice(0,indice).split('\n').length});
  }
  for(const [k,v] of Object.entries(PREDEFINITE)) if(typeof v==='boolean')
    aggiungi(k,v,'Admin > Guadagni e pubblicità','eco/pubblicita.js',k+': '+v);
  const lib='apps/gioco/lib/';
  const defaultFunzione=leggi(lib+'servizi/aspetto_remoto.dart').match(/bool funzione\(String nome, \{bool ripiego = (true|false)/);
  if(!defaultFunzione) throw Error('Controllare il valore iniziale delle funzioni');
  for(const f of readdirSync(new URL('../'+lib,import.meta.url),{recursive:true}).sort()){
    if(!f.endsWith('.dart')) continue;
    for(const m of leggi(lib+f).matchAll(/AspettoRemoto\.funzione\(['"]([^'"]+)['"](?:,\s*ripiego:\s*(true|false))?\)/g))
      aggiungi('funzioni.'+m[1],(m[2]??defaultFunzione[1])==='true','Admin > Aspetto > Regole',lib+f,m[0]);
  }
  const diario=registro.INTERRUTTORI.find(x=>x.id==='diario-giovedi');
  const sezioneDiario=registro.SEZIONI.find(x=>x.id===diario?.sezione);
  if(!sezioneDiario || typeof diario?.predefinito!=='boolean') throw Error('Rivedere diario-giovedi');
  aggiungi(diario.id,diario.predefinito,
    'Admin > Impostazioni > Interruttori > '+sezioneDiario.nome+' > '+diario.nome,
    'eco/interruttori.js','id: "'+diario.id+'"');
  aggiungi('scritture',false,'Admin > Economia','eco/utenti.js','scritture: false');
  for(const k of ['attivi','sandbox']) aggiungi('pagamenti.'+k,false,'Admin > Pagamenti','eco/pagamenti.js','attivi: false, sandbox: false');
  for(const k of ['chat','plus']) aggiungi('SURREXI.'+k,'spenta','Admin > SURREXI','eco/utenti.js','? v : "spenta"');
  for(const k of ['pausaEnigmi','pausaCasi']) aggiungi(k,false,'Admin > Produzione','worker.js','st.get("'+k+'")) || { pausa: false');
  aggiungi('bozzeAutomatiche',false,'Admin > Espansioni','eco/raccolta.js','auto: !!');
  aggiungi('pubblicaDaSola',true,'Admin > Espansioni','eco/raccolta.js','cfg.pubblicaDaSola !== false');
  aggiungi('avvisoSerale',false,'Impostazioni del giocatore',lib+'servizi/notifiche.dart','getBool(_chiaveSerale) ?? false');
  aggiungi('App Store',true,'Admin web > Link di sfida','eco/imbuto.js','export const APP_STORE_PREDEFINITO');
  for(const id of ['premi-stagione','ritorno-push','import-json']){
    const voce=INTERRUTTORI.find(x=>x.id===id);
    const sezione=SEZIONI.find(x=>x.id===voce?.sezione);
    if(!sezione || typeof voce?.predefinito!=='boolean') throw Error('Rivedere '+id);
    aggiungi(id,voce.predefinito,'Admin > Impostazioni > Interruttori > '+sezione.nome+' > '+voce.nome,
      'eco/interruttori.js','id: "'+id+'"');
  }
  return {versione:1,interruttori:[...dati.values()]};
}
if(process.argv[1] && import.meta.url===pathToFileURL(process.argv[1]).href)
  console.log(JSON.stringify(elenco(),null,2));
