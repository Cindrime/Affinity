import 'benvenuto.dart' show InvitoAccount;
import '../widget/pista_duello.dart';
import '../widget/costellazione_tentativi.dart';
import '../widget/sigillo_stellare.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/ritmo.dart';
import '../servizi/aehtra_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/tastiera.dart';
import 'negozio.dart' show Intestazione;
import 'sociale.dart' show SchermataProfiloPubblico;
import '../servizi/voci_classica.dart';
import 'allenamento_temi.dart';
import '../servizi/modi.dart';
import 'partita.dart';
import '../servizi/contenuti_lingua.dart';
import '../servizi/lingua.dart';

void _avviso(BuildContext context, String t, {bool errore = false}) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t),
      backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF241C3A),
    ));

// ---------------------------------------------------------------- idea 2: Lampo

/// Lampo: sessioni da 5 enigmi, 90 secondi l'uno. Ogni parola trovata vale 10 punti più
/// un bonus per il tempo avanzato e per la serie; a fine sessione il totale, il record
/// personale e quello degli amici (dicembre 2026). Le monete restano il bonus di sempre.
Future<void> giocaLampo(BuildContext context, Gioco g) async {
  const limite = Duration(seconds: 90), enigmi = 5;
  final m = Modi(g.progressi);
  var ancora = true;
  while (ancora && context.mounted) {
    var serie = 0, punti = 0, trovate = 0, giocate = 0, moneteLampo = 0, uscito = false;
    while (giocate < enigmi && context.mounted) {
      final e = g.enigmaPerTe(spostamento: -40);
      var bonus = 0, risolta = false;
      final r = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(
          gioco: g,
          enigma: e,
          modo: Modo.classic,
          titolo: '${tr('Lampo').toUpperCase()} · ${giocate + 1}/$enigmi${serie > 0 ? ' · ×${serie + 1}' : ''}',
          etichettaContinua: giocate + 1 < enigmi ? tr('Prossimo enigma') : tr('Vedi il risultato'),
          limite: limite,
          onFine: (p) {
            if (!p.risolta) return;
            risolta = true;
            bonus = ((limite.inSeconds - p.durata.inSeconds).clamp(0, 90) ~/ 3) + serie * 2;
            g.progressi.guadagna('lampo', bonus);
            moneteLampo += bonus;
          },
        ),
      ));
      if (!context.mounted) return;
      giocate++;
      if (risolta) {
        trovate++;
        punti += 10 + bonus;
        serie++;
      } else {
        serie = 0;
      }
      if (r != true) {
        uscito = true;
        break;
      }
    }
    if (!context.mounted || giocate == 0) return;
    final record = await m.fineSessioneLampo(punti);
    if (!context.mounted) return;
    ancora = await showDialog<bool>(
      context: context,
      builder: (c) => _FineLampo(gioco: g, punti: punti, trovate: trovate, giocate: giocate, record: record, moneteLampo: moneteLampo,
          migliore: m.recordLampo, incompleta: uscito && giocate < enigmi),
    ) == true;
  }
}

/// Riepilogo di una sessione Lampo: punti, record personale e record degli amici.
class _FineLampo extends StatelessWidget {
  final Gioco gioco;
  final int punti, trovate, giocate, migliore;
  /// Monete del bonus Lampo (tempo avanzato e serie), oltre a quelle di ogni parola: prima non si vedevano (QA 7/12).
  final int moneteLampo;
  final bool record, incompleta;
  const _FineLampo({required this.gioco, this.moneteLampo = 0, required this.punti, required this.trovate, required this.giocate,
      required this.record, required this.migliore, required this.incompleta});

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFF14102C),
        icon: const Icon(Icons.bolt_rounded, color: Color(0xFFFFD978), size: 44),
        title: Text(record ? tr('Nuovo record!') : tr('Sessione finita'), style: serif(22), textAlign: TextAlign.center),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(trN(punti, '{n} punto', '{n} punti'), style: serif(34, color: kOroChiaro)),
          Text(tr('{trovate} trovate su {giocate}{testo}', {'trovate': trovate, 'giocate': giocate, 'testo': incompleta ? tr(' (sessione interrotta)') : ''}), style: const TextStyle(color: kSmorto)),
          if (moneteLampo > 0) ...[
            const SizedBox(height: 4),
            Text(tr('Bonus Lampo per velocità e serie: +{monete} monete', {'monete': moneteLampo}), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
          ],
          const SizedBox(height: 6),
          Text(tr('Il tuo record: {migliore}', {'migliore': migliore}), style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
          if (gioco.account.registrato) ...[
            const SizedBox(height: 14),
            FutureBuilder<(Map<String, dynamic>?, String?)>(
              future: gioco.account.acc('lampo-amici'),
              builder: (c, snap) {
                final amici = [for (final x in snap.data?.$1?['amici'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: kOro));
                }
                if (amici.isEmpty) return Text(tr('Quando i tuoi amici giocano a Lampo, qui vedi i loro record.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5));
                final righe = [...amici, {'nick': 'Tu', 'record': migliore, 'io': true}]
                  ..sort((a, b) => (b['record'] as num).compareTo(a['record'] as num));
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('Record degli amici'), style: TextStyle(color: kOro, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  for (final (i, x) in righe.take(6).indexed)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(children: [
                        SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(color: kSmorto))),
                        Expanded(child: Text(x['io'] == true ? 'Tu' : '@${x['nick']}',
                            style: TextStyle(color: x['io'] == true ? kOroChiaro : kTesto, fontWeight: x['io'] == true ? FontWeight.w800 : FontWeight.w500))),
                        Text('${x['record']}', style: const TextStyle(color: kTesto)),
                      ]),
                    ),
                ]);
              },
            ),
          ],
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Esci'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Altra sessione'))),
        ],
      );
}

// ---------------------------------------------------------------- idea 6: allenamento sui punti deboli

/// Allenamento: enigmi del tema in cui vai peggio, un po' sotto il tuo livello, per migliorare.
/// Da dicembre 2026 ha una sua schermata, con i progressi del tema e l'enigma personale del giorno.
Future<void> giocaAllenamento(BuildContext context, Gioco g) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAllenamento(gioco: g)));

// ---------------------------------------------------------------- idea 3: parola al contrario

/// Al contrario: conosci la parola e scrivi tu gli indizi (una parola alla volta); Surrexi deve indovinarla.
class SchermataContrario extends StatefulWidget {
  final Gioco gioco;
  const SchermataContrario({super.key, required this.gioco});
  @override
  State<SchermataContrario> createState() => _SchermataContrarioState();
}

