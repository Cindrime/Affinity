import 'aspetto_remoto.dart';
import 'lingua.dart';

/// Salvaserie (13/12/2026, proposta 3 del documento di crescita): la serie Daily non si perde
/// al primo giorno saltato senza che il giocatore lo sappia e possa rimediare.
///
/// Tutto si regola dal pannello admin (Modifica aspetto › Regole), senza build:
/// - `funzioni.salvaserie` (true): avviso nella Home e frase a fine Daily quando la serie è da salvare;
/// - `serie.oraAvviso` (17): da che ora (del telefono) l'avviso «gioca oggi» compare nella Home;
/// - `serie.minima` (2): sotto questa serie non si parla di salvarla (niente pressione ai nuovi);
/// - `serie.notifiche` (true): il promemoria serale dice a che punto è la serie.
///
/// Il giorno di grazia resta quello di sempre: ogni scudo copre un giorno saltato, e i giorni
/// saltati degli ultimi 30 si recuperano gratis dall'Archivio Daily (ricuciono la serie).
enum TipoSerie {
  /// Nessuna serie da difendere (nuovo giocatore o serie sotto la minima).
  nessuna,

  /// Daily di oggi già giocato.
  fatta,

  /// Ieri giocato: oggi la serie va avanti; senza scudi si spegne a mezzanotte.
  accesa,

  /// Saltato qualche giorno, ma gli scudi lo coprono: giocando oggi la serie prosegue.
  coperta,

  /// Saltati più giorni degli scudi: si salva recuperando i giorni dall'Archivio Daily.
  interrotta,
}

class StatoSerie {
  final TipoSerie tipo;

  /// La serie da difendere (quella dell'ultimo Daily giocato).
  final int serie;

  /// Giorni saltati tra l'ultimo Daily e oggi (oggi escluso).
  final int saltati;
  final int scudi;

  /// Giorni da recuperare dall'Archivio per ricucire la serie (solo se interrotta).
  final int daRecuperare;

  /// Vero se non giocando oggi la serie si spezza stanotte (accesa senza scudi, o coperta con scudi contati).
  final bool ultimaSera;

  const StatoSerie(this.tipo, {this.serie = 0, this.saltati = 0, this.scudi = 0, this.daRecuperare = 0, this.ultimaSera = false});

  static const _giorniArchivio = 30;

  /// Calcola lo stato della serie per il giorno [oggi] (aaaa-mm-gg, il giorno del server) a partire
  /// dai Daily giocati o recuperati ([giorni]: giorno → serie raggiunta quel giorno).
  static StatoSerie calcola({required Map<String, int> giorni, String? ultimaDaily, int serieDaily = 0, required int scudi, required String oggi, int minima = 2}) {
    final tutti = Map<String, int>.from(giorni);
    // chi giocava già prima dell'archivio: il suo ultimo Daily vale con la serie che aveva
    if (ultimaDaily != null && serieDaily > 0) tutti.putIfAbsent(ultimaDaily, () => serieDaily);
    if (tutti.containsKey(oggi)) return StatoSerie(TipoSerie.fatta, serie: tutti[oggi]!, scudi: scudi);
    String? prima;
    for (final k in tutti.keys) {
      if (k.compareTo(oggi) < 0 && (prima == null || k.compareTo(prima) > 0)) prima = k;
    }
    if (prima == null) return StatoSerie(TipoSerie.nessuna, scudi: scudi);
    final serie = tutti[prima]!;
    if (serie < minima) return StatoSerie(TipoSerie.nessuna, serie: serie, scudi: scudi);
    final saltati = _giorniTra(prima, oggi) - 1;
    if (saltati <= 0) return StatoSerie(TipoSerie.accesa, serie: serie, scudi: scudi, ultimaSera: scudi == 0);
    if (saltati <= scudi) return StatoSerie(TipoSerie.coperta, serie: serie, saltati: saltati, scudi: scudi, ultimaSera: saltati == scudi);
    // oltre l'archivio (30 giorni) non c'è più nulla da recuperare
    if (_giorniTra(prima, oggi) > _giorniArchivio) return StatoSerie(TipoSerie.nessuna, serie: serie, scudi: scudi);
    // gli scudi coprono i giorni più vecchi, gli altri si recuperano dall'archivio
    return StatoSerie(TipoSerie.interrotta, serie: serie, saltati: saltati, scudi: scudi, daRecuperare: saltati - scudi);
  }

