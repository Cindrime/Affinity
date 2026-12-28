import '../widget/volto_duello.dart';
import '../widget/scultura_3d.dart' show Reazione3D;
import '../widget/scena_musica.dart';
import '../widget/cartiglio_arena.dart';
import '../widget/scelta_affinity.dart';
import 'benvenuto.dart' show InvitoAccount;
import '../widget/scena_destinazione.dart';
import '../widget/pista_duello.dart' show TestataEsito, CambioArena, movimentoArena, BaglioreArena;
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/effetti.dart';
import '../servizi/ritmo.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/replay_coppia.dart';
import 'round_stanza.dart';
import 'tempo_stanza.dart';
import '../widget/trionfo.dart';
import '../servizi/lingua.dart';

/// Un punto per round vinto. Non si presume una rimonta da un pareggio,
/// da un ritiro o da una sequenza incompleta.
bool rimontaCoppia(List<Map> esiti, Object? squadra, Object? totale) {
  if ((squadra != 'A' && squadra != 'B') || esiti.length != totale) return false;
  var vantaggio = 0, inSvantaggio = false;
  for (final (i, turno) in esiti.indexed) {
    final vince = turno['vince'];
    if (turno['round'] != i || !const ['A', 'B', '-'].contains(vince)) return false;
    if (vince != '-') vantaggio += vince == squadra ? 1 : -1;
    if (vantaggio < 0) inSvantaggio = true;
  }
  return inSvantaggio && vantaggio > 0;
}

/// Suono e titolo derivano dal medesimo esito ufficiale, anche alla ripresa.
bool rimontaStanza(Map s) {
  if (s['finito'] != true || s['modo'] != '2v2' || s['variante'] == 'intesa' ||
      s['motivo'] == 'ritiro' || !AspettoRemoto.funzione('replay_sfide') ||
      !AspettoRemoto.funzione('vittorie_astrali')) return false;
  final giocatori = s['giocatori'], esiti = s['esiti'];
  if (giocatori is! List || esiti is! List) return false;
  final io = giocatori.whereType<Map>().where((x) => x['io'] == true).firstOrNull;
  return io != null && io['uscito'] != true && io['squadra'] == s['vince'] &&
      rimontaCoppia(esiti.whereType<Map>().toList(), io['squadra'], s['totale']);
}

Color _tintaSquadra(Object? squadra) => squadra == 'A' ? kCiano : const Color(0xFFFFBBAA);

// Il totale di squadra è arrotondato una sola volta, dopo la somma.
String _puntiSquadra(Map riga, Map esito) {
  final contributo = riga['contributo'];
  if (contributo is num) {
    return "${Lingua.decimale(contributo, contributo % 1 == 0 ? 0 : 2)} pt";
  }
  // I vecchi riepiloghi contengono solo gli interi, senza i decimali originali.
  final squadra = riga['squadra'];
  final totale = esito[squadra];
  final somma = (esito['righe'] as List).whereType<Map>()
      .where((r) => r['squadra'] == squadra)
      .fold<num>(0, (v, r) => v + (r['valore'] as num));
  final circa = totale is num && totale != somma;
  return "${circa ? '≈ ' : ''}${riga['valore']} pt";
}

// In Cormorant le cifre da testo scendono sotto la riga. Codici e posti
// usano cifre allineate di uguale larghezza, leggibili anche a distanza.
const _cifreArena = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

/// La tessera conserva anche i codici con zeri iniziali.
class CodiceInvito extends StatelessWidget {
  final String codice;
  final String? testo;
  final double dimensione;
  const CodiceInvito(this.codice, {super.key, this.testo, this.dimensione = 32});

  Future<void> _copia(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: codice));
      if (!context.mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr('Codice copiato')), duration: const Duration(seconds: 2)));
    } catch (_) {
      if (!context.mounted) return;
      // Anche se il browser blocca gli appunti si può selezionare il codice.
      await showDialog<void>(context: context, builder: (c) => AlertDialog(
        title: Text(tr('Copia il codice')),
        content: SelectableText(codice, style: serif(24, color: kOroChiaro).copyWith(fontFeatures: _cifreArena)),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Chiudi')))],
      ));
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1),
    child: Tooltip(message: tr('Copia il codice'), child: OutlinedButton(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        side: BorderSide.none,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2)),
      onPressed: () => _copia(context),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Flexible(child: Text(testo ?? codice, textAlign: TextAlign.center,
          style: serif(dimensione, color: kOroChiaro, spacing: .045).copyWith(fontFeatures: _cifreArena))),
        const SizedBox(width: 8),
        const Icon(Icons.copy_rounded, size: 17, color: kCiano),
      ]),
    )),
  );
}

/// La classifica rispetta l'ordine del server a parità di punti. Per
/// confrontarla con la precedente basta togliere l'ultimo accredito.
/// Non si stimano piazzamenti durante il primo turno o in caso di ritiro.
Map<Object?, int> _posizioniPrecedenti(List<Map<String, dynamic>> giocatori, List<Map<String, dynamic>> esiti) {
  if (esiti.length < 2) return const {};
  final righe = esiti.last['righe'];
  if (righe is! List) return const {};
  final accrediti = {for (final r in righe.whereType<Map>())
    if (r['punti'] is num) r['nick']: r['punti'] as num};
  if (!giocatori.every((g) => accrediti.containsKey(g['nick']))) return const {};
  num prima(int i) => (giocatori[i]['punti'] as num) - accrediti[giocatori[i]['nick']]!;
  final indici = List.generate(giocatori.length, (i) => i)..sort((a, b) {
    final confronto = prima(b).compareTo(prima(a));
    return confronto == 0 ? a.compareTo(b) : confronto;
  });
  // Una parità precedente non si può risolvere con l’ordine d’ingresso.
  // Senza i decimali del turno precedente non mostriamo frecce ipotetiche.
  return {for (final (posto, i) in indici.indexed)
    if ((posto == 0 || prima(indici[posto-1]) != prima(i)) &&
        (posto == indici.length-1 || prima(indici[posto+1]) != prima(i)))
      giocatori[i]['nick']: posto + 1};
}

/// Un solo timer per lettura. In pausa lo eliminiamo del tutto, al ritorno
/// verifichiamo subito lo stato e ripartiamo con un intervallo intero.
class CicloMultiplayer with WidgetsBindingObserver {
  final Duration intervallo;
  final void Function(CicloMultiplayer) aggiorna;
  final _tempo = Stopwatch()..start();
  Timer? _timer;
  bool _chiuso = false, _inLettura = false;
  int _pausa = 0;
  int _trascorsi = 0, _errori = 0;

  CicloMultiplayer(this.intervallo, this.aggiorna, {bool subito = false}) {
    WidgetsBinding.instance.addObserver(this);
    final stato = WidgetsBinding.instance.lifecycleState;
    if (stato == null || stato == AppLifecycleState.resumed) {
      _avvia();
      if (subito) aggiorna(this);
    }
  }

  bool get attivo => !_chiuso;
  int get secondi => math.max(_trascorsi, _tempo.elapsed.inSeconds);

