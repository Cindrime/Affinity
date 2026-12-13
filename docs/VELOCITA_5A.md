# Dieci rotte da ricontrollare

Su 21 letture locali la [Daily](../worker.js#L1706) richiede più tempo. Qui manca un enigma pronto, quindi il server cerca un contenuto disponibile. Prima di investire, ripetere la prova anche con la coda piena.

Misura con [ambiente in memoria](../test/ambiente.mjs#L47), Node 24, un account fittizio, nessuna rete. Tre giri di riscaldamento e 30 giri a turno per rotta, incluse lettura e conversione della risposta. Tutte le risposte hanno stato 200. Altri test locali in corso. Il campione non misura il traffico reale o le operazioni di scrittura.

| Percorso | Mediana ms | 95° percentile ms | Proposta da provare |
|---|---:|---:|---|
| /api/daily | 58,952 | 169,946 | Riutilizzare per pochi secondi il risultato di una ricerca vuota |
| /api/acc/io | 5,072 | 11,235 | Separare il salvataggio pesante dal profilo |
| /api/acc/espansioni | 4,554 | 8,502 | Riutilizzare il catalogo comune, tenere separati gli acquisti |
| /api/acc/club | 4,115 | 9,906 | Leggere prima il riepilogo |
| /api/acc/tornei | 4,055 | 9,819 | Riutilizzare la lista attivi per le dirette |
| /api/acc/duello-inviti | 3,336 | 6,714 | Eliminare gli inviti scaduti in anticipo |
| /api/acc/prodotti | 3,277 | 7,432 | Separare descrizioni e disponibilità personali |
| /api/acc/lega | 3,083 | 6,234 | Preparare la graduatoria per gruppo |
| /api/acc/economia | 3,060 | 8,072 | Leggere il saldo una volta per richiesta |
| /api/acc/classifica | 3,010 | 10,799 | Preparare una graduatoria breve |

Le altre letture sono archivio Daily, enigma della settimana e, sotto /api/acc/, premio-circuito, proposte, amici, sfide, pubblicita-stato, regali, inviti, collezione-mondiale e attivita-amici. Per il 95° percentile si prende il 29° tempo ordinato su 30.
