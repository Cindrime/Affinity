# Mira scrive gli enigmi di Allusive (prova)

Ramo di prova: nessuna modifica al gioco pubblicato né al server.

## Come funziona
1. `prepara_schede.py` costruisce una «scheda» per ogni parola usando solo dati di gioco con licenza permessa:
   - categoria e sottocategoria da `categorie.json` (classificazione fatta a mano da Andrei);
   - 2–4 frasi d'esempio dai pezzi `neural/affinity-tatoeba.N.json` con fonte Tatoeba (CC BY 2.0 FR), UD MarkIT (CC BY 4.0), OpenAssistant (Apache-2.0), frasi originali, testi di pubblico dominio.
   - **Non** usa `knowledge.*.json`, `diz/`, sinonimi, vettori (CC BY-SA) né `relazioni.json` (troppo rumoroso).
2. `genera_enigmi.py` manda ogni scheda a Mira (Qwen, Apache 2.0) e fa quattro passaggi:
   scrittura → revisione → prova del giocatore (Mira prova a indovinare con i soli primi due indizi; se ci riesce, li rende più vaghi) → controlli automatici (parola o radice, lettere straniere, caratteri non latini, etichette vietate, lunghezza, acrostico).
3. Il risultato (`out.json`) contiene enigma, correzioni della revisora, tentativi del giocatore e problemi trovati.

## Uso (sul pod di Mira)
```
python3 prepara_schede.py RADICE_REPO schede.json parola1 parola2 ...
python3 genera_enigmi.py schede.json out.json
```
`MIRA_URL` (predefinito: llama-server locale del pod) e `MIRA_TOKEN` permettono di puntare a un altro indirizzo.

Gli enigmi prodotti vanno comunque approvati dall'admin prima di entrare nel gioco.
