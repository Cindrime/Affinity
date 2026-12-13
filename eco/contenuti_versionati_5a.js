import indice from './formati_contenuti_5a.json' with {type:'json'};

const mappa = v => v !== null && typeof v==='object' && !Array.isArray(v);
const testi = a => Array.isArray(a) && a.every(t => typeof t==='string' && t.trim());
const valido = d => mappa(d) && (Object.hasOwn(d,'version') ? d.version : d.versione)===1 &&
  (!Object.hasOwn(d,'versione') || d.versione===1);

export function categorieValide(d) {
  return valido(d) && mappa(d.tassonomia) && Object.values(d.tassonomia).every(testi) &&
    mappa(d.parole) && Object.values(d.parole).every(v=>testi(v) && v.length>0);
}

export function categorieCopertura(d,log=console.warn) {
  if (d?.version===1 && categorieValide(d)) return d;
  log('Categorie locali incompatibili');
  return {parole:{}};
}

export async function leggiContenuto(env,nome,log=console.warn,registro=indice) {
  // La lista storica dei casi non ammette proprietà aggiuntive nel JSON.
  try {
    const risposta=await env.ASSETS.fetch(new Request('https://x/contenuti/'+nome));
    if (risposta.ok) {
      const d=await risposta.json();
      if (nome==='categorie.json' && categorieValide(d)) return d;
      if (nome==='difficolta_analisi.json' && valido(d) && mappa(d.parole) &&
          Object.values(d.parole).every(v=>['easy','normal','hard'].includes(v?.livello))) return d.parole;
      if (nome==='casi-lingue.json') {
        const casi=Array.isArray(d)
          ? (registro?.version===1 && registro.file?.[nome]?.version===1 ? d : null)
          : (valido(d) ? d.casi : null);
        if (Array.isArray(casi) && casi.every(c=>testi([c?.originale,c?.lingua,c?.titolo]))) return casi;
      }
    }
  } catch {
    // Nessun dettaglio della risposta nei log.
  }
  log('Contenuto assente o incompatibile',nome);
  return null;
}
