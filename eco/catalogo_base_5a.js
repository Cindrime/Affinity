import indice from '../apps/gioco/assets/dati/versioni_cataloghi.json' with {type:'json'};

const testo=s=>typeof s==='string' && s.trim().length>0;
const lista=a=>Array.isArray(a) && a.length>0;

function coerente(d){
  if(!lista(d.enigmi) || !Array.isArray(d.classicaExtra)) return false;
  const ids=new Set();
  for(const r of [...d.enigmi,...d.classicaExtra]){
    if(!testo(r?.id) || ids.has(r.id) || !testo(r.parola) ||
       !Array.isArray(r.forme) || !r.forme.every(testo) ||
       !lista(r.indizi) || r.indizi.length!==5 || !r.indizi.every(testo)) return false;
    ids.add(r.id);
  }
  const p=d.percorsi;
  const presenti=a=>lista(a) && a.every(id=>ids.has(id));
  if(!['solo','classica','classificata','weekend'].every(k=>presenti(p?.[k]))) return false;
  const gruppi=p.espansioni;
  return gruppi && typeof gruppi==='object' && !Array.isArray(gruppi) &&
    Object.keys(gruppi).length>0 && Object.values(gruppi).every(presenti);
}

export function leggiCatalogoBase(d,registro=indice,log=console.warn){
  const diretta=d!=null && Object.hasOwn(d,'version');
  const versione=diretta ? d.version : registro?.version===1 && registro.file?.['enigmi.json']?.version;
  if(versione===1 && (!Object.hasOwn(d??{},'versione') || d.versione===1) && d && coerente(d)){
    if(!diretta) log('enigmi.json senza version, uso versioni_cataloghi.json');
    return d;
  }
  log('enigmi.json incompatibile');
  return null;
}