class _SchermataContrarioState extends State<SchermataContrario> {
  static const massimo = 5;
  late Enigma _e;
  final List<(String, List<String>)> _giri = [];
  String _scritto = '';
  String? _errore;
  bool _pensa = false, _vinto = false;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _nuova();
  }

  /// Parola facile (più comune) o difficile (più rara, più monete): sceglie il giocatore.
  bool _difficile = false;
  double get _spostamento => _difficile ? 120 : -150;

  void _nuova() {
    var e = g.enigmaPerTe(spostamento: _spostamento);
    for (var i = 0; i < 20 && (!g.sasd.conosce(e.parola) || e.parola.contains(' ')); i++) {
      e = g.enigmaPerTe(spostamento: _spostamento);
    }
    setState(() {
      _e = e;
      _giri.clear();
      _scritto = '';
      _errore = null;
      _vinto = false;
    });
  }

  bool get _finita => _vinto || _giri.length >= massimo;

  Future<void> _invia() async {
    final w = normalizza(_scritto.trim());
    if (w.isEmpty || _finita || _pensa) return;
    String radice(String x) => x.length <= 4 ? x : x.substring(0, x.length - 2);
    String? err;
    if (w.contains(' ')) {
      err = tr('Una parola sola per indizio');
    } else if (!g.sasd.conosce(w)) {
      err = tr('Non conosco «{w}»: prova un\'altra parola', {'w': w});
    } else if (!AehtraGioco.nonSvela(w, _e.parola, _e.forme) || w.startsWith(radice(_e.parola)) || _e.parola.startsWith(radice(w))) {
      err = tr('Troppo facile: non puoi usare la parola stessa!');
    } else if (_giri.any((x) => x.$1 == w)) {
      err = tr('L\'hai già data');
    } else if (!AehtraGioco.pulito(w)) {
      err = tr('Questa parola non va bene');
    }
    if (err != null) {
      setState(() => _errore = err);
      return;
    }
    setState(() {
      _pensa = true;
      _errore = null;
      _scritto = '';
    });
    await Future<void>.delayed(const Duration(milliseconds: 80));
    final indizi = [..._giri.map((x) => x.$1), w];
    final ipotesi = g.sasd.indovina(indizi, quanti: 3, comuni: 16000);
    final forme = g.sasd.formeEsatte(_e);
    final trovata = ipotesi.take(_giri.length + 1 >= 3 ? 3 : 1).any((x) => forme.contains(x) || x == _e.parola);
    if (!mounted) return;
    setState(() {
      _giri.add((w, ipotesi));
      _pensa = false;
      _vinto = trovata;
    });
    if (trovata) {
      final premio = _difficile ? 60 - 8 * (_giri.length - 1) : 40 - 6 * (_giri.length - 1);
      await g.progressi.guadagna('ipotesi', premio);
      Effetti.suono('trovata');
      Effetti.vibra(3);
      if (mounted) _avviso(context, tr('Surrexi ha capito «{parola}» con {giri} indizi: +{premio} monete', {'parola': _e.parola, 'giri': _giri.length, 'premio': premio}));
    } else if (_finita) {
      Effetti.suono('persa');
    } else {
      Effetti.vibra(1);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'osservatorio', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: tr('Al contrario')),
              Expanded(
                child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 8), children: [
                  Pannello(
                    child: Column(children: [
                      SegmentedButton<bool>(
                        segments: [
                          ButtonSegment(value: false, label: Text(tr('Facile')), icon: Icon(Icons.sentiment_satisfied_alt_rounded)),
                          ButtonSegment(value: true, label: Text(tr('Difficile')), icon: Icon(Icons.local_fire_department_rounded)),
                        ],
                        selected: {_difficile},
                        showSelectedIcon: false,
                        onSelectionChanged: _giri.isNotEmpty && !_finita || _pensa ? null : (x) {
                          _difficile = x.first;
                          _nuova();
                        },
                      ),
                      const SizedBox(height: 4),
                      Text(_difficile ? tr('Parole più rare: fino a 60 monete') : tr('Parole più comuni: fino a 40 monete'),
                          style: const TextStyle(color: kSmorto, fontSize: 12)),
                      const SizedBox(height: 10),
                      Text(tr('LA TUA PAROLA SEGRETA'), style: TextStyle(color: kSmorto, letterSpacing: 2, fontSize: 11)),
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown, child: Text(_e.parola.toUpperCase(), maxLines: 1, style: serif(32))),
                      const SizedBox(height: 6),
                      Text(tr('Scrivi un indizio alla volta (una parola). Surrexi prova a indovinare: hai {massimo} indizi.', {'massimo': massimo}),
                          textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _giri.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B1738),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _vinto && i == _giri.length - 1 ? const Color(0xFF66E9AE) : const Color(0xFF3F3578)),
                      ),
                      child: Row(children: [
                        Text('${i + 1}', style: serif(18, color: kOro)),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_giri[i].$1, style: const TextStyle(color: kTesto, fontSize: 17, fontWeight: FontWeight.w600)),
                            Text(
                                _giri[i].$2.isEmpty
                                    ? tr('Surrexi non ha idee…')
                                    : tr('Surrexi pensa: {testo}', {'testo': _giri[i].$2.take(i + 1 >= 3 ? 3 : 1).join(', ')}),
                                style: const TextStyle(color: kCiano, fontSize: 14, fontStyle: FontStyle.italic)),
                          ]),
                        ),
                      ]),
                    ),
                  if (_pensa) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: kOro))),
                  if (_finita)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(children: [
                        Text(_vinto ? tr('Surrexi ha indovinato!') : tr('Surrexi non ci è arrivata'),
                            style: serif(22, color: _vinto ? const Color(0xFF7BE0A0) : kOroChiaro)),
                        const SizedBox(height: 10),
                        PulsanteOro(tr('Un\'altra parola'), onTap: _nuova),
                      ]),
                    ),
                ]),
              ),
              if (!_finita) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    height: 52,
                    width: double.infinity,
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                        color: const Color(0xFF110E26), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFF8A7049))),
                    child: Text(_errore ?? (_scritto.isEmpty ? tr('Indizio {giri} di {massimo}…', {'giri': _giri.length + 1, 'massimo': massimo}) : _scritto),
                        style: TextStyle(
                            color: _errore != null ? kArancio : (_scritto.isEmpty ? const Color(0xFF8D86AB) : kTesto), fontSize: 18)),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.fromLTRB(10, 0, 10, 8),
                  child: Tastiera(
                    attiva: !_pensa,
                    onLettera: (l) => setState(() {
                      _errore = null;
                      if (_scritto.length < 24) _scritto += l;
                    }),
                    onCancella: () => setState(() {
                      _errore = null;
                      if (_scritto.isNotEmpty) _scritto = _scritto.substring(0, _scritto.length - 1);
                    }),
                    onInvio: _invia,
                  ),
                ),
              ],
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- idea 4: duello dal vivo

/// Scelta nel riepilogo di fine duello.
enum _Fine { continua, lobby, rivincita }

/// Duello dal vivo: uno crea il duello e dà il codice, l'altro entra; stesso enigma, vince chi trova prima la parola.
class SchermataDuello extends StatefulWidget {
  final Gioco gioco;

  /// Dal tasto Gioca della Home: parte subito a cercare un avversario (1v1 classificata).
  final bool cercaSubito;

  /// Invita questo amico a un duello dal vivo e aspetta che accetti.
  final String? invita;

  /// Entra nel duello di un invito ricevuto (codice).
  final String? codiceInvito;
  final bool riprendi;

  static String chiaveRipresa(Gioco g) => 'duello-ripresa:${g.account.codice}';
  static Map<String,dynamic>? salvato(Gioco g) {
    if (!g.account.registrato) return null;
    final raw = g.prefs.getString(chiaveRipresa(g));
    if (raw == null) return null;
    try {
      final dati = jsonDecode(raw);
      if (dati is Map<String,dynamic> && dati['creato'] is int &&
          DateTime.now().millisecondsSinceEpoch - (dati['creato'] as int) < 3600000) return dati;
    } on FormatException { return null; }
    return null;
  }

  /// Duello interno del club: amichevole, non cambia il punteggio duelli.
  final bool amichevole;

  /// La Classica è online senza variazioni al rating classificata.
  final bool classificata;
  const SchermataDuello({super.key, required this.gioco, this.cercaSubito = false, this.invita, this.codiceInvito, this.riprendi = false, this.amichevole = false, this.classificata = true});
  @override
  State<SchermataDuello> createState() => _SchermataDuelloState();
}

