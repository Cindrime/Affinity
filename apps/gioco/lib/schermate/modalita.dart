import '../widget/volto_duello.dart';
import '../widget/scultura_3d.dart' show Reazione3D;
import '../widget/scena_musica.dart';
import '../widget/stato_vuoto.dart';
import '../widget/cartiglio_arena.dart';
import 'stanze.dart' show CodiceInvito, CicloMultiplayer;
import '../widget/modalita/campo_parola.dart';
import '../widget/modalita/fregi_mini.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import 'benvenuto.dart' show InvitoAccount;
import '../widget/pista_duello.dart';
import '../widget/replay_sfide.dart';
import '../widget/costellazione_tentativi.dart';
import '../widget/sigillo_stellare.dart';
import 'dart:async';
import 'dart:convert';
import '../servizi/aspetto_remoto.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/qualita_vfx.dart';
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
import '../widget/trionfo.dart';
import '../servizi/lingua.dart';

part '../widget/modalita/record_lampo.dart';
part '../widget/modalita/arena_duello.dart';

void _avviso(BuildContext context, String t, {bool errore = false}) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(t),
      backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF141832),
    ));

// ---------------------------------------------------------------- idea 2: Lampo

/// Lampo: sessioni da 5 enigmi, 90 secondi l'uno. Ogni parola trovata vale 10 punti più
/// un bonus per il tempo avanzato e per la serie; a fine sessione il totale, il record
/// personale e quello degli amici (dicembre 2026). Le monete restano il bonus di sempre.
Future<void> giocaLampo(BuildContext context, Gioco g) async {
  const limite = Duration(seconds: 90), enigmi = 5;
  final m = Modi(g.progressi);
  final sessione = (g.account.token, g.account.codice);
  bool attiva() => sessione == (g.account.token, g.account.codice);
  var ancora = true;
  while (ancora && context.mounted && attiva()) {
    var serie = 0, punti = 0, trovate = 0, giocate = 0, uscito = false;
    final ricevute = <Future<PremioModo>>[];
    while (giocate < enigmi && context.mounted) {
      final e = g.enigmaPerTe(spostamento: -40);
      var bonus = 0, risolta = false, terminata = false;
      final r = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(
          gioco: g,
          enigma: e,
          modo: Modo.classic,
          titolo: '${tr('Lampo').toUpperCase()} · ${giocate + 1}/$enigmi${serie > 0 ? ' · ×${serie + 1}' : ''}',
          etichettaUscita: tr('Chiudi'),
          etichettaContinua: giocate + 1 < enigmi ? tr('Prossimo enigma') : tr('Vedi il risultato'),
          limite: limite,
          onFine: (p) {
            if (terminata || !attiva()) return;
            terminata = true;
            if (!p.risolta) return;
            risolta = true;
            bonus = ((limite.inSeconds - p.durata.inSeconds).clamp(0, 90) ~/ 3) + serie * 2;
            if (bonus > 0) ricevute.add(PremioModo.riscuoti(g, 'lampo', bonus));
          },
        ),
      ));
      if (!context.mounted || !attiva()) return;
      if (!terminata) {
        uscito = true;
        break;
      }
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
    // I punti dipendono dalla partita, il bonus dal saldo effettivo.
    // Una ricevuta assente non rende spendibile la previsione.
    final accrediti = await Future.wait(ricevute);
    final moneteLampo = accrediti.fold<int>(0, (n, x) => n + (x.confermato ?? 0));
    if (!context.mounted || !attiva()) return;
    ancora = await showDialog<bool>(
      context: context,
      builder: (c) => _FineLampo(gioco: g, punti: punti, trovate: trovate, giocate: giocate, record: record, moneteLampo: moneteLampo,
          migliore: m.recordLampo, incompleta: uscito && giocate < enigmi),
    ) == true;
  }
}

// ---------------------------------------------------------------- idea 6: allenamento sui punti deboli

/// Allenamento: enigmi del tema in cui vai peggio, un po' sotto il tuo livello, per migliorare.
/// Da dicembre 2026 ha una sua schermata, con i progressi del tema e l'enigma personale del giorno.
Future<void> giocaAllenamento(BuildContext context, Gioco g) =>
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAllenamento(gioco: g)));

// ---------------------------------------------------------------- idea 3: parola al contrario

