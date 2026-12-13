import {perId} from './interruttori.js';

// Elenco chiuso dei cataloghi di base del pannello. Mai includere le chiavi
// di configurazione salvate dagli amministratori o i dati dei giocatori.
const nomi=['promemoria-ospite','traguardi-posta','consigli-caricamento','limite-amici',
  'limite-club','stato-profilo','reazioni-sfide','annuncio-giorno','caso-settimana',
  'bonus-orario','categorie-pareri','novita-app','allarme-errori'];

export function esportaCataloghi(ora, registro=perId) {
  const headers={'cache-control':'no-store'};
  const cataloghi={};
  for(const nome of nomi) {
    const dati=registro.get(nome)?.base;
    if(dati?.version!==1) return Response.json({errore:'catalogo_non_disponibile',nome},{status:503,headers});
    cataloghi[nome]=dati;
  }
  return Response.json({version:1,data:new Date(ora).toISOString(),cataloghi},
    {headers:{...headers,'content-disposition':'attachment; filename="cataloghi.json"'}});
}
