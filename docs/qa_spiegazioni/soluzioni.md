# Risposte e senso degli indizi

Le sei lingue condividono 827 ID. Le 4.962 versioni includono 12.607 voci nelle liste di risposte, comprese ripetizioni e flessioni. La prima forma determina la soluzione mostrata nella lingua di destinazione. L’elenco distingue divergenze di senso, lacune nelle forme dichiarate e adattamenti linguistici validi. Una forma assente dall’elenco può ancora essere riconosciuta tramite il dizionario. Le prove di partita controllano le forme presenti. Non dimostrano che ogni sinonimo mancante venga respinto.

**Esito del 25/12/2026.** Le proposte qui sotto sono state applicate, con due scelte diverse:

- `gen-eb9e239b99febd778dad` DE: la soluzione resta *Eislauf* e gli indizi 3 e 5 parlano solo di ghiaccio. Le risposte sui pattini a rotelle restano accettate.
- `enc-N083` DE: *Drache* resta accettato, perché è un modo comune di chiamare l’aquilone e non danneggia chi gioca.

In EN `enc-AFF-00109` era già allineato alla prima luce. *Sunrise*, *Sonnenaufgang* e *nascer do sol* restano accettati come varianti.

## Problemi riscontrati

| ID | Lingua | Evidenza e intervento suggerito |
|---|---|---|
| `aehtra-786` | IT | La lista contiene *archeologhi* e omette **archeologi**. Il dizionario locale `plurali.json` conferma la grafia corretta. `Sasd.formeEsatte` esclude le schede `aehtra-` dall’aggiunta automatica dei plurali. Sostituire la forma nella lista. |
| `aehtra-786` | PT | La prima risposta è *arqueóloga*. Il secondo indizio usa il pronome maschile «Há quem **o** imagine…». La lista ammette entrambi i generi. Una formulazione come «Há quem imagine essa pessoa de chapéu e com um pincel entre as ruínas» mantiene entrambe le letture. |
| `gen-eb9e239b99febd778dad` | DE | La prima risposta *Eislauf* designa il pattinaggio su ghiaccio. Gli indizi 3 e 5 includono asfalto e ruote, come nelle altre lingue. La spiegazione 5 stessa distingue i due sport. La lista ammette già entrambi. Usare una soluzione generale o esplicitamente doppia per il risultato mostrato. |
| `enc-AFF-00109` | DE, EN, ES, PT | La definizione oscilla tra la prima luce e il momento in cui il disco solare appare. In DE la prima risposta è *Morgendämmerung*, ma l’indizio 5 descrive il *Sonnenaufgang* e la spiegazione precisa «Der Sonnenaufgang beendet die Morgendämmerung». In EN è ammesso *sunrise* anche se la spiegazione 5 dice «Dawn begins before sunrise». ES e PT fanno coincidere l’indizio 5 con la comparsa del Sole, mentre IT e FR partono dal primo chiarore. Allineare gli indizi sulla prima luce e distinguere l’evento successivo nelle varianti ammesse. |
| `aehtra-869` | FR | Fra le risposte per la dogana è presente *douanière*, che come sostantivo indica l’addetta. L’indizio 3 «Mes agents peuvent inspecter un colis scellé» identifica il servizio. Mantenere *douane* e *douanes*. |
| `enc-N083` | DE | Per l’aquilone, oltre a *Drachen* e *Flugdrachen*, è ammesso *Drache*. In tedesco standard *der Drache* è il drago, già soluzione di `aehtra-817`. Conservare le due forme che identificano il giocattolo. |
| `aehtra-796` | FR | *Lunette* indica lo strumento che contiene la lente. La spiegazione 2 dice appunto «Les téléphones et les lunettes astronomiques en contiennent». L’indizio 5 si riferisce alla superficie levigata della lente. Eliminare *lunette* come risposta esatta. |
| `gen-eeb469e722cd3d6a32dd` | DE | La lista accetta *Ladekabel* per il caricabatterie. Il solo cavo non trasforma la tensione di rete, come richiede la spiegazione 2, né realizza la ricarica a induzione citata nell’indizio 5. Mantenere *Ladegerät* e *Netzteil*. |

Le liste presentano anche lacune verificabili nelle flessioni professionali. In IT `aehtra-777` include *giornalisti* e omette *giornaliste*. In ES `gen-7cab609bdf67f05184d4` include *profesor*, *profesora*, *profesores* e omette *profesoras*, presente invece in `aehtra-61`. In PT `aehtra-793` ammette solo *ferreiro* e *ferreiros* benché gli indizi non specifichino il genere. Aggiungere *ferreira* e *ferreiras* renderebbe la scheda coerente con le varianti dei mestieri analoghi.

## Adattamenti riusciti

- ES distingue *el cometa* celeste (`gen-5dbb0b6925bd0ebf1bd4`) e *la cometa* giocattolo (`enc-N083`) tramite articoli, aggettivi e contesto. Analogamente, *sueño* vale sia sogno (`aehtra-860`) sia sonno (`enc-AFF-00104`).
- In DE *der See* per il lago (`aehtra-154`) e *die See* come alternativa a *Meer* per il mare (`aehtra-372`) sono entrambi corretti. Acqua interna e sale sulla pelle eliminano l’ambiguità.
- In EN *plane* indica l’aereo (`gen-7db8843fa8cb8d0d2ed8`) oppure la pialla (`aehtra-535`). Le ali e i trucioli distinguono le due letture.
- Per `aehtra-721` EN e DE sostituiscono il quesito sul femminile di *pazzo* con espressioni idiomatiche che portano a *crazy* e *verrückt*. Per `aehtra-801` PT usa correttamente *relojoeira* nella spiegazione 3 e accetta anche *relojoeiro*.
- In FR *pomme* per il cespo (`aehtra-702`) ha il senso orticolo di foglie raccolte in un cuore compatto. In PT *voto* per l’augurio (`aehtra-353`) ricorre in espressioni quali *votos de felicidade*. Gli indizi e le spiegazioni sostengono entrambi gli usi.