/// Al contrario: conosci la parola e scrivi tu gli indizi (una parola alla volta); Mira deve indovinarla.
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
    if (_finita || _pensa) return;
    final scritta = normalizza(_scritto.trim());
    if (g.sasd.daCercare(scritta)) {
      _pensa = true;
      await g.cercaParola(scritta);
      _pensa = false;
      if (!mounted || _finita) return;
    }
    final w = g.sasd.forma(scritta) ?? scritta;
    String radice(String x) => x.length <= 4 ? x : x.substring(0, x.length - 2);
    String? err;
    // un composto («libero professionista») è un indizio solo; due parole qualsiasi no
    if (w.isEmpty || (w.contains(' ') && !g.sasd.conosce(w))) {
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
    final sessione = (g.account.token, g.account.codice);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!mounted) return;
    if (sessione != (g.account.token, g.account.codice)) {
      setState(() => _pensa = false);
      return;
    }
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
      final enigma = _e, giri = _giri.length;
      Effetti.suono('trovata');
      Effetti.vibra(3);
      final ricevuta = await PremioModo.riscuoti(g, 'ipotesi', premio);
      if (!mounted || !_vinto || enigma != _e || sessione != (g.account.token, g.account.codice)) return;
      _avviso(context, ricevuta.avviso((n) => tr('Mira ha capito «{parola}» con {giri} indizi: +{premio} monete',
          {'parola': enigma.parola, 'giri': giri, 'premio': n})));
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
                      Text(tr('LA TUA PAROLA SEGRETA'), style: TextStyle(color: kSmorto, letterSpacing: 2, fontSize: 11)),
                      const SizedBox(height: 4),
                      SizedBox(width: double.infinity, child: CustomPaint(
                        painter: const IncisioneMini(FregioMini.specchio),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14),
                          child: FittedBox(fit: BoxFit.scaleDown,
                            child: Text(_e.parola.toUpperCase(), maxLines: 1, style: serif(32)))),
                      )),
                      const SizedBox(height: 6),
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
                      Text(tr('Scrivi un indizio alla volta (una parola). Mira prova a indovinare: hai {massimo} indizi.', {'massimo': massimo}),
                          textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    ]),
                  ),
                  const SizedBox(height: 10),
                  for (var i = 0; i < _giri.length; i++)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF141832),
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
                                    ? tr('Mira non ha idee…')
                                    : tr('Mira pensa: {testo}', {'testo': _giri[i].$2.take(i + 1 >= 3 ? 3 : 1).join(', ')}),
                                style: const TextStyle(color: kCiano, fontSize: 14, fontStyle: FontStyle.italic)),
                          ]),
                        ),
                      ]),
                    ),
                  if (_pensa) const Padding(padding: EdgeInsets.all(12), child: Center(child: AttesaCeleste(lato: 36, colore: kOro))),
                  if (_finita)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(children: [
                        Text(_vinto ? tr('Mira ha indovinato!') : tr('Mira non ci è arrivata'),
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
                  child: CampoParola(parola: _scritto, errore: _errore,
                    invito: tr('Indizio {giri} di {massimo}…', {'giri': _giri.length + 1, 'massimo': massimo})),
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

/// «Rivincita amichevole» nel riepilogo: se l'avversario l'ha già chiesta lo dice qui, senza dover tornare in Home.
class _TastoRivincita extends StatefulWidget {
  final Gioco g;
  final String rivale;
  final VoidCallback onTap;
  const _TastoRivincita(this.g, this.rivale, {required this.onTap});
  @override
  State<_TastoRivincita> createState() => _TastoRivincitaState();
}

class _TastoRivincitaState extends State<_TastoRivincita> {
  CicloMultiplayer? _ciclo;
  bool _chiesta = false;

  @override
  void initState() {
    super.initState();
    if (widget.rivale.isNotEmpty) _ciclo = CicloMultiplayer(const Duration(seconds: 3), _controlla);
  }

  Future<void> _controlla(CicloMultiplayer t) async {
    final risposta = await t.leggi(() => widget.g.account.accOnline('duello-inviti', const {}));
    if (!mounted || !t.attivo || risposta == null) return;
    final (j, errore) = risposta;
    t.risposta(errore == null);
    final chiesta = (j?['inviti'] as List? ?? const []).whereType<Map>()
        .any((x) => x['da'].toString().toLowerCase() == widget.rivale.toLowerCase());
    if (errore == null && chiesta != _chiesta) setState(() => _chiesta = chiesta);
  }

  @override
  void dispose() {
    _ciclo?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    onPressed: widget.onTap,
    style: OutlinedButton.styleFrom(
      foregroundColor: _chiesta ? kOroChiaro : kCiano,
      side: BorderSide(color: _chiesta ? kOro : kCiano.withAlpha(120)),
      padding: const EdgeInsets.symmetric(horizontal: 10),
    ),
    icon: const Icon(Icons.replay_rounded, size: 17),
    label: Text(_chiesta ? tr('@{nome} vuole la rivincita', {'nome': widget.rivale}) : tr('Rivincita amichevole'),
      textAlign: TextAlign.center),
  );
}

/// Conta il sorpasso attestato dal replay completo, non la sola vittoria
/// (ad esempio per ritiro del rivale quando era ancora avanti).
bool rimontaConfermata(Map? stato, String nick) {
  if (stato == null || nick.isEmpty || nick == '-' ||
      stato['vincitore']?.toString().toLowerCase() != nick.toLowerCase()) return false;
  final passi = passiDuello(stato);
  return passi.isNotEmpty && passi.last.io > passi.last.altro &&
      passi.any((p) => p.sorpasso && p.io > p.altro);
}

bool _rimonta(Map? stato, String nick) =>
    AspettoRemoto.funzione('replay_sfide') &&
    AspettoRemoto.funzione('vittorie_astrali') &&
    rimontaConfermata(stato, nick);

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

class _SchermataDuelloState extends State<SchermataDuello> with ScenaMusica<SchermataDuello> {
  @override
  String get scenaMusica => 'duello';

  final _duelloConcluso = ValueNotifier(false);
  bool _inArena = false;
  final _codice = TextEditingController();
  final _nickAmico = TextEditingController();
  Map<String, dynamic>? _d;
  CicloMultiplayer? _attesa;
  bool _occupato = false;
  String? _erroreRete;
  bool get _bloccato => !mounted || _occupato || _inArena || _cerca != null || _d != null;

  void _rete(String? errore) {
    if (mounted && _erroreRete != errore) setState(() => _erroreRete = errore);
  }

  /// Idea 14: ricerca di un avversario casuale (secondi passati), null se non si sta cercando.
  int? _cerca;
  int _ricercaId = 0;

  /// Il duello in corso è nato da una ricerca casuale: a fine partita «Continua» ne cerca subito un altro.
  bool _daRicerca = false;

  Gioco get g => widget.gioco;

  /// Duello senza account (15/12/2026): chi non ha un account gioca il duello classico online da ospite
  /// (nome tipo @ospite_1234), senza rating, classifiche né premi sul server. La Classificata e gli inviti
  /// agli amici restano agli account. Interruttore admin «Duello online senza account».
  /// Tra amici il server può rendere amichevole anche l'invito partito da qui: succede finché uno dei due
  /// non ha sbloccato la Classificata.
  bool _amico = false;
  bool get _amichevole => widget.amichevole || _amico;
  bool get _ospite => !g.account.registrato && !widget.classificata && !_amichevole && !g.account.ospitiSpenti;

  @override
  void dispose() {
    _duelloConcluso.dispose();
    _attesa?.cancel();
    _orologio?.cancel();
    if (_cerca != null && _d != null) g.account.accOnline('duello-annulla', {'codice': _d!['codice']});
    if (_invitoInAttesa && !_occupato && !_inArena) {
      g.account.accOnline('duello-annulla', _riferimentoInvito(_d!));
    }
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
    if (widget.cercaSubito && (g.account.registrato || _ospite)) WidgetsBinding.instance.addPostFrameCallback((_) => _cercaAvversario());
    if (widget.invita != null && g.account.registrato) WidgetsBinding.instance.addPostFrameCallback((_) => _invita(widget.invita!));
    if (widget.codiceInvito != null && g.account.registrato) {
      _codice.text = widget.codiceInvito!;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        await _entra();
        // il codice dell'invito non resta scritto nella lobby
        if (mounted) _codice.clear();
      });
    }
  }

  /// Secondi passati da quando si cerca (solo per il timer a schermo).
  int _secondi = 0;
  CicloMultiplayer? _orologio;

  Future<void> _cercaAvversario() async {
    if (_bloccato) return;
    _erroreRete = null;
    final ricerca = ++_ricercaId;
    final account = g.account;
    _orologio?.cancel();
    _secondi = 0;
    _orologio = CicloMultiplayer(const Duration(seconds: 1), (t) {
      if (!mounted || _cerca == null) {
        t.cancel();
        return;
      }
      setState(() => _secondi = t.secondi);
    });
    setState(() => _cerca = 0);
    await g.sincronizzaPercorso();
    if (!mounted || _cerca == null || ricerca != _ricercaId) return;
    final (j, err) = await g.account.accOnline(widget.classificata ? 'duello-cerca' : 'duello-classica-cerca', {'enigma': g.enigmaDuello(classificata: widget.classificata).id, 'elo': g.progressi.livelloOnesto, if (!widget.classificata) 'classificata': false});
    if (!mounted || _cerca == null || ricerca != _ricercaId) {
      final codice = j?['duello']?['codice'];
      if (codice != null) await account.accOnline('duello-annulla', {'codice': codice});
      return;
    }
    if (err != null || j?['duello'] is! Map) {
      setState(() => _cerca = null);
      _avviso(context, err ?? tr('Duello temporaneamente non disponibile.'), errore: true);
      return;
    }
    final d = Map<String, dynamic>.from(j!['duello'] as Map);
    if (d['iniziato'] == true) {
      setState(() => _cerca = null);
      _gioca(d, daRicerca: true);
      return;
    }
    setState(() => _d = d);
    // 15/12/2026 (telefono bollente): la ricerca dell'avversario chiede al server ogni 2 s (prima 1 s in
    // Classica), regola rete.secondi_ricerca
    final intervallo = Duration(seconds: AspettoRemoto.regola<int>('rete.secondi_ricerca', 2).clamp(1, 10));
    _attesa = CicloMultiplayer(intervallo, (t) async {
      final risposta = await t.leggi(() => account.accOnline('duello-stato', {'codice': d['codice']}));
      if (!mounted || !t.attivo || risposta == null || ricerca != _ricercaId || _cerca == null) return;
      final (s, errore) = risposta;
      final x = s?['duello'];
      t.risposta(x is Map);
      _rete(x is Map ? null : errore ?? tr('Duello temporaneamente non disponibile.'));
      if (x is Map && x['iniziato'] == true) {
        t.cancel();
        setState(() => _cerca = null);
        _gioca(Map<String, dynamic>.from(x), daRicerca: true);
      } else if (_secondi >= 30) {
        t.cancel();
        await account.accOnline('duello-annulla', {'codice': d['codice']});
        if (!mounted || ricerca != _ricercaId) return;
        setState(() { _cerca = null; _d = null; });
        _avviso(context, errore ?? tr('Nessun avversario disponibile. Puoi riprovare la ricerca.'));
      }
    });
  }

  Future<void> _crea() async {
    if (_bloccato) return;
    _erroreRete = null;
    setState(() => _occupato = true);
    final (j, err) = await g.account.accOnline('duello-crea', {'enigma': g.enigmaDuello(classificata: true).id});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (err != null || j?['duello'] is! Map) {
      _avviso(context, err ?? tr('Duello temporaneamente non disponibile.'), errore: true);
      return;
    }
    setState(() => _d = Map<String, dynamic>.from(j!['duello'] as Map));
    _attendiIngresso();
  }

  bool get _invitoInAttesa => (_d?['invitato'] ?? '').toString().isNotEmpty && _d?['iniziato'] != true;

  Map<String, dynamic> _riferimentoInvito(Map d) => {
    'codice': d['codice'],
    if (d['creato'] != null) 'creato': d['creato'],
  };

  Future<void> _annullaInvito() async {
    if (_occupato || _inArena || !_invitoInAttesa) return;
    final invito = _d!;
    // Invalida anche la lettura già partita: da qui decide soltanto la risposta
    // del server all'annullamento, che può arrivare dopo l'accettazione.
    _attesa?.cancel();
    setState(() { _occupato = true; _erroreRete = null; });
    final (j, errore) = await g.account.accOnline('duello-annulla', _riferimentoInvito(invito));
    if (!mounted || !identical(_d, invito) || ModalRoute.of(context)?.isActive == false) return;
    final partita = j?['duello'];
    final accettato = partita is Map && partita['iniziato'] == true && partita['codice'] == invito['codice'];
    if (errore != null || j?['ok'] != true || (partita != null && !accettato)) {
      setState(() => _occupato = false);
      _avviso(context, errore ?? tr('Uscita non confermata. Riprova.'), errore: true);
      _attendiIngresso(invitato: invito['invitato'].toString());
      return;
    }
    setState(() { _occupato = false; _d = null; });
    if (accettato) await _gioca(Map<String, dynamic>.from(partita));
  }

  /// Si legge al massimo uno stato alla volta. Se l'utente annulla, la
  /// risposta ancora in volo non può aprire il duello precedente.
  void _attendiIngresso({String? invitato}) {
    final codice = _d!['codice'];
    final trascorsi = _secondi;
    _attesa?.cancel();
    _attesa = CicloMultiplayer(const Duration(seconds: 2), (t) async {
      if (!mounted) return;
      if (invitato != null) setState(() => _secondi = trascorsi + t.secondi);
      final risposta = await t.leggi(() => g.account.accOnline('duello-stato', {'codice': codice}));
      if (!mounted || !t.attivo || risposta == null || _d?['codice'] != codice || ModalRoute.of(context)?.isActive == false) return;
      final (s, errore) = risposta;
      final stato = s?['duello'];
      t.risposta(stato is Map);
      _rete(stato is Map ? null : errore ?? tr('Duello temporaneamente non disponibile.'));
      if (stato is Map && stato['annullato'] == true) {
        t.cancel();
        setState(() => _d = null);
      } else if (stato is Map && stato['iniziato'] == true) {
        t.cancel();
        _gioca(Map<String, dynamic>.from(stato));
      } else if (invitato != null && ((stato is Map && stato['rifiutato'] == true) || _secondi >= 180)) {
        t.cancel();
        setState(() => _d = null);
        _avviso(context, errore ?? (stato is Map && stato['rifiutato'] == true
          ? tr('@{nick} ha rifiutato il duello', {'nick': invitato})
          : tr('@{nick} non ha risposto all\'invito', {'nick': invitato})), errore: true);
      }
    });
  }

  /// Invita un amico: l'invito gli compare nell'app; il duello parte quando accetta (al massimo 3 minuti).
  Future<void> _invita(String nick, {String? ritorno, String? precedente}) async {
    if (_bloccato) return;
    _erroreRete = null;
    setState(() => _occupato = true);
    final classificata = ritorno == null && !_amichevole;
    // Anche la rivincita rispetta gli enigmi sospesi e le lingue online.
    final alternativa = g.poolDuello(classificata: classificata)
        .where((e) => e.id != precedente).firstOrNull;
    if (alternativa == null) {
      setState(() => _occupato = false);
      _avviso(context, tr('Duello temporaneamente non disponibile.'), errore: true);
      return;
    }
    final scelto = g.enigmaDuello(classificata: classificata).id;
    final enigma = scelto == precedente ? alternativa.id : scelto;
    final account = g.account;
    final (j, err) = await account.accOnline(ritorno == null ? 'duello-invita' : 'duello-rivincita', {
      'nick': nick, 'enigma': enigma, if (ritorno != null) 'codice': ritorno, if (_amichevole) 'amichevole': true});

    if (!mounted || ModalRoute.of(context)?.isActive == false) {
      final invito = j?['duello'];
      if (invito is Map && j?['ricevuto'] != true && invito['iniziato'] != true && invito['codice'] != null) {
        await account.accOnline('duello-annulla', _riferimentoInvito(invito));
      }
      return;
    }
    setState(() => _occupato = false);
    if (err != null || j?['duello'] is! Map) {
      _avviso(context, err ?? tr('Duello temporaneamente non disponibile.'), errore: true);
      return;
    }
    if (j?['ricevuto'] == true) {
      _codice.text = j!['duello']['codice'].toString();
      await _entra();
      // il codice della rivincita non resta scritto nella lobby
      if (mounted) _codice.clear();
      return;
    }
    if (j?['duello']?['iniziato'] == true) {
      await _gioca(Map<String,dynamic>.from(j!['duello'] as Map));
      return;
    }
    _secondi = 0;
    setState(() {
      _d = Map<String, dynamic>.from(j!['duello'] as Map);
      _amico = _d!['amichevole'] == true;
      // Prima dell'ingresso dell'altro giocatore il server non espone ancora la serie.
      if (ritorno != null) _d!['rivincitaInAttesa'] = true;
    });
    _attendiIngresso(invitato: nick);
  }

  Future<void> _entra() async {
    if (_bloccato) return;
    _erroreRete = null;
    final c = _codice.text.trim();
    if (c.length != 4) {
      _avviso(context, tr('Il codice ha 4 cifre'), errore: true);
      return;
    }
    setState(() => _occupato = true);
    final (j, err) = await g.account.accOnline('duello-entra', {'codice': c});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (err != null || j?['duello'] is! Map) {
      _avviso(context, err ?? tr('Duello temporaneamente non disponibile.'), errore: true);
      return;
    }
    _gioca(Map<String, dynamic>.from(j!['duello'] as Map));
  }

  Future<void> _riprendi() async {
    if (_bloccato) return;
    _erroreRete = null;
    final dati = SchermataDuello.salvato(g);
    if (dati == null) return;
    setState(() => _occupato = true);
    final (j, errore) = await g.account.accOnline('duello-stato', {'codice':dati['codice']});
    if (!mounted) return;
    if (j == null || j['duello'] is! Map) {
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
      final nome = (stato['avversario'] as Map?)?['nick']?.toString();
      final esito = stato['vincitore'].toString();
      final sbloccoInHome = !widget.classificata && !_amichevole && stato['serie'] == null &&
          (stato['invitato'] ?? '') == '' && g.scenaClassificataInAttesa != null;
      final nuovaRicerca = dati['daRicerca'] == true && !_amichevole && !sbloccoInHome;
      final scelta = await _riepilogo(esito, stato: stato, soluzione: e?.parola,
        rivincita: nome != null && stato['rivincitaDisponibile'] == true,
        nuovaRicerca: nuovaRicerca,
        dettagli: _punteggioSerie(stato, esito, nome));
      if (!mounted) return;
      await g.prefs.remove(SchermataDuello.chiaveRipresa(g));
      if (!mounted) return;
      setState(() => _occupato = false);
      if (scelta == _Fine.rivincita && nome != null) {
        await _invita(nome, ritorno: d['codice'].toString(), precedente: d['enigma'].toString());
      } else if (scelta == _Fine.continua && nuovaRicerca) {
        await _cercaAvversario();
      } else if (sbloccoInHome) {
        await Navigator.of(context).maybePop();
      }
    }
    if ((d['vincitore'] ?? '').toString().isNotEmpty) {
      await riepilogoRipresa(d);
      return;
    }
    if (dati['resaInAttesa'] == true) {
      final (r, _) = await g.account.accOnline('duello-mossa',{'codice':d['codice'],'arreso':true});
      if (!mounted) return;
      final stato = r?['duello'];
      if (stato is Map && (stato['vincitore'] ?? '').toString().isNotEmpty) {
        await riepilogoRipresa(stato);
      } else {
        await _riepilogo('');
        if (mounted) setState(() => _occupato = false);
      }
      return;
    }
    final parole = (dati['parole'] as List? ?? const []).whereType<Map>();
    if (parole.isNotEmpty) {
      final ultima = parole.last;
      final risolta = ultima['affinita'] == 100;
      final (r, errore) = await g.account.accOnline('duello-mossa', {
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
    setState(() => _occupato = false);
    await _gioca(d, ripresa: dati, daRicerca: dati['daRicerca'] == true);
  }

  Future<void> _gioca(Map<String, dynamic> d, {Map<String,dynamic>? ripresa, bool daRicerca = false}) async {
    final e = g.enigmaDelDuello(d);
    if (e == null) {
      setState(() => _d = null);
      _avviso(context, tr('Non hai ancora questo enigma: aggiorna il gioco e riprova.'), errore: true);
      return;
    }
    final codice = d['codice'].toString();
    if (_inArena) return;
    _inArena = true;
    _daRicerca = daRicerca;
    _attesa?.cancel();
    _orologio?.cancel();
    String? vincitore;
    var risolta = false;
    _amico = d['amichevole'] == true;
    // Il ritorno è sempre amichevole, anche se proviene da una classificata.
    final amichevole = _amichevole || d['serie'] is Map;
    final classica = !widget.classificata && !amichevole && (d['invitato'] ?? '') == '';
    final chiave = SchermataDuello.chiaveRipresa(g);
    final sessione = g.account.token;
    bool sessioneAttiva() => mounted && g.account.token == sessione;
    bool puoConcludere() {
      if (!mounted) return false;
      if (sessioneAttiva()) return true;
      // Anche una risposta 401 può cambiare account durante la partita.
      // Al rientro la lobby deve accettare una nuova azione.
      setState(() {
        _inArena = false;
        _daRicerca = false;
        _amico = false;
        _d = null;
      });
      _avviso(context, tr('Sessione scaduta: accedi di nuovo.'), errore: true);
      return false;
    }
    final riprendibile = g.account.registrato && d['creato'] != null;
    final base = {'codice':codice,'creato':d['creato'],'enigma':e.id,
      'classificata': widget.classificata && !amichevole, 'amichevole': amichevole, 'daRicerca': daRicerca};
    if (ripresa == null && riprendibile) await g.prefs.setString(chiave,jsonEncode(base));
    if (!puoConcludere() || ModalRoute.of(context)?.isActive == false) return;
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
        titolo: tr('DUELLO · @{nick}', {'nick': (d['avversario'] as Map?)?['nick'] ?? '…'}).toUpperCase(),
        classica: classica,
        ripresaDuello: ripresa,
        chiaveBozzaDuello: riprendibile ? "duello:$codice:${d['creato']}" : null,
        salvaDuello: (p) {
          if (riprendibile && sessioneAttiva()) g.prefs.setString(chiave,jsonEncode({...base,
            'indizi':p.indiziUsati,'extra':p.extraSvelati,'parole':[
              for (final t in p.tentativi) {'parola':t.parola,'affinita':t.percentuale},
            ]}));
        },
        duelloConcluso: _duelloConcluso,
        sopra: _BarraDuello(gioco: g, codice: codice, iniziale: d, sessione: sessione,
          onSessioneScaduta: () {
            if (mounted) _duelloConcluso.value = true;
          }, onEsito: (ultimo) {
          if (!sessioneAttiva()) return;
          stato = ultimo; vincitore = ultimo['vincitore']?.toString();
          _duelloConcluso.value = true;
        }),
        onMossa: (p) {
          final t = p.tentativi.lastOrNull;
          if (t == null) return;
          tentativi = p.tentativi;
          final dati = {'codice':codice,'best':p.migliore,'tentativi':p.tentativi.length,'risolta':p.risolta,if(p.risolta)'parola':t.parola};
          invii = invii.then((_) async {
            // La coda può sopravvivere alla schermata o al cambio account.
            if (!sessioneAttiva() || vincitore != null ||
                (stato['vincitore'] ?? '').toString().isNotEmpty) return;
            final (j, _) = await g.account.accOnline('duello-mossa', dati);
            // Il controllo periodico può confermare l'esito mentre una mossa
            // precedente è ancora in volo. Non ripristinare lo stato parziale.
            if (vincitore != null) return;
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
    if (!puoConcludere()) return;
    if (!risolta && vincitore == null && (stato['vincitore'] ?? '').toString().isEmpty) {
      if (riprendibile) {
        final salvato = SchermataDuello.salvato(g) ?? base;
        await g.prefs.setString(chiave,jsonEncode({...salvato,'resaInAttesa':true}));
        if (!puoConcludere()) return;
      }
      final (j, _) = await g.account.accOnline('duello-mossa', {'codice': codice, 'arreso': true});
      if (j?['duello'] case final Map ultimo) stato = Map<String,dynamic>.from(ultimo);
    }
    if (!puoConcludere()) return;
    final nome = (stato['avversario'] as Map?)?['nick']?.toString();
    final esito = (vincitore ?? stato['vincitore'] ?? '').toString();
    // Un risultato storico o una risposta di un'altra sessione non devono
    // riportare indietro il rating già sincronizzato del giocatore.
    if (widget.classificata && !amichevole && esito.isNotEmpty && esito != '-' &&
        sessione != null && g.account.token == sessione && stato['codice'] == codice &&
        stato['creato'] == d['creato']) {
      final io = stato['io'] as Map?;
      final prima = io?['ratingPrima'], dopo = io?['ratingDopo'];
      if (prima is int && dopo is int &&
          (g.account.ratingServer == null || g.account.ratingServer == prima)) {
        g.account.ratingServer = dopo;
      }
    }
    if (classica && g.vittorieClassiche < 10 && esito.isNotEmpty && esito.toLowerCase() == g.account.nickOnline.toLowerCase()) {
      await g.sincronizzaPercorso();
      if (!puoConcludere()) return;
    }
    final sbloccoInHome = classica && g.scenaClassificataInAttesa != null;
    _inArena = false;
    setState(() => _d = null);
    if (ModalRoute.of(context)?.isCurrent != true) return;
    final nuovaRicerca = _daRicerca && esito.isNotEmpty && !_amichevole && !sbloccoInHome;
    _daRicerca = false;
    if (esito.isNotEmpty && esito != '-') {
      final vinto = esito.toLowerCase() == g.account.nickOnline.toLowerCase();
      unawaited(Effetti.suono(!vinto ? 'sconfitta'
          : _rimonta(stato, g.account.nickOnline) ? 'raro' : 'vittoria'));
    }
    final scelta = await _riepilogo(esito, stato: stato, soluzione: e.parola,
      nuovaRicerca:nuovaRicerca,
      rivincita:nome!=null && esito.isNotEmpty && stato['rivincitaDisponibile']==true,
      dettagli:Column(mainAxisSize:MainAxisSize.min,children:[
        if (_punteggioSerie(stato, esito, nome) case final punteggio?) punteggio,
        if (tentativi.isNotEmpty) CostellazioneFinale(tentativi: tentativi, spiega: (parola) => g.sasd.percentuali?.spiegaLegame(e.id, e.parola, parola)),
        if (commentoFinale case final c?) Text('${c.chi.nome} · ${Lingua.cita(c.frase)}', style: const TextStyle(color: kOroChiaro)),
      ]));
    if (!sessioneAttiva()) return;
    if (riprendibile && esito.isNotEmpty) await g.prefs.remove(chiave);
    if (!sessioneAttiva()) return;
    if (scelta == _Fine.rivincita && nome != null) {
      await _invita(nome, ritorno: codice, precedente: e.id);
    } else if (scelta == _Fine.continua && nuovaRicerca) {
      await _cercaAvversario();
    } else if (sbloccoInHome) {
      await Navigator.of(context).maybePop();
    }
  }

  Widget? _punteggioSerie(Map stato, String esito, String? nome) {
    final serie = stato['serie'] as Map?;
    if (serie == null || esito.isEmpty) return null;
    final mioNick = (stato['io'] as Map?)?['nick'];
    final mie = ((serie['io'] as num?)?.toInt() ?? 0) + (esito == mioNick ? 1 : 0);
    final sue = ((serie['rivale'] as num?)?.toInt() ?? 0) + (esito == nome ? 1 : 0);
    return Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
            mie == sue ? tr('{mie}–{sue}, siete pari', {'mie': mie, 'sue': sue}) : mie > sue ? tr('{mie}–{sue} per te', {'mie': mie, 'sue': sue}) : tr('{sue}–{mie} per @{nome}', {'sue': sue, 'mie': mie, 'nome': nome}),
            style: serif(22, color: kOroChiaro), textAlign: TextAlign.center));
  }

  void _scegliFine(BuildContext dialogo, _Fine scelta) {
    if (ModalRoute.of(dialogo)?.isCurrent == true) Navigator.pop(dialogo, scelta);
  }

  /// [nuovaRicerca]: il duello veniva dalla ricerca casuale, quindi «Continua» cerca subito
  /// un altro avversario e «Torna alla lobby» resta come uscita.
  Future<_Fine?> _riepilogo(String esito, {Map? stato, String? soluzione, Widget? dettagli, bool rivincita = false, bool nuovaRicerca = false}) =>
    showDialog<_Fine>(context:context, barrierDismissible:false, builder:(c)=>PopScope(canPop:false,child:AlertDialog(
      scrollable: true,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      backgroundColor: const Color(0xFF13132B),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: kBordoOro)),
      contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      actionsPadding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
      actionsAlignment: MainAxisAlignment.center,
      content: SizedBox(width: 350, child: Column(mainAxisSize: MainAxisSize.min, children: [
        TestataEsito(
          volto: esito.isEmpty || esito == '-' ? null
            : esito.toLowerCase() == g.account.nickOnline.toLowerCase()
              ? voltoInScena(g.progressi.ritratto, Reazione3D.vittoria, 38)
              : (stato?['io']?['best'] as num? ?? 0) >= 80
                ? voltoInScena(g.progressi.ritratto, Reazione3D.sorpresa, 38)
                : null,
          trionfo: _rimonta(stato, g.account.nickOnline)
              ? const LuceTrionfo(Trionfo.rimonta) : null,
          attesa: esito.isEmpty,
          pareggio: esito == '-',
          vittoria: esito.isNotEmpty && esito != '-' && esito.toLowerCase() == g.account.nickOnline.toLowerCase(),
          titolo: esito.isEmpty ? tr('Risultato in attesa di conferma') : esito == '-' ? tr('Nessun vincitore') :
            esito.toLowerCase() != g.account.nickOnline.toLowerCase() ? tr('Vince @{esito}', {'esito': esito})
              : _rimonta(stato, g.account.nickOnline) ? tr('Vittoria in rimonta') : tr('Hai vinto il duello'),
          dettaglio: esito.isEmpty || soluzione == null ? null : Column(mainAxisSize: MainAxisSize.min, children: [
            const Divider(height: 12, color: Color(0x40585A89)),
            Text(tr('La soluzione'), style: const TextStyle(color: kSmorto, fontSize: 13)),
            Text(soluzione.toUpperCase(), style: serif(28, color: kOroChiaro), textAlign: TextAlign.center),
            if (stato != null) _ConfrontoDuello(stato, esito,
              classificata: widget.classificata && !_amichevole && stato['serie'] == null),
          ]),
        ),
        const SizedBox(height: 12),
        if (esito.isEmpty && SchermataDuello.salvato(g) != null) Text(tr('La soluzione sarà disponibile alla conferma del risultato. Puoi riaprire il duello dalla Home.')),
        if (esito.isNotEmpty && stato != null && AspettoRemoto.funzione('replay_sfide'))
          ReplayDuello(stato: stato),
        if (dettagli != null) dettagli,
        if (_ospite) Padding(padding: const EdgeInsets.only(top: 12), child: Text(
          tr('Crea un account per salvare vittorie e classifica.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 13))),
      ])),
      actions:[
        if (nuovaRicerca)
          TextButton(onPressed:()=>_scegliFine(c, _Fine.lobby),child:Text(tr('Torna alla lobby'),style:TextStyle(color:kSmorto))),
        if (rivincita)
          _TastoRivincita(g, (stato?['avversario'] as Map?)?['nick']?.toString() ?? '',
            onTap: () => _scegliFine(c, _Fine.rivincita)),
        if (nuovaRicerca)
          FilledButton.icon(
            onPressed: () => _scegliFine(c, _Fine.continua),
            style: FilledButton.styleFrom(backgroundColor: kOroChiaro, foregroundColor: kInchiostro,
              minimumSize: const Size(140, 48)),
            icon: const Icon(Icons.person_search_rounded),
            label: Text(tr('Cerca avversario')),
          )
        else
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kOroChiaro, foregroundColor: kInchiostro,
              minimumSize: const Size(140, 48)),
            onPressed: () => _scegliFine(c, _Fine.continua), child: Text(tr('Continua'))),
      ])));

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(
          scena: _amichevole ? 'lanterne' : widget.classificata ? 'anfiteatro' : 'arena',
          luce: _amichevole ? kViola : widget.classificata ? const Color(0xFFDA8943) : kCiano,
          sfondoAnimato: false,
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: _amichevole || _d?['rivincitaInAttesa'] == true ? tr('Duello amichevole') : widget.classificata ? tr('Duello classificato') : tr('Duello classico online')),
              if (_erroreRete != null && _d != null)
                AvvisoArena(_erroreRete!),
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  if (!g.account.registrato && !_ospite) ...[
                    _ArenaDuello(ritratto:g.progressi.ritratto, amichevole: _amichevole, classificata: widget.classificata, abilita: g.account.ratingServer ?? 1000),
                    const SizedBox(height: 12),
                    InvitoAccount(g, _amichevole ? tr('Accedi per invitare un amico al duello.') : tr('Accedi per cercare un avversario e giocare un duello online.')),
                  ]
                  else if (_cerca != null) ...[
                    _AttesaDuello(ritratto:g.progressi.ritratto, ritorno:_d?['rivincitaInAttesa']==true, secondi: _secondi, classificata: widget.classificata, onAnnulla: () {
                      _attesa?.cancel();
                      _orologio?.cancel();
                      ++_ricercaId;
                      if (_d != null) g.account.accOnline('duello-annulla', {'codice': _d!['codice']});
                      setState(() {
                        _cerca = null;
                        _d = null;
                      });
                    }),
                  ] else if (_d != null && (_d!['invitato'] ?? '').toString().isNotEmpty) ...[
                    _AttesaDuello(ritratto:g.progressi.ritratto, ritorno:_d?['rivincitaInAttesa']==true, secondi: _secondi, classificata: widget.classificata && !_amichevole, invitato: _d!['invitato'].toString(),
                        onAnnulla: _occupato ? null : _annullaInvito),
                  ] else if (_d != null) ...[
                    CartiglioArena(
                      arte: 'arena',
                      child: Column(children: [
                        Text(tr('DAI QUESTO CODICE AL TUO AVVERSARIO'), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, letterSpacing: 1.6, fontSize: 11)),
                        const SizedBox(height: 8),
                        CodiceInvito(_d!['codice'].toString(), dimensione: 32),
                        const SizedBox(height: 6),
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.hourglass_top_rounded, color: kOro, size: 18),
                          SizedBox(width: 10),
                          Flexible(child: Text(tr('Aspetto che entri…'), style: const TextStyle(color: kTesto))),
                        ]),
                        const SizedBox(height: 6),
                        Text(widget.classificata ? tr('Trova la parola prima del tuo avversario.') : _ospite ? tr('Crea un account per salvare vittorie e classifica.') : tr('Classica 1v1: 20 monete a partita risolta e 15 in più a chi vince, entro il limite giornaliero.'),
                            textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 13)),
                      ]),
                    ),
                  ] else ...[
                    _ArenaDuello(ritratto:g.progressi.ritratto, amichevole: _amichevole, classificata: widget.classificata, abilita: g.account.ratingServer ?? 1000),
                    const SizedBox(height: 12),
                    Pannello(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        if (!_amichevole) ...[
                          Text(widget.classificata ? tr('Sfida classificata') : tr('Sfida classica'), style: serif(19)),
                          const SizedBox(height: 6),
                          Text(widget.classificata ? tr('Cerchiamo un avversario del tuo livello. Il risultato conta per il rating di entrambi.') : tr('Cerchiamo un avversario per te.'),
                              style: TextStyle(color: kSmorto, height: 1.35)),
                          const SizedBox(height: 12),
                          if (_ospite)
                            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
                              tr('Giochi come @{nick}. Crea un account per salvare vittorie e classifica.', {'nick': g.account.nickOnline.isEmpty ? tr('ospite') : g.account.nickOnline}),
                              style: const TextStyle(color: kOroChiaro)))
                          else if (!widget.classificata && g.vittorieClassiche < 10)
                            Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(
                              tr('Classificata · {vittorieClassiche}/10 vittorie in Classica su enigmi diversi. Rese e abbandoni non contano.', {'vittorieClassiche': g.vittorieClassiche}),
                              style: const TextStyle(color: kOroChiaro))),
                          _occupato ? const SizedBox() : PulsanteOro(tr('Cerca avversario'), onTap: _cercaAvversario),
                          const SizedBox(height: 22),
                        ],
                        Text(tr('Sfida un amico'), style: serif(21)),
                        const SizedBox(height: 6),
                        if (_amichevole) ...[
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
                          _occupato ? const Center(child: AttesaCeleste(lato: 36, colore: kOro)) : PulsanteOro(tr('Crea un duello'), onTap: _crea),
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
                    if (_ospite) ...[
                      const SizedBox(height: 14),
                      InvitoAccount(g, tr('Crea un account per salvare vittorie e classifica.')),
                    ],
                  ],
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Sopra la partita: l'avversario in diretta (aggiornato ogni 2 secondi).
class _BarraDuello extends StatefulWidget {
  final Gioco gioco;
  final String codice;
  final Map<String, dynamic> iniziale;
  final ValueChanged<Map<String,dynamic>> onEsito;
  final String? sessione;
  final VoidCallback onSessioneScaduta;
  const _BarraDuello({required this.gioco, required this.codice, required this.iniziale,
    required this.onEsito, required this.sessione, required this.onSessioneScaduta});
  @override
  State<_BarraDuello> createState() => _BarraDuelloState();
}

