/// Indovinelli di Svela (dicembre 2026): ogni immagine ha un indovinello di tre righe,
/// dalla più vaga alla più chiara. La prima si vede subito, la seconda dopo 4 tentativi,
/// la terza dopo 8. Indovinare con righe ancora nascoste vale punti in più.
/// Per aggiungere un'immagine: la voce in `immaginiSvela` (avventura.dart) e qui l'indovinello.
const indovinelliSvela = <String, List<String>>{
  'arena': ['Sabbia sotto i piedi e mille occhi tutt\'intorno.', 'Qui un tempo lottavano i gladiatori.', 'A Verona ci si va anche per l\'opera.'],
  'castello': ['Ho torri, ma non sono una scacchiera.', 'Un fossato mi protegge e un ponte si alza.', 'Ci vivevano re e regine.'],
  'carte': ['Siamo un mazzo, ma non di fiori.', 'Cuori, picche, quadri e fiori.', 'Si mescolano prima di giocare a scopa.'],
  'passaporto': ['Piccolo libretto, grandi viaggi.', 'Me lo timbrano alle frontiere.', 'Senza di me non esci dall\'Europa.'],
  'orizzonte': ['Più ti avvicini, più mi allontano.', 'Lì il cielo sembra toccare il mare.', 'La linea in fondo al paesaggio.'],
  'alchimista': ['Cerco l\'oro dove non c\'è.', 'Alambicchi, fumi e polveri strane.', 'Voleva trasformare il piombo in oro.'],
  'astronoma': ['Lavoro di notte, con gli occhi all\'insù.', 'Il telescopio è il mio strumento.', 'Studia le stelle e i pianeti.'],
  'bibliotecaria': ['Custodisco storie che non ho scritto.', 'Chiedo silenzio e controllo le scadenze.', 'Presta i libri a chi li chiede.'],
  'cartografo': ['Disegno il mondo su un foglio.', 'Righello, bussola e confini.', 'Chi traccia le mappe.'],
  'drago': ['Ho le ali, ma non sono un uccello.', 'Custodisco tesori in una caverna.', 'Nelle fiabe sputo fuoco.'],
  'gufo': ['Vedo benissimo al buio.', 'Giro la testa quasi tutta intorno.', 'Uccello notturno che fa «uh uh».'],
  'monaco': ['Vivo in silenzio tra mura antiche.', 'Porto il saio e prego all\'alba.', 'Abita in un monastero.'],
  'pilota': ['Il mio ufficio è sopra le nuvole.', 'Ho una cabina e tanti passeggeri.', 'Guida aerei o auto da corsa.'],
  'robot': ['Non mangio, ma mi ricarico.', 'Ho circuiti al posto del cuore.', 'Macchina che si muove come una persona.'],
  'sirena': ['Canto, e i marinai si perdono.', 'Metà donna e metà pesce.', 'Suono anche sulle ambulanze.'],
  'volpe': ['Tutti dicono che sono furba.', 'Coda folta e pelo rossiccio.', 'Nella favola non arriva all\'uva.'],
  'viaggiatrice': ['La mia casa è una valigia.', 'Colleziono biglietti e timbri.', 'Donna sempre in giro per il mondo.'],
  'aurora': ['Arrivo prima del sole.', 'Ai poli danzo verde nel cielo.', 'La prima luce del mattino.'],
  'nebulosa': ['Sono una nuvola, ma non porto pioggia.', 'Qui nascono le stelle.', 'Nube di gas e polvere nello spazio.'],
  'galassia': ['Miliardi di luci in una spirale.', 'La nostra si chiama Via Lattea.', 'Enorme insieme di stelle.'],
  'ghiaccio': ['Sono acqua che ha preso freddo.', 'Ci si pattina sopra.', 'Lo metti nella bibita d\'estate.'],
  'sole': ['Senza di me sarebbe sempre notte.', 'Mi guardi solo con gli occhiali scuri.', 'La stella del nostro sistema.'],
  'coppa': ['Mi alza chi vince.', 'Ho due manici e brillo d\'argento.', 'Il trofeo dei campioni.'],
};

/// Tentativi dopo cui si svela ogni riga dell'indovinello (la prima subito).
const righeSvela = [0, 4, 8];

/// Righe dell'indovinello visibili dopo [tentativi].
int righeVisibili(int tentativi) => righeSvela.where((t) => tentativi >= t).length;

/// Punti in più se indovini con righe ancora nascoste: 10 per riga.
int bonusIndovinello(int tentativi) => 10 * (righeSvela.length - righeVisibili(tentativi));
