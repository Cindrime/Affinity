/// Contenuti della modalità Party: temi della Telepatia, eventi del Caos, carte di After Dark,
/// battute della conduttrice (Surrexi). Tutto sul telefono, niente rete.
library;

/// Temi per la Telepatia: ognuno scrive di nascosto la prima parola che gli viene in mente.
const temiTelepatia = [
  'La prima cosa che ti viene in mente pensando all\'estate',
  'Un oggetto che trovi in cucina',
  'Qualcosa che fa paura ai bambini',
  'Una cosa che porti sempre con te',
  'Il rumore più fastidioso',
  'Qualcosa di freddo',
  'Una parola che ti ricorda il Natale',
  'Un animale che vive nel mare',
  'La cosa più bella di una domenica',
  'Un colore che ti mette di buon umore',
  'Qualcosa che si rompe facilmente',
  'Un posto dove andresti in vacanza',
  'Qualcosa che si trova in un ospedale',
  'Il primo cibo che ti viene in mente',
  'Una cosa che si fa al mattino appena svegli',
  'Qualcosa che brilla',
  'Uno sport',
  'Qualcosa che c\'è in ogni scuola',
  'Una parola legata alla pioggia',
  'Qualcosa che si regala a un compleanno',
  'Un mestiere',
  'Qualcosa che ha le ruote',
  'Una parola legata alla notte',
  'Un oggetto del bagno',
  'Qualcosa di dolce',
  'Una cosa che si trova in montagna',
  'Un frutto',
  'Qualcosa che vola',
  'Una parola legata alla musica',
  'Qualcosa che fa ridere',
  'Un mezzo di trasporto',
  'Un oggetto che si usa in spiaggia',
  'Qualcosa di rotondo',
  'Una parola legata all\'amicizia',
  'Qualcosa che si trova in un castello',
  'Un elettrodomestico',
  'Qualcosa che profuma',
  'Una parola legata all\'inverno',
  'Qualcosa che si fa in discoteca',
  'Un supereroe dovrebbe avere…',
];

/// Eventi del Caos totale: uno a sorpresa a ogni turno.
enum EventoCaos { nessuno, doppio, tempoDimezzato, invertito, jackpot, scudo, cambioEnigma, sfida, soglia, ruba, rimonta }

const descrizioneCaos = {
  EventoCaos.nessuno: ('Calma apparente', 'Nessun evento: turno normale.'),
  EventoCaos.doppio: ('Punti doppi!', 'Questo turno vale il doppio.'),
  EventoCaos.tempoDimezzato: ('Tempo dimezzato', 'Hai metà del tempo per rispondere.'),
  EventoCaos.invertito: ('Giro invertito', 'Da adesso l\'ordine dei turni va al contrario.'),
  EventoCaos.jackpot: ('Jackpot', 'Dal 70% in su ottieni 150 punti extra.'),
  EventoCaos.scudo: ('Scudo', 'Ricevi uno scudo: la prossima penalità non ti tocca.'),
  EventoCaos.cambioEnigma: ('Cambio enigma!', 'Surrexi cambia la parola segreta. Si riparte.'),
  EventoCaos.sfida: ('Sfida diretta', 'Tu contro il primo in classifica: chi fa di più prende +50.'),
  EventoCaos.soglia: ('Soglia alta', 'Sotto il 50% questo turno non vale niente.'),
  EventoCaos.ruba: ('Ladro di punti', 'Dal 60% in su rubi 30 punti a chi è in testa, se non sei tu.'),
  EventoCaos.rimonta: ('Rimonta', 'Se sei ultimo, questo turno vale il triplo.'),
};

/// Battute della conduttrice: presentano i round e animano la serata.
const presentazioni = {
  'classic': ('Classic Party', 'Una parola segreta, tutti a caccia. Si risponde a turno e ogni risposta vale punti: più è vicina, più vale.'),
  'telepatia': ('Telepatia', 'Vi do un tema. Ognuno scrive di nascosto la prima parola che gli viene in mente. Vediamo quanto pensate uguale.'),
  'bomba': ('Bomba', 'La bomba passa di mano solo con una risposta abbastanza vicina. La soglia sale. Quando esplode… peggio per chi la tiene.'),
  'impostore': ('Impostore', 'Tutti conoscono la parola tranne uno. Ognuno dice un\'associazione, poi votate chi sta fingendo.'),
  'caos': ('Caos totale', 'Le regole cambiano a ogni turno. Nessuno è al sicuro, nemmeno chi è in testa.'),
  'finale': ('Gran finale', 'Ultimo round! Punti doppi, 200 punti extra a chi raggiunge per primo almeno il 75% e altri 300 a chi trova la parola.'),
};
