# Sei lingue · controllo del 13 dicembre

Dal [punto di partenza](https://github.com/Cindrime/Affinity/commit/57ac9f2) alla [versione controllata](https://github.com/Cindrime/Affinity/commit/422f014) sono comparsi tutti e cinque i cataloghi. L’italiano è nel codice. Il file pt contiene il portoghese brasiliano.

Le 2.908 frasi attive hanno tutte le traduzioni e conservano i nomi dei campi tra graffe. Nessuna correzione certa. Le due istruzioni italiane per scrivere le avventure sono interne. Le parole comuni a più lingue, come «Arte e cultura» in portoghese, possono restare uguali.

Lingua | Testi brevi diventati lunghi | Esempio da provare sul telefono
---|---:|---
Inglese | 3 | Tournaments and leagues
Spagnolo | 0 | —
Portoghese brasiliano | 2 | Legumes e verduras
Francese | 5 | Conditions d’utilisation
Tedesco | 2 | UNENTSCHIEDEN

Il confronto delle lunghezze segnala un rischio. Per sapere se una scritta esce dal pulsante serve la prova su schermo. Sono escluse le frasi fuori dal sistema di traduzione dell’app.

Eseguire `python3 -B tool/lingue_5b.py` e `python3 -B tool/test_lingue_5b.py`. I 494 avvisi sulle parole richiedono lettura umana. Un catalogo mancante, una traduzione vuota o un campo perso bloccano il controllo.
