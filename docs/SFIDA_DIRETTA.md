# Sfida di un amico

1. [Fine partita](../apps/gioco/lib/schermate/fine.dart#L26) condivide un link con il codice dell'enigma.
2. [Il server](../worker.js#L6365) mostra la [pagina tradotta](../eco/imbuto.js#L264). Il tasto dell'app apre affinity://enigma/codice e quello web aggiunge e al gioco nel browser.
3. [Avvio](../apps/gioco/lib/main.dart#L118) prepara Home o Benvenuto. Se manca la preferenza affinity-intro, prima mostra [La prima parola](../apps/gioco/lib/schermate/intro.dart#L12). Chi la termina oggi riceve il premio tutorial previsto.
4. Solo in seguito [Home](../apps/gioco/lib/schermate/home.dart#L421) ascolta i link. [Controlla il catalogo libero](../apps/gioco/lib/schermate/home.dart#L125) e apre la partita condivisa.

## Proposta disattivata

Account → Sfida diretta. La nuova app può chiedere /e/CODICE?formato=json&avvio=1&ospite=1. La [regola](../eco/sfida_diretta.js#L19) restituisce saltaIntroduzione per un primo avvio dichiarato dall'app, senza sessione, con codice noto. Il client verifica localmente che l'enigma sia libero e mai giocato. La lingua segue il visitatore.

I vecchi link sono permanenti e privi di firma. Il parametro facoltativo scade indica millisecondi UTC e limita il suggerimento di apertura. Non è un controllo di accesso. Nessun premio dipende dalla risposta. Se la rete manca, l'app mantiene il percorso normale. La pagina HTML ordinaria resta invariata.
