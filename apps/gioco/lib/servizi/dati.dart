import 'coach.dart';
import 'mira_personale.dart';
import 'dart:async';
import 'listino.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb, ValueNotifier, defaultTargetPlatform, TargetPlatform;
import 'feedback_gioco.dart';
import 'archivio_affinita.dart';
import 'dart:math' as math;
import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'account.dart';
import 'dati_account.dart';
import 'acquisti.dart';
import 'acquisti_plus.dart';
import 'aehtra_gioco.dart';
import 'disponibilita_aethra.dart';
import 'categorie.dart';
import 'missioni.dart';
import 'pubblicita.dart';
import 'effetti.dart';
import 'qualita_vfx.dart';
import 'widget_home.dart';
import 'aspetto_remoto.dart';
import 'daily_ieri.dart';
import 'ricordo_stella.dart';
import 'ritmo_personale.dart';
import 'cornici_speciali.dart';
import 'notifiche.dart';
import 'serie.dart';
import 'stagioni.dart';
import 'missioni_stagione.dart';
import 'tema_festa.dart';
import '../tema.dart';
import '../widget/collezione.dart';
import 'lingua.dart';
import 'versione_catalogo.dart';
import 'voce.dart';
import 'indirizzo_server.dart';

/// Archivio sul telefono.
class ArchivioTelefono implements Archivio {
  final SharedPreferences _p;
  ArchivioTelefono(this._p);
  @override
  String? leggi(String chiave) => _p.getString(chiave);
  @override
  int? leggiInt(String chiave) => _p.getInt(chiave);
  @override
  Future<void> scrivi(String chiave, String valore) => _p.setString(chiave, valore);
  @override
  Future<void> scriviInt(String chiave, int valore) => _p.setInt(chiave, valore);
}

/// Risposta alle tre operazioni già inviate. Un valore nullo indica che
/// manca la ricevuta, non che l'importo accreditato sia zero.
typedef AccreditiPartita = ({int? partita, int? daily, int? livello, RicevutaEco? dettaglio});

/// Ricompensa di una partita.
class Ricompensa {
  final int esperienza, monete, bonusDaily, bonusLivello, scudiUsati;
  final Future<AccreditiPartita>? conferma;
  final Future<RicevutaEco?>? esitoServer;
  final bool nuovoLivello;

  /// Salvaserie: la serie (di almeno `serie.minima` giorni) che con questo Daily è ripartita da 1
  /// ma si può ancora ricucire dall'Archivio Daily (0 = niente da salvare).
  final int seriePersa;

  /// Giorni da recuperare dall'Archivio per ricucirla.
  final int daRecuperare;

  /// Quanto è cambiato il livello onesto con questa partita.
  final int deltaElo;

  /// Vero se con questa partita si è sbloccata una prova di grado.
  final bool provaSbloccata;
  const Ricompensa(
      {this.esperienza = 0, this.monete = 0, this.conferma, this.esitoServer,
      this.bonusDaily = 0,
      this.bonusLivello = 0,
      this.nuovoLivello = false,
      this.scudiUsati = 0,
      this.seriePersa = 0,
      this.daRecuperare = 0,
      this.deltaElo = 0,
      this.provaSbloccata = false});
  int get totale => monete + bonusDaily + bonusLivello;

  /// La quota recuperata appartiene a un altro giorno. Il video riguarda
  /// solo ciò che la partita e il bonus di oggi hanno davvero accreditato.
  int videoConfermato(AccreditiPartita? ricevuta) {
    if (ricevuta == null || ricevuta.partita == null || ricevuta.daily == null) return 0;
    final recupero = ricevuta.dettaglio?.recuperate ?? 0;
    return (ricevuta.partita! - recupero + ricevuta.daily!).clamp(0, 300);
  }

  /// Il video del Daily non raddoppia il passaggio di livello. La voce
  /// video-daily in eco/config.js accetta fino a 300 monete sul server.
  int premioVideoDaily({required bool saldoServer}) {
    final n = monete + bonusDaily;
    return saldoServer && n > 300 ? 300 : n;
  }
}

/// I progressi del giocatore: sul telefono e, per chi ha un account, anche sul server.
class Progressi {
  static const _k = 'affinity-progressi-v1';
  /// Tetto dei video con premio al giorno: lo decide il pannello admin «Pubblicità» (Gioco.pubblicita).
  static int videoAlGiorno = 6;
  static const maxScudi = 3;
  final SharedPreferences _p;
  Set<String> risolti = {};
  /// La stessa scrittura conserva premio e identificativo. Un arresto
  /// prima della conferma al server non deve far riscuotere due volte.
  Set<String> regaliRitirati = {};
  Map<String, RicordoStella> stelle = {};

  /// Gli ultimi enigmi giocati (risolti o no): per un po' non tornano, così le partite cambiano sempre.
  List<String> recenti = [];

  /// Idea 12: evento a tempo deciso dall'admin (monete o punti doppi).
  static int moltMonete = 1, moltPunti = 1;

  /// 👍 (1) o 👎 (-1) dato dal giocatore a ogni enigma: si vota una volta sola.
  Map<String, int> votiEnigmi = {};

  /// Idea 7: storico delle ultime 150 partite (parola, risolta, indizi, tentativi, secondi, modo, quando).
  List<Map<String, dynamic>> storico = [];
  void segnaGiocato(String id) {
    recenti
      ..remove(id)
      ..add(id);
    if (recenti.length > 60) recenti = recenti.sublist(recenti.length - 60);
  }
  int punti = 0, partite = 0, vittorie = 0, tentativiTotali = 0, indiziTotali = 0, perfetti = 0, risoltiConPoco = 0;

  /// Skin dell'orbe e sfondo scelti nel negozio.
  String skin = 'classico', sfondo = 'classico';
  String? ruotaGiorno, forziereGiorno, personale;
  Map<String, int> recordMini = {};
  /// Idea 27: stelle dei livelli dell'avventura (id enigma → 1..3).
  Map<String, int> avventura = {};
  /// Trofei già annunciati (null = mai controllato: alla prima volta si segnano tutti senza banner).
  Set<String>? trofeiVisti;
  /// Premi della collezione Studio già sbloccati: id → giorno dello sblocco (ms).
  Map<String, int>? premiStudio;
  /// Effetto di vittoria scelto (pacchetto Studio 4).
  String effetto = 'e1';
  /// Sfondo del riquadro del profilo (pacchetto Studio 4).
  String sfondoProfilo = 'sp01';
  /// Personalizzazioni Studio 6 scelte: categoria (aure, vittorie, ingressi, scie, sfere, temi) → id.
  Map<String, String> cosmetiche = {};
  int serieDaily = 0, recordSerie = 0;
  /// Archivio dei Daily (F3): giorno (aaaa-mm-gg) → serie raggiunta quel giorno, per gli ultimi 45 giorni.
  /// Ci sono sia i Daily giocati nel giorno giusto sia quelli recuperati dall'archivio.
  Map<String, int> giorniDaily = {};
  /// Il saldo: chi lo mostra (la testata delle pagine) lo ascolta, così non resta indietro.
  final saldo = ValueNotifier<int>(120);
  int get monete => saldo.value;
  set monete(int n) => saldo.value = n;
  String? ultimaDaily;
  String nome = tr('Giocatore');
  String cornice = 'nessuna';
  String titolo = '';
  String ritratto = 'avatar';
  int gettoni = 0, scudi = 0;
  Set<String> offerte = {};

  /// Per tema: [partite, vittorie, indizi usati] (per i punti deboli e la sfida di LOKI).
  Map<String, List<int>> perTema = {};

  /// Le ultime partite, per la memoria dei personaggi.
  List<Map<String, dynamic>> ricordi = [];

  /// Missioni del giorno, premio di accesso e parole da ripassare.
  Map<String, dynamic> missioni = {};
  String? accessoUltimo;
  int accessoSerie = 0;
  List<Map<String, dynamic>> ripasso = [];

  /// Idea 17: livello onesto, un numero di abilità reale come l'Elo degli scacchi (parte da 1000).
  double elo = 1000;
  int partiteElo = 0;

  /// Idea 18: grado raggiunto (indice in [gradi]); per salire si supera la prova di 3 enigmi.
  /// Si parte da Recluta (0): il primo grado non ha prova, la prima è quella per Apprendista.
  int gradoIndice = 0;
  String? provaRitento;

  /// Prova di grado iniziata e non ancora chiusa: per quale grado, quali enigmi e come sono andati.
  /// Così uscire dalla schermata non fa perdere gli enigmi già risolti né ne pesca di nuovi.
  Map<String, dynamic>? provaInCorso;

  /// Momento dell'ultimo salvataggio (ms): decide se vale la copia del telefono o quella dell'account.
  int aggiornato = 0;

  /// Stagione in corso: numero, punti del pass, livelli già ritirati; e l'archivio delle passate.
  int stagioneN = 0, stagionePS = 0;
  Set<int> stagioneRitirati = {};
  List<Map<String, dynamic>> archivioStagioni = [];

  /// Dati delle modalità migliorate (dicembre 2026): allenamento per tema, sessioni Lampo,
  /// forzieri e boss dell'Avventura, temi recenti di Infinito. Vedi servizi/modi.dart.
  Map<String, dynamic> modi = {};

  /// Sfida settimanale di LOKI.
  String? lokiSettimana, lokiEnigma;
  bool lokiFatta = false;
  Set<String> posseduti = {'nessuna'};
  List<String> ultime = [];
  String? giornoVideo;
  int videoOggi = 0;

  /// Chiamato dopo ogni salvataggio (per mandare i progressi all'account).
  void Function()? dopoSalvataggio;

  /// Economia sul server (dicembre 2026): ogni movimento di monete passa di qui; lo collega l'account,
  /// che lo manda al server solo quando l'economia è attiva (altrimenti resta tutto sul telefono come prima).
  Future<int?> Function(String voce, int monete, String? rif)? movimentoMonete;

  bool Function()? _usaSaldoServer;

  /// Un premio online rimane in coda finché Account riceve il nuovo saldo.
  /// Una stima non deve diventare spendibile, neppure durante un riavvio.
  Future<int?> riscuotiPremio(String voce, int n, {String? rif, required bool saldoServer}) =>
      _riscuoti(voce, Listino.premio(voce, n), rif, saldoServer);

  Future<void> guadagna(String voce, int n, {String? rif}) async {
    await _riscuoti(voce, Listino.premio(voce, n), rif, _usaSaldoServer?.call() == true,
        attendi: false);
  }

  Future<int?> riscuotiVideoDaily(int n, {required bool saldoServer}) =>
      riscuotiPremio('video-daily', n, saldoServer: saldoServer);

  // Il listino e il tetto della serie sono già stati applicati in Modi.
  Future<int?> riscuotiSerieClassica(int n, String rif, {required bool saldoServer}) =>
      _riscuoti('classica-serie', n, rif, saldoServer);

  Future<int?> _riscuoti(String voce, int n, String? rif, bool saldoServer, {bool attendi = true}) async {
    if (n <= 0) {
      // Un record o un premio ritirato si salva anche con listino a zero.
      await salva();
      return 0;
    }
    if (!saldoServer) monete += n;
    final ricevuta = movimentoMonete?.call(voce, n, rif);
    await salva();
    if (!saldoServer) return n;
    if (!attendi || ricevuta == null) return null;
    return ricevuta.then<int?>((n) => n).timeout(const Duration(milliseconds: 700), onTimeout: () => null);
  }

  Progressi(this._p) {
    try {
      applica(jsonDecode(_p.getString(_k) ?? '{}') as Map<String, dynamic>);
    } catch (_) {}
  }

  /// Solo per due copie dello stesso profilo (o per la migrazione ospite).
  /// Saldi e progressi seguono la copia scelta dall'account. Le scoperte
  /// invece si sommano per ID, senza ripagare la stessa vittoria.
  void ripristinaProfilo(Map<String, dynamic> j, {required bool usaCopia}) {
    // I due dispositivi possono aver migliorato record diversi offline.
    // Confrontiamo i massimi senza sommare partite, saldi o premi.
    final seconda = usaCopia ? toJson() : j;
    final Set<String> altri;
    final Map<String, RicordoStella> ricordi;
    if (usaCopia) {
      altri = risolti;
      ricordi = stelle;
      applica(j);
    } else {
      altri = {for (final x in j['risolti'] as List? ?? const []) x.toString()};
      ricordi = RicordoStella.carica(j, altri);
    }
    risolti.addAll(altri);
    int massimo(String k, int v) => seconda[k] is int && (seconda[k] as int) > v ? seconda[k] as int : v;
    punti = massimo('punti', punti);
    recordSerie = massimo('record', recordSerie);
    partite = massimo('partite', partite);
    vittorie = massimo('vittorie', vittorie);
    tentativiTotali = massimo('tentativi', tentativiTotali);
    indiziTotali = massimo('indizi', indiziTotali);
    perfetti = massimo('perfetti', perfetti);
    risoltiConPoco = massimo('risoltiConPoco', risoltiConPoco);
    void unisci(String k, Map<String,int> valori) {
      final salvati = seconda[k];
      if (salvati is! Map) return;
      for (final e in salvati.entries) {
        final id = e.key, v = e.value;
        if (id is String && v is int && v > (valori[id] ?? -1)) valori[id] = v;
      }
    }
    unisci('avventura', avventura);
    unisci('recordMini', recordMini);
    unisci('giorniDaily', giorniDaily);
    _unisciClassica(seconda['modi']);
    // Una partita arretrata può allungare la serie dello stesso giorno
    // senza avanzare la data. Il giorno successivo può invece ricominciare da 1.
    final data = seconda['ultimaDaily'];
    if (data is String && DateTime.tryParse(data) != null) {
      if (data.compareTo(ultimaDaily ?? '') > 0) {
        ultimaDaily = data;
        if (seconda['serie'] is int) serieDaily = seconda['serie'] as int;
      } else if (data == ultimaDaily) {
        serieDaily = massimo('serie', serieDaily);
      }
    }
    final accesso = seconda['accessoUltimo'];
    if (accesso is String && DateTime.tryParse(accesso) != null) {
      if (accesso.compareTo(accessoUltimo ?? '') > 0) {
        accessoUltimo = accesso;
        if (seconda['accessoSerie'] is int) accessoSerie = seconda['accessoSerie'] as int;
      } else if (accesso == accessoUltimo) {
        accessoSerie = massimo('accessoSerie', accessoSerie);
      }
    }
    for (final e in ricordi.entries) {
      stelle[e.key] = stelle[e.key]?.unisci(e.value) ?? e.value;
    }
  }