class _SchermataDuelloState extends State<SchermataDuello> {
  final _duelloConcluso = ValueNotifier(false);
  bool _inArena = false;
  final _codice = TextEditingController();
  final _nickAmico = TextEditingController();
  Map<String, dynamic>? _d;
  Timer? _attesa;
  bool _occupato = false;

  /// Idea 14: ricerca di un avversario casuale (secondi passati), null se non si sta cercando.
  int? _cerca;
  int _ricercaId = 0;

  /// Il duello in corso è nato da una ricerca casuale: a fine partita «Continua» ne cerca subito un altro.
  bool _daRicerca = false;

  Gioco get g => widget.gioco;

  @override
  void dispose() {
    _duelloConcluso.dispose();
    _attesa?.cancel();
    _orologio?.cancel();
    if (_cerca != null && _d != null) g.account.acc('duello-annulla', {'codice': _d!['codice']});
    _codice.dispose();
    _nickAmico.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    if (widget.riprendi) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _riprendi());
      return;
    }
    if (widget.cercaSubito && g.account.registrato) WidgetsBinding.instance.addPostFrameCallback((_) => _cercaAvversario());
    if (widget.invita != null && g.account.registrato) WidgetsBinding.instance.addPostFrameCallback((_) => _invita(widget.invita!));
    if (widget.codiceInvito != null && g.account.registrato) {
      _codice.text = widget.codiceInvito!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _entra());
    }
  }

  /// Secondi passati da quando si cerca (solo per il timer a schermo).
  int _secondi = 0;
  Timer? _orologio;

  Future<void> _cercaAvversario() async {
    final ricerca = ++_ricercaId;
    final account = g.account;
    _orologio?.cancel();
    _secondi = 0;
    _orologio = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _cerca == null) {
        t.cancel();
        return;
      }
      setState(() => _secondi++);
    });
    setState(() => _cerca = 0);
    await g.sincronizzaPercorso();
    if (!mounted || _cerca == null || ricerca != _ricercaId) return;
    final (j, err) = await g.account.acc(widget.classificata ? 'duello-cerca' : 'duello-classica-cerca', {'enigma': g.enigmaDuello(classificata: widget.classificata).id, 'elo': g.progressi.livelloOnesto, if (!widget.classificata) 'classificata': false});
    if (!mounted || _cerca == null || ricerca != _ricercaId) {
      final codice = j?['duello']?['codice'];
      if (codice != null) await account.acc('duello-annulla', {'codice': codice});
      return;
    }
    if (err != null) {
      setState(() => _cerca = null);
      _avviso(context, err, errore: true);
      return;
    }
    final d = Map<String, dynamic>.from(j!['duello'] as Map);
    if (d['iniziato'] == true) {
      setState(() => _cerca = null);
      _gioca(d, daRicerca: true);
      return;
    }
    setState(() => _d = d);
    var leggendo = false;
    final intervallo = Duration(seconds: widget.classificata ? 2 : 1);
    _attesa = Timer.periodic(intervallo, (t) async {
      if (leggendo || !Ritmo.inPrimoPiano) return; // niente richieste al server in secondo piano
      leggendo = true;
      final (s, errore) = await account.acc('duello-stato', {'codice': d['codice']});
      leggendo = false;
      if (!mounted || !t.isActive || ricerca != _ricercaId || _cerca == null) return;
      final x = s?['duello'];
      if (x is Map && x['iniziato'] == true) {
        t.cancel();
        setState(() => _cerca = null);
        _gioca(Map<String, dynamic>.from(x), daRicerca: true);
      } else if (_secondi >= 30) {
        t.cancel();
        await account.acc('duello-annulla', {'codice': d['codice']});
        if (!mounted || ricerca != _ricercaId) return;
        setState(() { _cerca = null; _d = null; });
        _avviso(context, errore ?? tr('Nessun avversario disponibile. Puoi riprovare la ricerca.'));
      }
    });
  }

  Future<void> _crea() async {
    setState(() => _occupato = true);
    final (j, err) = await g.account.acc('duello-crea', {'enigma': g.enigmaDuello(classificata: true).id});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (err != null) {
      _avviso(context, err, errore: true);
      return;
    }
    setState(() => _d = Map<String, dynamic>.from(j!['duello'] as Map));
    // aspetta che l'altro entri, poi parte
    _attesa = Timer.periodic(const Duration(seconds: 2), (_) async {
      if (!Ritmo.inPrimoPiano) return;
      final (s, _) = await g.account.acc('duello-stato', {'codice': _d!['codice']});
      if (!mounted || s == null) return;
      final d = Map<String, dynamic>.from(s['duello'] as Map);
      if (d['iniziato'] == true) {
        _attesa?.cancel();
        _gioca(d);
      }
    });
  }

  /// Invita un amico: l'invito gli compare nell'app; il duello parte quando accetta (al massimo 3 minuti).
  Future<void> _invita(String nick, {String? ritorno, String? precedente}) async {
    setState(() => _occupato = true);
    var enigma = g.enigmaDuello(classificata: ritorno == null && !widget.amichevole).id;
    if (enigma == precedente) enigma = g.catalogo.classica.firstWhere((id) => id != precedente);
    final (j, err) = await g.account.acc(ritorno == null ? 'duello-invita' : 'duello-rivincita', {
      'nick': nick, 'enigma': enigma, if (ritorno != null) 'codice': ritorno, if (widget.amichevole) 'amichevole': true});

    if (!mounted) return;
    setState(() => _occupato = false);
    if (err != null) {
      _avviso(context, err, errore: true);
      return;
    }
    if (j?['ricevuto'] == true) {
      _codice.text = j!['duello']['codice'].toString();
      await _entra();
      return;
    }
    if (j?['duello']?['iniziato'] == true) {
      await _gioca(Map<String,dynamic>.from(j!['duello'] as Map));
      return;
    }
    _secondi = 0;
    setState(() => _d = Map<String, dynamic>.from(j!['duello'] as Map));
    final codiceInvitato = _d!['codice'];
    _attesa?.cancel();
    _attesa = Timer.periodic(const Duration(seconds: 2), (t) async {
      if (!mounted || !t.isActive) {
        t.cancel();
        return;
      }
      if (!Ritmo.inPrimoPiano) return;
      setState(() => _secondi += 2);
      final (s, _) = await g.account.acc('duello-stato', {'codice': codiceInvitato});
      if (!mounted || !t.isActive || s == null) return;
      final d = Map<String, dynamic>.from(s['duello'] as Map);
      if (d['iniziato'] == true) {
        t.cancel();
        _gioca(d);
      } else if (d['rifiutato'] == true || _secondi >= 180) {
        t.cancel();
        setState(() => _d = null);
        _avviso(context, d['rifiutato'] == true ? tr('@{nick} ha rifiutato il duello', {'nick': nick}) : tr('@{nick} non ha risposto all\'invito', {'nick': nick}), errore: true);
      }
    });
  }

  Future<void> _entra() async {
    final c = _codice.text.trim();
    if (c.length != 4) {
      _avviso(context, tr('Il codice ha 4 cifre'), errore: true);
      return;
    }
    setState(() => _occupato = true);
    final (j, err) = await g.account.acc('duello-entra', {'codice': c});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (err != null) {
      _avviso(context, err, errore: true);
      return;
    }
    _gioca(Map<String, dynamic>.from(j!['duello'] as Map));
  }

  Future<void> _riprendi() async {
    final dati = SchermataDuello.salvato(g);
    if (dati == null) return;
    final (j, errore) = await g.account.acc('duello-stato', {'codice':dati['codice']});
    if (!mounted) return;
    if (j == null) {
      _avviso(context, errore ?? tr('Duello temporaneamente non disponibile.'), errore:true);
      Navigator.pop(context);
      return;
    }
    final d = Map<String,dynamic>.from(j['duello'] as Map);
    if (d['creato'] != dati['creato'] || d['enigma'] != dati['enigma']) {
      await g.prefs.remove(SchermataDuello.chiaveRipresa(g));
      if (mounted) { _avviso(context,tr('Il duello è scaduto.')); Navigator.pop(context); }
      return;
    }
    Future<void> riepilogoRipresa(Map stato) async {
      final e = g.enigmaDelDuello(d);
      if (!mounted) return;
      await _riepilogo(stato['vincitore'].toString(), soluzione:e?.parola);
      await g.prefs.remove(SchermataDuello.chiaveRipresa(g));
    }
    if ((d['vincitore'] ?? '').toString().isNotEmpty) {
      await riepilogoRipresa(d);
      return;
    }
    if (dati['resaInAttesa'] == true) {
      final (r, _) = await g.account.acc('duello-mossa',{'codice':d['codice'],'arreso':true});
      if (!mounted) return;
      final stato = r?['duello'];
      if (stato is Map && (stato['vincitore'] ?? '').toString().isNotEmpty) {
        await riepilogoRipresa(stato);
      } else {
        await _riepilogo('');
      }
      return;
    }
    final parole = (dati['parole'] as List? ?? const []).whereType<Map>();
    if (parole.isNotEmpty) {
      final ultima = parole.last;
      final risolta = ultima['affinita'] == 100;
      final (r, errore) = await g.account.acc('duello-mossa', {
        'codice':d['codice'], 'best':parole.map((t) => t['affinita'] as num).reduce((a,b) => a>b?a:b),
        'tentativi':parole.length, 'risolta':risolta, if (risolta) 'parola':ultima['parola'],
      });
      if (!mounted) return;
      if (r == null) {
        _avviso(context, errore ?? tr('Invio da recuperare. Rientra nel duello.'), errore:true);
        Navigator.pop(context);
        return;
      }
      if ((r['duello']?['vincitore'] ?? '').toString().isNotEmpty) {
        await riepilogoRipresa(r['duello'] as Map);
        return;
      }
    }
    await _gioca(d, ripresa:dati);
  }

  Future<void> _gioca(Map<String, dynamic> d, {Map<String,dynamic>? ripresa, bool daRicerca = false}) async {
    final e = g.enigmaDelDuello(d);
    if (e == null) {
      _avviso(context, tr('Non hai ancora questo enigma: aggiorna il gioco e riprova.'), errore: true);
      return;
    }
    final codice = d['codice'].toString();
    if (_inArena) return;
    _inArena = true;
    _daRicerca = daRicerca;
    _attesa?.cancel();
    String? vincitore;
    var risolta = false;
    final classica = !widget.classificata && !widget.amichevole && (d['invitato'] ?? '') == '';
    final chiave = SchermataDuello.chiaveRipresa(g);
    final base = {'codice':codice,'creato':d['creato'],'enigma':e.id,
      'classificata':widget.classificata,'amichevole':widget.amichevole};
    if (ripresa == null && d['creato'] != null) await g.prefs.setString(chiave,jsonEncode(base));
    if (!mounted) return;
    Commento? commentoFinale;
    List<Tentativo> tentativi = const [];
    Map<String,dynamic> stato = d;
    Future<void> invii = Future.value();
    _duelloConcluso.value = false;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: 'DUELLO · @${(d['avversario'] as Map?)?['nick'] ?? '…'}'.toUpperCase(),
        classica: classica,
        ripresaDuello: ripresa,
        salvaDuello: (p) {
          if (d['creato'] != null) g.prefs.setString(chiave,jsonEncode({...base,
            'indizi':p.indiziUsati,'extra':p.extraSvelati,'parole':[
              for (final t in p.tentativi) {'parola':t.parola,'affinita':t.percentuale},
            ]}));
        },
        duelloConcluso: _duelloConcluso,
        sopra: _BarraDuello(gioco: g, codice: codice, iniziale: d, onEsito: (ultimo) {
          stato = ultimo; vincitore = ultimo['vincitore']?.toString();
          _duelloConcluso.value = true;
        }),
        onMossa: (p) {
          final t = p.tentativi.lastOrNull;
          if (t == null) return;
          tentativi = p.tentativi;
          final dati = {'codice':codice,'best':p.migliore,'tentativi':p.tentativi.length,'risolta':p.risolta,if(p.risolta)'parola':t.parola};
          invii = invii.then((_) async {
            final (j, _) = await g.account.acc('duello-mossa', dati);
            if (j?['duello'] case final Map ultimo) stato = Map<String,dynamic>.from(ultimo);
          });
        },
        onFine: (p) {
          risolta = p.risolta;
          if (classica) commentoFinale = VociClassica.finale(p);
        },
      ),
    ));
    await invii;
    if (!risolta && vincitore == null && (stato['vincitore'] ?? '').toString().isEmpty) {
      if (d['creato'] != null) {
        final salvato = SchermataDuello.salvato(g) ?? base;
        await g.prefs.setString(chiave,jsonEncode({...salvato,'resaInAttesa':true}));
      }
      final (j, _) = await g.account.acc('duello-mossa', {'codice': codice, 'arreso': true});
      if (j?['duello'] case final Map ultimo) stato = Map<String,dynamic>.from(ultimo);
    }
    if (!mounted) return;
    final nome = (stato['avversario'] as Map?)?['nick']?.toString();
    final esito = (vincitore ?? stato['vincitore'] ?? '').toString();
    if (classica && g.vittorieClassiche < 10 && esito.isNotEmpty && esito.toLowerCase() == g.account.nick.toLowerCase()) {
      await g.sincronizzaPercorso();
      if (!mounted) return;
    }
    final serie = stato['serie'] as Map?;
    final mioNick = (stato['io'] as Map?)?['nick'];
    final mie = ((serie?['io'] as num?)?.toInt() ?? 0) + (esito == mioNick ? 1 : 0);
    final sue = ((serie?['rivale'] as num?)?.toInt() ?? 0) + (esito == nome ? 1 : 0);
    final sbloccoInHome = classica && g.scenaClassificataInAttesa != null;
    _inArena = false;
    setState(() => _d = null);
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final nuovaRicerca = _daRicerca && esito.isNotEmpty && !widget.amichevole && !sbloccoInHome;
    _daRicerca = false;
    final scelta = await _riepilogo(esito,soluzione:e.parola,
      nuovaRicerca:nuovaRicerca,
      rivincita:nome!=null && esito.isNotEmpty && stato['rivincitaDisponibile']==true,
      dettagli:Column(mainAxisSize:MainAxisSize.min,children:[
        if (serie != null && esito.isNotEmpty)
          Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
            mie == sue ? tr('{mie}–{sue}, siete pari', {'mie': mie, 'sue': sue}) : mie > sue ? tr('{mie}–{sue} per te', {'mie': mie, 'sue': sue}) : tr('{sue}–{mie} per @{nome}', {'sue': sue, 'mie': mie, 'nome': nome}),
            style: serif(22, color: kOroChiaro), textAlign: TextAlign.center)),
        if (tentativi.isNotEmpty) CostellazioneFinale(tentativi: tentativi, spiega: (parola) => g.sasd.percentuali?.spiegaLegame(e.id, e.parola, parola)),
        if (commentoFinale case final c?) Text('${c.chi.nome} · «${c.frase}»', style: const TextStyle(color: kOroChiaro)),
      ]));
    if (esito.isNotEmpty) await g.prefs.remove(chiave);
    if (!mounted) return;
    if (scelta == _Fine.rivincita && nome != null) {
      await _invita(nome, ritorno: codice, precedente: e.id);
    } else if (scelta == _Fine.continua && nuovaRicerca) {
      await _cercaAvversario();
    } else if (sbloccoInHome) {
      await Navigator.of(context).maybePop();
    }
  }

  /// [nuovaRicerca]: il duello veniva dalla ricerca casuale, quindi «Continua» cerca subito
  /// un altro avversario e «Torna alla lobby» resta come uscita.
  Future<_Fine?> _riepilogo(String esito, {String? soluzione, Widget? dettagli, bool rivincita = false, bool nuovaRicerca = false}) =>
    showDialog<_Fine>(context:context, barrierDismissible:false, builder:(c)=>PopScope(canPop:false,child:AlertDialog(
      scrollable: true,
      icon: const SigilloStellare(Emblema.arena,kOroChiaro,52),
      title: Text(esito.isEmpty ? tr('Risultato in attesa di conferma') : esito=='-' ? tr('Nessun vincitore') :
        esito.toLowerCase()==g.account.nick.toLowerCase() ? tr('Hai vinto il duello') : tr('Vince @{esito}', {'esito': esito}),style:serif(21)),
      content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: [
        if (esito.isNotEmpty && soluzione != null) ...[
          Text(tr('La soluzione'),style:TextStyle(color:kSmorto)),
          Text(soluzione.toUpperCase(),style:serif(29,color:kOroChiaro),textAlign:TextAlign.center),
          const SizedBox(height:12),
        ],
        if (esito.isEmpty) Text(tr('La soluzione sarà disponibile alla conferma del risultato. Puoi riaprire il duello dalla Home.')),
        if (dettagli != null) dettagli,
      ])),
      actions:[
        if (nuovaRicerca)
          TextButton(onPressed:()=>Navigator.pop(c,_Fine.lobby),child:Text(tr('Torna alla lobby'),style:TextStyle(color:kSmorto))),
        if (rivincita)
          TextButton(onPressed:()=>Navigator.pop(c,_Fine.rivincita),child:Text(tr('Rivincita amichevole'))),
        TextButton(onPressed:()=>Navigator.pop(c,_Fine.continua),child:Text(tr('Continua'))),
      ])));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'anfiteatro', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: widget.amichevole ? tr('Duello amichevole') : widget.classificata ? tr('Duello classificato') : tr('Duello classico online')),
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (!g.account.registrato) ...[
                    _ArenaDuello(amichevole: widget.amichevole, classificata: widget.classificata, abilita: g.account.ratingServer ?? 1000),
                    const SizedBox(height: 12),
                    InvitoAccount(g, widget.amichevole ? tr('Accedi per invitare un amico al duello.') : tr('Accedi per cercare un avversario e giocare un duello online.')),
                  ]
                  else if (_cerca != null) ...[
                    Pannello(
                      child: Column(children: [
                        const SizedBox(height: 6),
                        const CircularProgressIndicator(color: kOro),
                        const SizedBox(height: 14),
                        Text(tr('Cerco un avversario del tuo livello…'), style: serif(19)),
                        const SizedBox(height: 4),
                        Text('${_secondi ~/ 60}:${(_secondi % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(color: kOroChiaro, fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
                        const SizedBox(height: 10),
                        TextButton(
                            onPressed: () {
                              _attesa?.cancel();
                              ++_ricercaId;
                              if (_d != null) g.account.acc('duello-annulla', {'codice': _d!['codice']});
                              setState(() {
                                _cerca = null;
                                _d = null;
                              });
                            },
                            child: Text(tr('Annulla'), style: TextStyle(color: kOroChiaro))),
                      ]),
                    ),
                  ] else if (_d != null && (_d!['invitato'] ?? '').toString().isNotEmpty) ...[
                    // invito a un amico: si aspetta che accetti
                    Pannello(
                      child: Column(children: [
                        const SizedBox(height: 6),
                        const CircularProgressIndicator(color: kOro),
                        const SizedBox(height: 14),
                        Text(tr('Ho invitato @{invitato}', {'invitato': _d!['invitato']}), style: serif(20)),
                        const SizedBox(height: 4),
                        Text(tr('Aspetto che accetti: il duello parte appena entra.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto)),
                        const SizedBox(height: 8),
                        Text('${_secondi ~/ 60}:${(_secondi % 60).toString().padLeft(2, '0')}',
                            style: const TextStyle(color: kOroChiaro, fontSize: 22, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
                        const SizedBox(height: 8),
                        TextButton(
                            onPressed: () {
                              _attesa?.cancel();
                              setState(() => _d = null);
                            },
                            child: Text(tr('Annulla'), style: TextStyle(color: kOroChiaro))),
                      ]),
                    ),
                  ] else if (_d != null) ...[
                    Pannello(
                      child: Column(children: [
                        Text(tr('DAI QUESTO CODICE AL TUO AVVERSARIO'), style: TextStyle(color: kSmorto, letterSpacing: 1.6, fontSize: 11)),
                        const SizedBox(height: 8),
                        Text(_d!['codice'].toString(), style: serif(54, spacing: .3)),
                        const SizedBox(height: 10),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: kOro)),
                          SizedBox(width: 10),
                          Text(tr('Aspetto che entri…'), style: TextStyle(color: kTesto)),
                        ]),
                        const SizedBox(height: 6),
                        Text(widget.classificata ? tr('Trova la parola prima del tuo avversario.') : tr('Classica 1v1: 20 monete a partita risolta e 15 in più a chi vince, entro il limite giornaliero.'),
                            textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 13)),
                      ]),
                    ),
                  ] else ...[
                    _ArenaDuello(amichevole: widget.amichevole, classificata: widget.classificata, abilita: g.account.ratingServer ?? 1000),
                    const SizedBox(height: 18),
                    Pannello(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (!widget.amichevole) ...[
                          Text(widget.classificata ? tr('Sfida classificata') : tr('Sfida classica'), style: serif(21)),
                          const SizedBox(height: 6),
                          Text(widget.classificata ? tr('Cerchiamo un avversario del tuo livello. Il risultato conta per il rating di entrambi.') : tr('Cerchiamo un avversario per te.'),
                              style: TextStyle(color: kSmorto, height: 1.35)),
                          const SizedBox(height: 12),
                          if (!widget.classificata && g.vittorieClassiche < 10)
                            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
                              tr('{vittorieClassiche}/10 vittorie per la Classificata. Conta ogni enigma risolto in un duello classico.', {'vittorieClassiche': g.vittorieClassiche}),
                              style: const TextStyle(color: kOroChiaro))),
                          _occupato ? const SizedBox() : PulsanteOro(tr('Cerca avversario'), onTap: _cercaAvversario),
                          const SizedBox(height: 22),
                        ],
                        Text(tr('Sfida un amico'), style: serif(21)),
                        const SizedBox(height: 6),
                        if (widget.amichevole) ...[
                          Text(tr('Invita un amico o un membro del tuo club. Questa partita non modifica la classifica.')),
                          TextField(controller: _nickAmico, autocorrect: false, decoration: InputDecoration(labelText: tr('Nickname del giocatore'))),
                          const SizedBox(height: 12),
                          PulsanteOro(tr('Invita al duello'), onTap: _occupato ? null : () {
                            final nick = _nickAmico.text.trim().replaceFirst(RegExp(r'^@'), '').toLowerCase();
                            if (nick.isEmpty) { _avviso(context, tr('Inserisci il nickname del giocatore.')); return; }
                            _invita(nick);
                          }),
                        ] else ...[
                          Text(tr('Create il duello, giocate lo stesso enigma nello stesso momento e vedete in diretta quanto è vicino l\'altro.'),
                              style: TextStyle(color: kSmorto, height: 1.35)),
                          const SizedBox(height: 12),
                          _occupato ? const Center(child: CircularProgressIndicator(color: kOro)) : PulsanteOro(tr('Crea un duello'), onTap: _crea),
                        ],
                      ]),
                    ),
                    const SizedBox(height: 14),
                    Pannello(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        Text(tr('Hai un codice?'), style: serif(21)),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _codice,
                          keyboardType: TextInputType.number,
                          maxLength: 4,
                          textAlign: TextAlign.center,
                          style: serif(30, spacing: .3),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: '0000',
                            hintStyle: const TextStyle(color: kSmorto),
                            filled: true,
                            fillColor: const Color(0xCC110E26),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          ),
                        ),
                        const SizedBox(height: 10),
                        PulsanteOro(tr('Entra nel duello'), onTap: _occupato ? null : _entra),
                      ]),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Arena centrale: la scelta del duello resta leggibile anche prima del matchmaking.
