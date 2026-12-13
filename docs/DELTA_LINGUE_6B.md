# Testi da 422f014 a f94b6e3

Italiano come chiave in apps/gioco/assets/lingue. Per ogni catalogo di 3.135 voci, confronto delle coppie chiave e valore aggiunte o modificate e dei segnaposto tra graffe.

| Lingua | Coppie cambiate | Segnaposto discordanti | Rischi brevi |
|---|---:|---:|---:|
|en|129|0|0|
|es|129|0|0|
|fr|129|0|0|
|pt|132|0|0|
|de|129|0|2|

Per le chiavi fino a 24 caratteri con crescita superiore al 40% e di almeno cinque caratteri, controllare “Completa una storia” → “Schließe eine Geschichte ab” e “Dammi una lettera” → “Gib mir einen Buchstaben”. La lunghezza non dimostra un taglio.

Da apps/gioco, `python3 tool/lingue/controlla.py` riconosce 3.030 chiavi attive su 3.031 per lingua. In lib/schermate/lega.dart:51 viene tradotto il valore della divisione, con Bronzo presente in tutti i cataloghi. Non aggiungere l’espressione Dart come testo. Nessuna correzione certa nel delta.