  /// Una sola lettura per volta, anche con una rete più lenta del timer.
  /// Una risposta partita prima della pausa non può aprire una partita.
  /// Se nel frattempo siamo già rientrati, rileggiamo lo stato una sola
  /// volta senza accodare i tick mancati. Non usare per mosse o comandi.
  Future<T?> leggi<T extends Object>(Future<T> Function() richiesta) async {
    if (_inLettura || _timer == null) return null;
    _inLettura = true;
    try {
      while (_timer != null) {
        final inizio = _pausa;
        final dati = await richiesta();
        if (_timer == null) return null;
        if (inizio == _pausa) return dati;
      }
      return null;
    } finally {
      _inLettura = false;
    }
  }

  void _avvia() {
    final prima = secondi;
    final passo = intervallo * (_errori >= 2 ? 2 : 1);
    _timer = Timer.periodic(passo, (t) {
      _trascorsi = prima + passo.inSeconds * t.tick;
      aggiorna(this);
    });
  }

  // Dopo due errori consecutivi dimezziamo le richieste. Una risposta
  // valida ripristina la frequenza originale, anche durante lo stesso round.
  void risposta(bool valida) {
    final lento = _errori >= 2;
    _errori = valida ? 0 : _errori + 1;
    if (_timer != null && lento != (_errori >= 2)) {
      _timer!.cancel();
      _avvia();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_chiuso) return;
    if (state != AppLifecycleState.resumed) {
      if (_timer != null) _pausa++;
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      _errori = 0;
      _avvia();
      aggiorna(this);
    }
  }

  void cancel() {
    if (_chiuso) return;
    _chiuso = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
    _tempo.stop();
  }
}

// Confronto strutturale, senza serializzare due volte le risposte JSON.
bool _uguali(Object? a, Object? b) {
  if (a == b) return true;
  if (a is List && b is List && a.length == b.length) {
    for (var i = 0; i < a.length; i++) {
      if (!_uguali(a[i], b[i])) return false;
    }
    return true;
  }
  if (a is Map && b is Map && a.length == b.length) {
    return a.keys.every((k) => b.containsKey(k) && _uguali(a[k], b[k]));
  }
  return false;
}

/// Idee 6 e 7: stanze online. «2 contro 2» (4 giocatori, 3 enigmi, un punto per enigma vinto)
/// e «Battaglia» (da 3 a 10, 5 enigmi, punti per posizione). 2 minuti a enigma, tutti nello stesso momento.
class SchermataStanze extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;

  /// Stanza del club: crea subito una battaglia e la segnala al club, oppure entra in quella col codice.
  final bool perClub;
  final String? codiceIniziale;
  const SchermataStanze({super.key, required this.gioco, this.prova, this.perClub = false, this.codiceIniziale});

  static String chiaveRipresa(Gioco g) => 'stanza-ripresa:${g.account.codice}';

  /// Codice della stanza lasciata aperta quando l'app è stata chiusa (chi esce col tasto Indietro lascia il posto).
  static String? salvata(Gioco g) {
    final [codice, quando] = switch (g.prefs.getString(chiaveRipresa(g))?.split('|')) {
      final List<String> parti when parti.length == 2 => parti,
      _ => const ['', '0'],
    };
    final eta = DateTime.now().millisecondsSinceEpoch - (int.tryParse(quando) ?? 0);
    return codice.length == 5 && eta < 3600000 ? codice : null;
  }
  @override
  State<SchermataStanze> createState() => _SchermataStanzeState();
}

class _SchermataStanzeState extends State<SchermataStanze> with ScenaMusica<SchermataStanze> {
  @override
  String get scenaMusica => 'battaglia';

