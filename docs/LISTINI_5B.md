# Prezzi in monete

[Server](../eco/config.js#L260), [app](../apps/gioco/lib/schermate/negozio.dart#L290) e pulsanti alle righe 514–565. Nessuna differenza numerica fra i quattro prezzi verificati da entrambe le parti. I titoli si ottengono giocando e non compaiono in vendita (riga 231). Le cornici classiche usano il prezzo del catalogo. Per Studio il [listino](../apps/gioco/lib/servizi/premi.dart#L117) vale 300, 450, 600 e 900 per Comune, Non comune, Rara ed Epica. Le rarità superiori non hanno prezzo Studio. Il [controllo del movimento](../eco/utenti.js#L1260-L1268) confronta solo le voci presenti in PREZZI_AIUTI. Per le cornici manca un valore server indipendente da confrontare.

|Voce|App|Server|Verifica|
|---|---|---|---|
|3 gettoni|75|75|uguali|
|10 gettoni|200|200|uguali|
|scudo|120|120|uguali|
|esploratore|250|250|uguali|
|nessuna|0|—|[apps/gioco/lib/widget/avatar.dart:37](../apps/gioco/lib/widget/avatar.dart#L37)|
|aurora|300|—|[apps/gioco/lib/widget/avatar.dart:38](../apps/gioco/lib/widget/avatar.dart#L38)|
|brace|300|—|[apps/gioco/lib/widget/avatar.dart:39](../apps/gioco/lib/widget/avatar.dart#L39)|
|nebulosa|600|—|[apps/gioco/lib/widget/avatar.dart:40](../apps/gioco/lib/widget/avatar.dart#L40)|
|smeraldo|600|—|[apps/gioco/lib/widget/avatar.dart:41](../apps/gioco/lib/widget/avatar.dart#L41)|
|ghiaccio|600|—|[apps/gioco/lib/widget/avatar.dart:42](../apps/gioco/lib/widget/avatar.dart#L42)|
|sakura|600|—|[apps/gioco/lib/widget/avatar.dart:43](../apps/gioco/lib/widget/avatar.dart#L43)|
|lava|900|—|[apps/gioco/lib/widget/avatar.dart:44](../apps/gioco/lib/widget/avatar.dart#L44)|
|zaffiro|900|—|[apps/gioco/lib/widget/avatar.dart:45](../apps/gioco/lib/widget/avatar.dart#L45)|
|tempesta|900|—|[apps/gioco/lib/widget/avatar.dart:46](../apps/gioco/lib/widget/avatar.dart#L46)|
|stella|900|—|[apps/gioco/lib/widget/avatar.dart:47](../apps/gioco/lib/widget/avatar.dart#L47)|
|prisma|900|—|[apps/gioco/lib/widget/avatar.dart:48](../apps/gioco/lib/widget/avatar.dart#L48)|
|eclissi|1500|—|[apps/gioco/lib/widget/avatar.dart:49](../apps/gioco/lib/widget/avatar.dart#L49)|
|galassia|1600|—|[apps/gioco/lib/widget/avatar.dart:50](../apps/gioco/lib/widget/avatar.dart#L50)|
|cosmo|1800|—|[apps/gioco/lib/widget/avatar.dart:51](../apps/gioco/lib/widget/avatar.dart#L51)|
|corona|2000|—|[apps/gioco/lib/widget/avatar.dart:52](../apps/gioco/lib/widget/avatar.dart#L52)|