  /// Due dispositivi possono aver migliorato il record o raggiunto soglie
  /// diverse. Mantieni la serie corrente della copia scelta. I bonus qui
  /// sono solo riferimenti già impegnati: unirli non assegna monete.
  void _unisciClassica(Object? altriModi) {
    if (altriModi is! Map || altriModi['classica'] is! Map) return;
    final altra = altriModi['classica'] as Map;
    final corrente = modi['classica'];
    final c = corrente is Map ? Map<String, dynamic>.from(corrente) : <String, dynamic>{};
    final record = altra['record'];
    if (record is int && record > 0 && (c['record'] is! int || record > (c['record'] as int))) {
      c['record'] = record;
    }
    final data = altra['giornoBonus'];
    final giorno = c['giornoBonus'] is String ? c['giornoBonus'] as String : '';
    if (data is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(data) &&
        data.compareTo(giorno) >= 0 && altra['bonus'] is Map) {
      final soglie = <String, int>{};
      for (final m in [if (giorno == data) c['bonus'], altra['bonus']]) {
        if (m is! Map) continue;
        for (final e in m.entries) {
          final id = e.key, n = e.value;
          if (id is String && RegExp(r'^[1-9]\d{0,8}$').hasMatch(id) &&
              n is int && n > (soglie[id] ?? 0) && n <= 100) {
            soglie[id] = n;
          }
        }
      }
      if (soglie.isNotEmpty) {
        c['giornoBonus'] = data;
        c['bonus'] = soglie;
      }
    }
    if (c.isNotEmpty) modi['classica'] = c;
  }