  final _codice = TextEditingController();
  Map<String, dynamic>? _s;
  String? _errore;
  CicloMultiplayer? _t;
  bool _inPartita = false, _conCodice = false;
  bool _occupato = false;
  int _roundGiocato = -1;
  Map<String, dynamic>? _finaleDaConfermare;
  bool _invioFinale = false;
  int _richiesta = 0, _applicata = 0;
  // La partita e la stanza osservano la stessa risposta del server.
  ValueNotifier<bool>? _fineRound;
  final _diretta = ValueNotifier<Map<String, dynamic>?>(null);
  final _tempo = TempoStanza();
  final _riscontro = ValueNotifier<String?>(null);
  int _numeroInvio = 0;
  bool _finaleRegistrata = false;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _s = widget.prova;
    if (widget.prova == null && widget.codiceIniziale != null) {
      _codice.text = widget.codiceIniziale!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _entra());
    } else if (widget.prova == null && widget.perClub) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _crea('battaglia'));
    }
  }

  @override
  void dispose() {
    _t?.cancel();
    _diretta.dispose();
    _tempo.dispose();
    _riscontro.dispose();
    _codice.dispose();
    // chi lascia la stanza (anche a partita iniziata) esce davvero: i round non lo aspettano più
    if (_s != null && widget.prova == null) {
      unawaited(g.prefs.remove(SchermataStanze.chiaveRipresa(g)));
      if (_s!['finito'] != true) g.account.accOnline('stanza-esci', {'codice': _s!['codice']});
    }
    super.dispose();
  }

  Future<void> _aggiorna() async {
    if (_occupato || !Ritmo.inPrimoPiano || !mounted || _s?['finito'] == true) return;
    await _chiama('stanza-stato');
  }

  Future<void> _esegui(Future<void> Function() azione) async {
    if (!mounted || _occupato) return;
    setState(() { _occupato = true; _errore = null; });
    try {
      await azione();
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  void _segui() {
    _t?.cancel();
    if (_s?['finito'] != true) {
      _t = CicloMultiplayer(const Duration(seconds: 2), (_) => _aggiorna());
    }
  }

  Future<void> _chiama(String rotta, [Map<String, dynamic>? extra]) async {
    final richiesta = ++_richiesta;
    final lettura = rotta == 'stanza-stato';
    Future<(Map<String, dynamic>?, String?)> invia() =>
        g.account.accOnline(rotta, {if (_s != null) 'codice': _s!['codice'], ...?extra});
    final risposta = lettura ? await _t?.leggi(invia) : await invia();
    if (risposta == null || !mounted || richiesta <= _applicata || _s?['finito'] == true) return;
    final (j, e) = risposta;
    if (lettura) _t?.risposta(e == null && j?['stanza'] is Map);
    if (e != null || j?['stanza'] is! Map) {
      final avviso = e ?? tr('Errore del server.');
      _applicata = richiesta;
      if (avviso != _errore) {
        setState(() => _errore = avviso);
        if (_inPartita) _diretta.value = {...?_s, 'avvisoRete': avviso};
      }
      return;
    }
    final nuova = Map<String, dynamic>.from(j!['stanza'] as Map);
    if ((nuova['round'] as num) < (_s?['round'] as num? ?? -1)) return;
    _applicata = richiesta;
    final cambiata = !_inPartita && (_errore != null || _finaleDaConfermare != null || !_uguali(_s, nuova));
    _errore = null;
    final cambiaTurno = _s?['round'] != nuova['round'] || nuova['finito'] == true;
    _s = nuova;
    if (cambiaTurno) {
      _finaleRegistrata = false;
      _numeroInvio++;
      _riscontro.value = null;
      _fineRound?.value = true;
    }
    _tempo.allinea(nuova);
    if (nuova['finito'] == true) {
      unawaited(Effetti.suono(rimontaStanza(nuova) ? 'grado' : 'corona'));
      _t?.cancel();
      unawaited(g.prefs.remove(SchermataStanze.chiaveRipresa(g)));
    }
    // In partita la classifica è coperta. La barra mostra il conto alla
    // rovescia solo negli ultimi 10 s e deve sempre segnalare la fine.
    if (cambiata) setState(() {});
    final barra = _diretta.value;
    int? conto(Map? stato) {
      final secondi = (stato?['resta'] as num?)?.toInt();
      return secondi != null && secondi > 0 && secondi <= 10 ? secondi : null;
    }
    if (barra == null || barra['avvisoRete'] != null ||
        barra['finito'] != nuova['finito'] || barra['round'] != nuova['round'] ||
        conto(barra) != conto(nuova) ||
        !_uguali(barra['giocatori'], nuova['giocatori'])) {
      _diretta.value = nuova;
    }
    final sospesa = _finaleDaConfermare;
    if (sospesa != null) {
      if (!_stessoRound(sospesa) || (nuova['giocatori'] as List).whereType<Map>().any((g) => g['io'] == true && g['risolta'] == true)) {
        _finaleRegistrata = _stessoRound(sospesa);
        _finaleDaConfermare = null;
        _invioFinale = false;
        _riscontro.value = null;
      } else if (!_invioFinale) {
        unawaited(_inviaFinale(sospesa));
      }
    }
    _forseGioca();
  }

  bool _stessoRound(Map<String, dynamic> dati) => _s?['finito'] != true &&
      _s?['codice'] == dati['codice'] && _s?['round'] == dati['round'] && _s?['enigma'] == dati['enigma'];

  // Una risposta lenta non può sostituire la conferma di un invio più recente.
  Future<void> _inviaProgresso(Map<String, dynamic> dati) async {
    if (!mounted || !_stessoRound(dati) || _finaleRegistrata || _finaleDaConfermare != null) return;
    final invio = ++_numeroInvio;
    _riscontro.value = tr('Invio in corso…');
    final (j, errore) = await g.account.accOnline('stanza-mossa', dati);
    if (!mounted || invio != _numeroInvio || !_stessoRound(dati)) return;
    _riscontro.value = errore == null && j?['ok'] == true
        ? null : tr('Progresso locale. Lo invieremo con la prossima parola.');
  }

  // Una sola mossa terminale per round. Un errore di rete si recupera al
  // prossimo aggiornamento della stanza, senza ripetere mosse già scadute.
  Future<void> _inviaFinale(Map<String, dynamic> dati) async {
    if (!mounted || _invioFinale || _finaleRegistrata || !_stessoRound(dati)) return;
    _invioFinale = true;
    _numeroInvio++;
    _riscontro.value = tr('Una mossa è in attesa di conferma.');
    if (_finaleDaConfermare == null) setState(() => _finaleDaConfermare = dati);
    final (j, errore) = await g.account.accOnline('stanza-mossa', dati);
    if (!mounted || !identical(_finaleDaConfermare, dati)) return;
    _invioFinale = false;
    if (errore == null && j?['ok'] == true) {
      _finaleRegistrata = true;
      _riscontro.value = null;
      setState(() => _finaleDaConfermare = null);
    }
  }

  Future<void> _crea(String modo, {String? variante}) => _esegui(() async {
    final quanti = modo == 'battaglia' ? 5 : 3;
    final catalogo = g.catalogo;
    final base = [...catalogo.liberi.where((e) {
      if (e.parola.contains(' ')) return false;
      if (variante == null) return true;
      // I due compagni possono giocare in lingue diverse: tutti devono
      // avere gli stessi slot, anche dopo un cambio di lingua.
      if (catalogo.aehtra.contains(e) || !e.inTutteLeLingue) return false;
      return Enigma.lingueGioco.every((l) {
        final versione = e.inLingua(l);
        return versione.indizi.length >= (variante == 'intesa' ? 5 : 3) && !versione.parola.contains(' ');
      });
    })]..shuffle(math.Random());
    if (base.isEmpty || (variante != null && base.length < quanti)) {
      setState(() => _errore = tr('Catalogo non disponibile.'));
      return;
    }
    final ord = base.take(40).toList()
      ..sort((a, b) => Progressi.valoreDifficolta(g.difficoltaDi(a)).compareTo(Progressi.valoreDifficolta(g.difficoltaDi(b))));
    // dal più facile al più difficile, presi a intervalli regolari
    final enigmi = [for (var i = 0; i < quanti; i++) ord[(i * (ord.length - 1) / math.max(1, quanti - 1)).round()].id];
    await _apri('stanza-crea', {'modo': modo, 'enigmi': enigmi,
      if (variante != null) 'variante': variante});
  });

  Future<void> _entra() => _esegui(() async {
    final c = _codice.text.replaceAll(RegExp(r'\D'), '');
    if (c.length != 5) {
      setState(() => _errore = tr('Il codice ha 5 cifre.'));
      return;
    }
    FocusScope.of(context).unfocus();
    await _apri('stanza-entra', {'codice': c});
  });

  Future<void> _apri(String rotta, Map<String, dynamic> dati) async {
    final account = g.account;
    final (j, e) = await account.accOnline(rotta, {
      ...dati, 'varianti': true, 'lingua': Lingua.codice.value,
    });
    final stanza = j?['stanza'];
    if (!mounted) {
      // Uscita durante l'attesa: non lasciare un posto occupato sul server.
      if (stanza is Map && stanza['codice'] != null) {
        await account.accOnline('stanza-esci', {'codice': stanza['codice']});
      }
      return;
    }
    if (e != null || stanza is! Map) {
      // Cancellare il rientro soltanto per rifiuti definitivi del server.
      // Un timeout durante la riconnessione lascia disponibile «Riprendi».
      const irrecuperabili = {
        'Stanza non trovata o scaduta.',
        'Non sei in questa stanza.',
        'La partita in questa stanza è già iniziata.',
      };
      if (rotta == 'stanza-entra' && irrecuperabili.contains(e) &&
          dati['codice'] == SchermataStanze.salvata(g)) {
        unawaited(g.prefs.remove(SchermataStanze.chiaveRipresa(g)));
      }
      setState(() => _errore = e ?? tr('Errore del server.'));
      return;
    }
    if (dati['variante'] != null && stanza['variante'] != dati['variante']) {
      // Un server precedente può ignorare la variante e creare un tavolo normale.
      unawaited(account.accOnline('stanza-esci', {'codice': stanza['codice']}));
      setState(() => _errore = tr('Questa variante non è ancora disponibile sul server.'));
      return;
    }
    setState(() => _s = Map<String, dynamic>.from(stanza));
    _tempo.allinea(stanza);
    if (stanza['finito'] != true) {
      unawaited(g.prefs.setString(SchermataStanze.chiaveRipresa(g),
        '${stanza['codice']}|${DateTime.now().millisecondsSinceEpoch}'));
    }
    if (widget.perClub && rotta == 'stanza-crea') {
      account.acc('club-stanza', {'codice': _s!['codice']});
    }
    _segui();
  }

  /// Appena il round in corso parte, si apre la partita su quell'enigma.
  Future<void> _forseGioca() async {
    final s = _s!;
    if (s['variante'] == 'intesa' || s['variante'] == 'bluff') return;
    final round = (s['round'] as num).toInt();
    if (!Ritmo.inPrimoPiano || _inPartita || s['finito'] == true || round < 0 ||
        round <= _roundGiocato || (s['attesa'] as num) > 0 || _tempo.value <= 0) return;
    // Dopo una riapertura il server può aver già confermato la soluzione.
    // In tal caso aspettiamo gli altri sul tabellone fino al prossimo round.
    if ((s['giocatori'] as List).whereType<Map>().any((p) => p['io'] == true && p['risolta'] == true)) {
      _roundGiocato = round;
      return;
    }
    final e = g.catalogo.liberi.where((x) => x.id == s['enigma']).firstOrNull;
    if (e == null) return;
    _inPartita = true;
    _roundGiocato = round;
    final codice = s['codice'];
    void invia(Partita p, {bool arreso = false}) {
      final dati = <String, dynamic>{
        'codice': codice,
        'round': round,
        'enigma': e.id,
        'best': p.migliore,
        'risolta': p.risolta,
        if (p.risolta && p.tentativi.isNotEmpty) 'parola': p.tentativi.last.parola,
        if (arreso) 'arreso': true,
      };
      if (p.risolta || arreso) {
        unawaited(_inviaFinale(dati));
      } else {
        unawaited(_inviaProgresso(dati));
      }
    }

    final fineRound = ValueNotifier(false);
    _fineRound = fineRound;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, fineRound: fineRound,
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '${tr(s['modo'] == '2v2' ? '2 contro 2' : 'Battaglia').toUpperCase()} · ${round + 1}/${s['totale']}',
        limite: Duration(seconds: math.max(1, (s['resta'] as num).toInt())),
        chiaveBozzaDuello: 'stanza|$codice|$round',
        secondiStanza: _tempo,
        inviiStanza: ValueListenableBuilder<String?>(
          valueListenable: _riscontro,
          builder: (_, testo, __) => testo == null ? const SizedBox.shrink() :
              Semantics(liveRegion: true, child: Text(testo, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: kOroChiaro))),
        ),
        sopra: ValueListenableBuilder<Map<String, dynamic>?>(
          valueListenable: _diretta,
          builder: (context, stato, child) => BarraStanza(stanza: stato ?? s, round: round, tempo: _tempo),
        ),
        onMossa: invia,
        onFine: (p) {
          // La soluzione viene già inviata da onMossa, senza aspettare i premi.
          if (!p.risolta) invia(p, arreso: true);
        },
      ),
    ));
    _fineRound = null;
    fineRound.dispose();
    if (!mounted) return;
    setState(() => _inPartita = false);
    if (_s?['finito'] != true) _aggiorna();
  }

  Widget _inizio() => ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        if (!g.account.registrato) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(
          g.account.nickOnline.isEmpty ? tr('Crea un account per salvare vittorie e classifica.')
            : tr('Giochi come @{nick}. Crea un account per salvare vittorie e classifica.', {'nick': g.account.nickOnline}),
          style: const TextStyle(color: kOroChiaro))),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (codice, titolo) in [(false, tr('Crea stanza')), (true, tr('Entra con codice'))])
            SceltaAffinity(testo: titolo, attiva: _conCodice == codice,
              onTap: () => setState(() { _conCodice = codice; _errore = null; })),
        ]),
        const SizedBox(height: 12),
        if (!_conCodice) ...[
        CartaDestinazione(titolo: tr('2 contro 2'),
          descrizione: tr('Quattro giocatori, 3 enigmi. A ogni enigma si sommano i punti dei compagni. Vince chi conquista più enigmi.'),
          arte: kImgArte('lanterne'), icona: Icons.groups_2_rounded, accento: kCiano,
          azione: tr('Crea la stanza'), onTap: () => _crea('2v2')),
        if (AspettoRemoto.funzione('intesa_2v2')) ...[
          const SizedBox(height: 8),
          CartaDestinazione(titolo: tr('2 contro 2 · Intesa'), descrizione: regoleIntesa,
            arte: kImgArte('lanterne'), icona: Icons.handshake_outlined, accento: kCiano,
            azione: tr('Crea la stanza'), onTap: () => _crea('2v2', variante: 'intesa')),
        ],
        const SizedBox(height: 14),
        CartaDestinazione(titolo: tr('Battaglia'), descrizione: tr('Da 3 a 10 giocatori, 5 enigmi. I primi tre guadagnano 10, 8 e 6 punti. Vince chi totalizza più punti.'),
          arte: kImgArte('arena'), icona: Icons.military_tech_rounded, accento: const Color(0xFFFFB084),
          azione: tr('Crea la battaglia'), onTap: () => _crea('battaglia')),
        if (AspettoRemoto.funzione('bluff_battaglia')) ...[
          const SizedBox(height: 8),
          CartaDestinazione(titolo: tr('Battaglia · Bluff'), descrizione: regoleBluff,
            arte: kImgArte('arena'), icona: Icons.style_outlined, accento: const Color(0xFFFFB084),
            azione: tr('Crea la battaglia'), onTap: () => _crea('battaglia', variante: 'bluff')),
        ],
        ] else ...[
        Semantics(header: true, child: Text(tr('Codice della stanza'), style: serif(18))),
        const SizedBox(height: 6),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _codice,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) { if (_errore != null) setState(() => _errore = null); },
              onSubmitted: (_) => _entra(),
              keyboardType: TextInputType.number,
              maxLength: 5,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: kTesto, fontSize: 20, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: '00000',
                prefixIcon: const Icon(Icons.key_rounded, color: kOroChiaro),
                suffixIcon: const SizedBox.square(dimension: 48),
                filled: true,
                fillColor: const Color(0xFF141832),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          const SizedBox(height: 8),
          PulsanteOro(tr('Entra'), altezza: 50, dimensione: 15, onTap: _entra),
        ]),
        ],
      ]);

  Widget _riga(Map giocatore, {int? posizione, int? precedente}) {
    final squadra = _s!['modo'] == '2v2' ? giocatore['squadra'] : null;
    final io = giocatore['io'] == true;
    final variazione = posizione == null || precedente == null ? 0 : precedente - posizione;
    final colore = squadra != null ? _tintaSquadra(squadra)
        : switch (posizione) {
            1 => kOroChiaro, 2 => const Color(0xFFDCE4FF),
            3 => const Color(0xFFFFBF96), _ => kSmorto,
          };
    return Container(
      key: ValueKey(giocatore['nick']),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 8),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: LinearGradient(colors: [
          Color.alphaBlend(colore.withAlpha(io ? 48 : 22), const Color(0xFF14132D)),
          const Color(0xF114152C),
        ]),
        border: Border.all(color: io ? kBordoOro : Colors.transparent),
      ),
      child: Stack(alignment: Alignment.centerLeft, children: [
        if (variazione > 0) Positioned.fill(child: BaglioreArena(
          key: ValueKey((precedente, posizione)), tinta: colore,
        )),
        Row(children: [
          if (_s!['modo'] == '2v2' || posizione != null) ...[
            Container(
              constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
                color: colore.withAlpha(30)),
              child: Center(child: CambioArena(valore: -(posizione ?? 0),
                child: Text(posizione == null ? '$squadra' : '$posizione',
                  style: TextStyle(color: colore, fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])))),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(child: Text("@${giocatore['nick']}${io ? ' · ${tr('TU')}' : ''}${giocatore['uscito'] == true ? ' · ${tr('uscito')}' : ''}",
              style: TextStyle(color: io ? kOroChiaro : kTesto, fontWeight: io ? FontWeight.w800 : FontWeight.w500))),
          if (posizione != null) ...[
            if (variazione != 0) Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Semantics(
                label: "${tr('Classifica')} · $precedente → $posizione",
                excludeSemantics: true,
                child: CambioArena(valore: variazione, child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(variazione > 0 ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded,
                    size: 15, color: variazione > 0 ? kCiano : const Color(0xFFFFBBAA)),
                  Text('${variazione.abs()}', style: TextStyle(fontWeight: FontWeight.w700,
                    fontSize: 13, color: variazione > 0 ? kCiano : const Color(0xFFFFBBAA))),
                ])),
              ),
            ),
            const SizedBox(width: 6),
            CambioArena(valore: giocatore['punti'] ?? 0,
              child: Text("${giocatore['punti']} pt", style: TextStyle(color: colore, fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
          ],
        ]),
      ]),
    );
  }

  Widget _stanza() {
    final s = _s!;
    final gioc = [for (final x in s['giocatori'] as List) Map<String, dynamic>.from(x as Map)];
    final round = (s['round'] as num).toInt();
    final esiti = [for (final x in s['esiti'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final due = s['modo'] == '2v2';
    final fine = s['finito'] == true;
    final attesa = !fine && round >= 0 ? (s['attesa'] as num) : 0;
    final intesa = s['variante'] == 'intesa', bluff = s['variante'] == 'bluff';
    if ((intesa || bluff) && round >= 0 && !fine && attesa <= 0) {
      final enigma = g.catalogo.liberi.where((e) => e.id == s['enigma']).firstOrNull;
      if (enigma == null || s[intesa ? 'intesa' : 'bluff'] is! Map) {
        return Center(child: AvvisoArena(tr('Catalogo non disponibile.')));
      }
      return RoundStanza(
        key: ValueKey((s['codice'], round, enigma.id)),
        gioco: g, stanza: s, enigma: enigma, tempo: widget.prova == null ? _tempo : null,
        invia: (mossa) async {
          final dati = {
            'codice': s['codice'], 'round': round, 'enigma': enigma.id,
            'lingua': Lingua.codice.value, ...mossa,
          };
          if (!_stessoRound(dati) || _occupato) return false;
          await _esegui(() => _chiama('stanza-mossa', dati));
          return mounted && _errore == null && _stessoRound(dati);
        },
      );
    }
    final io = gioc.where((x) => x['io'] == true).firstOrNull;
    final compagno = gioc.where((x) => x['io'] != true && x['squadra'] == io?['squadra']).firstOrNull;
    final presenti = gioc.where((x) => x['uscito'] != true).toList();
    final mancanti = math.max(0, (due ? 4 : 3) - presenti.length);
    int squadra(String q) => gioc.where((x) => x['squadra'] == q).fold<int>(0, (t, x) => math.max(t, (x['punti'] as num).toInt()));
    final condiviso = fine && !due && !bluff && s['vince'] == '-' &&
        gioc.where((x) => x['posto'] == 1 && (x['punti'] as num) > 0).length > 1;
    bool haVinto(Map x) => condiviso ? x['posto'] == 1 :
        fine && s['vince'] != '-' && s['vince'] == x[due ? 'squadra' : 'nick'];
    final vittoria = io != null && haVinto(io);
    LuceTrionfo? trionfo;
    if (vittoria && s['motivo'] != 'ritiro' && s['vince'] != null) {
      if (s['modo'] == 'battaglia' && gioc.length >= 3) {
        trionfo = LuceTrionfo(Trionfo.battaglia, avversari: gioc.length - 1);
      } else if (rimontaStanza(s)) {
        trionfo = const LuceTrionfo(Trionfo.rimonta);
      }
    }
    final ordineBluff = bluff && fine ? s['ordine'] as List? : null;
    final ufficiale = fine && !due && !bluff && gioc.every((g) => g.containsKey('posto'));
    final ord = [...gioc]..sort((a, b) {
      if (ufficiale) {
        final pa = a['posto'] as int? ?? gioc.length + 1;
        final pb = b['posto'] as int? ?? gioc.length + 1;
        return pa != pb ? pa.compareTo(pb) : gioc.indexOf(a).compareTo(gioc.indexOf(b));
      }
      // Nei ritiri prevale il vincitore comunicato dal server, anche se era in svantaggio.
      if (haVinto(a) != haVinto(b)) return haVinto(a) ? -1 : 1;
      // A parità di punti il server considera le risposte corrette e i tempi.
      if (ordineBluff != null && ordineBluff.length == gioc.length) {
        return ordineBluff.indexOf(a['nick']).compareTo(ordineBluff.indexOf(b['nick']));
      }
      final punti = (b['punti'] as num).compareTo(a['punti'] as num);
      if (punti != 0) return punti;
      if (due) return a['squadra'].toString().compareTo(b['squadra'].toString());
      return gioc.indexOf(a).compareTo(gioc.indexOf(b));
    });
    // Se il podio ha un ex aequo, bastano le righe con i posti reali.
    final podioDistinto = !ufficiale || (ord.length >= 3 &&
        ord[0]['posto'] == 1 && ord[1]['posto'] == 2 && ord[2]['posto'] == 3 &&
        (ord.length == 3 || ord[3]['posto'] != 3));
    final precedenti = due || s['motivo'] == 'ritiro'
        ? const <Object?, int>{} : _posizioniPrecedenti(gioc, esiti);
    final puntiA = squadra('A'), puntiB = squadra('B');
    final vantaggio = puntiA.compareTo(puntiB);
    final ultimo = round == (s['totale'] as num? ?? 0) - 1;
    final obiettivo = due && !fine && ultimo && io != null && (puntiA - puntiB).abs() == 2
        ? (io['squadra'] == (puntiA > puntiB ? 'A' : 'B')
            ? tr('Difendi il 2–0') : tr('Punta al 2–1'))
        : null;
    final risultato = tr('Squadra A {squadra}  ·  Squadra B {squadra2}  (enigmi vinti)',
        {'squadra': puntiA, 'squadra2': puntiB});
    // Apri sempre dal codice d'invito, anche se la carta scelta era in fondo.
    return ListView(key: ValueKey((s['codice'], round, fine)),
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
      if (!fine) CartiglioArena(
        arte: due ? 'lanterne' : 'arena',
        sinistra: due ? _tintaSquadra('A') : const Color(0xFFFF926E),
        destra: due ? _tintaSquadra('B') : kOroChiaro,
        turno: round, totale: (s['totale'] as num?)?.toInt() ?? 0,
        padding: const EdgeInsets.fromLTRB(14, 9, 14, 13),
        child: Column(children: [
          Semantics(header: true, child: Text(intesa ? tr('2 contro 2 · Intesa') : bluff ? tr('Battaglia · Bluff') :
              due ? tr('2 contro 2') : tr('Battaglia'), style: serif(20))),
          CodiceInvito('${s['codice']}', testo: tr('Codice {codice}', {'codice': s['codice']}), dimensione: 22),
          ValueListenableBuilder<int>(valueListenable: _tempo, builder: (_, valore, __) {
            final secondi = widget.prova == null ? valore : (attesa > 0 ? attesa : s['resta']);
            return CambioArena(valore: attesa > 0, child: Text(
              round < 0
                  ? tr('Dai il codice agli altri. {testo}', {'testo': due ? tr('Servono 4 giocatori.') : tr('Da 3 a 10 giocatori.')})
                  : secondi == 0 ? tr('In attesa…')
                  : attesa > 0
                          ? tr('Enigma {v} di {totale} tra {attesa} s…', {'v': round + 1, 'totale': s['totale'], 'attesa': secondi})
                          : tr('Enigma {v} di {totale} in corso · {resta} s', {'v': round + 1, 'totale': s['totale'], 'resta': secondi}),
              textAlign: TextAlign.center,
              style: TextStyle(color: attesa > 0 ? kOroChiaro : kSmorto,
                fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()],
                shadows: attesa > 0 ? const [Shadow(color: Color(0x9FE5A55F), blurRadius: 9)] : null)));
          }),
        ]),
      ),
      const SizedBox(height: 8),
      if (fine)
        TestataEsito(
          volto: vittoria ? voltoInScena(g.progressi.ritratto, Reazione3D.vittoria, 38) : null,
          trionfo: trionfo,
          vittoria: vittoria,
          pareggio: !condiviso && s['vince'] == '-',
          titolo: trionfo?.scena == Trionfo.rimonta ? tr('Rimonta della squadra {squadra}!', {'squadra': s['vince']})
              : condiviso ? (vittoria ? tr('Sei primo a pari merito!') : tr('Primo posto condiviso'))
              : s['vince'] == '-' ? tr('Pareggio!') : due
              ? tr('Vince la squadra {vince}!', {'vince': s['vince']})
              : tr('Vince @{vince}!', {'vince': s['vince']}),
          dettaglio: due
              ? Semantics(label: risultato, excludeSemantics: true,
                  child: _PodioStanza([
                    for (final q in ['A', 'B'])
                      (nome: q, valore: '${squadra(q)}',
                        livello: s['vince'] == '-' ? 2 : s['vince'] == q ? 1 : 3,
                        tinta: _tintaSquadra(q)),
                  ], turni: [for (final e in esiti) e['vince']?.toString() ?? '-']))
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(bluff ? tr('Battaglia · Bluff') : tr('Battaglia'), style: const TextStyle(color: kSmorto, fontWeight: FontWeight.w600)),
                  if (podioDistinto && ord.length >= 3 && s['vince'] != '-' && s['motivo'] != 'ritiro')
                    _PodioStanza([
                      for (final i in [1, 0, 2])
                        (nome: "@${ord[i]['nick']}", valore: "${ord[i]['punti']} pt", livello: i + 1,
                          tinta: const [kOroChiaro, Color(0xFFDCE4FF), Color(0xFFFFBF96)][i]),
                    ]),
                ]),
        ),
      if (fine) const SizedBox(height: 10),
      if (due && fine && !intesa && io != null && s['motivo'] != 'ritiro' && AspettoRemoto.funzione('replay_sfide'))
        SvoltaCoppia(esiti: esiti, squadra: io['squadra'].toString(), mioNick: io['nick'].toString()),
      if (s['finito'] == true && s['motivo'] == 'ritiro')
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(tr('Gli avversari hanno lasciato la partita.'),
              textAlign: TextAlign.center, style: TextStyle(color: kOroChiaro)),
        ),
      if (due && (compagno != null || (round >= 0 && !fine)))
        Pannello(
          opaco: true,
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
          child: Column(children: [
            if (round >= 0 && !fine)
              Stack(alignment: Alignment.center, children: [
                if (vantaggio != 0) Positioned.fill(
                  child: BaglioreArena(
                    key: ValueKey(vantaggio),
                    destra: vantaggio < 0,
                    tinta: _tintaSquadra(vantaggio < 0 ? 'B' : 'A'),
                  )),
                CambioArena(valore: risultato,
                  child: Text(risultato, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro,
                    fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
              ]),
            if (obiettivo != null)
              Text(obiettivo, textAlign: TextAlign.center, style: const TextStyle(color: kCiano)),
            if (compagno != null) ...[
              if (round >= 0 && !fine) const SizedBox(height: 3),
              Text("${tr('Compagno')} · @${compagno['nick']}", textAlign: TextAlign.center,
                style: TextStyle(color: _tintaSquadra(compagno['squadra']), fontWeight: FontWeight.w700)),
            ],
          ]),
        ),
      if (round < 0 && (intesa || bluff))
        Pannello(opaco: true, child: Text(intesa ? regoleIntesa : regoleBluff, style: const TextStyle(color: kTesto))),
      if (round < 0) _TavoloStellare(giocatori: presenti, posti: due ? 4 : 10),
      Semantics(header: true, child: Text(round < 0 ? tr('Nella stanza') : tr('Classifica'), style: serif(19))),
      const SizedBox(height: 6),
      if (round < 0)
        for (final x in gioc) _riga(x)
      else
        for (final (i, x) in ord.indexed)
          _riga(x, posizione: due ? null : ufficiale ? x['posto'] as int? : i + 1, precedente: precedenti[x['nick']]),
      if (round < 0 && s['ioHost'] == true) ...[
        const SizedBox(height: 14),
        Text(mancanti == 0 ? tr('Il tavolo è pronto') :
          tr('Mancano {mancanti} {testo}. Se avvii ora, il tavolo si completa con altri giocatori.', {'mancanti': mancanti, 'testo': trN(mancanti, 'giocatore', 'giocatori')}),
          textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
        const SizedBox(height: 7),
        PulsanteOro(tr('Avvia la partita'), onTap: () => _esegui(() => _chiama('stanza-avvia'))),
      ],
      if (round < 0 && s['ioHost'] != true)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(tr('Aspetta che @{host} avvii la partita.', {'host': s['host']}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
        ),
      if (_finaleDaConfermare != null)
        Semantics(liveRegion: true, child: Text(tr('Una mossa è in attesa di conferma.'),
          textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)))
      else if (!_inPartita && round >= 0 && s['finito'] != true && (s['attesa'] as num) == 0 && round == _roundGiocato)
        Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(tr('Hai finito questo enigma: aspetta gli altri.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto)),
        ),
      for (final e in esiti.reversed)
        Pannello(
          margin: const EdgeInsets.only(top: 12),
          opaco: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(tr('Enigma {e}{testo}', {'e': (e['round'] as num) + 1,
                'testo': due ? ' · A ${e['A']} – B ${e['B']}' : ''}),
                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
              if (due && e['vince'] == '-')
                Text(tr('Pareggio!'), style: const TextStyle(color: kSmorto))
              else if (due && e['vince'] != null)
                Semantics(label: tr('Vince la squadra {vince}!', {'vince': e['vince']}), excludeSemantics: true,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, size: 18, color: kOro),
                    const SizedBox(width: 3),
                    Text('${e['vince']}', style: const TextStyle(color: kOro, fontWeight: FontWeight.w800)),
                  ])),
            ]),
            const SizedBox(height: 6),
            if (intesa || bluff)
              if (g.catalogo.liberi.where((x) => x.id == e['enigma']).firstOrNull case final Enigma concluso)
                Text(tr('La parola è «{parola}».', {'parola': concluso.parola}), style: const TextStyle(color: kCiano)),
            for (final r in (e['righe'] as List).cast<Map>())
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center, children: [
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    if (due) Text("${r['squadra'] ?? ''}  ",
                      style: TextStyle(color: _tintaSquadra(r['squadra']))),
                    Flexible(child: Text("@${r['nick']}", style: TextStyle(
                      color: r['nick'] == io?['nick'] ? kOroChiaro : kTesto))),
                  ]),
                  Wrap(spacing: 8, children: [
                    if (bluff && r['scelta'] != null)
                      Text(r['scelta'] == 'rischia' ? tr('Rischio') : tr('Indizio'), style: const TextStyle(color: kSmorto)),
                    Text(bluff ? (r['risolta'] == true ? tr('trovata') : '–') :
                        r['valore'] >= 100 ? tr('trovata') : "${r['valore']}%",
                      style: const TextStyle(color: kTesto)),
                    Text(due ? _puntiSquadra(r, e) :
                        "${(r['punti'] as num) < 0 ? '' : '+'}${r['punti']} pt",
                      style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                  ]),
                ]),
              ),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(
          scena: _s?['modo'] == 'battaglia' ? 'arena' : 'lanterne',
          luce: _s?['modo'] == 'battaglia' ? const Color(0xFFFF7340) : const Color(0xFF278DCA),
          sfondoAnimato: false,
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: tr('Stanze')),
              if (_occupato) Semantics(liveRegion: true, child:
                  _s?['variante'] != null && (_s?['round'] as num? ?? -1) >= 0
                  ? Text(tr('Invio in corso…'), style: const TextStyle(color: kOroChiaro, fontSize: 13))
                  : movimentoArena(context)
                      ? LinearProgressIndicator(semanticsLabel: tr('Caricamento…'), color: kOro)
                      : Text(tr('Caricamento…'), style: const TextStyle(color: kOroChiaro))),
              if (_errore != null) AvvisoArena(_errore!, rete: _s != null),
              // 16/12/2026: anche gli ospiti (senza account) giocano nelle stanze col codice, come nel duello online;
              // le stanze del club restano agli account. Interruttore admin «Duello online senza account».
              if (!g.account.registrato && widget.prova == null && (widget.perClub || g.account.ospitiSpenti))
                Expanded(child: InvitoAccount(g, tr('Accedi per creare una stanza o entrare con un codice.'), arte: 'arena'))
              else
                Expanded(child: AbsorbPointer(absorbing: _occupato, child: _s == null ? _inizio() : _stanza())),
            ]),
          ),
        ),
      );
}

