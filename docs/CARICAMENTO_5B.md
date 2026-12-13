# Caricamento locale dei dati

32 JSON importati esplicitamente da worker.js e moduli JavaScript di eco. Esclusi gli ambiti fuori incarico. Primi dieci per byte. Mediana di cinque processi Node 24 nuovi per file, dalla lettura alla fine della decodifica JSON. La cache del sistema operativo può restare calda. I tempi non comprendono rete, avvio del processo o risposta del server.

|File|Byte|Millisecondi|
|---|---:|---:|
|[apps/gioco/assets/dati/enigmi_lingue.json](../apps/gioco/assets/dati/enigmi_lingue.json)|1221262|16.661|
|[eco/lessico_rivali.json](../eco/lessico_rivali.json)|596464|2.552|
|[apps/gioco/assets/dati/relazioni.json](../apps/gioco/assets/dati/relazioni.json)|325819|6.863|
|[eco/saghe/eredita-del-corvo.json](../eco/saghe/eredita-del-corvo.json)|239170|0.711|
|[apps/gioco/assets/dati/enigmi.json](../apps/gioco/assets/dati/enigmi.json)|155688|0.705|
|[eco/saghe/misteri-dicembre.json](../eco/saghe/misteri-dicembre.json)|82152|0.333|
|[eco/revisione_catalogo.json](../eco/revisione_catalogo.json)|30259|0.164|
|[apps/gioco/assets/dati/categorie.json](../apps/gioco/assets/dati/categorie.json)|28983|0.261|
|[eco/frase_giorno_5a.json](../eco/frase_giorno_5a.json)|17547|0.165|
|[eco/consigli_5a.json](../eco/consigli_5a.json)|11555|0.112|
