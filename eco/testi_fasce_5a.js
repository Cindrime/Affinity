const lingue=['it','en','es','fr','de','pt-BR'];

function terna(valori){
  if(!Array.isArray(valori) || valori.length!==3 ||
     !valori.every(v=>typeof v==='string' && v.trim().length>0)) return false;
  const [aperta,chiusa,attesa]=valori;
  return !/[{}]/.test(aperta+chiusa) && attesa.includes('{n}') &&
    !/[{}]/.test(attesa.replace('{n}',''));
}

export function leggiTestiFasce(d,avvisa=console.warn){
  if(d?.version===1 && typeof d.messaggi==='boolean' && d.testi &&
     Object.keys(d.testi).length===lingue.length &&
     lingue.every(l=>Object.hasOwn(d.testi,l) && terna(d.testi[l]))) return d;
  avvisa('stati_fasce.json incompatibile');
  return null;
}