class _BarraDuelloState extends State<_BarraDuello> {
  String? _erroreRete;
  CicloMultiplayer? _t;
  Map<String, dynamic>? _d;
  @override
  void initState() {
    super.initState();
    _d = widget.iniziale;
    _ritrattoPubblico();
    _t = CicloMultiplayer(const Duration(seconds: 2), _leggi, subito: true);
  }

  String? _busto, _nickRichiesto;

  // Una sola lettura facoltativa per il rivale. Non blocca l'ingresso
  // e non si ripete al cambio dei punteggi. Per gli ospiti resta lo scudo.
  Future<void> _ritrattoPubblico() async {
    final a = widget.gioco.account;
    final sessione = a.token;
    final nick = _d?['avversario']?['nick'];
    if (nick is! String || nick.isEmpty || !a.registrato || nick == _nickRichiesto ||
        !AspettoRemoto.funzione('gesti_ritratto') || !AspettoRemoto.funzione('collezione_3d') ||
        !AspettoRemoto.funzione('sculture_3d') || GraficaVfx.qualita.value == QualitaVfx.eco ||
        GraficaVfx.riserva.value) return;
    _nickRichiesto = nick;
    try {
      final (profilo, _) = await a.acc('profilo-pubblico', {'nick':nick});
      if (!mounted || a.token != sessione || _nickRichiesto != nick ||
          _d?['avversario']?['nick'] != nick || profilo == null ||
          profilo['nick']?.toString().toLowerCase() != nick.toLowerCase()) return;
      final busto = bustoDuello(profilo['ritratto']);
      if (busto != null) setState(() => _busto = busto);
    } catch (_) { /* Il ritratto non condiziona il duello. */ }
  }

