# Controlli sui dati del server

Questa tabella aggiorna [l’inventario della bozza #265](https://github.com/Cindrime/Affinity/blob/afce81ada57c1e5399100e34fddc1e75d5c25540/docs/INDICE_JSON_5A.md) per la base `8c2c18f4`. Ai 490 file censiti si aggiunge un file di prova. Cinque cataloghi già elencati hanno ora un controllo al caricamento.

| File | Versione attesa | Se la versione manca o la struttura è incompatibile |
|---|---|---|
| `eco/badge_6a.json` | 1 | Nessuna soglia di sblocco |
| `eco/eventi_5a.json` | 1 | Calendario di base vuoto e spento |
| `eco/nuovi.json` | 1 | Nessun campo configurabile |
| `eco/sfida_diretta.json` | 1 | Sfida spenta per impostazione predefinita |
| `eco/temi_feste_lingue.json` | 1 | Il gioco riceve il nome già salvato per la festa |
| `apps/gioco/test/dati/interruttori_prova.json` | Dati di prova | Il server non legge questo file |

Il controllo avviene dopo la lettura del JSON. Un avviso indica il file senza riportarne il contenuto. Il pannello e il gioco condividono gli stessi valori di base per eventi e sfide. Le scelte già salvate restano in vigore.

Nel calendario il campo `version` deve coincidere con `versione`. Solo il secondo passa ai dati salvati. Le traduzioni delle feste sono ora raccolte sotto `lingue`.

[Prove sui cinque cataloghi](../test/regole_versionate_5a.test.mjs)
