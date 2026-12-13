import {scrittureAttive} from './utenti.js';
import {guadagniAccesi} from './pubblicita.js';
import {ECO_VERSIONE} from './config.js';
export async function salute(req,st){
  if(!['GET','HEAD'].includes(req.method)) return new Response(null,{status:405});
  const stati={stato:'ok',version:1,versioneEconomia:ECO_VERSIONE,attivi:[]};
  try {
    if(await scrittureAttive(st)) stati.attivi.push('economia');
    if(await guadagniAccesi(st)) stati.attivi.push('guadagni');
  } catch { stati.stato='degradato'; stati.attivi=[]; }
  return new Response(req.method==='HEAD'?null:JSON.stringify(stati),{status:stati.stato==='ok'?200:503,
    headers:{'content-type':'application/json','cache-control':'no-store'}});
}
