# Come provare Allusive in locale

## Web

Il repository contiene già i file web in `gioco/`. Dalla radice avvia
un server statico con Python 3, poi apri `http://127.0.0.1:8765/gioco/`.

```sh
python3 -m http.server 8765 --bind 127.0.0.1
```

Questo serve il client già presente nel checkout. Il server statico serve
i file e gli asset, mentre le funzioni online dipendono dall’API configurata
nel client. Per verificare l’API in locale usa i test del Worker.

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