class _ArenaDuello extends StatelessWidget {
  final bool amichevole, classificata;
  final int abilita;
  const _ArenaDuello({required this.classificata, required this.amichevole, required this.abilita});

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: 105 + MediaQuery.textScalerOf(context).scale(140)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF482381), Color(0xFF18295C), Color(0xFF30144D)],
          ),
          border: Border.all(color: kOroChiaro, width: 1.4),
          boxShadow: const [BoxShadow(color: Color(0x775F32B0), blurRadius: 28, spreadRadius: 2)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Stack(children: [
            Positioned.fill(child: Image.asset(kImgArte('anfiteatro'), fit: BoxFit.cover)),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xBD101225), Color(0x42161A35), Color(0xDE101225)])))),
            const Positioned(top: -55, right: -25, child: _DuelloAnello(dimensione: 210)),
            const Positioned(bottom: -80, left: -45, child: _DuelloAnello(dimensione: 220)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text(amichevole ? tr('ARENA AMICHEVOLE') : classificata ? tr('ARENA CLASSIFICATA') : tr('ARENA CLASSICA'),
                    style: const TextStyle(color: kCiano, letterSpacing: 2.4, fontSize: 11, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  _Duellante(emblema: Emblema.scudo, nome: tr('TU'), colore: kOroChiaro),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : .5, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFFFFF1BC), Color(0xFFDF8B45), Color(0xFF613084)]),
                        boxShadow: [BoxShadow(color: Color(0xAADD9BFF), blurRadius: 24, spreadRadius: 3)],
                      ),
                      child: const SigilloStellare(Emblema.arena, kOroChiaro, 46),
                    ),
                  ),
                  _Duellante(emblema: Emblema.scudo, nome: tr('RIVALE'), colore: kCiano),
                ]),
                const SizedBox(height: 12),
                Text(tr('Stesso enigma · una sola parola vincente'), style: serif(17, color: kTesto), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                // lo stesso numero della classifica «Classificata 1v1» (rating dei duelli sul server),
                // non l'abilità stimata dalle partite in solitaria
                Text(amichevole ? tr('Sfida fra amici · nessun punto classificata')
                    : classificata ? tr('Rating classificata {abilita} · sfida in tempo reale', {'abilita': abilita})
                    : tr('Classica online · il rating classificata non cambia'),
                    style: const TextStyle(color: kOroChiaro, fontSize: 12.5, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      );
}

class _DuelloAnello extends StatelessWidget {
  final double dimensione;
  const _DuelloAnello({required this.dimensione});
  @override
  Widget build(BuildContext context) => Container(
        width: dimensione,
        height: dimensione,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x668DEAFF), width: 2),
            boxShadow: const [BoxShadow(color: Color(0x443DD3FF), blurRadius: 24)]),
      );
}