class _TavoloStellare extends StatelessWidget {
  final List<Map<String, dynamic>> giocatori;
  final int posti;
  const _TavoloStellare({required this.giocatori, required this.posti});

  Color _tintaPosto(int i) {
    if (i >= giocatori.length) return kSmorto;
    if (posti == 4 && giocatori[i]['squadra'] != null) return _tintaSquadra(giocatori[i]['squadra']);
    return kOroChiaro;
  }

  @override
  Widget build(BuildContext context) => SizedBox(height: 160, child: Stack(alignment: Alignment.center, children: [
    FractionallySizedBox(widthFactor: .82, heightFactor: .78, child: DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(80), border: Border.all(color: kBordoOro),
        image: DecorationImage(image: AssetImage(kImgArte(posti == 4 ? 'lanterne' : 'arena')), fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Color(0xBB17132C), BlendMode.srcATop))))),
    CambioArena(valore: giocatori.length, child: Text('${giocatori.length}/$posti',
      style: serif(21, color: kOroChiaro).copyWith(fontFeatures: _cifreArena))),
    for (var i = 0; i < posti; i++)
      Align(alignment: Alignment(.87 * math.sin(2 * math.pi * i / posti), -.88 * math.cos(2 * math.pi * i / posti)),
        child: AnimatedSwitcher(duration: movimentoArena(context) ? const Duration(milliseconds: 320) : Duration.zero,
          child: Tooltip(key: ValueKey((i, i < giocatori.length ? giocatori[i]['nick'] : null)),
            message: i < giocatori.length ? '@${giocatori[i]['nick']}' : tr('Posto libero'),
            child: Container(width: 30, height: 30, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: kInchiostro,
                border: Border.all(color: _tintaPosto(i)),
                boxShadow: [if (i < giocatori.length) BoxShadow(color: _tintaPosto(i).withAlpha(145), blurRadius: 8)]),
              child: i < giocatori.length && (giocatori[i]['nick'] as String?)?.isNotEmpty == true
                  ? FittedBox(fit: BoxFit.scaleDown, child: Text(
                      (giocatori[i]['nick'] as String).characters.first.toUpperCase(),
                      style: TextStyle(color: _tintaPosto(i), fontWeight: FontWeight.w800, fontSize: 14)))
                  : Icon(Icons.star_border_rounded, color: _tintaPosto(i), size: 18))))),
  ]));
}

