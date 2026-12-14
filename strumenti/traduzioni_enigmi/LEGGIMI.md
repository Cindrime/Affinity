# Traduzioni degli enigmi approvati solo in italiano (14/12/2026)

Richiesta di Andrei: «come solo 36 enigmi tradotti? bisogna inserirne di più». Il 14/12 sul server c'erano 293 enigmi
approvati: 36 in tutte e 6 le lingue (Mira v2/v3) e 257 vecchi enigmi di Aethra **solo in italiano** (nessuna lingua).
Il catalogo dell'app (390 enigmi) era già tutto in 6 lingue. Scelta di Andrei: codice subito, traduzioni sulla B300 a fine
addestramento, con vLLM.

## Regola unica per tutto l'archivio
1. Mira sceglie la soluzione in ogni lingua (nome comune, singolare, pt = Brasile) e le forme accettate; la soluzione deve
   essere nel vocabolario del gioco di quella lingua (`data/motore/<l>/vocabolario.txt`).
2. Mira rende gli indizi italiani (prompt RESA degli enigmi v2: stesso ordine e contenuto).
3. Controlli per lingua: automatici (`controlli_auto`), revisora madrelingua (`equivalenza`: equivalente all'italiano,
   errori, genere che tradisce) e giocatore che non conosce la soluzione (dopo l'indizio 1 non tra i primi 3, dopo il 5 primo).
4. Un indizio con problemi lo corregge Mira (solo quello), al massimo 3 giri; poi la lingua non passa e va in «fallite»
   con il motivo: l'enigma resta in italiano, non si scarta niente.
5. Le lingue che passano entrano nell'enigma già approvato, che **resta approvato** (`eco/traduzioni_enigmi.js`).

## Server (già nel Worker)
- `GET /api/enigmi-da-tradurre?k=…` e `POST /api/enigmi-lingue?k=…` (token admin o del pod): elenco e invio.
- Senza token: file in `strumenti/mira_import/traduzioni/<nome>.json` + nome in `indice.json` («traduzioni»): il Worker li
  importa da solo ogni 15 minuti, una volta per file (stato `mimp:traduzioni/<nome>`, registro azioni «Mira»).
- Interruttore «Traduzioni di Mira degli enigmi approvati» (Impostazioni › Interruttori, sezione Contenuti), acceso.
- Pagina admin web `/api/admin/traduzioni?k=…`: numeri per lingua, ultime traduzioni con «✕» per togliere una lingua,
  lingue non riuscite con il motivo. Una lingua tolta non si rifà da sola.

## Sul pod (B300, SOLO a fine addestramento e col via del thread dell'addestramento)
```
curl -fsSL -o avvia_b300.sh https://raw.githubusercontent.com/Cindrime/Affinity/main/strumenti/traduzioni_enigmi/avvia_b300.sh
nohup bash avvia_b300.sh 48 128 > /dev/null 2>&1 &
```
Log in `/workspace/traduzioni_enigmi/log.txt`, avanzamento in `traduzioni.txt` e `coppie.txt`, alla fine `FINE` e
`uscita/` (traduzioni.json, vicine_traduzioni.jsonl.xz, registro.jsonl.xz, genera_traduzioni.jsonl.xz, MD5).
Riprendibile: rilanciando, ogni fase riparte da dove era arrivata.

## Al rientro dei file (qui, non sul pod)
1. `filtro_rientro.py uscita/traduzioni.json filtrate.json` (parole italiane rimaste negli indizi → lingua non passa), poi `filtrate.json` → `strumenti/mira_import/traduzioni/<data>.json` + nome in `indice.json`, PR, unione, deploy:
   entro 15 minuti le lingue sono nel server (controllo: pagina admin Traduzioni degli enigmi).
2. Affinità: `server_con_traduzioni.py server_enigmi.json traduzioni.json server_tradotti.json`, poi `applica.mjs` come il
   14/12 con `--server server_tradotti.json` e `--triage vicine_finale_tutte,vicine_ext_tutte,vicine_traduzioni`
   (comando completo in `strumenti/traduzioni_enigmi/rigenera_affinita.sh`), PR, unione, deploy, workflow «Controlla affinità».
3. Copia di tutti i file grezzi nella cartella privata del progetto (allusive-affinita-mira/traduzioni/) con md5.
