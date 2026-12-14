# Letture delle rotte pubbliche

Il [test](../test/letture_pubbliche_coda.test.mjs) usa un ambiente nuovo per ogni percorso, quattro enigmi di prova e due richieste GET di seguito. Somma le chiamate a `get` e `list` dei due archivi in memoria, anche in transazione. Una richiesta a più chiavi conta una volta. Non misura la latenza, le letture degli asset o le singole righe fatturate.

La selezione usa i 24 [contratti pubblici](CONTRATTI_PUBBLICI_5A.md) e tre GET pubbliche da [Copertura](COPERTURA_ROTTE_5B.md) per configurazione account, lezioni e archivio affinità. L’elenco storico include anche rotte amministrative, scritture e funzioni fuori incarico. Le risorse esterne sono simulate. Il manifesto dell’archivio è sintetico, per le altre risorse resta il comportamento di ripiego dell’ambiente di test.

## Sforamenti rilevati il 14 dicembre 2026

| Percorso | Prima richiesta | Seconda richiesta |
|---|---:|---:|
| `/api/daily` | 7 | 6 |
| `/api/enigmi` | 6 | 6 |
| `/api/categorie` | 5 | 5 |
| `/api/difficolta` | 5 | 3 |
| `/api/eventi` | 4 | 2 |

Il limite di tre resta da raggiungere su queste cinque rotte. Il test segnala ogni superamento e fallisce se una misura peggiora rispetto alla tabella o se una delle altre ventidue rotte supera tre. Dopo ogni ottimizzazione ridurre il tetto nel test e togliere le eccezioni rientrate nel limite.

La GET settimanale scende da 4 a 3 letture senza candidati e ne usa 2 se la scelta esiste già. Quando deve scegliere fra proposte valide legge anche i voti e verifica gli usi precedenti a gruppi di 128. Con 129 candidati servono 6 letture, escluso l’eventuale accredito all’autore.
