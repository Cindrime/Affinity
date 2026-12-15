# Negozio

Permette di vedere il saldo, confrontare gli oggetti e usare quelli già ottenuti.

## Cosa vede chi gioca

Un oggetto bloccato mostra il prezzo. Se mancano monete, il giocatore vede quante ne servono. Per un oggetto già suo può scegliere «Usa». Allusive Plus ha una conferma separata.

## Server e impostazioni

L’acquisto di Plus con monete passa da `/api/acc/plus-acquista`. Il saldo viene aggiornato dalla risposta. La semplice anteprima di un oggetto non richiede questa operazione.

La regola `guadagni` e lo stato `plusDisponibile` determinano quali sezioni compaiono. Il comando per guardare un video richiede `videoDisponibile`. Per gli abbonamenti conta anche `soldiPronti`.

## Una proposta

Nella conferma mostrare anche il saldo previsto dopo la spesa.