class _Duellante extends StatelessWidget {
  final Emblema emblema;
  final String nome;
  final Color colore;
  const _Duellante({required this.emblema, required this.nome, required this.colore});
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF191439), border: Border.all(color: colore, width: 2),
              boxShadow: [BoxShadow(color: colore.withValues(alpha: .5), blurRadius: 18)]),
          padding: const EdgeInsets.all(11), child: SigilloStellare(emblema, colore, 44),
        ),
        const SizedBox(height: 5),
        Text(nome, style: TextStyle(color: colore, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.8)),
      ]);
}

/// Sopra la partita: l'avversario in diretta (aggiornato ogni 2 secondi).
class _BarraDuello extends StatefulWidget {
  final Gioco gioco;
  final String codice;
  final Map<String, dynamic> iniziale;
  final ValueChanged<Map<String,dynamic>> onEsito;
  const _BarraDuello({required this.gioco, required this.codice, required this.iniziale, required this.onEsito});
  @override
  State<_BarraDuello> createState() => _BarraDuelloState();
}

class _BarraDuelloState extends State<_BarraDuello> {
  Timer? _t;
  Map<String, dynamic>? _d;
  @override
  void initState() {
    super.initState();
    _d = widget.iniziale;
    _leggi();
    _t = Timer.periodic(const Duration(seconds: 2), (_) { if (Ritmo.inPrimoPiano) _leggi(); });
  }

