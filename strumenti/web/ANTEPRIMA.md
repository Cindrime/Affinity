# Anteprima privata di Allusive

Il server di prova usa il client Flutter del ramo e la logica del Worker con archivio temporaneo in memoria. Scegli **Gioca subito** per entrare come ospite. Per provare le stanze usa **Party Mode → Ognuno dal suo telefono**. Per controllare più giocatori usa profili browser separati. Le normali schede nello stesso profilo condividono l'identità dell'ospite.

L'anteprima serve per verificare la grafica, il gioco locale e i duelli e le stanze degli ospiti. Registrazione, acquisti e servizi di produzione sono esclusi. Le stanze vengono cancellate al riavvio del processo. Non distribuire questo server come servizio pubblico.

## Avvio

Richiede Flutter stabile, Node 24, Python 3 e l'accesso alla dipendenza privata aehtra_core. Dalla radice del repository, in un ambiente isolato di sviluppo, eseguire

```sh
(cd apps/gioco && flutter pub get && flutter build web --release --no-wasm-dry-run --no-web-resources-cdn --base-href /gioco/)
python3 strumenti/web/esporta.py apps/gioco/build/web apps/gioco/build/anteprima/gioco
node strumenti/web/prepara.mjs apps/gioco/build/anteprima/gioco
cp sw.js icon-192.png icon-512.png apple-touch-icon.png apps/gioco/build/anteprima/
node --import ./test/registra.mjs strumenti/web/anteprima.mjs
```

Aprire http://localhost:3000/ nel browser. Il server ascolta su tutte le interfacce per consentire l'anteprima autenticata di Codex.

## Verifiche

- Entrare come ospite, risolvere la prima parola, controllare la Home e le tre modalità su telefono.
- In una stanza verificare che una soluzione non venga trascinata sul round successivo e che le finestre facoltative non interrompano la partita.
- Provare i due comandi seguenti dalla radice.

```sh
node --import ./test/registra.mjs --test test/duello_ospiti.test.mjs test/stanza*.test.mjs
(cd apps/gioco && flutter test test/barra_stanza_test.dart test/stanza_2v2_test.dart test/nuovo_home_test.dart test/build_686_test.dart)
```