/// Un solo aggiornamento della stanza alimenta anche la barra. Alla fine
/// lasciamo che il normale riepilogo della parola restituisca il controllo
/// alla classifica, senza aprire un secondo dialogo sopra il primo.
class BarraStanza extends StatelessWidget {
  final Map<String, dynamic> stanza;
  final int round;
  final TempoStanza? tempo;
  const BarraStanza({super.key, required this.stanza, required this.round, this.tempo});

  @override
  Widget build(BuildContext context) {
    if (stanza['finito'] == true || stanza['round'] != round) {
      return Center(child: TextButton.icon(
        icon: const Icon(Icons.leaderboard_outlined),
        label: Text(tr('Classifica')),
        onPressed: () {
          if (ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
        },
      ));
    }
    final giocatori = (stanza['giocatori'] as List).cast<Map>();
    final io = giocatori.where((x) => x['io'] == true).firstOrNull;
    final altri = giocatori.where((x) => x['io'] != true).toList();
    final due = stanza['modo'] == '2v2';
    final compagno = due ? altri.where((x) => x['squadra'] == io?['squadra']).firstOrNull : null;
    final rivali = altri.where((x) => x != compagno).toList();
    final resta = (stanza['resta'] as num?)?.toInt();

    // Battaglia può avere nove avversari. I più vicini alla soluzione
    // restano visibili nel primo gruppo anche sui telefoni piccoli.
    // In 2v2 le corsie restano fisse per riconoscere subito i compagni.
    num distanzaPercorsa(Map x) => x['uscito'] == true ? -1
        : x['risolta'] == true ? 100 : x['best'] as num? ?? 0;
    if (!due) {
      rivali.sort((a, b) {
        final confronto = distanzaPercorsa(b).compareTo(distanzaPercorsa(a));
        return confronto != 0 ? confronto : giocatori.indexOf(a).compareTo(giocatori.indexOf(b));
      });
    }
    final massimo = giocatori.fold<num>(0, (v, x) => math.max(v, distanzaPercorsa(x)));

    Widget scheda(Map x, Color colore) {
      final risolta = x['risolta'] == true && x['uscito'] != true;
      final testa = massimo > 0 && distanzaPercorsa(x) == massimo;
      final valore = x['uscito'] == true ? '–' : x['risolta'] == true ? '✓'
          : formattaPct((x['best'] as num? ?? 0).toDouble());
      final nick = x['nick'].toString();
      final progresso = x['uscito'] == true ? 0.0 : risolta ? 1.0
          : ((x['best'] as num? ?? 0) / 100).clamp(0.0, 1.0);
      final descrizione = "@$nick · ${x['uscito'] == true ? tr('uscito') : risolta ? tr('trovata') : valore}";
      return Semantics(key: ValueKey(nick), label: descrizione, excludeSemantics: true, child: Tooltip(
        message: descrizione,
        child: AnimatedContainer(
          duration: movimentoArena(context) ? const Duration(milliseconds: 280) : Duration.zero,
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Color.alphaBlend(colore.withAlpha(risolta ? 68 : testa ? 56 : 30), const Color(0xFF141832)),
              const Color(0xFF141832),
            ]),
            border: Border.all(color: colore.withAlpha(testa ? 200 : 64)), borderRadius: BorderRadius.circular(10)),
          child: Stack(children: [
            if (testa) Positioned.fill(child: BaglioreArena(tinta: colore)),
            Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              Expanded(child: Text(nick, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(color: kTesto, fontSize: 12,
                  fontWeight: testa ? FontWeight.w700 : FontWeight.w500))),
              const SizedBox(width: 4),
              CambioArena(valore: valore,
                child: Text(valore, style: TextStyle(color: colore, fontWeight: FontWeight.w700, fontSize: 12,
                  fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
            ]),
            const SizedBox(height: 1),
            _TracciaArena(valore: progresso, tinta: colore),
            ]),
          ]),
        ),
      ));
    }

    Widget urgenza(int sec) => sec <= 0 || sec > 10 ? const SizedBox.shrink() :
        Semantics(label: tr('Tempo rimasto: {secondiRimasti} s', {'secondiRimasti': sec}),
          child: _TracciaArena(valore: sec / 10, tinta: sec <= 5 ? const Color(0xFFFF897B) : kArancio,
            urgente: true));

    return LayoutBuilder(builder: (context, box) {
      final colonne = box.maxWidth >= MediaQuery.textScalerOf(context).scale(137) * 2 ? 2 : 1;
      final larghezza = box.maxWidth / colonne;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (stanza['avvisoRete'] case final String avviso)
          AvvisoArena(avviso, compatto: true),
        if (tempo case final t?)
          ValueListenableBuilder<int>(valueListenable: t, builder: (_, sec, __) => urgenza(sec))
        else if (resta != null) urgenza(resta),
        if (compagno != null)
          Row(children: [
            Icon(Icons.group_rounded, color: _tintaSquadra(compagno['squadra']), size: 18),
            const SizedBox(width: 4),
            Flexible(child: Text("${tr('Compagno')} · ${io?['squadra']}",
              style: TextStyle(color: _tintaSquadra(compagno['squadra']), fontWeight: FontWeight.w700, fontSize: 12))),
            Expanded(flex: 2, child: scheda(compagno, _tintaSquadra(compagno['squadra']))),
          ]),
        if (rivali.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.textScalerOf(context).scale(64)),
            child: SingleChildScrollView(
              key: ValueKey((stanza['codice'], round)),
              primary: false,
              child: Wrap(children: [
                for (final x in rivali)
                  SizedBox(key: ValueKey(x['nick']), width: larghezza, child: scheda(x, due ? _tintaSquadra(x['squadra']) : kOroChiaro)),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// L'ultima lettura viene interpolata solo per la pittura. Nessun timer
/// aggiuntivo: il dato accessibile segue lo stesso aggiornamento della stanza.
class _TracciaArena extends StatelessWidget {
  final double valore;
  final Color tinta;
  final bool urgente;
  const _TracciaArena({required this.valore, required this.tinta, this.urgente = false});

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: TweenAnimationBuilder<double>(
      tween: Tween(end: valore),
      duration: movimentoArena(context) ? const Duration(milliseconds: 340) : Duration.zero,
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => CustomPaint(
        foregroundPainter: urgente ? const _TaccheTempo() : null,
        child: Container(
        height: urgente ? 4 : 2,
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: tinta.withAlpha(35), borderRadius: BorderRadius.circular(4)),
        child: FractionallySizedBox(widthFactor: v, child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [tinta.withAlpha(140), tinta, Colors.white],
              stops: const [0, .92, 1]),
            boxShadow: urgente && v > 0 ? [BoxShadow(color: tinta.withAlpha(125), blurRadius: 6)] : null,
            borderRadius: BorderRadius.circular(4),
          ),
          child: const SizedBox.expand(),
        )),
      )),
    ),
  );
}