  bool _legge = false;
  Future<void> _leggi() async {
    if (_legge) return;
    _legge = true;
    try {
      final (j, _) = await widget.gioco.account.acc('duello-stato', {'codice':widget.codice});
      if (!mounted || j?['duello'] is! Map) return;
      final d = Map<String,dynamic>.from(j!['duello'] as Map);
      setState(() => _d = d);
      if ((d['vincitore'] ?? '').toString().isNotEmpty) {
        _t?.cancel(); widget.onEsito(d);
      }
    } finally { _legge = false; }
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final a = _d?['avversario'] as Map?;
    final vincitore = (_d?['vincitore'] ?? '').toString();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF37263A), Color(0xFF17162F), Color(0xFF163544)]),
        borderRadius: BorderRadius.circular(14), border: Border.all(color: kBordoOro)),
      child: Column(children: [
        InkWell(onTap: a == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => SchermataProfiloPubblico(gioco: widget.gioco, nick: a['nick'].toString()))),
          child: PistaDuello(mio: ((_d?['io'] as Map?)?['best'] as num?)?.toDouble() ?? 0,
          vinteIo: ((_d?['serie'] as Map?)?['io'] as num?)?.toInt(),
          vinteRivale: ((_d?['serie'] as Map?)?['rivale'] as num?)?.toInt(),
          altro: (a?['best'] as num?)?.toDouble(), rivale: a == null ? tr('In attesa…') : '@${a['nick']}')),
        if (vincitore.isNotEmpty || a?['arreso'] == true)
          Text(vincitore == '-' ? tr('Nessun vincitore') : vincitore.isNotEmpty ? tr('Vince @{vincitore}', {'vincitore': vincitore}) : tr('Il rivale si è arreso'),
            style: const TextStyle(color: kOroChiaro)),
      ]),
    );
  }
}

// ---------------------------------------------------------------- idea 1: enigmi dei giocatori

/// Crea un enigma: parola + 5 indizi dal più difficile al più facile. L'admin lo approva; se entra nel gioco +50 monete.
class SchermataCreaEnigma extends StatefulWidget {
  final Gioco gioco;
  const SchermataCreaEnigma({super.key, required this.gioco});
  @override
  State<SchermataCreaEnigma> createState() => _SchermataCreaEnigmaState();
}

class _SchermataCreaEnigmaState extends State<SchermataCreaEnigma> {
  final _parola = TextEditingController();
  final _indizi = List.generate(5, (_) => TextEditingController());
  bool _invio = false;