  static int _giorniTra(String a, String b) =>
      DateTime.parse('${b}T12:00:00Z').difference(DateTime.parse('${a}T12:00:00Z')).inHours ~/ 24;

  /// Giorno (aaaa-mm-gg) [n] giorni dopo [g].
  static String piuGiorni(String g, int n) {
    final d = DateTime.parse('${g}T12:00:00Z').add(Duration(days: n));
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  /// Va mostrato l'avviso nella Home adesso? [ora] è l'ora del telefono (0-23).
  bool avvisoHome(int ora) => switch (tipo) {
        TipoSerie.accesa => ora >= SerieDaily.oraAvviso,
        TipoSerie.coperta || TipoSerie.interrotta => true,
        _ => false,
      };

  /// Titolo e testo dell'avviso nella Home (6 lingue con tr).
  (String, String) get avviso => switch (tipo) {
        TipoSerie.accesa when ultimaSera => (
            tr('Serie di {serie} giorni', {'serie': serie}),
            tr('Si spegne a mezzanotte: basta il Daily di oggi per portarla a {dopo}.', {'dopo': serie + 1})),
        TipoSerie.accesa => (
            tr('Serie di {serie} giorni', {'serie': serie}),
            tr('Il Daily di oggi la porta a {dopo}. Tocca per giocare.', {'dopo': serie + 1})),
        TipoSerie.coperta => (
            tr('Uno scudo protegge la tua serie'),
            tr('Serie di {serie} giorni ancora accesa: gioca il Daily di oggi per portarla a {dopo}.', {'serie': serie, 'dopo': serie + 1})),
        TipoSerie.interrotta => (
            tr('Salva la tua serie di {serie} giorni', {'serie': serie}),
            daRecuperare == 1
                ? tr('Hai saltato un giorno: recuperalo gratis dall’Archivio Daily e la serie riprende.')
                : tr('Hai saltato {n} giorni: recuperali gratis dall’Archivio Daily e la serie riprende.', {'n': daRecuperare})),
        _ => ('', ''),
      };
}

/// Regole del salvaserie dal server (pannello admin), con i valori dell'app se mancano.
abstract final class SerieDaily {
  static bool get acceso => AspettoRemoto.funzione('salvaserie');
  static int get oraAvviso => AspettoRemoto.regola<int>('serie.oraAvviso', 17);
  static int get minima => AspettoRemoto.regola<int>('serie.minima', 2);
  static bool get notificheConSerie => AspettoRemoto.regola<bool>('serie.notifiche', true);

  /// Testo del promemoria serale per il giorno [giorno], immaginando che il giocatore non apra
  /// il gioco prima di allora (così il testo resta vero anche se salta qualche giorno).
  static String testoNotifica({required Map<String, int> giorni, String? ultimaDaily, int serieDaily = 0, required int scudi, required String giorno}) {
    final generico = tr('Il Daily di oggi ti aspetta: una parola nuova scelta da Surrexi.');
    if (!acceso || !notificheConSerie) return generico;
    final s = StatoSerie.calcola(giorni: giorni, ultimaDaily: ultimaDaily, serieDaily: serieDaily, scudi: scudi, oggi: giorno, minima: minima);
    return switch (s.tipo) {
      TipoSerie.accesa when s.ultimaSera => tr('La tua serie di {serie} giorni si spegne a mezzanotte: basta il Daily di oggi.', {'serie': s.serie}),
      TipoSerie.accesa => tr('Il Daily di oggi porta la tua serie a {dopo} giorni.', {'dopo': s.serie + 1}),
      TipoSerie.coperta when s.ultimaSera => tr('Gli scudi hanno salvato la tua serie di {serie} giorni, ma stasera è l’ultima occasione: gioca il Daily.', {'serie': s.serie}),
      TipoSerie.coperta => tr('Uno scudo protegge la tua serie di {serie} giorni: gioca il Daily di oggi.', {'serie': s.serie}),
      TipoSerie.interrotta => tr('La tua serie di {serie} giorni si è fermata, ma puoi ancora salvarla dall’Archivio Daily.', {'serie': s.serie}),
      _ => generico,
    };
  }
}
