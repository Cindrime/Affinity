# Cosa verificano le prove

La [mappa dei 33 file della prima verifica](TEST_6B.csv) collega ogni file ai casi dichiarati nel codice. Le prove generate in un ciclo possono apparire come una sola voce. Per i risultati conta il riepilogo di Node.

## Dieci controlli prioritari ancora aperti

1. Verificare il passaggio dal settimo al primo premio durante un cambio di ora, dopo le [prove sui primi tre giorni](../test/verifica_ora_5b.test.mjs).
2. Verificare che un backup incompleto sia segnalato prima del ripristino.
3. Simulare una scrittura interrotta a metà del ripristino.
4. Controllare che il ripristino di un solo account conservi tutti i suoi movimenti e nessuno di altri utenti.
5. Verificare gli XP vicino al limite degli interi rappresentabili senza perdita di precisione.
6. Inviare in contemporanea lo stesso risultato da due sessioni e confrontare saldo e conteggi.
7. Definire e provare una scadenza per i link di sfida, se prevista.
8. Scollegare la rete durante il cambio di versione dell’archivio sul telefono.
9. Cambiare lingua dopo aver programmato un promemoria e controllare il testo ricevuto.
10. Cambiare fuso durante un viaggio e ricontrollare il silenzio notturno sul telefono.

## Guide da aggiornare

- Il [contratto tornei](ECOSISTEMA_ECONOMIA_E_TORNEI.md#L199) indica il circuito annuale come assente. [Il server](../eco/utenti.js#L472) restituisce già il campo e [un test](../test/eco.test.mjs#L1585) lo legge.
- Il [vecchio conteggio](TEST_SERVER.md#L3) descrive 30 file sul suo commit. La prima verifica ne contava 33. Evitare di presentare il numero storico come risultato corrente.
- La [mappa](MAPPA_SERVER.md#L15) non elenca il [riepilogo dell’imbuto](../eco/imbuto.js#L151) né i [clic di sfida](../worker.js#L6354). La [nuova guida](https://github.com/Cindrime/Affinity/pull/234) distingue questi percorsi dalle funzioni ancora in bozza.

## Nuovo giocatore nelle sei lingue

La [prova con sei profili nuovi](../test/primo_accesso_6b.test.mjs) usa una pagina del diario già tradotta e controlla titolo e testo ricevuti, lingua della classifica e titolo della sfida. Nessuno scambio di lingua nei casi provati. Se manca il testo richiesto, il [diario torna all’italiano](../eco/diario_lingue.js#L138). Il controllo non copre ogni messaggio di errore del server.