  /// La lingua in cui il giocatore scrive l'enigma: le altre 5 le prepara il server.
  String _lingua = 'it';
  static Map<String, String> get _lingue => {'it': tr('🇮🇹 Italiano'), 'en': tr('🇬🇧 English'), 'es': tr('🇪🇸 Español'), 'pt': tr('🇧🇷 Português'), 'fr': tr('🇫🇷 Français'), 'de': tr('🇩🇪 Deutsch')};

  @override
  void dispose() {
    _parola.dispose();
    for (final c in _indizi) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _manda() async {
    final g = widget.gioco;
    final italiano = _lingua == 'it';
    final parola = italiano ? normalizza(_parola.text.trim()) : _parola.text.trim().toLowerCase();
    final indizi = [for (final c in _indizi) c.text.trim()];
    String? err;
    if (!g.account.registrato) {
      err = tr('Serve un account per proporre enigmi.');
    } else if (parola.isEmpty || (italiano && !g.sasdItaliano.conosce(parola))) {
      err = tr('Non conosco la parola «{parola}»: scegline un\'altra.', {'parola': parola});
    } else if (indizi.any((t) => t.isEmpty)) {
      err = tr('Scrivi tutti e 5 gli indizi.');
    } else if (indizi.any((t) => !AehtraGioco.nonSvela(t, parola, const []))) {
      err = tr('Un indizio contiene la parola: riscrivilo.');
    } else if (indizi.any((t) => !AehtraGioco.pulito(t)) || !AehtraGioco.pulito(parola)) {
      err = tr('C\'è una parola che non va bene.');
    }
    if (err != null) {
      _avviso(context, err, errore: true);
      return;
    }
    setState(() => _invio = true);
    final (_, e) = await g.account.proponiEnigma(parola, indizi, lingua: _lingua);
    if (!mounted) return;
    setState(() => _invio = false);
    if (e != null) {
      _avviso(context, e, errore: true);
      return;
    }
    _avviso(context, tr('Inviato! Se l\'admin lo approva entra nel gioco con il tuo nome e ricevi 50 monete.'));
    _parola.clear();
    for (final c in _indizi) {
      c.clear();
    }
  }

  InputDecoration _stile(String t) => InputDecoration(
        labelText: t,
        labelStyle: const TextStyle(color: kSmorto),
        filled: true,
        fillColor: const Color(0xCC110E26),
        isDense: true,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kOro)),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'osservatorio', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: tr('Crea un enigma')),
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  Text(
                      tr('Scegli una parola e scrivi 5 indizi, dal più difficile (il primo) al più facile (l\'ultimo, quasi una definizione). Non usare la parola negli indizi.'),
                      style: TextStyle(color: kSmorto, height: 1.4)),
                  const SizedBox(height: 12),
                  Wrap(spacing: 6, runSpacing: 6, children: [
                    for (final l in _lingue.entries)
                      ChoiceChip(
                        label: Text(l.value),
                        selected: _lingua == l.key,
                        onSelected: (_) => setState(() => _lingua = l.key),
                      ),
                  ]),
                  const SizedBox(height: 6),
                  Text(tr('Scrivi nella tua lingua: le altre le prepariamo noi. Se la parola esiste solo nella tua lingua, l\'enigma resta in quella.'),
                      style: TextStyle(color: kSmorto, fontSize: 12.5, height: 1.35)),
                  const SizedBox(height: 14),
                  TextField(controller: _parola, style: const TextStyle(color: kTesto, fontSize: 18), decoration: _stile(tr('La parola segreta'))),
                  const SizedBox(height: 12),
                  for (var i = 0; i < 5; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: TextField(
                        controller: _indizi[i],
                        maxLength: 160,
                        maxLines: 2,
                        minLines: 1,
                        style: const TextStyle(color: kTesto),
                        decoration: _stile(tr('Indizio {i}{testo}', {'i': i + 1, 'testo': i == 0 ? tr(' · il più difficile') : i == 4 ? tr(' · il più facile') : ''})),
                      ),
                    ),
                  _invio ? const Center(child: CircularProgressIndicator(color: kOro)) : PulsanteOro(tr('Manda all\'admin'), onTap: _manda),
                  const SizedBox(height: 8),
                  if (widget.gioco.account.registrato)
                    TextButton.icon(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataMieProposte(gioco: widget.gioco))),
                      icon: const Icon(Icons.history_edu_rounded, color: kOroChiaro),
                      label: Text(tr('Le mie proposte'), style: TextStyle(color: kOroChiaro)),
                    ),
                ]),
              ),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- le mie proposte (dicembre 2026)

/// Stato delle proposte inviate: l'admin le legge prima che arrivino a Surrexi; il motivo del rifiuto è visibile.
class SchermataMieProposte extends StatefulWidget {
  final Gioco gioco;
  const SchermataMieProposte({super.key, required this.gioco});
  @override
  State<SchermataMieProposte> createState() => _SchermataMieProposteState();
}

class _SchermataMieProposteState extends State<SchermataMieProposte> {
  List<Map<String, dynamic>>? _lista;
  String? _errore;
  bool _inCorso = false;

  static Map<String, (String, Color)> get _stati => {
    'in_attesa_admin': (tr('In attesa dell\'admin'), kCiano),
    'in_revisione_aethra': (tr('Surrexi la sta migliorando'), kOroChiaro),
    'in_attesa_admin_dopo_aethra': (tr('Migliorata da Surrexi: decide l\'admin'), kOroChiaro),
    'approvata': (tr('Approvata: è nel gioco'), Color(0xFF66E9AE)),
    'rifiutata': (tr('Non approvata'), Color(0xFFFF5C7A)),
    'cancellata': (tr('Ritirata'), kSmorto),
  };

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (_inCorso || !widget.gioco.account.registrato) return;
    _inCorso = true;
    if (_errore != null) setState(() => _errore = null);
    final (j, e) = await widget.gioco.account.acc('proposte');
    if (!mounted) return;
    setState(() {
      _inCorso = false;
      _errore = e;
      _lista = e != null ? null : [for (final x in j?['proposte'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    });
  }

  Future<void> _ritira(Map<String, dynamic> p) async {
    final (_, e) = await widget.gioco.account.acc('proposta-ritira', {'id': p['id']});
    if (!mounted) return;
    _avviso(context, e ?? tr('Proposta ritirata.'), errore: e != null);
    _carica();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'osservatorio', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: tr('Le mie proposte')),
              Expanded(
                child: !widget.gioco.account.registrato
                    ? InvitoAccount(widget.gioco, tr('Accedi per seguire la revisione dei tuoi enigmi.'))
                    : _lista == null
                    ? Center(child: _errore != null ? SingleChildScrollView(child: ErroreCaricamento(_errore!, riprova: _carica))
                        : MediaQuery.disableAnimationsOf(context)
                            ? Text(tr('Caricamento…'), style: const TextStyle(color: kTesto))
                            : CircularProgressIndicator(color: kOro, semanticsLabel: tr('Caricamento…')))
                    : RefreshIndicator(
                        color: kOro,
                        onRefresh: _carica,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: _lista!.isEmpty ? 1 : _lista!.length,
                          itemBuilder: (context, indice) {
                            if (_lista!.isEmpty) {
                              return Text(tr('Non hai ancora proposto enigmi.'), style: const TextStyle(color: kSmorto));
                            }
                            final p = _lista![indice];
                            return Pannello(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('«${p['parola']}»', style: serif(19)),
                                Text((_stati[p['stato']] ?? (p['stato'].toString(), kSmorto)).$1,
                                    style: TextStyle(color: (_stati[p['stato']] ?? ('', kSmorto)).$2, fontWeight: FontWeight.w800)),
                                if ((p['motivo'] ?? '').toString().isNotEmpty)
                                  Text(tr('Motivo: {motivo}', {'motivo': p['motivo']}), style: const TextStyle(color: kTesto, height: 1.35)),
                                const SizedBox(height: 4),
                                for (final (i, t) in (p['indizi'] as List? ?? const []).indexed)
                                  Text('${i + 1}. $t', style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                                if (p['stato'] == 'in_attesa_admin')
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: TextButton(onPressed: () => _ritira(p), child: Text(tr('Ritira'), style: TextStyle(color: kSmorto))),
                                  ),
                              ]),
                            );
                          },
                        ),
                      ),
              ),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- idea 5: collezione di parole

