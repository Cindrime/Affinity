import indice from './formati_contenuti_5a.json' with {type:'json'};

const testo=v=>typeof v==='string' && v.trim().length>0;
const testi=v=>Array.isArray(v) && v.length>0 && v.every(testo);
const cinque=v=>testi(v) && v.length===5;
const versione=(registro,nome)=>registro?.version===1 && registro.file?.[nome]?.version===1;

// Il passaggio editoriale di dicembre ha un solo marcatore per l'intero lotto.
const ids=new Set([25,60,120,166,170,174,176,181,184,209,210,247,260,266,270,272,277,285,295,
  297,298,300,302,327,328,340,352,353,355,356,379,385,386,396,439,535,568,599,600].map(n=>'aehtra-'+n));
const destinazioni=new Set(['duplicato','revisione','torneo-party','classica',
  'Il taccuino delle prove','La città invisibile','Orizzonti in movimento']);

export function leggiRevisione(d,registro=indice,log=console.warn){
  const mancanti=new Set(ids);
  if(versione(registro,'revisione_catalogo.json') && Array.isArray(d) && d.length===ids.size &&
     d.every(r=>mancanti.delete(r?.id) && testo(r.parola) && cinque(r.originali) &&
       destinazioni.has(r.destinazione) &&
       (!['duplicato','revisione'].includes(r.destinazione) || testo(r.motivo)) &&
       (!Object.hasOwn(r,'indizi') || cinque(r.indizi)) &&
       (!Object.hasOwn(r,'forme') || testi(r.forme))) && !mancanti.size) return d;
  log('revisione_catalogo.json incompatibile');
  return null;
}

export function leggiLessico(d,registro=indice,log=console.warn){
  if(versione(registro,'lessico_rivali.json') && d && typeof d==='object' && !Array.isArray(d)){
    const parole=Object.keys(d);
    if(parole.length && parole.every(k=>testo(k) && testo(d[k]))) return d;
  }
  log('lessico_rivali.json incompatibile');
  return {};
}
