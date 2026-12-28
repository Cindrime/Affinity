# Detective · verifica della deduzione e delle piste

Revisione del ramo `codex/allusive-collezione-3d` dopo `cb005ce1`. Il documento contiene dettagli delle soluzioni ed è destinato alla redazione. Nessuna consultazione del catalogo privato in produzione.

## Una scorciatoia eliminata

Nei cinque episodi del Corvo il primo sospettato dell'elenco editoriale è sempre il colpevole. In 28 capitoli su 30 la prima prova è utile. Il gioco mostrava questi elenchi nello stesso ordine del documento. Era quindi possibile risolvere la parte dell’accusa scegliendo sempre il primo nome.

In Flutter, all'apertura di una nuova indagine si estrae ora l'ordine dei sospettati e delle prove di ciascun capitolo senza leggere la soluzione. Le prove restano nel proprio capitolo. Il segnalibro conserva le posizioni, comprese quelle delle spiegazioni nei misteri. L'ordine resta coerente tra lettura, tavolo, accusa, ripresa e bilancio. Le note, i fili, i riferimenti alle deduzioni del Corvo e la valutazione restano ancorati agli indici del testo originale. Un vecchio segnalibro conserva il suo ordine. Una lista di posizioni corrotta torna all'ordine editoriale per la sola lista interessata.

| Verifica sul Corvo | Ordine editoriale | Nuove aperture |
| --- | ---: | ---: |
| Colpevole in prima posizione | 1.000 su 1.000 | 249 su 1.000 |
| Prima prova utile | 5.600 su 6.000 | 3.196 su 6.000 |

Simulazione della funzione usata dall'app, con 200 estrazioni per episodio e generatore Dart inizializzato a 53. Il dato precedente ripete lo stesso ordine fisso per i cinque episodi. Queste frequenze misurano il vantaggio della posizione. Non misurano quante persone risolvono il caso.

## Copertura delle fonti

- `eco/saghe/` contiene cinque episodi e due misteri in sei lingue.
- `docs/revisioni-detective/casi-11-16.json` contiene sei casi in sei lingue, con lo stesso contenuto versionato della copia per l’importazione. Non si presume che questi testi siano già attivi.
- `contenuti/casi-lingue.json` contiene cinque versioni inglesi precedenti degli stessi casi 12–16. Vengono controllate separatamente perché alcuni elementi narrativi sono diversi.
- In totale sono 13 storie distinte, 83 schede tra lingue e versioni, 404 capitoli e 1.239 prove. I controlli caricano le schede con il lettore dell'app accettando le parole nascoste per isolare la logica narrativa. Verificano che nessun capitolo sparisca, che ci siano piste utili e fuorvianti, che il responsabile sia selezionabile, che le alternative siano distinte dalla soluzione e che i gruppi di traduzioni conservino nomi, posizione della spiegazione vera e classificazione delle prove.
- A parte, cinque fascicoli di *Testimone bugiardo* in sei lingue. La suite dedicata controlla nomi, soluzioni e percorso di gioco.

## Lettura editoriale

Ho confrontato le prove positive e le piste scartate delle tredici versioni italiane con alternative e ricostruzioni. Ho considerato come riscontri anche i dettagli che smentiscono un alibi. Una pista falsa può riferire un fatto accaduto dal quale si è tratta una conclusione sbagliata. Per i casi a sospettati chiusi il confronto si limita alle persone in elenco.

| Storia | Riscontro prima della decisione | Pista da ridimensionare |
| --- | --- | --- |
| La caduta del Corvo | Chiave non restituita, porta secondaria e orari degli altri tre | Il registro dei badge copre solo un accesso. |
| Il Corvo non muore mai | Riparazione già terminata e difetto di stampa comune | La firma disegnata non identifica chi porta la foto. |
| Le confessioni del Corvo | Badge delle 14:29, progetto delle 14:34 e alibi degli altri | Il pagamento del parcheggio non coincide necessariamente con l'uscita. |
| Il Corvo senza volto | Apertura alle 8:12, tracce sulla coperta e lettera | La vicina si assenta nella finestra decisiva. |
| L'ultimo volo del Corvo | Scala unica, registrazione e invito per le 9:15 | Il cappotto in sala non prova la presenza del proprietario. |
| La ricetta firmata due volte | Gesto documentato nel 2004 e copie datate, sigilli integri | La visita avviene dopo la consegna. |
| La voce delle 18:12 | Filmato continuo, file previsto e arresto a quattro secondi | Il riconoscimento del timbro da parte della folla è smentito dal filmato. |
| L'ultima asta dell'alba | Ricevuta 47, codice A-19 e custodia del pacco chiuso | Lo scontrino delle 05:00 non copre il fatto precedente. |
| Il codice sparito nel temporale | Chiave, orari degli altri e nota sul danno a pagina 112 | Il cuneo rende insufficiente il registro elettronico. |
| La collana del secondo atto | Tempi di percorrenza, registri e ritrovamento nel cappotto | Il disegno del tecnico riguarda i riflessi sul palco. |
| La cassetta del rifugio | Chiave del congelatore, ammaccatura e promemoria | La firma di inizio turno non dimostra una presenza continua. |
| Notte sul binario due | Chiave prestata, orario del passaggio e deposito del beauty case | Il catenaccio all'allarme non copre l'intero intervallo. |
| Il buio del faro | Accesso dalla cisterna, firme e pagine parzialmente bruciate | La richiesta sulla luce riguarda la settimana successiva. |

Nei cinque verbali, le contraddizioni si risolvono rispettivamente correggendo l'ora di cinque minuti, riconoscendo il cremisi, distinguendo pietra e legno, sottraendo la tara e orientando la pianta. Le cinque versioni inglesi di ripiego usano anche dettagli rivelati solo dal grande indizio, tra cui il congelatore o l'accesso dalla cisterna. Sono state tenute separate dalle revisioni più recenti.

**Limiti.** Nei primi tre episodi del Corvo si possono ricostruire occasione e responsabilità, ma i termini precisi dell'offerta economica o del contratto emergono nell'epilogo. Il gioco chiede ora quale movente sembri più plausibile, nelle sei lingue. Non sono stati aggiunti fatti, né alterati esiti e ricompense. I controlli strutturali non dimostrano l'equivalenza semantica di ogni traduzione, né l'unicità della ricostruzione fuori dalle alternative proposte. I casi generati sul momento e quelli presenti soltanto sul server non sono inclusi.

## Riproduzione

Dalla cartella `apps/gioco` con le dipendenze disponibili:

```sh
flutter test --no-pub test/ordine_detective_test.dart test/flusso_detective_test.dart test/tavolo_indagini_test.dart test/verdetto_detective_test.dart test/testimone_bugiardo_test.dart
```

La prova completa della libreria sceglie in base al contenuto della scheda e controlla che il grande indizio si sblocchi. Il test del tavolo forza un ordine diverso da quello editoriale e riapre il segnalibro per verificare il collegamento.
