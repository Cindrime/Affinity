# Segnaposto nelle traduzioni

La [prova sulle occorrenze](../test/occorrenze_segnaposto_5a.test.mjs) completa la [verifica dei nomi nella #297](https://github.com/Cindrime/Affinity/pull/297). La frase italiana è la chiave. Una traduzione può spostare un segnaposto. Se lo ripete, il controllo richiede una verifica.

| Frase italiana | Lingua | Risultato |
|---|---|---|
| `Bearer {token}` | Inglese, spagnolo, francese, tedesco, portoghese brasiliano | Valore vuoto in tutte e cinque. È una vecchia intestazione tecnica. Verificare se la chiave serve ancora. |
| Preso! {nome} era l'impostore. Ora può salvarsi indovinando la parola. | [Tedesco](../apps/gioco/assets/lingue/de.json#L1347) | Il nome compare due volte invece di una. La seconda occorrenza può essere una scelta linguistica. |

I sei scostamenti documentati sono ammessi dal test. Correggerli non richiede di aggiornare il test. Nuove differenze fanno fallire la prova.
