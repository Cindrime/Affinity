# Come provare Allusive in locale

## Web

Per provare il client web già compilato usa gli asset dello stesso commit.
Dalla radice del repository esegui questi comandi con Git, Node.js e Python 3:

```sh
revisione_web=$(git log -1 --format=%H -- gioco/main.dart.js)
cartella_web=$(mktemp -d)
git archive "$revisione_web" gioco sw.js apps/gioco/assets strumenti/web/prepara.mjs |
  tar -xf - -C "$cartella_web"
node "$cartella_web/strumenti/web/prepara.mjs" "$cartella_web/gioco"
python3 -m http.server 8765 --bind 127.0.0.1 --directory "$cartella_web"
```

Apri `http://127.0.0.1:8765/gioco/` ed entra come ospite per provare le
schermate. Questo avvio usa una cartella temporanea e non richiede una build.
Per verificare le funzioni dell’API in locale usa i test del Worker.

## Test del Worker

Dalla radice, con Node.js 24 e npm:

```sh
npm test
```

La suite usa storage e servizi simulati in memoria.

## Requisiti iOS

Servono macOS con Xcode e gli strumenti da riga di comando, Flutter, CocoaPods
e accesso alla dipendenza privata `aehtra_core` indicata nel
[pubspec](../apps/gioco/pubspec.yaml). Per un dispositivo fisico serve anche
la firma configurata per il progetto e le sue estensioni.
