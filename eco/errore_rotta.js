const codici={
  400:'dati_non_validi',401:'accesso_richiesto',403:'accesso_negato',
  404:'non_trovato',405:'metodo_non_consentito',409:'conflitto',
  413:'richiesta_grande',429:'limite_raggiunto',503:'non_disponibile'
};
export function erroreRotta(status,headers={},req) {
  const risposta = Response.json({errore:codici[status]??'errore_interno'},{
    status,headers:{...headers,'cache-control':'no-store','referrer-policy':'no-referrer'}
  });
  return req?.method === "HEAD" ? new Response(null,{status,headers:risposta.headers}) : risposta;
}
