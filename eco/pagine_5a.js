export function pagina(url,corpo,defaultLimite) {
  const leggi=(k,base)=>{
    const x=url.searchParams.get(k)??corpo?.[k];
    if(x==null) return base;
    const n=Number(x);
    return ['number','string'].includes(typeof x) && /^\d+$/.test(String(x)) && Number.isSafeInteger(n)?n:NaN;
  };
  const inizio=leggi('inizio',0), limite=leggi('limite',defaultLimite);
  if(!(inizio>=0 && limite>0 && limite<=defaultLimite)) return null;
  return {inizio,limite};
}