/// Ciascun tratto vale un secondo. La traccia si legge anche senza colore.
class _TaccheTempo extends CustomPainter {
  const _TaccheTempo();
  @override
  void paint(Canvas canvas, Size size) {
    final taglio = Paint()..color = kInchiostro..strokeWidth = 2;
    for (var i = 1; i < 10; i++) {
      final x = size.width * i / 10;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), taglio);
    }
  }

  @override
  bool shouldRepaint(_TaccheTempo old) => false;
}

/// Il podio usa sempre l'ordine ufficiale, senza ricalcolare i punteggi.
/// Per i nomi completi e i caratteri grandi resta la classifica sottostante.
class _PodioStanza extends StatelessWidget {
  final List<({String nome, String valore, int livello, Color tinta})> posti;
  final List<String> turni;
  const _PodioStanza(this.posti, {this.turni = const []});

  @override
  Widget build(BuildContext context) {
    final animato = movimentoArena(context);
    return ExcludeSemantics(child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final p in posti)
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (p.livello == 1) const Icon(Icons.workspace_premium_rounded, color: kOroChiaro,
                size: 23, shadows: [Shadow(color: kOro, blurRadius: 9)]),
              Text(p.nome, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.tinta)),
              const SizedBox(height: 4),
              RepaintBoundary(child: TweenAnimationBuilder<double>(
                tween: Tween(begin: animato ? 0 : 1, end: 1),
                duration: animato ? const Duration(milliseconds: 650) : Duration.zero,
                curve: Interval((3 - p.livello) * .16, 1, curve: Curves.easeOutCubic),
                builder: (_, v, child) => ClipRect(
                  child: Transform.translate(offset: Offset(0, 72 * (1 - v)), child: child)),
                child: Container(
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.fromLTRB(2, 6, 2, 5),
                  constraints: BoxConstraints(minHeight: 82.0 - 12 * p.livello),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [p.tinta.withAlpha(185), p.tinta.withAlpha(72),
                        const Color(0xED14132E), const Color(0xFF111328)],
                      stops: const [0, .07, .66, 1]),
                    border: Border.all(color: p.tinta.withAlpha(150)),
                  ),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FittedBox(fit: BoxFit.scaleDown,
                      child: Text(p.valore, style: const TextStyle(
                        color: kTesto, fontSize: 16, fontWeight: FontWeight.w800,
                        shadows: [Shadow(color: kInchiostro, blurRadius: 4)]))),
                    if (turni.isNotEmpty)
                      FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                        for (final vincente in turni)
                          Icon(vincente == p.nome ? Icons.star_rounded : Icons.star_border_rounded,
                            color: vincente == p.nome ? p.tinta : kSmorto.withAlpha(140), size: 14),
                      ])),
                  ]),
                ),
              )),
            ]),
          )),
      ],
    ));
  }
}