  // Solo i campi mostrati nella barra. I dati tecnici e gli altri campi
  // della risposta non devono né ridisegnarla né generare stringhe JSON.
  static Record _visibili(Map? d) => (
    d?['io']?['best'], d?['serie']?['io'], d?['serie']?['rivale'],
    d?['avversario']?['nick'], d?['avversario']?['best'],
    d?['avversario']?['arreso'], d?['vincitore'],
  );

  Future<void> _leggi(CicloMultiplayer t) async {
    final account = widget.gioco.account;
    final sessione = widget.sessione;
    final codice = widget.codice;
    final risposta = await t.leggi(() async {
      if (account.token != sessione) return (null, null);
      return await account.accOnline('duello-stato', {'codice': codice});
    });
    if (!mounted || !t.attivo || risposta == null) return;
    if (account.token != sessione) {
      t.cancel();
      widget.onSessioneScaduta();
      return;
    }
    final (j, errore) = risposta;
    t.risposta(j?['duello'] is Map);
    if (j?['duello'] is! Map) {
      final avviso = errore ?? tr('Duello temporaneamente non disponibile.');
      if (_erroreRete != avviso) setState(() => _erroreRete = avviso);
      return;
    }
    final d = Map<String,dynamic>.from(j!['duello'] as Map);
    // stessi dati di prima: niente ridisegno (la barra legge ogni 2 s per tutta la partita)
    if (_erroreRete != null || _visibili(d) != _visibili(_d)) {
      final cambiato = d['avversario']?['nick'] != _d?['avversario']?['nick'];
      setState(() { _d = d; _erroreRete = null; if (cambiato) _busto=null; });
      if (cambiato) _ritrattoPubblico();
    }
    if ((d['vincitore'] ?? '').toString().isNotEmpty) {
      _t?.cancel(); widget.onEsito(d);
    }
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xEB33263B), Color(0xF3111228), Color(0xEB133246)]),
        borderRadius: BorderRadius.circular(12), border: Border.all(color: kOro.withValues(alpha: .3))),
      child: Column(children: [
        InkWell(onTap: a == null ? null : () => Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => SchermataProfiloPubblico(gioco: widget.gioco, nick: a['nick'].toString()))),
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48),
            child: PistaDuello(bustoMio:bustoDuello(widget.gioco.progressi.ritratto),
          bustoRivale:AspettoRemoto.funzione('gesti_ritratto') ? _busto : null, mio: ((_d?['io'] as Map?)?['best'] as num?)?.toDouble() ?? 0,
          vinteIo: ((_d?['serie'] as Map?)?['io'] as num?)?.toInt(),
          vinteRivale: ((_d?['serie'] as Map?)?['rivale'] as num?)?.toInt(),
          altro: (a?['best'] as num?)?.toDouble(), rivale: a == null ? tr('In attesa…') : '@${a['nick']}'))),
        if (_erroreRete != null)
          AvvisoArena(_erroreRete!, compatto: true),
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
  static const _lingue = Lingua.nomi;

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
        body: Cosmo(scena: 'osservatorio', lettura: true,
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: tr('Crea un enigma')),
              Expanded(
                child: ListView(padding: const EdgeInsets.all(16), children: [
                  CopertinaCeleste(arte: kImgArte('carta_diario'), altezza: 190, sopra: tr('Atelier delle parole'), titolo: tr('Cinque indizi'),
                    testo: tr('Scegli una parola e scrivi 5 indizi, dal più difficile (il primo) al più facile (l\'ultimo, quasi una definizione). Non usare la parola negli indizi.')),
                  if (widget.gioco.account.registrato)
                    RigaCeleste(icona: Icons.history_edu_rounded, titolo: tr('Le mie proposte'), margine: const EdgeInsets.only(top: 11),
                      onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataMieProposte(gioco: widget.gioco)))),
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
                  _invio ? const Center(child: AttesaCeleste(lato: 36, colore: kOro)) : PulsanteOro(tr('Manda all\'admin'), onTap: _manda),
                ]),
              ),
            ]),
          ),
        ),
      );
}

