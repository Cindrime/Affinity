# Enigmi nuovi: più vari e più giusti (dicembre 2026)

Regole approvate da Andrei per i prossimi enigmi di Allusive, l'elenco di parole da cui partire
e un controllo automatico in più. Valgono per tutti: catalogo rivisto (PR #13), produzione di Mira
(ramo `prova/mira-enigmi`), enigmi proposti dai giocatori.

## Catalogo per Mira

[15.000 concetti in sei lingue](CONCETTI.md) con primo lotto consultabile, copertura e istruzioni di esportazione offline.
La produzione li prende da sola in ordine dal lotto 1 (`strumenti/mira/concetti.py`, interruttore «Concetti pronti per Mira»).
Per contare quelli liberi: `python3 strumenti/mira/concetti.py`.

## File
- `regole.md`: le regole, con esempi.
- `elenco_sorgente.txt` → `parole_nuove.json` (`python3 crea_elenco.py`): 179 parole nuove in 6 lingue,
  con categoria, difficoltà stimata, temi della settimana ed etichetta. Nessuna è già nel catalogo.
- `controlla_extra.py`: controlla etichetta, spiegazioni, giochi di parole e varietà dell'insieme.
  Si usa insieme a `strumenti/revisione_enigmi/controlla.py`.
- `esempio.json`: un enigma con indizi giocosi. Ha solo italiano e inglese, quindi il controllo
  segnala apposta che mancano le altre 4 lingue di un internazionale.

## Numeri dell'elenco
179 parole: 34 facili, 95 normali, 42 difficili, 8 esperte (28% difficili). 168 internazionali e 11 locali
(3 italiane, 1 inglese, 2 spagnole, 2 portoghesi, 1 francese, 2 tedesche). Le categorie più presenti sono
concetti, mestieri, emozioni e luoghi; gli oggetti di casa sono solo 2.
Oggi il catalogo ha l'8% di enigmi difficili: con queste parole si sale verso il 20%, e la difficoltà vera
la decidono poi i dati dei giocatori.
