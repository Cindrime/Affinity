# Frasi nuove nelle sei lingue

[Confronto delle 128 frasi](FRASI_6B.csv) · Italiano nel codice, inglese, spagnolo, francese, tedesco e portoghese brasiliano nei cataloghi. Confronto di ciascuna proposta con il suo punto di partenza.

- [#192](https://github.com/Cindrime/Affinity/pull/192) aggiunge 104 voci per titoli, premi e obiettivi. I cinque cataloghi le contengono tutte. Il portoghese usa due grafie europee. La [correzione](../tool/pt_BR_6b.patch) sostituisce «sinónimos» con «sinônimos» e «prémios» con «prêmios». È stata applicata e verificata su una copia locale del solo JSON. Il ramo originale resta intatto. Applicarla quando le chiavi della #192 saranno presenti.
- [#203](https://github.com/Cindrime/Affinity/pull/203) aggiunge 24 frasi nei cataloghi. Tutte tradotte. Fuori dai cataloghi restano in italiano il [titolo della scheda e nove descrizioni admin](https://github.com/Cindrime/Affinity/blob/9b736f2889ca01247073b28ada47e3a14d807372/apps/gioco/lib/schermate/admin_aspetto.dart#L676). Le [traduzioni proposte](ADMIN_FRASI_6B.csv) sono separate. Per collegarle occorre modificare l’app. Nella descrizione dei consigli va uniformato il nome SURREXI.
- Nei cataloghi nessun campo fra graffe perso o aggiunto. Daily è conservato. Il tono della #203 è diretto e colloquiale. Verificare il singolare quando il giocatore indovina al primo tentativo.
- In tedesco controllare «Completa una storia» e il pulsante «Dammi una lettera». Tra i testi italiani fino a 24 caratteri sono quelli cresciuti di oltre il 40% e di più di cinque caratteri. È una stima, senza prova visiva.

La correzione non risolve il conflitto fra i due rami. Prima di pubblicare conservare entrambe le serie di chiavi e ricontrollare tutti e cinque i file.