// ---------------------------------------------------------------- le mie proposte (dicembre 2026)

/// Stato delle proposte inviate: l'admin le legge prima che arrivino a Mira; il motivo del rifiuto è visibile.
class SchermataMieProposte extends StatefulWidget {
  final Gioco gioco;
  const SchermataMieProposte({super.key, required this.gioco});
  @override
  State<SchermataMieProposte> createState() => _SchermataMieProposteState();
}

class _SchermataMieProposteState extends State<SchermataMieProposte> {
  List<Map<String, dynamic>>? _lista;
  String? _errore;
  bool _inCorso = false, _ritiro = false;

  static Map<String, (String, Color)> get _stati => {
    'in_attesa_admin': (tr('In attesa dell\'admin'), kCiano),
    'in_revisione_aethra': (tr('Mira la sta migliorando'), kOroChiaro),
    'in_attesa_admin_dopo_aethra': (tr('Migliorata da Mira: decide l\'admin'), kOroChiaro),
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
    if (_ritiro || _inCorso || !widget.gioco.account.registrato) return;
    _inCorso = true;
    if (_errore != null || _lista != null) setState(() => _errore = null);
    final (j, e) = await widget.gioco.account.acc('proposte');
    if (!mounted) return;
    setState(() {
      _inCorso = false;
      final proposte = j?['proposte'];
      _errore = e ?? (proposte is List ? null : tr('Errore del server.'));
      _lista = _errore == null && proposte is List
          ? proposte.whereType<Map<String, dynamic>>().toList()
          : null;
    });
  }

