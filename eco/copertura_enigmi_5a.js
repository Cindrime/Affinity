import {categorieCopertura} from './contenuti_versionati_5a.js';
import {enigmi,inLingua,LINGUE_GIOCO} from './percorsi.js';
import categorie from '../apps/gioco/assets/dati/categorie.json' with {type:'json'};
import {copertura_enigmi_5a as regola} from './cataloghi_lotti_5a.js';

const tassonomia = categorieCopertura(categorie);

function riga() {
  return {totale:0,lingue:Object.fromEntries(LINGUE_GIOCO.map(l=>[l==='pt'?'pt-BR':l,0]))};
}

export function copertura(elenco) {
  const totale = riga(), gruppi = new Map();
  const soglia = regola.sogliaPercentuale;
  for (const e of elenco) {
    const cat = e.categoria || tassonomia.parole[e.parola?.toLowerCase()]?.[0] || 'Senza categoria';
    if (!gruppi.has(cat)) gruppi.set(cat,riga());
    const gruppo = gruppi.get(cat);
    totale.totale++;
    gruppo.totale++;
    for (const l of LINGUE_GIOCO) {
      const v = inLingua(e,l);
      if (l !== 'it' && v === e) continue;
      if (!v.parola?.trim() || !Array.isArray(v.indizi) || v.indizi.filter(i=>typeof i==='string' && i.trim()).length<3) continue;
      const chiave = l==='pt'?'pt-BR':l;
      totale.lingue[chiave]++;
      gruppo.lingue[chiave]++;
    }
  }
  for (const r of [totale,...gruppi.values()])
    r.sottoSoglia = Object.keys(r.lingue).filter(l=>r.lingue[l]*100 < r.totale*soglia);
  return {...totale,sogliaPercentuale:soglia,categorie:Object.fromEntries(gruppi)};
}

export async function rapportoCopertura(rac) {
  const risposta = await rac.fetch(new Request('https://x/api/enigmi?approvati=1'));
  if (!risposta.ok) return new Response(null,{status:503});
  const dati = await risposta.json();
  const elenco = new Map(enigmi);
  for (const e of dati.enigmi) if (e.id && !elenco.has(e.id)) elenco.set(e.id,e);
  return Response.json(copertura(elenco.values()),{headers:{'cache-control':'no-store'}});
}