/// Tutte le parole che hai trovato, divise per tema, con quante ne mancano.
class SchermataParole extends StatelessWidget {
  final Gioco gioco;
  const SchermataParole({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) {
    final g = gioco;
    final perTema = <String, List<Enigma>>{};
    for (final e in g.catalogo.tutti) {
      perTema.putIfAbsent(g.temaDi(e) ?? 'Varie', () => []).add(e);
    }
    final temi = perTema.keys.toList()
      ..sort((a, b) {
        double q(String t) => perTema[t]!.where((e) => g.progressi.risolti.contains(e.id)).length / perTema[t]!.length;
        return q(b).compareTo(q(a));
      });
    final trovate = g.catalogo.tutti.where((e) => g.progressi.risolti.contains(e.id)).length;
    // idea 30: album delle parole rare (difficoltà da «expert» in su)
    final rari = {for (final e in g.catalogo.tutti) if (Progressi.valoreDifficolta(g.difficoltaDi(e)) >= 1300) e.id};
    final rariPresi = rari.where(g.progressi.risolti.contains).length;
    // idea 29: badge di maestria per tema
    int medaglia(String t) {
      final l = perTema[t]!, q = l.where((e) => g.progressi.risolti.contains(e.id)).length / l.length;
      return q >= 1 ? 3 : q >= .6 ? 2 : q >= .25 ? 1 : 0;
    }
    final medaglie = [for (final t in temi) medaglia(t)];
    return Scaffold(
      body: Cosmo(scena: 'osservatorio', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Le tue parole')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
                Text(tr('{trovate} parole trovate su {tutti}', {'trovate': trovate, 'tutti': g.catalogo.tutti.length}), style: serif(19)),
                const SizedBox(height: 4),
                Text(tr('💎 Parole rare: {rariPresi} su {rari}   ·   🥇 {m}  🥈 {m2}  🥉 {m3}', {'rariPresi': rariPresi, 'rari': rari.length, 'm': medaglie.where((m) => m == 3).length, 'm2': medaglie.where((m) => m == 2).length, 'm3': medaglie.where((m) => m == 1).length}),
                    style: const TextStyle(color: kOroChiaro)),
                Text(tr('Maestria: bronzo al 25% del tema, argento al 60%, oro al 100%. Le parole rare brillano in viola.'),
                    style: TextStyle(color: kSmorto, fontSize: 12.5)),
                const SizedBox(height: 10),
                for (final (i, t) in temi.indexed) _Tema(tema: t, enigmi: perTema[t]!, risolti: g.progressi.risolti, rari: rari, medaglia: medaglie[i]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Tema extends StatelessWidget {
  final String tema;
  final List<Enigma> enigmi;
  final Set<String> risolti, rari;
  final int medaglia;
  const _Tema({required this.tema, required this.enigmi, required this.risolti, this.rari = const {}, this.medaglia = 0});
  @override
  Widget build(BuildContext context) {
    final presiE = [for (final e in enigmi) if (risolti.contains(e.id)) e]..sort((a, b) => a.parola.compareTo(b.parola));
    final presi = [for (final e in presiE) e.parola];
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF1B1738),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: presi.length == enigmi.length ? kBordoOro : const Color(0xFF3F3578)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (medaglia > 0) MedagliaPodio(4-medaglia,lato:22),
          Expanded(child: Text(nomeTema(tema), style: serif(17, color: kOroTitolo, spacing: .02))),
          const SizedBox(width: 8),
          Text('${presi.length}/${enigmi.length}', style: const TextStyle(color: kOro, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
              value: presi.length / enigmi.length, minHeight: 5, color: kOro, backgroundColor: const Color(0x33FFFFFF)),
        ),
        if (presi.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final e in presiE)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(99),
                  color: rari.contains(e.id) ? const Color(0x55B04DFF) : const Color(0x33E9C88D),
                  border: rari.contains(e.id) ? Border.all(color: const Color(0xFFC9A0FF)) : null,
                ),
                child: Text(rari.contains(e.id) ? '💎 ${e.parola}' : e.parola,
                    style: TextStyle(color: rari.contains(e.id) ? const Color(0xFFE6D2FF) : kOroChiaro, fontSize: 13)),
              ),
          ]),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------- idea 7: storico partite

/// Le ultime 150 partite, dalla più recente.
class SchermataStorico extends StatelessWidget {
  final Gioco gioco;
  const SchermataStorico({super.key, required this.gioco});

  static Map<String, String> get _modi => {'classic': tr('Classica'), 'daily': tr('Daily'), 'aehtra': tr('Nuovi'), 'filo': tr('Filo')};

  @override
  Widget build(BuildContext context) {
    final l = gioco.progressi.storico;
    final localizzazioni = MaterialLocalizations.of(context);
    return Scaffold(
      body: Cosmo(scena: 'osservatorio', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: gioco, titolo: tr('Storico partite')),
            Expanded(
              child: l.isEmpty
                  ? MessaggioScena(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                      Text(tr('Ancora nessuna partita registrata.'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text(tr('Qui trovi ogni partita: la parola, i tentativi e quanti indizi ti sono serviti.'), style: const TextStyle(color: kSmorto, fontSize: 13)),
                      const SizedBox(height: 10),
                      PulsanteOro(tr('Gioca il primo enigma'), altezza: 44, dimensione: 15, onTap: () => Navigator.of(context).popUntil((r) => r.isFirst)),
                    ]))
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      itemCount: l.length,
                      itemBuilder: (_, i) {
                        final x = l[i];
                        final vinta = x['r'] == true;
                        final quando = (x['q'] ?? '').toString();
                        final data = DateTime.tryParse(quando);
                        final dataOra = data == null
                            ? quando.replaceFirst('T', ' ')
                            : '${localizzazioni.formatCompactDate(data)}\n'
                                '${localizzazioni.formatTimeOfDay(TimeOfDay.fromDateTime(data), alwaysUse24HourFormat: true)}';
                        return Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1B1738),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: vinta ? const Color(0x667BE0A0) : const Color(0x44FF9B9B)),
                          ),
                          child: Row(children: [
                            Icon(vinta ? Icons.check_circle_outline : Icons.cancel_outlined,
                                color: vinta ? const Color(0xFF7BE0A0) : const Color(0xFFFF9B9B)),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(x['p'].toString().toUpperCase(), style: serif(17, spacing: .08)),
                                Text(
                                    tr('{m} · {i} indizi · {t} tentativi · {s} s{testo}', {'m': _modi[x['m']] ?? x['m'], 'i': x['i'], 't': x['t'], 's': x['s'], 'testo': vinta ? '' : tr(' · arrivato al {b}%', {'b': x['b'] ?? 0})}),
                                    style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                              ]),
                            ),
                            Text(dataOra,
                                textAlign: TextAlign.right, style: const TextStyle(color: kSmorto, fontSize: 11.5)),
                          ]),
                        );
                      },
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}