  Future<void> _ritira(Map<String, dynamic> p) async {
    if (_ritiro || _inCorso || !widget.gioco.account.registrato) return;
    setState(() => _ritiro = true);
    final (_, e) = await widget.gioco.account.acc('proposta-ritira', {'id': p['id']});
    if (!mounted) return;
    setState(() => _ritiro = false);
    _avviso(context, e ?? tr('Proposta ritirata.'), errore: e != null);
    if (e == null) await _carica();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'osservatorio', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: tr('Le mie proposte')),
              Expanded(
                child: !widget.gioco.account.registrato
                    ? InvitoAccount(widget.gioco, tr('Accedi per seguire la revisione dei tuoi enigmi.'), arte: 'atlante')
                    : _lista == null
                    ? Center(child: _errore != null ? SingleChildScrollView(child: ErroreCaricamento(_errore!, riprova: _carica))
                        : movimentoRidotto(context)
                            ? Text(tr('Caricamento…'), style: const TextStyle(color: kTesto))
                            : const AttesaCeleste(lato: 36, colore: kOro))
                    : RefreshIndicator(
                        color: kOro,
                        onRefresh: _carica,
                        child: ListView.builder(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(16),
                          itemCount: _lista!.isEmpty ? 1 : _lista!.length,
                          itemBuilder: (context, indice) {
                            if (_lista!.isEmpty) {
                              return StatoVuoto.informativo(arte: 'carta_diario', frase: tr('Non hai ancora proposto enigmi.'));
                            }
                            final p = _lista![indice];
                            return Pannello(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text('${Lingua.cita(p['parola'])}', style: serif(19)),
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
                                    child: TextButton(onPressed: _ritiro || _inCorso ? null : () => _ritira(p), child: Text(tr('Ritira'), style: TextStyle(color: kSmorto))),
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
                RiquadroIllustrato(arte: 'orizzonte', cielo: 74, child: Padding(
                  padding: EdgeInsets.zero,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('{trovate} parole trovate su {tutti}', {'trovate': trovate, 'tutti': g.catalogo.tutti.length}), style: serif(27, color: kAvorio)),
                    const SizedBox(height: 10),
                    ExcludeSemantics(child: LinearProgressIndicator(
                      value: g.catalogo.tutti.isEmpty ? 0 : trovate / g.catalogo.tutti.length,
                      minHeight: 5, color: kCiano, borderRadius: BorderRadius.circular(5))),
                    const SizedBox(height: 10),
                    Wrap(spacing: 12, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.diamond_outlined, size: 17, color: Color(0xFFD8BCFF)),
                        const SizedBox(width: 4),
                        Flexible(child: Text(tr('Parole rare: {rariPresi} su {rari}', {'rariPresi': rariPresi, 'rari': rari.length}),
                          style: const TextStyle(color: kOroChiaro))),
                      ]),
                      for (final grado in [3, 2, 1])
                        MergeSemantics(child: Row(mainAxisSize: MainAxisSize.min, children: [
                          MedagliaPodio(4 - grado, lato: 18),
                          const SizedBox(width: 4),
                          Text(medaglie.where((m) => m == grado).length.toString(),
                            style: const TextStyle(color: kOroChiaro, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                        ])),
                    ]),
                    const SizedBox(height: 8),
                    Text(tr('Maestria: bronzo al 25% del tema, argento al 60%, oro al 100%. Le parole rare brillano in viola.'),
                      style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3)),
                  ]),
                )),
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
        color: const Color(0xFF141832),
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
                            color: const Color(0xFF141832),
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
                            const SizedBox(width: 8),
                            ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .28), child: Text(dataOra,
                                textAlign: TextAlign.right, style: const TextStyle(color: kSmorto, fontSize: 11.5))),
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