  /// Carica i progressi da un JSON (dal telefono o dall'account).
  void applica(Map<String, dynamic> j) {
    risolti = {for (final x in j['risolti'] as List? ?? const []) x.toString()};
    final doni = j['regaliRitirati'];
    regaliRitirati = doni is List ? doni.whereType<String>().toSet() : {};
    stelle = RicordoStella.carica(j, risolti);
    recenti = [for (final x in j['recenti'] as List? ?? const []) x.toString()];
    storico = [for (final x in j['storico'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    votiEnigmi = {for (final e in (j['votiEnigmi'] as Map? ?? const {}).entries) e.key.toString(): (e.value as num).toInt()};
    punti = (j['punti'] ?? 0) as int;
    partite = (j['partite'] ?? 0) as int;
    vittorie = (j['vittorie'] ?? risolti.length) as int;
    tentativiTotali = (j['tentativi'] ?? 0) as int;
    indiziTotali = (j['indizi'] ?? 0) as int;
    perfetti = (j['perfetti'] ?? 0) as int;
    risoltiConPoco = (j['risoltiConPoco'] as num? ?? 0).toInt();
    skin = (j['skin'] as String?) ?? 'classico';
    ruotaGiorno = j['ruota'] as String?;
    forziereGiorno = j['forziere'] as String?;
    personale = j['personale'] as String?;
    avventura = {for (final e in ((j['avventura'] as Map?) ?? {}).entries) e.key.toString(): (e.value as num).toInt()};
    recordMini = {for (final e in ((j['recordMini'] as Map?) ?? {}).entries) e.key.toString(): (e.value as num).toInt()};
    trofeiVisti = j['trofeiVisti'] == null ? null : {...(j['trofeiVisti'] as List).cast<String>()};
    premiStudio = j['premiStudio'] == null ? null : {for (final e in (j['premiStudio'] as Map).entries) e.key.toString(): (e.value as num).toInt()};
    effetto = (j['effetto'] as String?) ?? 'e1';
    sfondoProfilo = (j['sfondoProfilo'] as String?) ?? 'sp01';
    cosmetiche = {for (final e in ((j['cosmetiche'] as Map?) ?? {}).entries) e.key.toString(): e.value.toString()};
    sfondo = (j['sfondo'] as String?) ?? 'classico';
    serieDaily = (j['serie'] ?? 0) as int;
    recordSerie = (j['record'] ?? 0) as int;
    monete = (j['monete'] ?? 120) as int;
    ultimaDaily = j['ultimaDaily'] as String?;
    giorniDaily = {for (final e in ((j['giorniDaily'] as Map?) ?? {}).entries) e.key.toString(): (e.value as num).toInt()};
    nome = (j['nome'] as String?) ?? tr('Giocatore');
    cornice = (j['cornice'] as String?) ?? 'nessuna';
    titolo = (j['titolo'] as String?) ?? '';
    ritratto = (j['ritratto'] as String?) ?? 'avatar';
    gettoni = (j['gettoni'] ?? 0) as int;
    scudi = (j['scudi'] ?? 0) as int;
    offerte = {for (final x in j['offerte'] as List? ?? const []) x.toString()};
    perTema = {
      for (final e in (j['perTema'] as Map? ?? const {}).entries)
        e.key.toString(): [for (final n in e.value as List) (n as num).toInt()]
    };
    ricordi = [for (final r in j['ricordi'] as List? ?? const []) Map<String, dynamic>.from(r as Map)];
    lokiSettimana = j['lokiSett'] as String?;
    lokiEnigma = j['lokiEnigma'] as String?;
    lokiFatta = j['lokiFatta'] == true;
    missioni = Map<String, dynamic>.from(j['missioni'] as Map? ?? const {});
    accessoUltimo = j['accessoUltimo'] as String?;
    accessoSerie = (j['accessoSerie'] ?? 0) as int;
    ripasso = [for (final r in j['ripasso'] as List? ?? const []) Map<String, dynamic>.from(r as Map)];
    posseduti = {'nessuna', for (final x in j['posseduti'] as List? ?? const []) x.toString()};
    ultime = [for (final x in j['ultime'] as List? ?? const []) x.toString()];
    giornoVideo = j['giornoVideo'] as String?;
    videoOggi = (j['videoOggi'] ?? 0) as int;
    elo = (j['elo'] as num? ?? 1000).toDouble();
    partiteElo = (j['partiteElo'] ?? 0) as int;
    // chi aveva già un grado dalla versione prima lo tiene: niente retrocessioni
    // -1 era il vecchio «nessun grado»: regalava una prova per Recluta, che è già il grado di partenza
    gradoIndice = ((j['gradoIndice'] ?? _gradoDalLivello) as int).clamp(0, gradi.length - 1);
    provaRitento = j['provaRitento'] as String?;
    provaInCorso = j['provaInCorso'] is Map ? Map<String, dynamic>.from(j['provaInCorso'] as Map) : null;
    aggiornato = (j['aggiornato'] as num? ?? 0).toInt();
    stagioneN = (j['stagioneN'] ?? 0) as int;
    stagionePS = (j['stagionePS'] ?? 0) as int;
    stagioneRitirati = {for (final x in j['stagioneRitirati'] as List? ?? const []) (x as num).toInt()};
    archivioStagioni = [for (final x in j['archivioStagioni'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    modi = j['modi'] is Map ? jsonDecode(jsonEncode(j['modi'])) as Map<String, dynamic> : {};
  }

  /// Livello: 400 punti per livello, come una scala lenta.
  static int livelloDi(int xp) => 1 + (xp ~/ 400).clamp(0, 98);
  static int premioLivello(int livello) => 5 + (livello % 10 == 0 ? 25 : 0);
  int get livello => livelloDi(punti);
  double get progressoLivello => (punti % 400) / 400;
  int get puntiAlProssimo => 400 - punti % 400;

  /// Gradi: la bravura ([prontoPerProva]) sblocca la prova, la prova fa salire di grado.
  /// Il numero di livello qui serve solo a chi aveva già un grado dalla versione prima ([_gradoDalLivello]).
  static List<(int, String)> get gradi => <(int, String)>[
    (1, tr('Recluta')), (3, tr('Apprendista')), (6, tr('Esploratore')), (10, tr('Cercatore')), (15, tr('Associatore')),
    (21, tr('Stratega')), (28, tr('Maestro')), (36, tr('Gran Maestro')), (46, tr('Mente Cosmica')), (60, tr('Leggenda')),
    (80, 'INFINITY'),
  ];
  int get _gradoDalLivello {
    var i = 0;
    for (var k = 0; k < gradi.length; k++) {
      if (livello >= gradi[k].$1) i = k;
    }
    return i;
  }

  String get grado => gradi[gradoIndice.clamp(0, gradi.length - 1)].$2;
  String? get prossimoGrado => gradoIndice + 1 < gradi.length ? gradi[gradoIndice + 1].$2 : null;

  /// La prova di grado si guadagna con la BRAVURA, non con quante partite si giocano.
  /// Misura: il livello onesto ([elo]), che sale solo vincendo enigmi più difficili del proprio livello
  /// e con pochi indizi, e scende perdendo quelli facili. Per tentare il grado k serve
  /// livello onesto ≥ [eloPerGrado]. Le partite valutate minime ([partitePerGrado] × k) servono
  /// solo perché il numero non sia frutto di fortuna: da sole non sbloccano niente.
  /// Regolabili dal server senza build: `gradi.elo` (lista per grado) e `gradi.partitePerGrado`.
  static const _eloGradi = [0, 1060, 1120, 1180, 1240, 1300, 1360, 1420, 1490, 1570, 1680];
  static int eloPerGrado(int k) {
    final remoto = AspettoRemoto.regola<List>('gradi.elo', const []);
    if (k < remoto.length && remoto[k] is num) return (remoto[k] as num).toInt();
    return _eloGradi[k.clamp(0, _eloGradi.length - 1)];
  }

  static int partiteMinimePerGrado(int k) => AspettoRemoto.regola<int>('gradi.partitePerGrado', 6).clamp(0, 100) * k;

  /// Livello onesto che serve per tentare la prova del prossimo grado (null al grado massimo).
  int? get eloProssimoGrado => gradoIndice + 1 < gradi.length ? eloPerGrado(gradoIndice + 1) : null;

  /// Partite valutate che mancano prima che il livello onesto conti per il prossimo grado.
  int get partiteMancantiProva =>
      gradoIndice + 1 < gradi.length ? (partiteMinimePerGrado(gradoIndice + 1) - partiteElo).clamp(0, 9999) : 0;

  /// Il giocatore è abbastanza bravo per il prossimo grado (manca solo, eventualmente, il giorno di attesa).
  bool get prontoPerProva =>
      gradoIndice + 1 < gradi.length && partiteMancantiProva == 0 && livelloOnesto >= eloPerGrado(gradoIndice + 1);

  /// La prova per il grado successivo si può tentare (bravura dimostrata e non in attesa dopo una prova fallita).
  /// Una prova iniziata resta disponibile fino alla fine, anche se nel frattempo il livello onesto cala.
  bool get provaDisponibile =>
      gradoIndice + 1 < gradi.length &&
      (provaInCorso?['grado'] == gradoIndice + 1 || prontoPerProva) &&
      (provaRitento == null || provaRitento!.compareTo(giorno(DateTime.now())) <= 0);

  /// Il livello onesto arrotondato, come si mostra.
  int get livelloOnesto => elo.round();

  /// Valore di difficoltà di un enigma sulla stessa scala del livello onesto.
  static double valoreDifficolta(String d) => switch (d) {
        'easy' => 850,
        'normal' => 1000,
        'hard' => 1150,
        'expert' => 1300,
        'legendary' => 1450,
        'mythic' => 1600,
        'impossible' => 1750,
        _ => 1000,
      };

  /// Aggiorna il livello onesto: vincere un enigma difficile con pochi indizi fa salire molto,
  /// perdere un enigma facile fa scendere. Restituisce la variazione.
  int aggiornaElo(Partita p, String difficolta) {
    final rd = valoreDifficolta(difficolta);
    final atteso = 1 / (1 + math.pow(10, (rd - elo) / 400));
    final risultato = !p.risolta ? 0.0 : (1 - .1 * (p.indiziUsati - 1) - (p.extraSvelati > 0 ? .15 : 0)).clamp(.45, 1.0);
    final k = partiteElo < 20 ? 40 : 24;
    final prima = elo;
    elo = (elo + k * (risultato - atteso)).clamp(400, 2600).toDouble();
    partiteElo++;
    return livelloOnesto - prima.round();
  }

  int get percentualeVittorie => partite == 0 ? 0 : (100 * vittorie / partite).round();
  double get mediaTentativi => vittorie == 0 ? 0 : tentativiTotali / vittorie;

  static String giorno(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  /// Giorno di calendario prima di [d] (non «[d] − 24 ore»: con il cambio d'ora sbaglierebbe giorno).
  static String ieri(DateTime d) => giorno(DateTime(d.year, d.month, d.day - 1));

  /// Giorni di calendario da [da] ad [a] (AAAA-MM-GG). Conta in UTC: tra due mezzanotti locali
  /// a cavallo del cambio d'ora ci sono 23 o 25 ore e `inDays` sbaglierebbe di uno.
  static int giorniTra(String da, String a) =>
      DateTime.parse('${a}T00:00:00Z').difference(DateTime.parse('${da}T00:00:00Z')).inDays;
  bool dailyFatta(DateTime oggi) => ultimaDaily == giorno(oggi);

  int get videoRimasti => giornoVideo == giorno(DateTime.now()) ? (videoAlGiorno - videoOggi).clamp(0, videoAlGiorno) : videoAlGiorno;

  Future<void> contaVideo() async {
    final oggi = giorno(DateTime.now());
    if (giornoVideo != oggi) {
      giornoVideo = oggi;
      videoOggi = 0;
    }
    videoOggi++;
    await salva();
  }

  Future<void> aggiungiMonete(int n, String voce, {String? rif}) => guadagna(voce, n, rif: rif);

  /// Usa un gettone indizio, se ne hai.
  Future<bool> usaGettone() async {
    if (gettoni <= 0) return false;
    gettoni--;
    await salva();
    return true;
  }

  Future<bool> Function(String, int)? _addebita;
  bool _spesaInCorso = false;

  String avvisoSpesa(int prezzo, {int? soglia}) {
    final mancanti = prezzo - monete;
    if (mancanti <= 0) return tr('Acquisto non riuscito. Riprova tra poco.');
    if (soglia != null) return tr('Ti servono {monete} monete in più, o arriva al livello {soglia}', {'monete': mancanti, 'soglia': soglia});
    return tr('Ti servono {monete} monete in più', {'monete': mancanti});
  }

  /// Spende monete se bastano (con l'economia attiva la spesa la conferma il server).
  Future<bool> spendi(int n, [String voce = 'varie']) async {
    if (n < 0 || monete < n || _spesaInCorso) return false;
    if (n > 0 && _usaSaldoServer?.call() == true) {
      _spesaInCorso = true;
      try {
        return await _addebita!(voce, n);
      } finally {
        _spesaInCorso = false;
      }
    }
    monete -= n;
    if (n > 0) movimentoMonete?.call('spesa:$voce', n, null);
    await salva();
    return true;
  }

  // Il secondo evento di chiusura condivide l'operazione, non solo il
  // premio. Una vera rivincita ha una nuova Partita e conta normalmente.
  final _registrazioni = Expando<Future<Ricompensa>>();

  Future<Ricompensa> registra(Partita p, {String? tema, String? difficolta, DateTime? oggiDaily,
      bool saldoServer = false, Future<int?>? accreditoPartita, Future<RicevutaEco?>? dettaglioPartita}) =>
      _registrazioni[p] ??= _registra(p, tema, difficolta, oggiDaily, saldoServer, accreditoPartita, dettaglioPartita);

  Future<Ricompensa> _registra(Partita p, String? tema, String? difficolta, DateTime? oggiDaily,
      bool saldoServer, Future<int?>? accreditoPartita, Future<RicevutaEco?>? dettaglioPartita) async {
    partite++;
    var scudiUsati = 0, seriePersa = 0, daRecuperare = 0;
    final provaPrima = provaDisponibile;
    final deltaElo = aggiornaElo(p, difficolta ?? p.enigma.difficolta);
    if (tema != null) {
      final x = perTema[tema] ?? [0, 0, 0];
      x[0]++;
      if (p.risolta) x[1]++;
      x[2] += p.indiziUsati;
      perTema[tema] = x;
    }
    // ripasso degli errori: le parole perse tornano dopo qualche giorno, quelle trovate escono
    ripasso.removeWhere((r) => r['id'] == p.enigma.id);
    if (!p.risolta && p.modo != Modo.daily) {
      ripasso = [...ripasso, {'id': p.enigma.id, 'giorno': giorno(DateTime.now())}].reversed.take(30).toList().reversed.toList();
    }
    ricordi = [
      {
        'parola': p.enigma.parola,
        'risolta': p.risolta,
        'tentativi': p.tentativi.length,
        'indizi': p.indiziUsati,
        'quando': giorno(DateTime.now()),
        if (p.tentativi.isNotEmpty) 'migliore': p.classifica.first.parola,
      },
      ...ricordi,
    ].take(12).toList();
    final livelloPrima = livello;
    var esperienza = 0, m = 0, daily = 0, bonusLiv = 0;
    if (p.risolta) {
      vittorie++;
      tentativiTotali += p.tentativi.length;
      indiziTotali += p.indiziUsati;
      if (p.tentativi.length == 1 && p.indiziUsati == 1) perfetti++;
      if (p.indiziUsati <= 2) risoltiConPoco++;
      if (!risolti.contains(p.enigma.id)) {
        // Online il saldo e gli XP arrivano dalla stessa ricevuta, anche
        // per una soluzione troppo rapida o già premiata su un altro device.
        if (!saldoServer) {
          esperienza = p.esperienza * moltPunti;
          punti += esperienza;
        }
        m = p.monete * moltMonete;
      }
      stelle.putIfAbsent(p.enigma.id, () => RicordoStella.vinta(p, prima: !risolti.contains(p.enigma.id)));
      risolti.add(p.enigma.id);
      ultime = [p.enigma.parola, ...ultime.where((x) => x != p.enigma.parola)].take(20).toList();
    }
    if (p.modo == Modo.daily && !dailyFatta(oggiDaily ?? DateTime.now())) {
      // il giorno del Daily lo dà il server: spostare l'orologio del telefono non serve (anti-trucchi)
      final oggi = oggiDaily ?? DateTime.now();
      final g = giorno(oggi);
      // salvaserie: se la serie era interrotta lo si dice a fine partita (si ricuce dall'Archivio)
      final stato = statoSerie(g);
      if (stato.tipo == TipoSerie.interrotta && SerieDaily.acceso) {
        seriePersa = stato.serie;
        daRecuperare = stato.daRecuperare;
      }
      // giorno di grazia: niente serie punitive; ogni scudo copre un giorno saltato.
      // Il giorno prima che conta è l'ultimo Daily giocato o recuperato dall'archivio.
      final (serie, usati) = _serieDel(g);
      scudi -= usati;
      scudiUsati = usati;
      serieDaily = serie;
      giorniDaily[g] = serie;
      _potaGiorniDaily(g);
      if (serieDaily > recordSerie) recordSerie = serieDaily;
      ultimaDaily = g;
      if (p.risolta) daily = Listino.premio('daily-bonus', 40);
    }
    for (var l = livelloPrima + 1; l <= livello; l++) {
      bonusLiv += premioLivello(l);
    }
    if (!saldoServer) monete += m + daily + bonusLiv;
    // Registra i movimenti prima del primo await, sul profilo che ha giocato.
    final bonus = daily > 0 ? movimentoMonete?.call('daily-bonus', daily, null) : null;
    final passaggio = bonusLiv > 0 ? movimentoMonete?.call('livello', bonusLiv, '$livello') : null;
    await salva();
    Future<AccreditiPartita> ricevute() async {
      final dettaglio = await dettaglioPartita;
      return (
        partita: await accreditoPartita,
        dettaglio: dettaglio,
        daily: daily == 0 ? 0 : await bonus,
        livello: dettaglio?.livello != null ? await dettaglio!.livello : bonusLiv == 0 ? 0 : await passaggio,
      );
    }
    return Ricompensa(
        conferma: saldoServer && accreditoPartita != null ? ricevute() : null,
        esitoServer: dettaglioPartita,
        esperienza: esperienza, monete: m,
        bonusDaily: daily,
        bonusLivello: bonusLiv,
        nuovoLivello: livello > livelloPrima,
        scudiUsati: scudiUsati,
        seriePersa: seriePersa,
        daRecuperare: daRecuperare,
        deltaElo: deltaElo,
        provaSbloccata: !provaPrima && provaDisponibile);
  }

  /// Salvaserie: a che punto è la serie Daily nel giorno [g] (aaaa-mm-gg, il giorno del server).
  StatoSerie statoSerie(String g) => StatoSerie.calcola(
      giorni: giorniDaily, ultimaDaily: ultimaDaily, serieDaily: serieDaily, scudi: scudi, oggi: g, minima: SerieDaily.minima);

  /// Serie che si raggiunge giocando il Daily del giorno [g], e scudi che servono per arrivarci.
  (int, int) _serieDel(String g) {
    final ultima = ultimaDaily;
    // chi giocava già prima dell'archivio: il suo ultimo Daily vale con la serie che aveva
    if (ultima != null && serieDaily > 0 && ultima != g) giorniDaily.putIfAbsent(ultima, () => serieDaily);
    String? prima;
    for (final k in giorniDaily.keys) {
      if (k.compareTo(g) < 0 && (prima == null || k.compareTo(prima) > 0)) prima = k;
    }
    if (prima == null) return (1, 0);
    final base = giorniDaily[prima]!;
    final saltati = giorniTra(prima, g) - 1;
    if (saltati <= 0) return (base + 1, 0);
    if (base > 0 && saltati <= scudi) return (base + 1, saltati);
    return (1, 0);
  }

  void _potaGiorniDaily(String oggi) {
    final limite = giorno(DateTime.parse(oggi).subtract(const Duration(days: 45)));
    giorniDaily.removeWhere((k, _) => k.compareTo(limite) < 0);
  }

  /// Il Daily del giorno [g] è già stato giocato (nel suo giorno o dall'archivio)?
  bool dailyGiocato(String g) =>
      giorniDaily.containsKey(g) || ultimaDaily == g ||
      storico.any((x) => x['m'] == 'daily' && (x['q'] ?? '').toString().startsWith(g));

  /// Archivio dei Daily (F3): un giorno saltato degli ultimi 30 si può recuperare, senza i premi del Daily
  /// (niente bonus di 40 monete né classifica), ma conta per la serie. Se ricuce un buco, la serie riparte
  /// da dove si era fermata; non scende mai. [oggi] è il giorno del server.
  Future<int> recuperaDaily(String g, DateTime oggi) async {
    final o = giorno(oggi);
    if (g.compareTo(o) >= 0 || dailyGiocato(g)) return 0;
    if (giorniTra(g, o) > 30) return 0;
    final (serie, usati) = _serieDel(g);
    scudi -= usati;
    final vecchi = Map<String, int>.from(giorniDaily);
    // serie del giorno giocato prima di [g] (se c'era): serve per capire quali giorni dopo erano coperti da scudi
    String? primaDiG;
    for (final k in vecchi.keys) {
      if (k.compareTo(g) < 0 && (primaDiG == null || k.compareTo(primaDiG) > 0)) primaDiG = k;
    }
    giorniDaily[g] = serie;
    // i giorni dopo, già giocati, si ricalcolano: se erano attaccati (o coperti da scudi) proseguono la serie
    final dopo = giorniDaily.keys.where((k) => k.compareTo(g) > 0).toList()..sort();
    var prec = g, vecchioPrec = primaDiG == null ? -1 : vecchi[primaDiG]!, nuovoPrec = serie;
    for (final k in dopo) {
      final v = vecchi[k]!;
      final attaccato = giorniTra(prec, k) == 1 || v == vecchioPrec + 1;
      final n = attaccato ? math.max(v, nuovoPrec + 1) : v;
      giorniDaily[k] = n;
      prec = k; vecchioPrec = v; nuovoPrec = n;
    }
    final ultimo = giorniDaily.keys.reduce((a, b) => a.compareTo(b) > 0 ? a : b);
    final serieUltimo = giorniDaily[ultimo]!;
    if (ultimaDaily == null || ultimo.compareTo(ultimaDaily!) > 0) {
      ultimaDaily = ultimo;
      serieDaily = serieUltimo;
    } else if (ultimo == ultimaDaily) {
      serieDaily = math.max(serieDaily, serieUltimo);
    }
    if (serieDaily > recordSerie) recordSerie = serieDaily;
    _potaGiorniDaily(o);
    await salva();
    return serieDaily;
  }

  Map<String, dynamic> toJson() => {
        'risolti': risolti.toList(),
        if (stelle.isNotEmpty) 'stelle': {for (final e in stelle.entries) e.key: e.value.toJson()},
        if (regaliRitirati.isNotEmpty) 'regaliRitirati': regaliRitirati.toList(),
        'recenti': recenti,
        'votiEnigmi': votiEnigmi,
        'storico': storico,
        'punti': punti,
        'partite': partite,
        'vittorie': vittorie,
        'tentativi': tentativiTotali,
        'indizi': indiziTotali,
        'perfetti': perfetti,
        'risoltiConPoco': risoltiConPoco,
        'skin': skin,
        'ruota': ruotaGiorno,
        'forziere': forziereGiorno,
        'personale': personale,
        'recordMini': recordMini,
        'avventura': avventura,
        if (trofeiVisti != null) 'trofeiVisti': [...trofeiVisti!],
        if (premiStudio != null) 'premiStudio': premiStudio,
        'effetto': effetto,
        'sfondoProfilo': sfondoProfilo,
        'cosmetiche': cosmetiche,
        'sfondo': sfondo,
        'serie': serieDaily,
        'record': recordSerie,
        'monete': monete,
        'ultimaDaily': ultimaDaily,
        'giorniDaily': giorniDaily,
        'nome': nome,
        'cornice': cornice,
        'titolo': titolo,
        'ritratto': ritratto,
        'gettoni': gettoni,
        'scudi': scudi,
        'offerte': offerte.toList(),
        'perTema': perTema,
        'ricordi': ricordi,
        'lokiSett': lokiSettimana,
        'lokiEnigma': lokiEnigma,
        'lokiFatta': lokiFatta,
        'missioni': missioni,
        'accessoUltimo': accessoUltimo,
        'accessoSerie': accessoSerie,
        'ripasso': ripasso,
        'posseduti': posseduti.toList(),
        'ultime': ultime,
        'giornoVideo': giornoVideo,
        'videoOggi': videoOggi,
        'elo': (elo * 10).round() / 10,
        'partiteElo': partiteElo,
        'gradoIndice': gradoIndice,
        'provaRitento': provaRitento,
        'provaInCorso': provaInCorso,
        'aggiornato': aggiornato,
        'stagioneN': stagioneN,
        'stagionePS': stagionePS,
        'stagioneRitirati': stagioneRitirati.toList(),
        'archivioStagioni': archivioStagioni,
        'modi': modi,
      };

  /// [vuoto]: progressi azzerati (dopo Esci): data 0, così al nuovo accesso vince sempre il salvataggio dell'account.
  /// [verificaScrittura]: la Ruota deve conservare la richiesta in attesa se
  /// la piattaforma non conferma il salvataggio del premio.
  Future<void> salva({bool vuoto = false, bool verificaScrittura = false}) async {
    aggiornato = vuoto ? 0 : DateTime.now().millisecondsSinceEpoch;
    final scritto = await _p.setString(_k, jsonEncode(toJson()));
    if (verificaScrittura && !scritto) throw StateError('Salvataggio non confermato');
    dopoSalvataggio?.call();
  }
}

/// Tutto quello che serve per giocare, caricato all'avvio.
class Gioco {
  /// Il motore caldo/freddo in uso: quello italiano (con l'archivio delle percentuali) oppure, nelle altre
  /// lingue, quello della lingua del giocatore scaricato alla prima apertura (vedi [usaMotoreLingua]).
  Sasd sasd;
  late final Sasd sasdItaliano = sasd;

  /// La lingua del motore in uso.
  String linguaMotore = 'it';
  final _motori = <String, Sasd>{};
  final _preparazioni = <String, Future<bool>>{};

  /// Il motore della lingua del giocatore non è ancora pronto: la lingua che si sta preparando
  /// (errore = true se non si è riusciti a scaricarlo). Finché non è null [PortaMotore] copre tutta
  /// l'app: in inglese, spagnolo... non si gioca MAI con il caldo/freddo italiano.
  static final statoMotore = ValueNotifier<({String lingua, bool errore})?>(null);

  /// Per il tasto «Riprova» di [PortaMotore].
  static Future<void> Function()? riprovaMotore;

  /// Passa al motore caldo/freddo della lingua [l]: lo carica dal telefono, o lo scarica una volta
  /// (circa 13 MB, /api/motore/<xx>/) e lo tiene. Finché non è pronto [statoMotore] lo dice.
  Future<void> usaMotoreLingua(String l) async {
    sasdItaliano; // ricorda quello italiano prima di cambiare
    if (l == 'it') {
      sasd = sasdItaliano;
      linguaMotore = 'it';
      statoMotore.value = null;
      if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(aggiornaPunteggiMira());
      unawaited(aggiornaComposti());
      return;
    }
    final pronto = _motori[l];
    if (pronto == null) {
      statoMotore.value = (lingua: l, errore: false);
      final ok = await _preparaMotore(l);
      if (Lingua.codice.value != l) return; // nel frattempo ha scelto un'altra lingua
      if (!ok) {
        statoMotore.value = (lingua: l, errore: true);
        return;
      }
    }
    sasd = _motori[l]!;
    linguaMotore = l;
    statoMotore.value = null;
    // punteggi di Mira della lingua appena scelta (stesso meccanismo per tutte le lingue)
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(aggiornaPunteggiMira());
    unawaited(aggiornaComposti());
  }

  /// Carica (o scarica e salva) il motore della lingua [l]. Una sola preparazione per lingua alla volta.
  Future<bool> _preparaMotore(String l) => _preparazioni.putIfAbsent(l, () async {
        try {
          final dir = cartella;
          final d = dir == null ? null : Directory('${dir.path}/motore-v1/$l');
          final fVoc = d == null ? null : File('${d.path}/vocabolario.txt'), fVet = d == null ? null : File('${d.path}/vettori.bin');
          List<int>? voc, vet;
          if (fVoc != null && fVet != null && await fVoc.exists() && await fVet.exists()) {
            voc = await fVoc.readAsBytes();
            vet = await fVet.readAsBytes();
          }
          Sasd? m = voc == null || vet == null ? null : await _costruisciMotore(voc, vet);
          if (m == null) {
            // non c'è o è rovinato: si scarica di nuovo
            Future<List<int>?> prendi(String f) async {
              for (final s in [server, Server(base: kServerRiserva)]) {
                for (var prova = 0; prova < 2; prova++) {
                  try {
                    final r = await s.get('/api/motore/$l/$f', attesa: const Duration(seconds: 120));
                    if (r.statusCode == 200 && r.bodyBytes.length > 100000) return r.bodyBytes;
                  } catch (_) {}
                }
              }
              return null;
            }
            voc = await prendi('vocabolario.txt');
            vet = voc == null ? null : await prendi('vettori.bin');
            if (voc == null || vet == null) return false;
            m = await _costruisciMotore(voc, vet);
            if (m == null) return false;
            if (d != null && fVoc != null && fVet != null) {
              await d.create(recursive: true);
              await File('${fVet.path}.tmp').writeAsBytes(vet, flush: true);
              await fVoc.writeAsBytes(voc, flush: true);
              await File('${fVet.path}.tmp').rename(fVet.path);
            }
          }
          _motori[l] = m..lingua = l;
          return true;
        } catch (_) {
          return false;
        } finally {
          // se è andata male si potrà riprovare
          if (!_motori.containsKey(l)) Future.microtask(() { _preparazioni.remove(l); });
        }
      });

  /// Il motore dai due file, solo se sono sani (vocabolario lungo, vettori della misura giusta).
  static Future<Sasd?> _costruisciMotore(List<int> voc, List<int> vet) async {
    try {
      final testo = utf8.decode(voc);
      final righe = testo.split('\n').length; // come Sasd.daDati
      if (righe < 1000 || vet.length < righe * 50 || vet.length % righe != 0) return null;
      final dati = Uint8List.fromList(vet);
      final m = kIsWeb ? Sasd.daDati(vocabolario: testo, vettori: dati) : await _sasdInIsolato(testo, dati);
      return m.parole >= 1000 ? m : null;
    } catch (_) {
      return null;
    }
  }

  /// Crea il motore in un isolato. Funzione a parte e sincrona: la closure passata a Isolate.run
  /// non deve stare dentro una funzione async, sennò si porta dietro il suo Future e Dart la rifiuta
  /// («object is unsendable - Class: _Future»).
  static Future<Sasd> _sasdInIsolato(String testo, Uint8List dati) => Isolate.run(() => Sasd.daDati(vocabolario: testo, vettori: dati));

  final Catalogo catalogo;
  final Progressi progressi;
  final FeedbackGioco feedback;
  final Server server;
  final Directory? cartella;
  final SharedPreferences prefs;
  final Regista regista = Regista();
  bool affinitaPrivataAttiva = false;
  static const versioneR9 = 'r9-ed-8079056ea689-v1';
  bool r9Disponibile = false;
  final _r9InCorso = <(String, String, String, String), Future<double?>>{};

  Future<void> aggiornaAffinitaPrivata() async {
    try {
      final r = await server.get('/api/affinita/disponibilita', attesa: const Duration(seconds: 5));
      if (r.statusCode == 200) {
        final stato = jsonDecode(r.body) as Map;
        affinitaPrivataAttiva = stato['privata'] == true;
        r9Disponibile = stato['r9'] == versioneR9;
      }
    } catch (_) {}
  }

  /// Chat con Mira e «Monete e Plus»: come li ha impostati l'admin (vedi disponibilita_aethra.dart).
  /// Prima vale l'ultima scelta salvata sul telefono, poi arriva quella del server.
  Future<void> aggiornaServiziSurrexi() async {
    const chiave = 'surrexi-servizi';
    final salvati = ServiziSurrexi.leggi(prefs.getString(chiave));
    if (salvati != null && serviziSurrexi.value == ServiziSurrexi.spenti) serviziSurrexi.value = salvati;
    try {
      final r = await server.get('/api/surrexi-giocatori', attesa: const Duration(seconds: 6));
      if (r.statusCode != 200) return;
      final nuovi = ServiziSurrexi.da(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
      serviziSurrexi.value = nuovi;
      await prefs.setString(chiave, jsonEncode(nuovi.json));
    } catch (_) {}
  }

  String get chiaveRivincitaSolo => 'affinity-rivincita-solo:${account.nick.toLowerCase()}';

  /// Vittoria dalla scheda o dal percorso normale: non riproporre una pista
  /// già risolta e non toccare un eventuale altro enigma prenotato.
  Future<void> archiviaRivincitaSolo(String id) async {
    final chiave = chiaveRivincitaSolo;
    if (prefs.getStringList(chiave)?.firstOrNull == id) await prefs.remove(chiave);
  }

  late final Pubblicita pubblicita = Pubblicita(prefs, () async {
    final r = await server.get('/api/pubblicita', attesa: const Duration(seconds: 6));
    return r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) as Map : null;
  })
    ..regole.addListener(() => Progressi.videoAlGiorno = pubblicita.regole.value.videoAlGiorno);

  /// Video con premio rimasti oggi (tutti i premi insieme: negozio, indizio, scudo, Daily, ruota).
  bool get videoDisponibile => pubblicita.regole.value.videoAttivi && progressi.videoRimasti > 0;

  /// Un video con premio scelto dal giocatore. Conta nel tetto del giorno deciso dall'admin.
  Future<bool> guardaVideoPremio() async {
    Progressi.videoAlGiorno = pubblicita.regole.value.videoAlGiorno;
    if (!videoDisponibile) return false;
    var visto = false;
    if (account.registrato) {
      final (premio, _) = await account.acc('premio-circuito');
      final fino = premio?['senzaVideoFino'];
      if (fino is num && fino > DateTime.now().millisecondsSinceEpoch) visto = true;
    }
    if (!visto) visto = await pubblicita.guarda();
    if (visto) await progressi.contaVideo();
    return visto;
  }
  final Acquisti acquisti = Acquisti();
  final Account account;
  late final AcquistiPlus acquistiPlus = AcquistiPlus(account)..pubblicita = pubblicita;
  late final AehtraGioco aehtra = AehtraGioco(server);

  String get _chiavePercorso => 'affinity-percorso-${account.registrato ? account.codice : "ospite"}';
  static const _ospitePercorso = 'affinity-percorso-ospite';
  Map<String, String> _risposteSolo(String k) =>
      Map<String, String>.from(jsonDecode(prefs.getString('$k-risposte') ?? '{}') as Map);

  int get soloRisolti {
    final k = _chiavePercorso;
    var n = (prefs.getInt('$k-solo') ?? 0).clamp(0, catalogo.solo.length);
    final risposte = _risposteSolo(k);
    while (n < catalogo.solo.length && risposte.containsKey(catalogo.solo[n])) { n++; }
    return n;
  }

  int get vittorieClassiche => prefs.getInt('$_chiavePercorso-vittorie') ?? 0;
  String? get scenaClassificataInAttesa {
    final k = _chiavePercorso;
    return account.registrato && prefs.getBool('$k-scena-classificata') == true ? k : null;
  }

  Future<void> concludiScenaClassificata(String percorso) async {
    await prefs.setBool('$percorso-scena-classificata', false);
  }

  static String get avvisoPercorsoSolo => tr('Completa i dieci enigmi iniziali in Solo per giocare a questa modalità.');
  /// Web da computer (15/12/2026, Andrei): chi gioca dal PC (streamer, influencer) prova subito tutte
  /// le modalità, senza i dieci enigmi iniziali di Solo. Solo nel browser di Windows, Mac e Linux:
  /// l'app iPhone e il sito aperto da telefono o iPad (Flutter lo riconosce come iOS) restano col percorso.
  /// Interruttore admin «funzioni.pc_senza_percorso», acceso di default.
  static bool? pcPerProva;
  static bool get suPc => pcPerProva ?? (kIsWeb &&
      const {TargetPlatform.windows, TargetPlatform.macOS, TargetPlatform.linux}.contains(defaultTargetPlatform));
  static bool get pcSenzaPercorso => suPc && AspettoRemoto.funzione('pc_senza_percorso');

  /// Vero se le altre modalità sono ancora chiuse dal percorso dei dieci enigmi di Solo.
  bool get percorsoBloccato => prossimoSolo != null && !pcSenzaPercorso;
  Enigma? get prossimoSolo => soloRisolti < catalogo.solo.length ? catalogo.perId(catalogo.solo[soloRisolti]) : null;

  List<String> get semiCostellazioniSolo => [
    for (final id in catalogo.solo)
      prefs.getString('$_chiavePercorso-cielo-$id') ?? catalogo.perId(id)?.parola ?? id,
  ];

  /// Restituisce true solo per la soluzione che apre la Classica.
  Future<bool> risoltoInSolo(Enigma e, String tentativo, {List<Tentativo> tentativi = const []}) async {
    if (prossimoSolo?.id != e.id || !sasd.formeEsatte(e).contains(normalizza(tentativo))) return false;
    final k = _chiavePercorso;
    final salvato = await prefs.setString('$k-risposte', jsonEncode({..._risposteSolo(k), e.id: tentativo}));
    if (salvato) {
      await archiviaRivincitaSolo(e.id);
      final parole = tappeCostellazione(tentativi).map((t) => t.tentativo.parola);
      await prefs.setString('$k-cielo-${e.id}', [e.id, ...parole, if (parole.isEmpty) tentativo].join('|'));
    }
    return salvato && e.id == catalogo.solo.last;
  }

  /// Si inviano le risposte realmente giocate. Il server riconosce i replay
  /// e restituisce anche i progressi accumulati su un altro telefono.
  Future<void> sincronizzaPercorso() async {
    if (!account.registrato) return;
    final k = _chiavePercorso;
    final risposte = {..._risposteSolo(_ospitePercorso), ..._risposteSolo(k)};
    final (j, _) = await account.acc('percorso', risposte.isEmpty ? null : {'soluzioni': risposte});
    if (j == null || k != _chiavePercorso || j['solo'] is! List || j['vittorie'] is! num) return;
    final confermati = List<String>.from(j['solo'] as List);
    await prefs.setInt('$k-solo', math.max(prefs.getInt('$k-solo') ?? 0, confermati.length));
    final precedenti = prefs.getInt('$k-vittorie');
    final vittorie = (j['vittorie'] as num).toInt();
    // Un profilo già sbloccato, importato su un nuovo telefono, conserva il risultato.
    if (vittorie >= 10 && precedenti != null && precedenti < 10 &&
        !prefs.containsKey('$k-scena-classificata')) {
      await prefs.setBool('$k-scena-classificata', true);
    }
    await prefs.setInt('$k-vittorie', math.max(prefs.getInt('$k-vittorie') ?? 0, vittorie));
    for (final origine in [k, _ospitePercorso]) {
      final locali = _risposteSolo(origine);
      if (locali.isEmpty) continue;
      if (origine == _ospitePercorso) {
        for (final id in locali.keys.where(confermati.contains)) {
          final seme = prefs.getString('$origine-cielo-$id');
          if (seme != null && !prefs.containsKey('$k-cielo-$id')) await prefs.setString('$k-cielo-$id', seme);
        }
      }
      locali.removeWhere((id, _) => confermati.contains(id));
      await prefs.setString('$origine-risposte', jsonEncode(locali));
    }
  }

  /// Classica varia (14/12/2026, interruttore admin «funzioni.classica_varia», acceso di default):
  /// prima la Classica pescava solo dai 100 enigmi fissi del percorso, con un peso sulla difficoltà
  /// che ne faceva uscire sempre una ventina, e finiti i nuovi ripescava anche quelli appena giocati.
  /// Ora entrano anche gli enigmi approvati dall'admin giocabili nella lingua del giocatore (nei duelli
  /// online solo quelli che esistono in tutte e 6 le lingue, gli stessi che il server accetta),
  /// la difficoltà pesa poco e i recenti non tornano.
  static bool get classicaVaria => AspettoRemoto.funzione('classica_varia');

  /// Gli enigmi tra cui la Classica (o la Classificata) può scegliere, senza quelli fermati dall'admin.
  /// Contro altri giocatori il server tiene la proposta solo se c'è anche nella lingua dell'avversario, sennò la cambia.
  List<Enigma> poolDuello({bool classificata = false}) {
    final ids = classificata ? catalogo.classificata : catalogo.classica;
    final visti = <String>{};
    return [
      ...ids.map(catalogo.perId).whereType<Enigma>(),
      if (!classificata && classicaVaria) ...catalogo.aehtra.where((e) => e.disponibileIn(catalogo.lingua)),
    ].where((e) => !catalogoFermi.contains(e.id) && visti.add(e.id)).toList();
  }

  Enigma enigmaDuello({bool classificata = false, math.Random? rnd}) =>
      _classica(classificata, rnd, personale: false);

  /// La stessa rosa della Classica, con un ritmo personale solo in singolo.
  Enigma classicaLibera({math.Random? rnd}) =>
      _classica(false, rnd, personale: true);

  Enigma _classica(bool classificata, math.Random? rnd, {required bool personale}) {
    final possibili = poolDuello(classificata: classificata);
    final varia = !classificata && classicaVaria;
    final recenti = progressi.recenti;
    final nuovi = possibili.where((e) => !progressi.risolti.contains(e.id) && !recenti.contains(e.id)).toList();
    var scelta = nuovi;
    if (scelta.isEmpty && varia) scelta = _daRigiocare(possibili);
    if (scelta.isEmpty) scelta = possibili;
    return _sceltaPesata(scelta, rnd ?? math.Random(), 0, ampia: varia, personale: personale);
  }

  /// L'enigma di un duello nella lingua del giocatore: dal catalogo del telefono oppure,
  /// per gli enigmi approvati che il telefono non ha ancora, quello mandato dal server già tradotto.
  Enigma? enigmaDelDuello(Map d) {
    final e = catalogo.perId(d['enigma'].toString());
    if (e != null && e.disponibileIn(Lingua.codice.value)) return e;
    final x = d['enigmaDati'];
    if (x is! Map) return e;
    try {
      return Enigma.daJson({...Map<String, dynamic>.from(x), 'lingua': Lingua.codice.value});
    } catch (_) {
      return e;
    }
  }

  // per lingua: le parole del catalogo cambiano con la lingua del gioco
  final _perParola = <String, Map<String, Enigma>>{};
  Enigma perParola(String scritta) {
    // una parola che conosce solo il server si confronta con la parola del gioco che le somiglia di più
    final s = sasd.somiglia(scritta), parola = s == null || s.isEmpty ? scritta : s;
    return _perParola.putIfAbsent(catalogo.lingua,
          () => {for (final e in [...catalogo.base, ...catalogo.extra]) e.parola: e})[parola] ??
      Enigma(id: 'parola-$parola', parola: parola, indizi: const [], lingua: catalogo.lingua);
  }

  // ── Tutte le parole (29/12/2026, eco/tutte_parole.js): le parole che il telefono non ha si chiedono al server, una volta
  // sola. Senza rete, o se il server tarda, vale quello che sa il telefono. Interruttore «Tutte le parole».
  final _cercate = <String, Future<void>>{};
  static bool cercaNelleProve = false; // solo per le prove, che hanno un server finto

  /// Da aspettare solo se `sasd.daCercare(parola)`: chiede al server se la parola esiste e a quale somiglia.
  Future<void> cercaParola(String parola, [Enigma? e]) async {
    if (!kIsWeb && !cercaNelleProve && Platform.environment.containsKey('FLUTTER_TEST')) return;
    final m = sasd, l = linguaMotore;
    if (!m.daCercare(parola, e) || !AspettoRemoto.funzione('tutte_le_parole')) return;
    final t = normalizza(parola), k = '$l/$t';
    if (_cercate.length > 2000) _cercate.clear();
    // chi aspetta aspetta poco; la risposta che arriva tardi vale dalla volta dopo
    await _cercate.putIfAbsent(k, () async {
      try {
        final r = await server.get('/api/parola/$l/${Uri.encodeComponent(t)}', attesa: const Duration(seconds: 8));
        if (r.statusCode != 200) throw StateError('${r.statusCode}');
        final j = jsonDecode(utf8.decode(r.bodyBytes));
        if (j is Map && j['nota'] == true) {
          m.aggiungiDalServer('${j['voce']}', '${j['somiglia'] ?? ''}', sospetta: j['sospetta'] == true);
        }
      } catch (_) {
        unawaited(Future.microtask(() => _cercate.remove(k)));
      }
    }).timeout(const Duration(milliseconds: 1500), onTimeout: () {});
  }

  // Unicamente affinità: esito esatto, correzioni, premi e classifiche restano al gioco.
  Future<Affinita> completaR9(Enigma e, Affinita base) async {
    final l = linguaMotore, w = base.parola;
    if (!r9Disponibile || e.lingua != l || base.esatta ||
        (base.percentuale == null && !base.datiMancanti) ||
        !AspettoRemoto.funzione('affinita_dal_server') ||
        !AspettoRemoto.funzione('affinita_mira')) return base;
    final r = sasd.riconosci(e, w);
    bool coperta() => sasd.mira?.giudicata(e.id, w) == true;
    if (r.esatta || r.equivalenza || r.parola != w ||
        sasd.mira?.chiaveNuova(w) != null || coperta()) return base;
    final chiave = (l, e.id, e.parola, w);
    final punteggio = await _r9InCorso.putIfAbsent(chiave, () async {
      try {
        final libera = e.id.startsWith('parola-') || e.id == 'intro-spiaggia';
        final res = await server.post('/api/affinita/r9', {
          'versione': versioneR9, 'lingua': l, 'parola': w,
          if (libera) 'libera': e.parola else 'enigma': e.id,
        }, attesa: const Duration(milliseconds: 2800)).timeout(const Duration(milliseconds: 2800));
        if (res.statusCode != 200) return null;
        final j = jsonDecode(res.body);
        if (j is! Map || j['versione'] != versioneR9) return null;
        final c = j['centesimi'];
        return c is int && c >= 0 && c < 10000 ? c / 100 : null;
      } catch (_) {
        return null;
      } finally {
        _r9InCorso.remove(chiave);
      }
    });
    if (l != linguaMotore || !r9Disponibile) return base;
    if (coperta()) return sasd.valuta(e, w);
    if (punteggio == null) return base;
    return Affinita(punteggio, w, correttaDa: base.correttaDa);
  }

  Future<Affinita> valutaEnigma(Enigma e, String t) async {
    // legami dal server (tutti, anche i deboli): si chiedono all'inizio della partita (preparaLegamiDalServer) e qui
    // non si aspettano MAI. 20/12/2026, Andrei: «perché ci mette così tanto per inserire le parole?»: prima ogni parola
    // poteva aspettare il server fino a 2,5 s (e per gli enigmi senza legami sul server, come quelli del club, la
    // richiesta ripartiva a ogni parola). Ora la parola si valuta subito con i dati del telefono; i legami arrivati dal
    // server valgono dalla parola dopo.
    final letterale = Partita.rispostaConSegni(e, t);
    if (letterale != null) return letterale;
    unawaited(preparaLegamiDalServer(e));
    if (sasd.daCercare(t, e)) await cercaParola(t, e);
    final locale = sasd.valuta(e, t);
    final base = sasd.percentuali != null && locale.datiMancanti && await caricaPercentuali(e.parola)
        ? sasd.valuta(e, t) : locale;
    return completaR9(e, base);
  }

  final _caricamentiPercentuali = <String, Future<bool>>{};

  Future<bool> caricaPercentuali(String parola) {
    if (sasd.percentuali?.contiene(parola) != false) return Future.value(true);
    return _caricamentiPercentuali.putIfAbsent(parola, () => _scaricaPercentuali(parola)
        .whenComplete(() { _caricamentiPercentuali.remove(parola); }));
  }

  // ---- archivio delle percentuali dal server (13/12/2026, vedi archivio_affinita.dart)
  Map<String, dynamic>? _intestazioneInclusa;
  bool _archivioSalvatoInUso = false;
  bool _sincronizzandoArchivio = false;
  DateTime? _ultimoControlloArchivio;

  /// Controlla sul server se l'archivio delle percentuali è cambiato e, se sì, lo scarica e lo mette in uso.
  /// In sottofondo e senza bloccare niente: le partite in corso usano il nuovo dal tentativo dopo.
  /// Con [seServe] solo se l'ultimo controllo è di più di 6 ore fa (per il timer della Home).
  Future<void> aggiornaArchivioAffinita({bool seServe = false}) async {
    final dir = cartella, inclusa = _intestazioneInclusa, attuale = sasdItaliano.percentuali;
    if (kIsWeb || dir == null || inclusa == null || attuale == null || _sincronizzandoArchivio) return;
    final ultimo = _ultimoControlloArchivio;
    if (seServe && ultimo != null && DateTime.now().difference(ultimo) < const Duration(hours: 6)) return;
    _ultimoControlloArchivio = DateTime.now();
    _sincronizzandoArchivio = true;
    try {
      final a = ArchivioAffinita(dir, prefs);
      if (_archivioSalvatoInUso && !await a.verificaSalvato()) await _tornaArchivioIncluso();
      final server = [this.server, Server(base: kServerRiserva)];
      final m = await a.manifesto(server);
      if (m == null) return; // senza rete resta quello che c'è
      final versione = m['versione'];
      if (versione == sasdItaliano.percentuali?.contenuto) return;
      if (versione == inclusa['contenuto']) {
        // il server è tornato all'archivio della build
        await a.cancella();
        await _tornaArchivioIncluso();
        return;
      }
      final nuovo = await a.scarica(m, server, firma: attuale.firma, inclusa: inclusa['contenuto'] as String?);
      if (nuovo != null && sasdItaliano.cambiaPercentuali(nuovo.archivio, nuovo.motivi)) _archivioSalvatoInUso = true;
    } catch (_) {
    } finally {
      _sincronizzandoArchivio = false;
    }
  }

  // ── Punteggi di Mira, uguali nelle 6 lingue (13/12/2026, eco/affinita_mira.js) ───────────────────────
  // Stesso meccanismo per tutte le lingue: il server dice se sono accesi e la versione (GET /api/affinita/mira),
  // l'app scarica il file della lingua in uso (GET /api/affinita/mira/<lingua>), lo salva e lo mette nel motore
  // di quella lingua. Interruttore spento → il motore torna quello di prima in tutte le lingue.
  bool _sincronizzandoMira = false;
  DateTime? _ultimoControlloMira;

  Directory? get _cartellaMira => cartella == null ? null : Directory('${cartella!.path}/mira-v1');

  /// Il motore della lingua [l], se è già pronto.
  Sasd? _motorePer(String l) => l == 'it' ? sasdItaliano : _motori[l];

  /// Mette nel motore della lingua [l] il file già salvato sul telefono (anche senza rete).
  Future<void> _caricaMiraSalvata(String l) async {
    final v = prefs.getString('mira.versione'), d = _cartellaMira, m = _motorePer(l);
    if (v == null || d == null || m == null || prefs.getBool('mira.acceso') != true) return;
    try {
      final f = File('${d.path}/$l-$v.json');
      if (!await f.exists()) return;
      final p = PunteggiMira.daJson(await f.readAsString());
      if (p != null && p.lingua == l && p.versione == v) m.mira = p..ereditaDalServer(m.mira);
    } catch (_) {}
  }

  // ── Parole composte (29/12/2026): l'elenco della lingua sta sul server (eco/composti.js), così si allarga senza
  // build. L'app lo tiene sul telefono e chiede solo se è cambiato. Interruttore «Parole composte» → elenco vuoto.
  bool _sincronizzandoComposti = false;

  /// [prova]: solo per le prove, che hanno un server finto.
  Future<void> aggiornaComposti({bool prova = false}) async {
    if (_sincronizzandoComposti || (!prova && !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'))) return;
    _sincronizzandoComposti = true;
    Voce.composta = (t) => sasd.forma(t);
    final l = linguaMotore;
    try {
      final m = _motorePer(l);
      if (m == null) return;
      if (!AspettoRemoto.funzione('parole_composte')) {
        m.impostaComposti(const []);
        return;
      }
      String? versione;
      bool metti(String testo) {
        final j = jsonDecode(testo);
        if (j is! Map || j['formato'] != 1 || j['lingua'] != l || j['voci'] is! List) return false;
        if (_versioneComposti[l] != j['versione'] || m.composti == 0) m.impostaComposti((j['voci'] as List).whereType<String>());
        versione = _versioneComposti[l] = '${j['versione']}';
        return true;
      }
      final f = kIsWeb || cartella == null ? null : File('${cartella!.path}/composti-v1/$l.json');
      try {
        if (f != null && await f.exists()) metti(await f.readAsString());
      } catch (_) {}
      for (final s in [server, Server(base: kServerRiserva)]) {
        try {
          final r = await s.get('/api/composti/$l${versione == null ? '' : '?v=$versione'}', attesa: const Duration(seconds: 20));
          if (r.statusCode == 204) return;
          if (r.statusCode != 200) continue;
          final testo = utf8.decode(r.bodyBytes);
          if (!metti(testo)) continue;
          if (f != null) {
            await f.parent.create(recursive: true);
            await File('${f.path}.tmp').writeAsString(testo, flush: true);
            await File('${f.path}.tmp').rename(f.path);
          }
          return;
        } catch (_) {}
      }
    } finally {
      _sincronizzandoComposti = false;
      // lingua cambiata mentre si scaricava: tocca a quella nuova
      if (linguaMotore != l) unawaited(aggiornaComposti(prova: prova));
    }
  }

  final _versioneComposti = <String, String>{};

  /// Controlla sul server i punteggi di Mira e aggiorna quelli della lingua in uso. In sottofondo.
  /// Con [seServe] solo se l'ultimo controllo è di più di 6 ore fa (per il timer della Home).
  Future<void> aggiornaPunteggiMira({bool seServe = false}) async {
    if (kIsWeb || _sincronizzandoMira) return;
    final ultimo = _ultimoControlloMira;
    if (seServe && ultimo != null && DateTime.now().difference(ultimo) < const Duration(hours: 6)) return;
    _ultimoControlloMira = DateTime.now();
    _sincronizzandoMira = true;
    try {
      final l = linguaMotore, d = _cartellaMira;
      await _caricaMiraSalvata(l);
      Map<String, dynamic>? stato;
      for (final s in [server, Server(base: kServerRiserva)]) {
        try {
          final r = await s.get('/api/affinita/mira', attesa: const Duration(seconds: 20));
          if (r.statusCode == 200) { stato = jsonDecode(r.body) as Map<String, dynamic>; break; }
        } catch (_) {}
      }
      if (stato == null) return; // senza rete resta quello che c'è
      if (stato['acceso'] != true || stato['versione'] is! String) {
        // spento: tutte le lingue tornano insieme al motore di prima
        await prefs.setBool('mira.acceso', false);
        sasdItaliano.mira = null;
        for (final m in _motori.values) { m.mira = null; }
        if (d != null && await d.exists()) await d.delete(recursive: true);
        return;
      }
      final v = stato['versione'] as String;
      if (prefs.getString('mira.versione') != v) {
        // versione nuova: via i file vecchi di tutte le lingue
        if (d != null && await d.exists()) await d.delete(recursive: true);
        final dl = cartella == null ? null : Directory('${cartella!.path}/mira-enigmi-v1');
        if (dl != null && await dl.exists()) await dl.delete(recursive: true);
        await prefs.setString('mira.versione', v);
      }
      await prefs.setBool('mira.acceso', true);
      final m = _motorePer(l);
      if (m == null || m.mira?.versione == v) return;
      for (final s in [server, Server(base: kServerRiserva)]) {
        try {
          final r = await s.get('/api/affinita/mira/$l', attesa: const Duration(seconds: 60));
          if (r.statusCode != 200) continue;
          final testo = utf8.decode(r.bodyBytes);
          final p = PunteggiMira.daJson(testo);
          if (p == null || p.lingua != l || p.versione != v) continue;
          m.mira = p..ereditaDalServer(m.mira);
          if (d != null) {
            await d.create(recursive: true);
            final f = File('${d.path}/$l-$v.json');
            await File('${f.path}.tmp').writeAsString(testo, flush: true);
            await File('${f.path}.tmp').rename(f.path);
          }
          return;
        } catch (_) {}
      }
    } catch (_) {
    } finally {
      _sincronizzandoMira = false;
    }
  }

  // ── Legami di affinità letti dal server (19/12/2026, Andrei: «tutti i legami letti dal server; se sei offline quelli
  // scaricati») ──────────────────────────────────────────────────────────────────────────────────────────
  // All'inizio di ogni partita l'app chiede al server i legami dell'enigma (GET /api/affinita/mira/<lingua>/enigma/<id>):
  // sono TUTTI, anche quelli deboli che il file del telefono non ha. Li salva sul telefono (stessa versione = valgono
  // anche senza rete) e li mette nel motore sopra il file scaricato. Senza rete, server spento o interruttore
  // «Legami di affinità dal server» spento: resta il file scaricato, come prima.
  final _legamiInCorso = <String, Future<void>>{};
  // fino a quando non si richiede più un enigma: dopo un errore di rete 2 minuti; se il server ha risposto ma non ha
  // legami per quell'enigma (o l'interruttore è spento) 30 minuti. Prima in quei casi si richiedeva a ogni parola.
  final _legamiNonRichiedere = <String, DateTime>{};

  Directory? _cartellaLegami(String l) => cartella == null ? null : Directory('${cartella!.path}/mira-enigmi-v1/$l');

  /// Chiede in sottofondo i legami dell'enigma. Il Future finisce quando sono arrivati (o al più dopo [attesa]),
  /// ma nessuno lo aspetta durante il gioco: le parole si valutano subito con i dati del telefono.
  Future<void> preparaLegamiDalServer(Enigma e, {Duration attesa = const Duration(seconds: 10)}) {
    if (kIsWeb || Platform.environment.containsKey('FLUTTER_TEST')) return Future.value();
    final l = linguaMotore, m = _motorePer(l);
    if (m == null || (m.mira?.dalServer(e.id) ?? false)) return Future.value();
    final chiave = '$l/${e.id}';
    final fino = _legamiNonRichiedere[chiave];
    if (fino != null && DateTime.now().isBefore(fino)) return Future.value();
    final f = _legamiInCorso.putIfAbsent(chiave, () => _legamiDalServer(l, e.id).whenComplete(() => _legamiInCorso.remove(chiave)));
    return f.timeout(attesa, onTimeout: () {});
  }

  Future<void> _legamiDalServer(String l, String id) async {
    final m = _motorePer(l);
    if (m == null) return;
    final chiave = '$l/$id';
    final d = _cartellaLegami(l);
    final nome = base64Url.encode(utf8.encode(id));
    File? file(String v) => d == null ? null : File('${d.path}/$v-$nome.json');
    bool metti(Map j) {
      final v = j['versione'], righe = j['righe'];
      if (j['formato'] != 1 || v is! String || j['lingua'] != l || j['id'] != id || (righe != null && righe is! String)) return false;
      var p = m.mira;
      if (p == null || p.lingua != l) {
        // file della lingua non ancora scaricato: bastano i parametri del server
        p = PunteggiMira.soloServer(v, l, (j['scala'] as num? ?? 0).toDouble(), (j['tetto'] as num? ?? 30).toDouble());
        m.mira = p;
      }
      p.mettiDalServer(id, righe as String?);
      return true;
    }
    // prima quelli già scaricati dal server per questo enigma (stessa versione): valgono subito, anche senza rete
    final v = prefs.getString('mira.versione');
    final fv = v == null ? null : file(v);
    try {
      if (fv != null && await fv.exists()) {
        final j = jsonDecode(await fv.readAsString());
        if (j is Map) metti(j);
      }
    } catch (_) {}
    for (final s in [server, Server(base: kServerRiserva)]) {
      try {
        final r = await s.get('/api/affinita/mira/$l/enigma/${Uri.encodeComponent(id)}', attesa: const Duration(seconds: 8));
        if (r.statusCode == 404) {
          // spento (interruttore) o niente sul server: resta il file scaricato, senza richiederlo a ogni parola
          _legamiNonRichiedere[chiave] = DateTime.now().add(const Duration(minutes: 30));
          return;
        }
        if (r.statusCode != 200) continue;
        final testo = utf8.decode(r.bodyBytes);
        final j = jsonDecode(testo);
        if (j is! Map || !metti(j)) continue;
        // risposta buona: se l'enigma non ha legami sul server (righe null) non si richiede più per un po'
        if (!(m.mira?.dalServer(id) ?? false)) {
          _legamiNonRichiedere[chiave] = DateTime.now().add(const Duration(minutes: 30));
        } else {
          _legamiNonRichiedere.remove(chiave);
        }
        final fs = file(j['versione'] as String);
        if (fs != null) {
          try {
            await d!.create(recursive: true);
            await File('${fs.path}.tmp').writeAsString(testo, flush: true);
            await File('${fs.path}.tmp').rename(fs.path);
          } catch (_) {}
        }
        return;
      } catch (_) {}
    }
    // senza rete: restano quelli salvati (già messi sopra) o il file scaricato; si riprova tra 2 minuti
    _legamiNonRichiedere[chiave] = DateTime.now().add(const Duration(minutes: 2));
  }

  Future<void> _tornaArchivioIncluso() async {
    if (!_archivioSalvatoInUso) return;
    final aff = Uint8List.sublistView(await rootBundle.load('assets/dati/affinita.bin'));
    final mot = Uint8List.sublistView(await rootBundle.load('assets/dati/motivi_affinita.gz'));
    if (sasdItaliano.cambiaPercentuali(aff, mot)) _archivioSalvatoInUso = false;
  }

  bool _motoreSulTelefono(String l) => l != 'it' && cartella != null && File('${cartella!.path}/motore-v1/$l/vettori.bin').existsSync();

  Future<bool> _scaricaPercentuali(String parola) async {
    final archivio = sasd.percentuali!;
    final nome = base64Url.encode(utf8.encode(parola));
    final dir = cartella;
    // il nome porta la versione delle righe (firma + pesi del server, da /api/affinita/archivio):
    // se l'admin cambia i pesi le righe salvate prima non valgono più
    File? fileRighe(String righe) => dir == null ? null : File('${dir.path}/percentuali-v2-$righe-$nome');
    final file = fileRighe(prefs.getString(ArchivioAffinita.chiaveRighe) ?? archivio.firma);
    try {
      if (file != null && await file.exists()) {
        final dati = await file.readAsBytes();
        if (dati.length == 2 * archivio.parole) { archivio.aggiungi(parola, dati); return true; }
      }
      final r = await server.get('/api/affinita/riga?parola=${Uri.encodeQueryComponent(parola)}',
          attesa: const Duration(seconds: 8));
      if (r.statusCode != 200 || r.headers['x-affinity-vocabolario'] != archivio.firma) return false;
      archivio.aggiungi(parola, r.bodyBytes);
      final righe = r.headers['x-affinity-righe'];
      if (righe != null && righe.isNotEmpty && righe.length < 120 && !righe.contains('/')) {
        await prefs.setString(ArchivioAffinita.chiaveRighe, righe);
        await fileRighe(righe)?.writeAsBytes(r.bodyBytes);
      } else {
        await file?.writeAsBytes(r.bodyBytes);
      }
      return true;
    } catch (_) { return false; }
  }

  /// Tema di ogni parola del catalogo (per il Filo e i punti deboli).
  final Map<String, String> temi = {};

  /// Categorie e sottocategorie (1/12/2026): scelte a mano per il catalogo, da Mira per i suoi enigmi.
  Categorie categorie = Categorie();

  Future<void> aggiornaCategorie() => categorie.aggiorna((p) => server.get(p, attesa: const Duration(seconds: 15)), prefs);

  // ---- parole che il gioco non conosce (refusi, dicembre 2026)
  static const _kSconosciute = 'affinity-sconosciute';
  static const _kEquivalenze = 'affinity-equivalenze';

  /// Parole approvate dall'admin: valgono come una parola che il gioco conosce già.
  void _caricaEquivalenze() {
    try {
      final m = jsonDecode(prefs.getString(_kEquivalenze) ?? '{}') as Map;
      sasd.impostaEquivalenze({for (final e in (m['equivalenze'] as Map? ?? const {}).entries) e.key.toString(): e.value.toString()});
    } catch (_) {}
  }

  Future<void> aggiornaEquivalenze() async {
    try {
      final r = await server.get('/api/parole-extra', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) return;
      final t = utf8.decode(r.bodyBytes);
      if (jsonDecode(t) is! Map) return;
      await prefs.setString(_kEquivalenze, t);
      _caricaEquivalenze();
    } catch (_) {}
  }

  /// Tiene da parte una parola sconosciuta: partono a gruppi verso il server (anonime, con il codice del telefono).
  void segnaSconosciuta(String parola) {
    final p = normalizza(parola);
    if (p.length < 2 || p.length > 40) return;
    final l = prefs.getStringList(_kSconosciute) ?? <String>[];
    if (l.contains(p)) return;
    l.add(p);
    prefs.setStringList(_kSconosciute, l.length > 40 ? l.sublist(l.length - 40) : l);
    if (l.length >= 5) inviaSconosciute();
  }

  Future<void> inviaSconosciute() async {
    final l = prefs.getStringList(_kSconosciute) ?? <String>[];
    if (l.isEmpty) return;
    try {
      final r = await server.post('/api/parole-sconosciute', {'dispositivo': dispositivo, 'parole': l.take(10).toList()},
          attesa: const Duration(seconds: 10));
      if (r.statusCode == 200) await prefs.setStringList(_kSconosciute, l.skip(10).toList());
    } catch (_) {}
  }

  /// Quanti enigmi giocabili ci sono in una categoria (o sottocategoria) e quanti non sono ancora risolti.
  (int, int) quantiIn(String categoria, [String? sottocategoria]) {
    var tot = 0, liberi = 0;
    for (final e in catalogo.liberi) {
      if (catalogoFermi.contains(e.id) || !categorie.corrisponde(e, categoria, sottocategoria)) continue;
      tot++;
      if (!progressi.risolti.contains(e.id)) liberi++;
    }
    return (tot, liberi);
  }
  String? temaDi(Enigma e) => (e.tema != null && e.tema!.isNotEmpty) ? e.tema : temi[e.parolaItaliana];

  static const premioLoki = 60;

  /// Idea 86: difficoltà vera di ogni parola (dal server, salvata sul telefono).
  /// La Home non consulta queste statistiche. Un download più recente può
  /// inizializzare direttamente il campo senza decodificare la cache vecchia.
  late Map<String, Map<String, dynamic>> difficoltaVere = _difficoltaLocali();

  Map<String, Map<String, dynamic>> _difficoltaLocali() {
    try {
      return {
        for (final e in (jsonDecode(prefs.getString('affinity-difficolta') ?? '{}') as Map).entries)
          e.key.toString(): Map<String, dynamic>.from(e.value as Map)
      };
    } catch (_) {
      return {};
    }
  }

  /// La difficoltà da usare: quella vera se la parola è stata giocata abbastanza, altrimenti quella stimata.
  /// Il server conta le partite per parola italiana, uguale in tutte le lingue.
  String difficoltaDi(Enigma e) => (difficoltaVere[e.parolaItaliana]?['livello'] as String?) ?? e.difficolta;

  Future<void> scaricaDifficolta() async {
    try {
      final r = await server.get('/api/difficolta', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) return;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      difficoltaVere = {
        // partenza: livello stimato (analisi delle parole o stima di Mira) per le parole ancora poco giocate
        for (final e in (j['partenza'] as Map? ?? const {}).entries) e.key.toString(): {'livello': e.value.toString(), 'provvisorio': true},
        for (final e in (j['parole'] as Map? ?? const {}).entries) e.key.toString(): Map<String, dynamic>.from(e.value as Map)
      };
      await prefs.setString('affinity-difficolta', jsonEncode(difficoltaVere));
    } catch (_) {}
  }

  /// Idea 87 e 80: il giorno del Daily lo decide il server (orario italiano), non l'orologio del telefono.
  String? giornoServer;
  Enigma? _dailyServer;
  final _dailyInCorso = <(String, String), Future<Enigma>>{};
  DateTime get oggiDaily => (giornoServer == null ? null : DateTime.tryParse(giornoServer!)) ?? DateTime.now();

  /// Il tema della settimana del Daily (es. «🚀 Settimana dello spazio»), deciso dal server.
  String? get temaDaily {
    final lingua = Lingua.codice.value;
    return prefs.getString('affinity-daily-tema-$lingua') ??
        (lingua == 'it' ? prefs.getString('affinity-daily-tema') : null);
  }

  /// Il titolo della partita Daily, con il tema della settimana se c'è.
  String get titoloDaily => temaDaily == null ? 'DAILY' : 'DAILY · ${temaDaily!.toUpperCase()}';

  /// Il Daily di oggi: un enigma nuovo di Mira approvato e mai visto, se il server lo dà;
  /// altrimenti (senza rete) quello del catalogo sul telefono.
  Future<Enigma> dailyDiOggi() {
    // Home e apertura immediata condividono solo una lettura ancora in corso.
    final chiave = (Lingua.codice.value, Progressi.giorno(oggiDaily));
    return _dailyInCorso.putIfAbsent(chiave, () => _leggiDaily().whenComplete(() {
      _dailyInCorso.remove(chiave);
    }));
  }

  Future<Enigma> _leggiDaily() async {
    try {
      final lingua = Lingua.codice.value;
      final r = await server.get('/api/daily?lingua=$lingua', attesa: const Duration(seconds: 6));
      if (r.statusCode == 200) {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        giornoServer = j['giorno'] as String?;
        final t = j['temaSettimana'];
        if (t is Map && t['nome'] is String &&
            (t['lingua'] == lingua || lingua == 'it' && t['lingua'] == null)) {
          final nome = '${t['emoji'] ?? ''} ${t['nome']}'.trim();
          await prefs.setString('affinity-daily-tema-$lingua', nome);
        }
        final e = j['enigma'];
        if (e is Map) {
          // nella lingua del giocatore: il Daily è la stessa parola per tutti
          _dailyServer = Enigma.daJson({...Map<String, dynamic>.from(e), 'autore': 'aehtra', 'daily': true}).inLingua(Lingua.codice.value);
          await prefs.setString('affinity-daily', jsonEncode({'giorno': giornoServer, 'enigma': _dailyServer!.toJson()}));
        } else {
          _dailyServer = null;
        }
      }
    } catch (_) {
      try {
        final j = jsonDecode(prefs.getString('affinity-daily') ?? '{}') as Map<String, dynamic>;
        if (j['giorno'] == Progressi.giorno(DateTime.now()) && j['enigma'] is Map) {
          _dailyServer = Enigma.daJson(Map<String, dynamic>.from(j['enigma'] as Map)).inLingua(Lingua.codice.value);
          giornoServer = j['giorno'] as String;
        }
      } catch (_) {}
    }
    // un Daily del server senza la lingua del giocatore non si gioca mai in italiano: quello del catalogo
    if (_dailyServer != null && !_dailyServer!.disponibileIn(Lingua.codice.value)) _dailyServer = null;
    final e = _dailyServer ?? catalogo.daily(oggiDaily);
    _indizioWidget = (giorno: Progressi.giorno(oggiDaily), testo: WidgetHome.indizioPerWidget(e.indizi));
    aggiornaWidget();
    return e;
  }

  /// Il primo indizio del Daily di oggi (nella lingua del giocatore) per il widget della Home.
  ({String giorno, String testo})? _indizioWidget;

  /// Widget Daily della Home dell'iPhone: si ridisegna solo se serie, giorno, tema,
  /// primo indizio o lingua cambiano.
  void aggiornaWidget() {
    final p = progressi;
    WidgetHome.aggiorna(serie: p.serieDaily, ultimaDaily: p.ultimaDaily, scudi: p.scudi, tema: temaDaily,
        indizio: _indizioWidget?.testo, giornoIndizio: _indizioWidget?.giorno, lingua: Lingua.codice.value);
    unawaited(aggiornaPromemoria());
  }

  /// Salvaserie: il promemoria serale (se il giocatore l'ha accettato) dice a che punto è la serie.
  /// Si riprogramma quando arriva il giorno del server, dopo ogni Daily e dopo un recupero dall'Archivio.
  Future<void> aggiornaPromemoria() async {
    final p = progressi;
    await Notifiche.programmaSerie(prefs,
        oggi: Progressi.giorno(oggiDaily),
        fattoOggi: p.dailyFatta(oggiDaily),
        testo: (giorno) => SerieDaily.testoNotifica(
            giorni: p.giorniDaily, ultimaDaily: p.ultimaDaily, serieDaily: p.serieDaily, scudi: p.scudi, giorno: giorno));
  }

  /// Primi 3 minuti: com'è andata la prima partita (vinta, svelata o saltata), per l'imbuto. Anonimo.
  Future<void> segnaIntro({required String esito, required int tentativi, required int aiuti, required bool guidata, required String enigma, required int secondi}) async {
    await feedback.aggiungi({'tipo': 'intro', 'esito': esito, 'tentativi': tentativi, 'aiuti': aiuti, 'guidata': guidata, 'enigma': enigma, 'secondi': secondi});
    feedback.invia();
  }

  /// Salvaserie e imbuto: un evento anonimo (scudo usato, serie fermata, serie ricucita) per vedere
  /// dal pannello admin se il salvaserie funziona. Nessun dato personale.
  Future<void> segnaSerie(String cosa, int serie) async {
    if (serie <= 0) return;
    await feedback.aggiungi({'tipo': 'serie', 'cosa': cosa, 'serie': serie});
    feedback.invia();
  }

  /// Archivio dei Daily (F3): i giorni degli ultimi 30 (oggi escluso), dal più recente.
  /// Per i giorni che il server non ha (o senza rete) usa il Daily del catalogo sul telefono.
  Future<List<(String, Enigma)>> archivioDaily() async {
    final dalServer = <String, Enigma>{};
    try {
      final r = await server.get('/api/daily/archivio', attesa: const Duration(seconds: 8));
      if (r.statusCode == 200) {
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        if (j['oggi'] is String) giornoServer = j['oggi'] as String;
        for (final x in (j['giorni'] as List? ?? const [])) {
          if (x is Map && x['giorno'] is String && x['enigma'] is Map) {
            final e = Enigma.daJson({...Map<String, dynamic>.from(x['enigma'] as Map), 'autore': 'aehtra', 'daily': true}).inLingua(Lingua.codice.value);
            if (e.disponibileIn(Lingua.codice.value)) dalServer[x['giorno'] as String] = e;
          }
        }
      }
    } catch (_) {}
    final oggi = oggiDaily;
    return [
      for (var i = 1; i <= 30; i++)
        () {
          final d = DateTime(oggi.year, oggi.month, oggi.day - i);
          final g = Progressi.giorno(d);
          return (g, dalServer[g] ?? catalogo.daily(d));
        }(),
    ];
  }

  /// Codice anonimo del telefono (per la classifica del Daily degli ospiti).
  String get dispositivo {
    var d = prefs.getString('affinity-dispositivo');
    if (d == null) {
      final r = math.Random.secure();
      d = List.generate(4, (_) => r.nextInt(1 << 16).toRadixString(16).padLeft(4, '0')).join('-');
      prefs.setString('affinity-dispositivo', d);
    }
    return d;
  }

  /// Manda il risultato del Daily al server, che controlla che sia credibile e dà la posizione del giorno.
  Future<Map<String, dynamic>?> esitoDaily(Partita p) async {
    try {
      final r = await server.post(
        '/api/daily/esito',
        {
          'dispositivo': dispositivo,
          if (account.registrato && AspettoRemoto.funzione('daily_ieri')) ...{
            'lingua': catalogo.lingua,
            'piste': pisteDaily(p, catalogo),
          },
          'enigma': p.enigma.id,
          'risolta': p.risolta,
          'extra': p.extraSvelati,
          'indizi': p.indiziUsati,
          'tentativi': p.tentativi.length,
          'secondi': p.durata.inSeconds,
        },
        intestazioni: account.auth,
        attesa: const Duration(seconds: 10),
      );
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Idea 13: l'enigma dei giocatori della settimana (dal server), o null.
  Future<Enigma?> enigmaSettimana() async {
    try {
      final r = await server.get('/api/enigma-settimana', attesa: const Duration(seconds: 10));
      if (r.statusCode != 200) return null;
      final e = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['enigma'];
      if (e == null) return null;
      final m = Map<String, dynamic>.from(e as Map);
      final x = Enigma.daJson({...m, 'autore': (m['autore'] ?? '').toString().isEmpty ? 'giocatore' : m['autore']})
          .inLingua(Lingua.codice.value);
      // l'enigma dei giocatori è scritto in una lingua: fuori da quella non esce
      return x.disponibileIn(Lingua.codice.value) ? x : null;
    } catch (_) {
      return null;
    }
  }

  /// Idea 12: evento a tempo (monete o punti doppi) dal server.
  Map<String, dynamic>? evento;
  Future<void> scaricaEvento() async {
    try {
      final r = await server.get('/api/evento', attesa: const Duration(seconds: 10));
      if (r.statusCode != 200) return;
      final ev = (jsonDecode(utf8.decode(r.bodyBytes)) as Map)['evento'];
      evento = ev == null ? null : Map<String, dynamic>.from(ev as Map);
    } catch (_) {}
    final attivo = evento != null && (DateTime.tryParse(evento!['fino'].toString())?.isAfter(DateTime.now()) ?? false);
    Progressi.moltMonete = attivo && evento!['tipo'] == 'monete' ? 2 : 1;
    Progressi.moltPunti = attivo && evento!['tipo'] == 'punti' ? 2 : 1;
    if (!attivo) evento = null;
  }

  /// Idea 3: la festa vicina (stesso calendario del pod): (id, nome) o null.
  static (String, String)? festa([DateTime? d]) {
    final o = d ?? DateTime.now();
    final g = DateTime(o.year, o.month, o.day), a = o.year;
    DateTime pasqua() {
      final x = a % 19, b = a ~/ 100, c = a % 100, dd = b ~/ 4, e = b % 4, f = (b + 8) ~/ 25, gg = (b - f + 1) ~/ 3;
      final h = (19 * x + b - dd - gg + 15) % 30, i = c ~/ 4, k = c % 4, l = (32 + 2 * e + 2 * i - h - k) % 7, m = (x + 11 * h + 22 * l) ~/ 451;
      return DateTime(a, (h + l - 7 * m + 114) ~/ 31, ((h + l - 7 * m + 114) % 31) + 1);
    }

    final p = pasqua();
    final feste = <(String, String, DateTime, DateTime)>[
      ('natale', tr('Natale'), DateTime(a, 12, 1), DateTime(a, 12, 26)),
      ('capodanno', tr('Capodanno'), DateTime(a, 12, 27), DateTime(a, 12, 31)),
      ('capodanno', tr('Capodanno'), DateTime(a, 1, 1), DateTime(a, 1, 6)),
      ('sanvalentino', tr('San Valentino'), DateTime(a, 2, 7), DateTime(a, 2, 14)),
      ('carnevale', tr('Carnevale'), p.subtract(const Duration(days: 57)), p.subtract(const Duration(days: 46))),
      ('pasqua', tr('Pasqua'), p.subtract(const Duration(days: 10)), p.add(const Duration(days: 1))),
      ('ferragosto', tr('Ferragosto'), DateTime(a, 8, 5), DateTime(a, 8, 16)),
      ('halloween', tr('Halloween'), DateTime(a, 10, 18), DateTime(a, 10, 31)),
    ];
    for (final f in feste) {
      if (!g.isBefore(f.$3) && !g.isAfter(f.$4)) return (f.$1, f.$2);
    }
    return null;
  }

  /// Gli enigmi speciali della festa vicina (creati da Mira e approvati), non ancora risolti.
  List<Enigma> enigmiFesta() {
    final f = festa();
    if (f == null) return const [];
    return [for (final e in catalogo.aehtra) if (e.tema == f.$2 && !progressi.risolti.contains(e.id)) e];
  }

  /// Imbuto dei nuovi giocatori (dicembre 2026): una volta al giorno l'app dice al server «sono stata aperta»,
  /// con primo:true solo alla prima apertura in assoluto. Nessun dato personale: il server conta e basta.
  Future<void> segnaAvvio() async {
    const chiave = 'allusive-avvio-giorno';
    final oggi = Progressi.giorno(DateTime.now());
    final ultimo = prefs.getString(chiave);
    if (ultimo == oggi) return;
    // chi aveva già giocato prima di questa build non è un'installazione nuova
    final primo = ultimo == null && progressi.risolti.isEmpty && soloRisolti == 0;
    await prefs.setString(chiave, oggi);
    await feedback.aggiungi({'tipo': 'avvio', 'primo': primo});
    feedback.invia();
  }

  /// 👍/👎 del giocatore su tutto l'enigma: va al server; con troppi 👎 l'enigma torna da solo a Mira.
  Future<void> votaEnigma(Enigma e, int voto) async {
    if (progressi.votiEnigmi[e.id] == voto) return;
    progressi.votiEnigmi[e.id] = voto;
    if (progressi.votiEnigmi.length > 1500) progressi.votiEnigmi.remove(progressi.votiEnigmi.keys.first);
    await progressi.salva();
    await feedback.aggiungi({
      'tipo': 'enigma_voto',
      'enigma': e.id,
      'parola': e.parolaItaliana,
      'lingua': e.lingua,
      'indizi': e.indizi,
      'difficolta': e.difficolta,
      'autore': e.autore,
      'voto': voto,
      'dispositivo': dispositivo,
      if (account.registrato) 'giocatore': account.nick,
    });
    feedback.invia();
  }

  /// Enigmi del catalogo dell'app fermati dall'admin (in revisione) o tolti: non escono nelle partite.
  Set<String> catalogoFermi = {};

  /// Scarica dal server cosa l'admin ha deciso sugli enigmi del catalogo: fermi, tolti o corretti.
  Future<void> scaricaModificheCatalogo() async {
    try {
      final r = await server.get('/api/catalogo-modifiche', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) return;
      final testo = utf8.decode(r.bodyBytes);
      _applicaModifiche(jsonDecode(testo) as Map<String, dynamic>);
      await prefs.setString('affinity-catalogo-modifiche', testo);
    } catch (_) {}
  }

  void _applicaModifiche(Map<String, dynamic> j) {
    catalogoFermi = {
      for (final x in [...j['sospesi'] as List? ?? const [], ...j['tolti'] as List? ?? const []]) x.toString(),
    };
    for (final c in j['corretti'] as List? ?? const []) {
      final m = Map<String, dynamic>.from(c as Map);
      final i = catalogo.base.indexWhere((e) => e.id == m['id']);
      final indizi = [for (final x in m['indizi'] as List? ?? const []) x.toString()];
      if (i < 0 || indizi.length < 3) continue;
      // indizi corretti dall'admin (in italiano): le spiegazioni vecchie non valgono più, salvo quelle nuove
      // arrivate con la correzione. Le altre lingue restano; se si gioca in un'altra lingua la correzione
      // va nella versione italiana e quella mostrata non cambia.
      final e = catalogo.base[i]
          .conIndizi('it', indizi, [for (final x in m['spiegazioni'] as List? ?? const []) x.toString()]);
      catalogo.base[i] = e.copia(portata: m['portata'] as String?, motivoPortata: m['motivoPortata'] as String?);
    }
    // etichetta 🌍/lingua cambiata dall'admin con un tocco
    final portate = j['portate'] as Map? ?? const {};
    for (final id in portate.keys) {
      final i = catalogo.base.indexWhere((e) => e.id == id);
      final x = portate[id];
      if (i < 0 || x is! Map || x['portata'] is! String) continue;
      catalogo.base[i] = catalogo.base[i].copia(portata: x['portata'] as String, motivoPortata: x['motivo'] as String?);
    }
  }

  // A catalogo esaurito, usa prima gli enigmi fuori dalla cronologia.
  // Se anche il gruppo più piccolo è tutto in cronologia, riparti dalla
  // metà giocata meno di recente, come nella Classica varia.
  List<Enigma> _daRigiocare(List<Enigma> candidati) {
    final recenti = progressi.recenti;
    final lontani = candidati.where((e) => !recenti.contains(e.id)).toList();
    if (lontani.isNotEmpty || candidati.isEmpty) return lontani;
    final ordine = [...candidati]..sort((a, b) => recenti.indexOf(a.id).compareTo(recenti.indexOf(b.id)));
    return ordine.take(math.max(1, ordine.length ~/ 2)).toList();
  }

  /// L'enigma della prossima partita normale: casuale, ma pesato sull'abilità del giocatore.
  /// Si preferiscono quelli vicini al suo livello onesto (un po' sopra, per crescere),
  /// dando precedenza agli enigmi ancora da risolvere e meno recenti.
  Enigma enigmaPerTe({math.Random? rnd, String? tema, double spostamento = 0, String? categoria, String? sottocategoria}) {
    final caso = rnd ?? math.Random();
    if (categoria != null) {
      // scelta del giocatore: solo quella categoria; finiti i nuovi, si rigiocano quelli già risolti
      final tutti = catalogo.liberi.where((e) => !catalogoFermi.contains(e.id) && categorie.corrisponde(e, categoria, sottocategoria)).toList();
      if (tutti.isNotEmpty) {
        final recenti = progressi.recenti.toSet();
        var scelta = tutti.where((e) => !progressi.risolti.contains(e.id) && !recenti.contains(e.id)).toList();
        if (scelta.isEmpty) scelta = tutti.where((e) => !progressi.risolti.contains(e.id)).toList();
        if (scelta.isEmpty) scelta = _daRigiocare(tutti);
        return _sceltaPesata(scelta, caso, spostamento, personale: spostamento == 0);
      }
    }
    final recenti = progressi.recenti.toSet();
    bool libero(Enigma e) => !progressi.risolti.contains(e.id) && !catalogoFermi.contains(e.id);
    var pool = catalogo.liberi.where((e) => libero(e) && !recenti.contains(e.id)).toList();
    if (pool.isEmpty) pool = catalogo.liberi.where(libero).toList();
    final ripasso = pool.isEmpty;
    if (ripasso) pool = catalogo.liberi.where((e) => !catalogoFermi.contains(e.id)).toList();
    if (pool.isEmpty) pool = catalogo.liberi;
    // obiettivo: poco sopra il livello; chi ha giocato poco resta vicino al suo livello
    // allenamento (idea 6): solo il tema scelto, se ce ne sono abbastanza
    if (tema != null) {
      final sulTema = pool.where((e) => temaDi(e) == tema).toList();
      if (sulTema.length >= 3) pool = sulTema;
    }
    return _sceltaPesata(ripasso ? _daRigiocare(pool) : pool, caso, spostamento);
  }

  /// Un enigma vicino al livello del giocatore (un po' sopra), con qualche sorpresa.
  /// Con [ampia] (Classica varia) la difficoltà conta poco: tutti escono, quelli vicini al livello un po' di più.
  Enigma _sceltaPesata(List<Enigma> pool, math.Random caso, double spostamento,
      {bool ampia = false, bool personale = false}) {
    final ritmo = personale && AspettoRemoto.funzione('ritmo_personale')
        ? RitmoPersonale.leggi(progressi.storico, catalogo.lingua, progressi.elo)
        : RitmoPersonale.normale;
    final obiettivo = progressi.elo + (progressi.partiteElo < 10 ? 20 : 70) + spostamento;
    final debole = temaDebole;
    final pesi = <double>[];
    var totale = 0.0;
    final sigma = ampia ? 400.0 : 170.0, minimo = ampia ? .35 : .04;
    for (final e in pool) {
      final fascia = Progressi.valoreDifficolta(difficoltaDi(e));
      final d = fascia - obiettivo;
      var w = math.exp(-(d * d) / (2 * sigma * sigma)) + minimo; // anche i lontani hanno una possibilità
      if (ritmo.passo != PassoPersonale.normale) {
        w *= ritmo.fattore(fascia, temaDi(e));
      } else if (debole != null && temaDi(e) == debole) {
        w *= 1.3; // un po' più spesso il tema in cui si va peggio
      }
      if (e.autore == 'aehtra') w *= 1.15; // gli enigmi nuovi e approvati escono un po' di più
      pesi.add(w);
      totale += w;
    }
    var x = caso.nextDouble() * totale;
    for (var i = 0; i < pool.length; i++) {
      x -= pesi[i];
      if (x <= 0) return pool[i];
    }
    return pool.last;
  }

  /// Idea 18: i 3 enigmi della prova di grado, un po' sopra il livello onesto, mai risolti.
  /// Se una prova per questo stesso grado era già iniziata, ridà gli stessi enigmi.
  List<Enigma> enigmiProva() {
    final corso = progressi.provaInCorso;
    if (corso != null && corso['grado'] == progressi.gradoIndice + 1) {
      final gia = [for (final id in corso['ids'] as List? ?? const []) catalogo.perId(id.toString())].whereType<Enigma>().toList();
      if (gia.length == 3) return gia;
    }
    final obiettivo = progressi.elo + 120;
    final liberi = catalogo.liberi.where((e) => !progressi.risolti.contains(e.id)).toList()..shuffle();
    liberi.sort((a, b) => (Progressi.valoreDifficolta(difficoltaDi(a)) - obiettivo)
        .abs()
        .compareTo((Progressi.valoreDifficolta(difficoltaDi(b)) - obiettivo).abs()));
    return liberi.take(3).toList();
  }

  /// Il tema in cui il giocatore va peggio (meno vittorie, più indizi), se ha giocato abbastanza.
  String? get temaDebole {
    String? peggiore;
    var punteggio = double.infinity;
    progressi.perTema.forEach((t, x) {
      if (x[0] < 2) return;
      final v = x[1] / x[0] - (x[2] / x[0]) / 10;
      if (v < punteggio) {
        punteggio = v;
        peggiore = t;
      }
    });
    return peggiore;
  }

  /// La sfida di LOKI della settimana: un enigma non ancora risolto sul tema più debole.
  /// Null se questa settimana è già stata vinta.
  Enigma? sfidaLoki() {
    final oggi = DateTime.now();
    final sett = Progressi.giorno(oggi.subtract(Duration(days: oggi.weekday - 1)));
    final pr = progressi;
    if (pr.lokiSettimana != sett) {
      final debole = temaDebole;
      final liberi = catalogo.liberi.where((e) => !pr.risolti.contains(e.id)).toList();
      if (liberi.isEmpty) return null;
      final sulTema = debole == null ? <Enigma>[] : liberi.where((e) => temaDi(e) == debole).toList();
      final scelta = (sulTema.isNotEmpty ? sulTema : liberi)..shuffle();
      scelta.sort((a, b) => Enigma.nomiDifficolta.keys.toList().indexOf(b.difficolta).compareTo(Enigma.nomiDifficolta.keys.toList().indexOf(a.difficolta)));
      pr.lokiSettimana = sett;
      pr.lokiEnigma = scelta.first.id;
      pr.lokiFatta = false;
      pr.salva();
    }
    if (pr.lokiFatta) return null;
    for (final e in catalogo.liberi) {
      if (e.id == pr.lokiEnigma) return e;
    }
    return null;
  }

  /// Da chiamare dopo la partita della sfida: se è stata vinta dà il premio. Vero se vinta.
  Future<bool> chiudiSfidaLoki(Enigma e) async {
    if (progressi.lokiFatta || e.id != progressi.lokiEnigma || !progressi.risolti.contains(e.id)) return false;
    progressi.lokiFatta = true;
    await progressi.aggiungiMonete(premioLoki, 'loki');
    return true;
  }

  Gioco._(this.sasd, this.catalogo, this.progressi, this.feedback, this.server, this.cartella, this.prefs)
      : account = Account(prefs, server, progressi) {
    progressi._addebita = account.addebita;
    progressi._usaSaldoServer = () => account.economiaAttiva && account.registrato;
    progressi.movimentoMonete = (voce, n, rif) => account.movimento(voce, n, rif: rif);
  }

  static Future<Gioco> carica() async {
    final prefs = await SharedPreferences.getInstance();
    final cartella = kIsWeb ? null : Directory('${(await getApplicationSupportDirectory()).path}/gioco');
    await cartella?.create(recursive: true);
    Future<String> testo(String f) => rootBundle.loadString('assets/dati/$f', cache: false);
    final voc = await testo('vocabolario.txt');
    final vet = (await rootBundle.load('assets/dati/vettori.bin')).buffer.asUint8List();
    Uint8List aff;
    if (kIsWeb) {
      final parti = await Future.wait([for (final n in [0, 1]) rootBundle.load('assets/dati/affinita.bin.$n')]);
      final bytes = BytesBuilder(copy: false);
      for (final parte in parti) { bytes.add(Uint8List.sublistView(parte)); }
      aff = bytes.takeBytes();
    } else {
      aff = Uint8List.sublistView(await rootBundle.load('assets/dati/affinita.bin'));
    }
    final motivi = await rootBundle.load('assets/dati/motivi_affinita.gz');
    var datiMotivi = Uint8List.sublistView(motivi);
    // archivio delle percentuali aggiornato dal server (13/12/2026): se il telefono ne ha già scaricato
    // uno valido per questa build si usa quello, altrimenti quello incluso (vedi ArchivioAffinita)
    Map<String, dynamic>? intestazioneInclusa;
    var archivioSalvato = false;
    if (!kIsWeb && cartella != null) {
      try {
        intestazioneInclusa = Percentuali.intestazione(aff);
        final salvato = await ArchivioAffinita(cartella, prefs).salvato(intestazioneInclusa, '\n'.allMatches(voc).length + 1);
        if (salvato != null) {
          aff = salvato.archivio;
          datiMotivi = salvato.motivi;
          archivioSalvato = true;
        }
      } catch (_) {}
    }
    final indice = jsonDecode(await testo('versioni_cataloghi.json'));
    Future<String> catalogoIncluso(String nome) {
      verificaFormato(indice, nome);
      return testo(nome);
    }
    final (plu, sin, cat) = await (
      catalogoIncluso('plurali.json'),
      catalogoIncluso('sinonimi.json'),
      catalogoIncluso('enigmi.json'),
    ).wait;
    Map<String, String> temi = {};
    try {
      temi = temiCatalogo(jsonDecode(await catalogoIncluso('temi.json')));
    } catch (_) {}
    Effetti.carica(prefs);
    GraficaVfx.carica(prefs);
    await Stagioni.carica();
    Sasd preparaMotore() => Sasd.daDati(vocabolario: voc, vettori: vet, archivioPercentuali: aff, motiviAffinita: datiMotivi, plurali: plu, sinonimi: sin);
    final sasd = kIsWeb ? preparaMotore() : await Isolate.run(preparaMotore);
    String? lingueEnigmi;
    try { lingueEnigmi = await catalogoIncluso('enigmi_lingue.json'); } catch (_) {}
    final catalogo = Catalogo.daJson(cat, lingue: lingueEnigmi);
    // enigmi nella lingua del giocatore (stessa parola per tutti), e di nuovo se la cambia in Impostazioni
    catalogo.usaLingua(Lingua.codice.value);
    Lingua.codice.addListener(() => catalogo.usaLingua(Lingua.codice.value));
    final server = serverGioco();
    final g = Gioco._(sasd, catalogo, Progressi(prefs), FeedbackGioco.crea(cartella, prefs, ArchivioTelefono(prefs), server), server, cartella, prefs);
    g._intestazioneInclusa = intestazioneInclusa;
    g._archivioSalvatoInUso = archivioSalvato;
    // dati del telefono separati per account (Posta, riepilogo…): alla prima apertura si assegnano all'account attuale
    await DatiAccount.allinea(prefs, g.account.registrato ? g.account.codice : '');
    // caldo/freddo nella lingua del giocatore: dal telefono se c'è già, altrimenti si scarica in sottofondo
    // (finché non è pronto PortaMotore copre l'app: mai caldo/freddo italiano in un'altra lingua)
    final avvioMotore = g.usaMotoreLingua(Lingua.codice.value);
    if (g._motoreSulTelefono(Lingua.codice.value)) await avvioMotore;
    Lingua.codice.addListener(() => g.usaMotoreLingua(Lingua.codice.value));
    riprovaMotore = () => g.usaMotoreLingua(Lingua.codice.value);
    // commenti dei personaggi e aiuti extra del motore nella lingua del giocatore
    traduciMotore = (testo, valori) => tr(testo, valori);
    decimaleMotore = Lingua.decimale;
    g.temi.addAll(temi);
    g.categorie = await Categorie.carica(prefs);
    g._caricaEquivalenze();
    g._caricaAehtraLocali();
    applicaAspetto(g.progressi);
    Notte.carica(prefs);
    TemaFesta.carica(prefs);
    try {
      final m = prefs.getString('affinity-catalogo-modifiche');
      if (m != null) g._applicaModifiche(jsonDecode(m) as Map<String, dynamic>);
    } catch (_) {}
    return g;
  }

  File? get _fileAehtra => cartella == null ? null : File('${cartella!.path}/enigmi_aehtra.json');
  static const _cacheEnigmi = 'allusive-enigmi-approvati';

  void _caricaAehtraLocali() {
    try {
      final file = _fileAehtra;
      // dalla 0.5 valgono solo gli enigmi approvati: quelli scaricati prima si buttano una volta
      if (prefs.getBool('affinity-enigmi-optin') != true) {
        if (file != null && file.existsSync()) file.deleteSync();
        if (kIsWeb) prefs.remove(_cacheEnigmi);
        prefs.setBool('affinity-enigmi-optin', true);
        return;
      }
      final testo = file == null ? prefs.getString(_cacheEnigmi) : (file.existsSync() ? file.readAsStringSync() : null);
      if (testo == null) return;
      final l = jsonDecode(testo) as List;
      catalogo.aggiungiAehtra([for (final e in l) Enigma.daJson(e as Map<String, dynamic>)]);
    } catch (_) {}
  }

  /// Scarica dal server gli enigmi di Mira approvati dall'admin (opt-in: solo quelli).
  /// Sostituisce quelli sul telefono, così valgono anche le correzioni e le esclusioni.
  /// Restituisce quanti sono arrivati di nuovo.
  Future<int> scaricaEnigmiAehtra() async {
    try {
      final r = await server.get('/api/enigmi?approvati=1');
      if (r.statusCode != 200) return 0;
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final approvati = <Enigma>[];
      for (final e in j['enigmi'] as List? ?? const []) {
        try {
          approvati.add(Enigma.daJson({...Map<String, dynamic>.from(e as Map), 'autore': 'aehtra'}));
        } catch (_) {}
      }
      final n = catalogo.sostituisciAehtra(approvati);
      final testo = jsonEncode(catalogo.tuttiAehtra.map((e) => e.toJson()).toList());
      final file = _fileAehtra;
      if (file == null) { await prefs.setString(_cacheEnigmi, testo); } else { await file.writeAsString(testo); }
      return n;
    } catch (_) {
      return 0;
    }
  }

  /// Mappa universale: contatori mondiali di tutte le parole (dal server).
  Future<Map<String, dynamic>?> scaricaMappa() async {
    try {
      final r = await server.get('/api/mappa', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  /// Dettaglio di una parola accesa: scopritore e parole usate per arrivarci.
  Future<Map<String, dynamic>?> parolaMappa(String parola) async {
    try {
      final r = await server.get('/api/mappa/parola?p=${Uri.encodeQueryComponent(parola)}', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) return null;
      return jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  final _chiusure = Expando<Future<Ricompensa>>();
  Future<Ricompensa> fine(Partita p, {bool avventura = false, bool libera = false}) =>
      _chiusure[p] ??= _fine(p, avventura, libera);

  Future<Ricompensa> _fine(Partita p, bool avventura, bool libera) async {
    final sessione = (account.token, account.codice);
    final secondi = p.durata.inSeconds;
    if (p.modo == Modo.daily && AspettoRemoto.funzione('daily_ieri')) {
      // Un confronto personale resta sul dispositivo, separato per profilo.
      unawaited(ricordaPiste(prefs, Progressi.giorno(oggiDaily), p, catalogo));
    }
    progressi.segnaGiocato(p.enigma.id);
    progressi.storico = [
      {
        'id': p.enigma.id,
        'p': p.enigma.parola,
        'r': p.risolta,
        'i': p.indiziUsati,
        't': p.tentativi.length,
        's': secondi,
        'm': p.modo.name,
        'l': p.enigma.lingua,
        if (libera && !avventura && p.modo == Modo.classic) ...{
          'libera': true,
          'fascia': Progressi.valoreDifficolta(p.difficoltaPunti),
          if (temaDi(p.enigma) case final tema?) 'tema': tema,
          if (progressi.risolti.contains(p.enigma.id)) 'ripasso': true,
        },
        'q': DateTime.now().toIso8601String().substring(0, 16),
        'b': p.tentativi.isEmpty ? 0 : p.tentativi.map((t) => t.percentuale).reduce(math.max).round(),
      },
      ...progressi.storico,
    ].take(150).toList();
    if (libera && AspettoRemoto.funzione('mira_personale') && CoachGioco.attivo &&
        CoachGioco.scelto(prefs) == null) {
      final battuta = BattutaMira.scegli(progressi.storico, Lingua.codice.value);
      if (battuta != null) progressi.storico.first['mira'] = battuta.name;
    }
    Obiettivi.partita(progressi, p);
    Stagioni.partita(progressi, p);
    MissioniStagione.partita(this, p);
    if (!avventura && account.registrato) {
      // idea 33: la partita conta per la lega della settimana (il server controlla che sia credibile)
      account.accInCoda('lega-partita', {
        'risolta': p.risolta,
        'indizi': p.indiziUsati,
        'tentativi': p.tentativi.length,
        'secondi': secondi,
        'modo': p.modo.name,
        'elo': progressi.livelloOnesto,
        'grado': progressi.grado,
        if (p.risolta) 'parola': p.enigma.parola,
        'enigma': p.enigma.id,
      });
    }
    // economia sul server: le monete della partita le calcola il server, una volta per enigma (ID stabile della partita)
    final invio = account.economiaAttiva && account.registrato ? account.ricevutaPartita({
      'partita': '${p.enigma.id}-${p.inizio.microsecondsSinceEpoch}',
      'enigma': p.enigma.id,
      'tentativi': p.tentativi.length.clamp(1, 500),
      'indizi': p.indiziUsati,
      'secondi': secondi,
      'risolta': p.risolta,
      'extraSvelati': p.extraSvelati,
    }) : null;
    final r = await progressi.registra(p, tema: temaDi(p.enigma), difficolta: difficoltaDi(p.enigma),
        oggiDaily: oggiDaily, saldoServer: invio != null, accreditoPartita: invio?.then((r) => r?.monete),
        dettaglioPartita: invio);
    if (sessione != (account.token, account.codice)) return r;
    // cornice della festa in corso (Natale, Capodanno…): tua per sempre giocando durante la festa
    if (CorniciSpeciali.dopoPartita(progressi).isNotEmpty) await progressi.salva();
    if (p.modo == Modo.daily) {
      aggiornaWidget();
      if (r.scudiUsati > 0) unawaited(segnaSerie('scudo', progressi.serieDaily));
      if (r.seriePersa > 0) unawaited(segnaSerie('fermata', r.seriePersa));
    }
    if (sessione != (account.token, account.codice)) return r;
    await feedback.aggiungi({
      'tipo': 'partita',
      if (account.registrato) 'giocatore': account.nick,
      'modo': p.modo.name,
      'enigma': p.enigma.id,
      // statistiche e mappa sul server restano per parola italiana (stessa parola in tutte le lingue)
      'parola': p.enigma.parolaItaliana,
      'lingua': p.enigma.lingua,
      if (p.enigma.lingua != 'it') 'parolaLingua': p.enigma.parola,
      'autore': p.enigma.autore,
      'risolta': p.risolta,
      'indizi': p.indiziUsati,
      'secondi': secondi,
      'tentativi': [for (final t in p.tentativi) [t.parola, t.percentuale]],
      'extra': p.extraSvelati,
      'elo': progressi.livelloOnesto,
    });
    feedback.invia();
    return r;
  }
}
