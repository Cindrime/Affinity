import '../widget/scena_musica.dart';
import '../servizi/modi.dart';
import '../widget/modalita/campo_parola.dart';
import '../widget/stato_vuoto.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import '../servizi/caso_settimana.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/frase_giorno.dart';
import 'dart:typed_data';
import '../servizi/segnalibro_storie.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/creazioni.dart';
import '../servizi/copertine_casi.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/copertina_caso.dart';
import '../widget/tastiera.dart';
import '../servizi/disponibilita_aethra.dart';
import '../servizi/lingua.dart';
import 'verbali_testimone.dart';
import 'ordine_detective.dart';

part 'testimone_bugiardo.dart';
part 'tavolo_indagini.dart';
part 'verdetto_detective.dart';

/// Detective, versione giallo (2/12/2026): Mira scrive un caso con sospettati e capitoli.
/// In ogni capitolo si trova la parola nascosta, che sblocca gli indizi: per ognuno si decide
/// se tenerlo o scartarlo, e intanto si possono scartare i sospettati. Alla fine gli indizi
/// tenuti si uniscono nel grande indizio (solo se sono quelli giusti) e si accusa il colpevole,
/// poi si sceglie il movente.
class SchermataDetective extends StatefulWidget {
  final Gioco gioco;

  /// Solo per le foto di prova: un caso già pronto.
  final Caso? casoProva;
  /// Dal widget Detective della Home: il caso (caso-N) da aprire subito.
  final String? apriCaso;
  const SchermataDetective({super.key, required this.gioco, this.casoProva, this.apriCaso});
  @override
  State<SchermataDetective> createState() => _SchermataDetectiveState();
}

enum _Fase { lettura, grandeIndizio, accusa, movente, esito }

class _SchermataDetectiveState extends State<SchermataDetective> with ScenaMusica<SchermataDetective> {
  @override
  String get scenaMusica => 'detective';

  static const _rame = Color(0xFFFFCB98);
  Gioco get g => widget.gioco;
  Caso? _caso;
  late OrdineDetective _ordine;
  List<Sospettato> get _persone => [for (final n in _ordine.persone) _caso!.sospettati[n]];
  bool _carica = false;
  bool _ripresa = false, _confermando = false;
  String? _avviso;
  _Fase _fase = _Fase.lettura;
  int _capitolo = 0;
  bool _trovata = false;
  String _scritto = '';
  final List<(String, double)> _tentativi = [];
  final List<bool> _aiutato = [];
  bool _indizio = false, _iniziale = false, _premiato = false;
  PremioModo? _accredito;

  /// Scelta su ogni indizio, chiave "capitolo-indice": true = tenuto, false = scartato.
  final Map<String, bool> _scelte = {};
  final Set<String> _scartati = {};
  _Taccuino _appunti = _Taccuino();
  bool get _mostraTavolo => AspettoRemoto.funzione('tavolo_indagini') &&
      _caso != null && _fase != _Fase.esito && (_trovata || _capitolo > 0);

  void _tavolo() {
    if (!_mostraTavolo) return;
    final c = _caso!;
    final letti = _capitolo + (_trovata ? 1 : 0);
    // Al tavolo passano solo i capitoli già sbloccati, mai la soluzione.
    Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => _TavoloIndagini(
        capitoli: c.capitoli.take(letti).toList(),
        persone: _persone,
        ordinePersone: _ordine.persone,
        ordineProve: _ordine.prove.take(letti).toList(),
        scartati: _scartati,
        scelte: _scelte,
        appunti: _appunti,
        salva: () { if (mounted && _caso == c) _aggiornaCaso(() {}); },
      ),
    ));
  }

  String? _accusato, _moventeScelto;
  /// Misteri: le spiegazioni in ordine casuale (quella vera non è sempre la prima).
  List<String> _spiegazioni = const [];
  List<String> _moventi = const [];
  /// Copertina e sfondo del caso, fatti da Mira sul server (eco/copertine_casi.js). Se mancano resta la scena di sempre.
  Uint8List? _copertina, _sfondo;
  /// Il prossimo caso pronto (per mostrarne la copertina) e il caso lasciato a metà, se c'è.
  bool _erroreVetrina = false;
  List<Map<String, dynamic>>? _vetrina = CopertineCasi.elencoNoto;
  Map<String, dynamic> _inSospeso = const {};

  static List<String> get _temi => [tr('Un museo di notte'), tr('Un treno per Venezia'), tr('Una villa sul lago'), tr('Un circo'), tr('Una nave da crociera'), tr('Un castello in montagna')];

  @override
  void initState() {
    super.initState();
    serviziSurrexi.addListener(_servizi);
    if (widget.casoProva != null) { _inizia(widget.casoProva!); } else { _ripristina(); }
    // dal widget: se il caso chiesto non è quello in corso, si parte dalla vetrina e lo si apre appena arriva l'elenco
    final chiesto = widget.apriCaso;
    if (chiesto != null && _caso != null && _caso!.id != chiesto) _lasciaSenzaRidisegno();
    if (_caso != null) _scaricaImmagini(_caso!.id);
    _leggiSospeso();
    _cercaProssimo();
  }

  void _servizi() { if (mounted) setState(() {}); }

  @override
  void dispose() {
    _liberaSfondo();
    serviziSurrexi.removeListener(_servizi);
    // il widget Detective della Home mostra il caso in corso e i nuovi: si aggiorna all'uscita
    if (widget.casoProva == null) CopertineCasi.aggiornaWidget(g);
    super.dispose();
  }

  // La libreria riusa le copertine. Lo sfondo serve soltanto nel caso aperto.
  void _liberaSfondo() {
    final id = _caso?.id;
    final bytes = _sfondo;
    if (id != null && bytes != null) _rimuoviSfondo(id, bytes);
    _sfondo = null;
  }

  void _rimuoviSfondo(String id, Uint8List bytes) {
    if (identical(CopertineCasi.subito(id, 'sfondo'), bytes)) {
      CopertineCasi.dimentica(id, 'sfondo');
    }
    PaintingBinding.instance.imageCache.evict(MemoryImage(bytes), includeLive: false);
  }

  void _lasciaSenzaRidisegno() {
    _liberaSfondo();
    _caso = null;
    _fase = _Fase.lettura;
    _capitolo = 0;
    _tentativi.clear(); _aiutato.clear(); _scelte.clear(); _scartati.clear();
    _accusato = _moventeScelto = null;
    _moventi = const [];
    _indizio = _iniziale = _trovata = _premiato = false;
  }

  bool _apertoDalWidget = false;
  Future<void> _cercaProssimo({bool forza = false}) async {
    if (widget.casoProva != null) return;
    if (forza) setState(() => _vetrina = null);
    final l = await CopertineCasi.elenco(g, forza: forza);
    if (!mounted) return;
    setState(() {
      _erroreVetrina = l == null;
      _vetrina = l ?? const [];
    });
    final chiesto = widget.apriCaso;
    if (l == null || chiesto == null || _apertoDalWidget || _caso != null) return;
    _apertoDalWidget = true;
    for (final x in l) {
      if (x['id']?.toString() == chiesto) return _apri(x);
    }
  }

  /// Apre un libro della vetrina (anche uno già letto: si rilegge da capo).
  void _apri(Map<String, dynamic> x) {
    final prima = CopertineCasi.bloccatoDa(x, _vetrina ?? const [], CopertineCasi.conclusi(g));
    if (prima != null) {
      setState(() => _avviso = _avvisoBloccato(x, prima));
      return;
    }
    final c = Caso.daJson(x, g.sasd.conosce);
    if (c == null) {
      setState(() => _avviso = tr('Questo caso non si apre: riprova più tardi.'));
      return;
    }
    _aggiornaCaso(() => _inizia(c));
  }

  /// Il tasto discreto della vetrina: si sceglie dove si svolge e Mira scrive il caso adesso.
  Future<void> _scegliLuogo() async {
    final t = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 22,
          child: ColonnaFinestra(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('Dove si svolge?'), style: serif(21)),
            const SizedBox(height: 4),
            Text(tr('Mira scrive il caso adesso: ci vuole qualche minuto.'), style: TextStyle(color: kSmorto, fontSize: 13)),
            const SizedBox(height: 8),
            for (final t in _temi)
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const MedaglioneCeleste(icona: Icons.search),
                title: Text(t, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                trailing: const Icon(Icons.chevron_right, color: kOroChiaro),
                onTap: () => Navigator.pop(c, t),
              ),
          ]),
        ),
      ),
    );
    if (t != null && mounted) _nuovo(t);
  }

  void _leggiSospeso() {
    final j = widget.casoProva != null ? const <String, dynamic>{} : SegnalibroStorie.leggi(g, 'indagine');
    _inSospeso = j['caso'] is Map && (j['capitolo'] == null || j['capitolo'] is int) ? j : const {};
  }

  /// Freccia indietro durante un caso: si torna alla scelta dei casi. Il caso resta salvato
  /// e si riprende dal riquadro «Caso in corso» (o da Storie).
  void _lascia() {
    setState(() {
      _liberaSfondo();
      _caso = null;
      _copertina = null;
      _fase = _Fase.lettura;
      _capitolo = 0;
      _tentativi.clear(); _aiutato.clear(); _scelte.clear(); _scartati.clear();
      _accusato = _moventeScelto = null;
      _moventi = const [];
      _indizio = _iniziale = _trovata = _premiato = false;
      _scritto = '';
      _avviso = null;
      _leggiSospeso();
    });
    _cercaProssimo();
  }

  void _riprendi() {
    setState(() {
      _ripristina();
      if (_caso == null) _inSospeso = const {};
    });
    if (_caso != null) _scaricaImmagini(_caso!.id);
  }

  bool get _dentroCaso => _caso != null && widget.casoProva == null;

  void _ripristina() {
    final j = SegnalibroStorie.leggi(g, 'indagine');
    if (j['caso'] is! Map) return;
    try {
      final c = Caso.daJson(j['caso'], g.sasd.conosce);
      if (c == null) return;
      final capitolo = j['capitolo'] as int, fase = _Fase.values.byName(j['fase']);
      if (capitolo < 0 || capitolo >= c.capitoli.length || fase == _Fase.esito) return;
      _capitolo = capitolo; _fase = fase; _trovata = j['trovata'] == true;
      _iniziale = j['iniziale'] == true; _indizio = j['indizio'] == true;
      _scelte.addAll(Map<String,bool>.from(j['scelte'])); _scartati.addAll(List<String>.from(j['scartati']));
      _aiutato.addAll(List<bool>.from(j['aiutato'])); _accusato = j['accusato'];
      _moventi = List<String>.from(j['moventi']);
      if (_fase == _Fase.movente && (_accusato == null || _moventi.isEmpty)) _fase = _Fase.accusa;
      _ordine = OrdineDetective.riprendi(c, j['ordine']);
      _spiegazioni = [for (final i in _ordine.spiegazioni) c.spiegazioni[i]];
      for (final t in j['tentativi'] as List) { _tentativi.add((t[0] as String,(t[1] as num).toDouble())); }
      _appunti = _Taccuino.leggi(j['taccuino'], c);
      _ripresa = capitolo > 0 || _scelte.isNotEmpty || _scartati.isNotEmpty;
      _caso = c;
    } catch (_) { _caso = null; }
  }

  void _aggiornaCaso(VoidCallback cambia) {
    final prima = (_fase, _capitolo, _trovata);
    setState(() {
      cambia();
      if (prima != (_fase, _capitolo, _trovata)) _ripresa = false;
    });
    if (widget.casoProva != null) return;
    final c = _caso;
    if (c == null || _fase == _Fase.esito) {
      g.prefs.remove(SegnalibroStorie.chiave(g, 'indagine')); return;
    }
    SegnalibroStorie.tocca(g, 'detective');
    SegnalibroStorie.scrivi(g, 'indagine', {'caso': c.toJson(), 'capitolo': _capitolo, 'fase': _fase.name,
      'trovata': _trovata, 'iniziale': _iniziale, 'indizio': _indizio, 'scelte': _scelte,
      'ordine': _ordine.dati,
      'taccuino': _appunti.dati, 'scartati': _scartati.toList(), 'aiutato': _aiutato, 'accusato': _accusato, 'moventi': _moventi,
      'tentativi': [for (final t in _tentativi) [t.$1,t.$2]]});
  }

  Future<void> _nuovo(String tema) async {
    if (_carica) return;
    // Un errore di generazione non deve cancellare il caso sospeso.
    setState(() {
      _carica = true;
      _avviso = null;
    });
    final c = await Creazioni.caso(g, tema);
    if (!mounted) return;
    if (c == null) {
      setState(() {
        _carica = false;
        _avviso = g.aehtra.ultimoStato == 503 || g.aehtra.ultimoStato == 0
            ? tr('Mira si sta svegliando: riprova tra un minuto.')
            : tr('Mira non è riuscita a scrivere un giallo convincente. Riprova.');
      });
      return;
    }
    _aggiornaCaso(() {
      _carica = false;
      _inizia(c);
    });
  }

  void _inizia(Caso c) {
    Creazioni.segnaGiocato(g, c.id);
    _ripresa = false;
    _caso = c;
    _appunti = _Taccuino();
    _fase = _Fase.lettura;
    _capitolo = 0;
    _aiutato.clear();
    _scelte.clear();
    _scartati.clear();
    _accusato = null;
    _moventeScelto = null;
    _premiato = false;
    _moventi = c.movente.isEmpty || c.moventiFalsi.isEmpty ? const [] : ([c.movente, ...c.moventiFalsi]..shuffle());
    _ordine = OrdineDetective.nuovo(c);
    _spiegazioni = [for (final i in _ordine.spiegazioni) c.spiegazioni[i]];
    _resetParola();
    _copertina = CopertineCasi.subito(c.id, 'copertina');
    _sfondo = CopertineCasi.subito(c.id, 'sfondo');
    _scaricaImmagini(c.id);
  }

  /// Solo i casi pronti (caso-123) hanno le immagini; quelli scritti al momento usano la scena di sempre.
  Future<void> _scaricaImmagini(String id) async {
    if (!CopertineCasi.valido(id)) return;
    for (final tipo in const ['sfondo', 'copertina']) {
      final b = await CopertineCasi.carica(g, id, tipo);
      if (!mounted || _caso?.id != id) {
        if (tipo == 'sfondo' && b != null) _rimuoviSfondo(id, b);
        return;
      }
      if (b == null) continue;
      setState(() => tipo == 'sfondo' ? _sfondo = b : _copertina = b);
    }
  }

  void _resetParola() {
    _tentativi.clear();
    _indizio = false;
    _iniziale = false;
    _scritto = '';
    _trovata = _caso != null && _capitolo < _caso!.capitoli.length && _c.parola == null;
  }

  CapitoloCaso get _c => _caso!.capitoli[_capitolo];
  bool get _ultimo => _capitolo == _caso!.capitoli.length - 1;
  bool get _tastiera => _caso != null && _fase == _Fase.lettura && !_trovata;

  bool _valutando = false;
  Future<void> _prova() async {
    final t = _scritto.trim();
    if (_valutando || t.isEmpty || _trovata || _c.parola == null) return;
    final e = Enigma(id: 'det-$_capitolo', parola: _c.parola!, indizi: [_c.aiuto], forme: [_c.parola!]);
    _valutando = true;
    final a = await g.valutaEnigma(e, t);
    _valutando = false;
    if (!mounted || _caso == null || _fase != _Fase.lettura || _trovata || _c.parola != e.parola) return;
    if (a.datiMancanti) { setState(() => _avviso = tr('Percentuali non disponibili. Riprova tra poco.')); return; }
    setState(() => _scritto = '');
    if (a.esatta) {
      Effetti.vibra(3);
      Effetti.suono('trovata');
      _sblocca(aiutato: _indizio || _iniziale);
      return;
    }
    if (a.percentuale == null) {
      _aggiornaCaso(() => _avviso = tr('Non conosco «{t}»: prova un\'altra parola', {'t': t}));
      return;
    }
    Effetti.vibra(a.percentuale! >= 70 ? 2 : 1);
    Effetti.suono(a.percentuale! >= 60 ? 'vicino' : 'freddo');
    _aggiornaCaso(() {
      _avviso = null;
      _tentativi.removeWhere((x) => x.$1 == a.parola);
      _tentativi.add((a.parola, a.percentuale!));
      _tentativi.sort((x, y) => y.$2.compareTo(x.$2));
    });
  }

  void _sblocca({required bool aiutato}) => _aggiornaCaso(() {
        _aiutato.add(aiutato);
        _trovata = true;
        _avviso = null;
      });

  bool get _capitoloDeciso => [for (var i = 0; i < _c.indizi.length; i++) _scelte.containsKey('$_capitolo-$i')].every((x) => x);

  Future<void> _prossimo() async {
    final c = _caso!;
    if (_ultimo && _mostraTavolo && _primoCorvo(c)) {
      // Scegli prima di conoscere il grande indizio. Torna indietro per
      // consultare il tavolo. Le ipotesi non alterano aiuti, premi o accusa.
      final avanti = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => _DeduzioneCorvo(
          caso: c, appunti: _appunti,
          salva: () { if (mounted && _caso == c) _aggiornaCaso(() {}); },
        ),
      ));
      if (!mounted || c != _caso || avanti != true) return;
    }
    _aggiornaCaso(() {
      if (_ultimo) {
        _fase = _Fase.grandeIndizio;
      } else {
        _capitolo++;
        _resetParola();
      }
    });
  }

  Iterable<(IndizioGiallo, bool?)> get _tuttiConScelta sync* {
    for (var c = 0; c < _caso!.capitoli.length; c++) {
      final ind = _caso!.capitoli[c].indizi;
      for (final i in _ordine.prove[c]) {
        yield (ind[i], _scelte['$c-$i']);
      }
    }
  }

  List<IndizioGiallo> get _tenuti => [for (final (i, s) in _tuttiConScelta) if (s == true) i];
  bool get _perfetto => _tenuti.length == _caso!.indiziVeri && _tenuti.every((i) => i.vero);
  int get _scelteGiuste => _tuttiConScelta.where((x) => x.$2 == x.$1.vero).length;
  bool get _colpevoleGiusto => _accusato == _caso!.colpevole;
  bool get _moventeGiusto => _moventeScelto != null && _moventeScelto == _caso!.movente;

  int get _monete =>
      _aiutato.where((x) => !x).length * 4 + _aiutato.where((x) => x).length * 2 + _scelteGiuste * 2 +
      (_colpevoleGiusto ? 20 : 0) + (_moventeGiusto ? 10 : 0);

  void _accusa(String nome) {
    if (_moventi.isEmpty) {
      _conferma(nome);
      return;
    }
    _aggiornaCaso(() {
      _accusato = nome;
      _fase = _Fase.movente;
    });
  }

  Future<void> _conferma(String ipotesi, [String? movente]) async {
    if (_confermando || _fase == _Fase.esito) return;
    final caso = _caso!, fase = _fase;
    _confermando = true;
    try {
      final confermato = await showDialog<bool>(
        context: context,
        builder: (_) => _ConfermaIndagine(
          ipotesi: ipotesi, movente: movente, mistero: caso.mistero,
          escluso: !caso.mistero && _scartati.contains(ipotesi),
        ),
      );
      if (!mounted || confermato != true || _caso != caso || _fase != fase) return;
      _aggiornaCaso(() {
        _accusato = ipotesi;
        _moventeScelto = movente;
        _chiudi();
      });
    } finally {
      _confermando = false;
    }
  }

  void _chiudi() {
    _fase = _Fase.esito;
    if (_colpevoleGiusto) {
      Effetti.vibra(3);
      Effetti.suono('trovata');
    }
    _premia();
  }

  Future<void> _premia() async {
    if (_premiato) return;
    _premiato = true;
    // L'utente può uscire o aprire il caso successivo mentre si salva.
    final gioco = g, caso = _caso!, premio = _monete;
    final sessione = (gioco.account.token, gioco.account.codice);
    _accredito = PremioModo(premio, null);
    final esito = <String, dynamic>{
      'tipo': 'detective',
      'titolo': _caso!.titolo,
      'senza_aiuti': _aiutato.where((x) => !x).length,
      'capitoli': _caso!.capitoli.length,
      'indizi_giusti': _scelteGiuste,
      'indizi': _tuttiConScelta.length,
      'grande_indizio': _perfetto,
      'colpevole': _colpevoleGiusto,
      'movente': _moventeGiusto,
    };
    await CopertineCasi.segnaConcluso(gioco, caso.id);
    if (sessione != (gioco.account.token, gioco.account.codice)) return;
    final ricevuta = await PremioModo.riscuoti(gioco, 'detective', premio);
    if (sessione != (gioco.account.token, gioco.account.codice)) return;
    gioco.feedback.aggiungi(esito);
    if (mounted && _caso == caso && _fase == _Fase.esito) setState(() => _accredito = ricevuta);
  }

  @override
  Widget build(BuildContext context) => PopScope(
      canPop: !_dentroCaso,
      onPopInvokedWithResult: (fatto, _) { if (!fatto && _dentroCaso) _lascia(); },
      child: Scaffold(
        body: Cosmo(
          scena: 'cittadella',
          accento: const Color(0xFFDC385E),
          lettura: _caso != null, // dentro un caso si legge tanto: velo scuro sopra lo sfondo
          immagine: _caso != null && _sfondo != null ? MemoryImage(_sfondo!) : null,
          child: SafeArea(
            child: Column(children: [
              TestataScena(
                  arte: 'carta_detective',
                  child: Row(children: [
                    IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: _dentroCaso ? tr('Torna ai casi') : tr('Indietro'),
                        onPressed: () => _dentroCaso ? _lascia() : Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                    Expanded(child: Semantics(header: true, child: Text(_caso?.titolo ?? tr('Detective'),
                      style: serif(22, spacing: .025), maxLines: 2, overflow: TextOverflow.ellipsis))),
                    if (_mostraTavolo)
                      IconButton(
                        tooltip: tr('Tavolo delle indagini'),
                        onPressed: _tavolo,
                        icon: const Icon(Icons.hub_outlined, color: _rame),
                      ),
                    if (_caso != null && _fase == _Fase.lettura) Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text('${_capitolo + 1}/${_caso!.capitoli.length}', style: const TextStyle(
                        color: _rame, fontWeight: FontWeight.w700, fontSize: 13, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
                  ])),
              if (_caso != null && _fase == _Fase.lettura && _caso!.capitoli.isNotEmpty)
                Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 2),
                  child: CustomPaint(size: const Size(double.infinity, 9),
                    painter: _FiloIndagine(_capitolo, _caso!.capitoli.length))),
              Expanded(
                  child: _caso == null
                      ? _scelta()
                      : TweenAnimationBuilder<double>(
                          key: ValueKey((_fase, _capitolo)),
                          tween: Tween(begin: .68, end: 1),
                          duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                          builder: (_, valore, pagina) => Opacity(opacity: valore, child: pagina),
                          child: switch (_fase) {
                            _Fase.lettura => _lettura(),
                            _Fase.grandeIndizio => _grandeIndizio(),
                            _Fase.accusa => _accusaVista(),
                            _Fase.movente => _moventeVista(),
                            _Fase.esito => _esito(),
                          })),
              if (_tastiera) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  child: CampoParola(parola: _scritto, invito: tr('La parola nascosta…')),
                ),
                Tastiera(
                  onLettera: (l) => setState(() => _scritto += l),
                  onCancella: () => setState(() => _scritto = _scritto.isEmpty ? '' : _scritto.substring(0, _scritto.length - 1)),
                  onInvio: _prova,
                ),
              ],
            ]),
          ),
        ),
      ));

  /// Andrei (7/12/2026): una vetrina di libri pulita, solo copertine e titoli. Prima il caso in corso,
  /// poi i casi nuovi (il primo col nastro «Nuovo»), poi quelli già letti; in fondo un libro vuoto
  /// per far scrivere a Mira un caso adesso.
  Widget _scelta() {
    if (_carica) {
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const AttesaCeleste(lato: 36, colore: kOro),
          const SizedBox(height: 12),
          Text(tr('Mira sta preparando il caso…'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto)),
        ]),
      );
    }
    final sospeso = _inSospeso['caso'] is Map ? Map<String, dynamic>.from(_inSospeso['caso'] as Map) : null;
    final idSospeso = sospeso?['id']?.toString();
    final giocati = CopertineCasi.giocati(g);
    // solo i casi scritti nella lingua del giocatore (quelli della vetrina oggi sono in italiano)
    final lingua = Lingua.codice.value;
    final elenco = [
      for (final x in _vetrina ?? const <Map<String, dynamic>>[])
        if (x['id']?.toString() != idSospeso && (x['lingua'] ?? 'it').toString() == lingua) x
    ];
    final speciali = AspettoRemoto.funzione('testimone_bugiardo');
    final soloItaliano = lingua != 'it' && (_vetrina ?? const []).isNotEmpty && elenco.isEmpty;
    final conclusi = CopertineCasi.conclusi(g);
    int? chiuso(Map<String, dynamic> x) => CopertineCasi.bloccatoDa(x, elenco, conclusi);
    final nuovi = [for (final x in elenco) if (!giocati.contains(x['id']) && chiuso(x) == null) x];
    final chiusi = [for (final x in elenco) if (!giocati.contains(x['id']) && chiuso(x) != null) x];
    final letti = [for (final x in elenco) if (giocati.contains(x['id'])) x];
    final libri = <Widget>[
      for (var i = 0; i < nuovi.length; i++)
        LibroCaso(gioco: g, id: nuovi[i]['id']?.toString(), titolo: (nuovi[i]['titolo'] ?? '').toString(),
            nastro: i == 0 ? tr('Nuovo') : null, onTap: () => _apri(nuovi[i])),
      for (final x in chiusi)
        LibroCaso(gioco: g, id: x['id']?.toString(), titolo: (x['titolo'] ?? '').toString(), letto: true,
            nastro: tr('Dopo l\'episodio {n}', {'n': chiuso(x)}), onTap: () => _apri(x)),
      for (final x in letti)
        LibroCaso(gioco: g, id: x['id']?.toString(), titolo: (x['titolo'] ?? '').toString(), letto: true, onTap: () => _apri(x)),
      if (creazioniDisponibili) LibroNuovo(onTap: _scegliLuogo),
    ];
    return LayoutBuilder(builder: (context, v) {
      const spazio = 16.0;
      // tre volumi per fila come nella biblioteca; due se il testo è grande o lo schermo è stretto
      final colonne = v.maxWidth > 560 ? 4 : v.maxWidth / MediaQuery.textScalerOf(context).scale(1) >= 370 ? 3 : 2;
      final larghezza = (v.maxWidth - 32 - spazio * (colonne - 1)) / colonne;
      return ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 30), children: [
        if (sospeso != null)
          Padding(padding: const EdgeInsets.only(bottom: 20), child: RiquadroCaso(
            gioco: g,
            id: idSospeso,
            titolo: (sospeso['titolo'] ?? '').toString(),
            azione: tr('Riprendi'),
            etichetta: tr('In corso · {n}/{tot}', {
              'n': ((_inSospeso['capitolo'] as int?) ?? 0) + 1,
              'tot': (sospeso['capitoli'] as List?)?.length ?? 4,
            }),
            onTap: _riprendi,
          )),
        if (speciali)
          Padding(padding: const EdgeInsets.only(bottom: 16),
            child: _InvitoTestimone(gioco: g)),
        if (elenco.isNotEmpty || sospeso != null)
          ContenutoDelGiorno<CasoSettimana>(
            carica: (lingua, _) => casoSettimana((via) async {
              final r = await g.server.get(via, attesa: const Duration(seconds: 6));
              return (stato: r.statusCode, dati: r.bodyBytes);
            }, lingua),
            builder: (caso) {
              if (caso == null || caso.id == idSospeso) return const SizedBox.shrink();
              final trovati = elenco.where((x) => x['id'] == caso.id);
              if (trovati.isEmpty || chiuso(trovati.first) != null) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: RiquadroCaso(
                  gioco: g, id: caso.id, titolo: caso.titolo,
                  etichetta: tr('Caso della settimana'),
                  azione: tr('Apri'),
                  onTap: () => _apri(trovati.first),
                ),
              );
            },
          ),
        if (_vetrina == null && sospeso == null)
          Padding(padding: const EdgeInsets.only(top: 60), child: Column(children: [
            const AttesaCeleste(lato: 36, colore: kOro),
            const SizedBox(height: 12),
            Text(tr('Caricamento…'), style: const TextStyle(color: kSmorto)),
          ]))
        else if (_erroreVetrina && libri.isEmpty && sospeso == null)
          ErroreCaricamento(speciali && lingua == 'it' ? 'Gli altri casi non sono disponibili.' : tr('Errore del server.'), riprova: () => _cercaProssimo(forza: true))
        else if (libri.isEmpty && sospeso == null)
          StatoVuoto(arte: 'carta_detective',
            frase: speciali && lingua == 'it' ? 'Nessun altro caso disponibile.' : soloItaliano ? tr('I casi della vetrina sono per ora disponibili solo in italiano.') : tr('Nessun caso disponibile.'),
            azione: tr('Riprova'), onTap: () => _cercaProssimo(forza: true))
        else
          Wrap(spacing: spazio, runSpacing: 20, children: [for (final l in libri) SizedBox(width: larghezza, child: l)]),
        if (soloItaliano && libri.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(tr('I casi della vetrina sono per ora disponibili solo in italiano.'),
                textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13.5)),
          ),
        if (_avviso != null)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(_avviso!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF9B9B))),
          ),
      ]);
    });
  }

  /// I sospettati: toccarli li scarta (o li riporta tra le ipotesi).
  Widget _sospettati({bool tocco = true}) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text(tr('Sospettati'), style: serif(16, color: kOroTitolo)),
          const SizedBox(width: 8),
          if (tocco) Expanded(child: Text(tr('tocca per scartare un\'ipotesi'), style: TextStyle(color: kSmorto, fontSize: 11.5))),
        ]),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final s in _persone)
            Semantics(button: tocco, selected: tocco ? !_scartati.contains(s.nome) : null,
              child: GestureDetector(
              onTap: tocco ? () => _aggiornaCaso(() => _scartati.contains(s.nome) ? _scartati.remove(s.nome) : _scartati.add(s.nome)) : null,
              child: Opacity(
                opacity: _scartati.contains(s.nome) ? .72 : 1,
                child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF3B2536), Color(0xFF1F192A)]),
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(4),
                        topRight: Radius.circular(12), bottomLeft: Radius.circular(4), bottomRight: Radius.circular(4)),
                    border: Border.all(color: _scartati.contains(s.nome) ? const Color(0xFF695E76) : _rame.withValues(alpha: .45)),
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                    Text(s.nome,
                        style: TextStyle(
                            color: kTesto,
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            decoration: _scartati.contains(s.nome) ? TextDecoration.lineThrough : null,
                            decorationColor: const Color(0xFFFF9B9B))),
                    if (s.ruolo.isNotEmpty) Text(s.ruolo, style: const TextStyle(color: kSmorto, fontSize: 11.5)),
                  ]),
                ),
              ),
            )),
        ]),
      ]);

  Widget _introduzione() => Text(_caso!.intro,
      style: const TextStyle(color: kTesto, fontSize: 14.5, fontStyle: FontStyle.italic, height: 1.4));

  Widget _lettura() {
    // Con la tastiera aperta una copertina intera può nascondere la frase.
    // Sul telefono piccolo apriamo il fascicolo direttamente sulla lacuna.
    final inTesta = _tastiera && (MediaQuery.sizeOf(context).height < 720 ||
        MediaQuery.textScalerOf(context).scale(16) > 19);
    return ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 12), children: [
        if (inTesta) ...[_foglioDaRisolvere(), const SizedBox(height: 10)],
        if (_ripresa) _riepilogo(),
        if (_copertina != null && _capitolo == 0 && !_tastiera) ...[
          Center(child: Container(
            constraints: const BoxConstraints(maxHeight: 300),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: kBordoOro),
              boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 18, offset: Offset(0, 6))]),
            child: ClipRRect(borderRadius: BorderRadius.circular(15),
              child: AspectRatio(aspectRatio: 3 / 4, child: Image.memory(_copertina!, fit: BoxFit.cover, gaplessPlayback: true))))),
          const SizedBox(height: 12),
        ],
        if (_capitolo == 0)
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (_copertina != null && _tastiera) ...[
              ClipRRect(borderRadius: BorderRadius.circular(5), child:
                Image.memory(_copertina!, fit: BoxFit.cover, width: 48, height: 64, gaplessPlayback: true)),
              const SizedBox(width: 10),
            ],
            Expanded(child: _introduzione()),
          ])
        else
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            expandedCrossAxisAlignment: CrossAxisAlignment.start,
            expansionAnimationStyle: movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
            leading: const MedaglioneCeleste(icona: Icons.history_edu_outlined),
            title: Text(tr('Nella puntata precedente…'), style: serif(17, color: kOroTitolo)),
            children: [
              _introduzione(),
              for (var i = 0; i < _capitolo; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(_caso!.capitoli[i].svelato,
                    style: const TextStyle(color: kTesto, fontSize: 15.5, height: 1.45)),
                ),
            ],
          ),
        const SizedBox(height: 12),
        if (_caso!.sospettati.isNotEmpty) ...[_sospettati(), const SizedBox(height: 14)],
        if (!_trovata) ...[
          if (!inTesta) _foglioDaRisolvere(),
          ..._aiutiParola(),
        ] else ..._indiziCapitolo(),
      ]);
  }

  Widget _foglioDaRisolvere() => _FoglioCaso(
          // lo spazio della parola nascosta: una riga dorata (i quadratini ▢ sembravano un carattere rotto)
          child: Text.rich(
            TextSpan(style: const TextStyle(color: kTesto, fontSize: 16, height: 1.45), children: [
              for (final (i, pezzo) in _c.testo.split('___').indexed) ...[
                if (i > 0)
                  const TextSpan(
                      text: '      ',
                      style: TextStyle(decoration: TextDecoration.underline, decorationColor: kOro, decorationThickness: 2.5)),
                TextSpan(text: pezzo),
              ],
            ]),
          ),
        );

  List<Widget> _aiutiParola() => [
        const SizedBox(height: 6),
        Text(tr('Trova la parola nascosta per sbloccare gli indizi del capitolo.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final t in _tentativi.take(6))
            Chip(
              label: Text('${t.$1} · ${t.$2.toStringAsFixed(0)}%'),
              backgroundColor: Color.lerp(const Color(0xFF141832), const Color(0xFF5A3A12), (t.$2 / 100).clamp(0.0, 1.0)),
              labelStyle: const TextStyle(color: kTesto),
              side: BorderSide.none,
            ),
        ]),
        if (_avviso != null) Text(_avviso!, style: const TextStyle(color: kOroChiaro, fontSize: 13)),
        // l'indizio va a capo invece di uscire dallo schermo
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: _indizio ? null : () => _aggiornaCaso(() => _indizio = true),
            icon: const Icon(Icons.lightbulb_outline, color: kCiano, size: 18),
            label: Text(_indizio ? _c.aiuto : tr('Aiuto'), softWrap: true, style: const TextStyle(color: kCiano)),
          ),
        ),
        Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, children: [
          TextButton(
            onPressed: _iniziale ? null : () => _aggiornaCaso(() => _iniziale = true),
            child: Text(_iniziale ? tr('Inizia con «{toUpperCase}», {parola} lettere', {'toUpperCase': _c.parola![0].toUpperCase(), 'parola': _c.parola!.length}) : tr('Iniziale'),
                style: const TextStyle(color: kSmorto)),
          ),
          TextButton(onPressed: () => _sblocca(aiutato: true), child: Text(tr('Svela'), style: TextStyle(color: kSmorto))),
        ]),
      ];

  List<Widget> _indiziCapitolo() => [
        _FoglioCaso(
          child: Text(_c.svelato, style: const TextStyle(color: kTesto, fontSize: 16, height: 1.45)),
        ),
        const SizedBox(height: 14),
        if (_c.indizi.isNotEmpty) ...[
          Row(children: [
            const Icon(Icons.search_rounded, color: kOroChiaro, size: 18),
            const SizedBox(width: 6),
            Expanded(child: Semantics(header: true, child: Text(tr('Indizi del capitolo'), style: serif(17, color: kOroTitolo)))),
            const SizedBox(width: 6),
            Semantics(liveRegion: true, child: Text(
              '${_c.indizi.asMap().keys.where((i) => _scelte.containsKey("$_capitolo-$i")).length}/${_c.indizi.length}',
              style: const TextStyle(fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()], fontSize: 13,
                fontWeight: FontWeight.w700, color: _rame))),
          ]),
          Text(tr('Tieni gli indizi che portano alla verità, scarta le piste false.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
          const SizedBox(height: 8),
          for (final i in _ordine.prove[_capitolo]) _cartaIndizio(i),
        ],
        if (_mostraTavolo)
          TextButton.icon(onPressed: _tavolo, icon: const Icon(Icons.hub_outlined, color: _rame),
            label: Text(tr('Tavolo delle indagini'), style: const TextStyle(color: _rame))),
        const SizedBox(height: 8),
        PulsanteOro(_ultimo ? tr('Unisci gli indizi') : tr('Capitolo successivo'), onTap: _capitoloDeciso ? _prossimo : null),
      ];

  Widget _cartaIndizio(int i) {
    final k = '$_capitolo-$i';
    final scelta = _scelte[k];
    Widget bottone(String testo, bool valore, IconData icona, Color colore) => Expanded(
          child: Semantics(selected: scelta == valore, child: OutlinedButton.icon(
            onPressed: () => _aggiornaCaso(() => _scelte[k] = valore),
            icon: Icon(icona, size: 17, color: scelta == valore ? kInchiostro : colore),
            label: Text(testo, style: TextStyle(color: scelta == valore ? kInchiostro : colore, fontWeight: FontWeight.w700)),
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
              backgroundColor: scelta == valore ? colore : Colors.transparent,
              side: BorderSide(color: colore.withValues(alpha: .7)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          )),
        );
    return Container(
      key: ValueKey('indizio-$k'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xE6141029),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: scelta == null ? const Color(0xFF876058) : (scelta ? const Color(0xFF8EE6B0) : const Color(0xFF6A5A7A))),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_c.indizi[i].testo,
            style: TextStyle(
                color: scelta == false ? kSmorto : kTesto,
                fontSize: 15,
                height: 1.4,
                decoration: scelta == false ? TextDecoration.lineThrough : null)),
        const SizedBox(height: 10),
        Row(children: [
          bottone(tr('Tieni'), true, Icons.push_pin_rounded, const Color(0xFF8EE6B0)),
          const SizedBox(width: 10),
          bottone(tr('Scarta'), false, Icons.close_rounded, const Color(0xFFFF9B9B)),
        ]),
      ]),
    );
  }

  Widget _riepilogo() => _RipresaIndagine(
        capitoli: _caso!.capitoli.take(_capitolo + (_trovata ? 1 : 0)).toList(),
        ordine: _ordine.prove, scelte: _scelte, scartati: _scartati, compatto: _tastiera,
      );

  Widget _grandeIndizio() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
        if (_ripresa) _riepilogo(),
        Text(tr('Gli indizi che hai tenuto'), style: serif(19, color: kOroTitolo)),
        const SizedBox(height: 8),
        if (_tenuti.isEmpty)
          Text(tr('Non hai tenuto nessun indizio.'), style: TextStyle(color: kSmorto))
        else
          for (final i in _tenuti)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Padding(padding: EdgeInsets.only(top: 3), child: Icon(Icons.push_pin_rounded, size: 15, color: Color(0xFF8EE6B0))),
                const SizedBox(width: 8),
                Expanded(child: Text(i.testo, style: const TextStyle(color: kTesto, fontSize: 14.5, height: 1.4))),
              ]),
            ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: const Color(0xFF141832),
            border: Border.all(color: _perfetto ? kOroChiaro : const Color(0xFF6A5A7A), width: _perfetto ? 1.6 : 1),
            boxShadow: _perfetto ? const [BoxShadow(color: Color(0x66E4C57A), blurRadius: 22)] : null,
          ),
          child: Column(children: [
            Icon(_perfetto ? Icons.auto_awesome_rounded : Icons.blur_on_rounded, color: _perfetto ? kOroChiaro : kSmorto, size: 30),
            const SizedBox(height: 6),
            Text(_perfetto ? tr('Il grande indizio') : tr('Gli indizi non combaciano'), style: serif(21, color: _perfetto ? kOroTitolo : kTesto)),
            const SizedBox(height: 8),
            Text(
              _perfetto
                  ? _caso!.indizioFinale
                  : tr('Qualcosa non torna: tra quelli che hai tenuto c\'è una pista falsa, oppure hai scartato un indizio vero. Il quadro resta sfocato: dovrai fidarti del tuo intuito.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: kTesto, fontSize: 15.5, height: 1.45, fontStyle: _perfetto ? FontStyle.italic : null),
            ),
          ]),
        ),
        const SizedBox(height: 18),
        PulsanteOro(tr('Concludi il caso'), onTap: () => _aggiornaCaso(() => _fase = _Fase.accusa)),
      ]);

  Widget _misteroVista() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
        if (_ripresa) _riepilogo(),
        Text(_caso!.domanda.isNotEmpty ? _caso!.domanda : tr('Qual è la spiegazione giusta?'), style: serif(19, color: kOroTitolo, spacing: .025)),
        const SizedBox(height: 4),
        Text(tr('Hai una sola scelta.'), style: TextStyle(color: kSmorto)),
        const SizedBox(height: 12),
        for (final s in (_spiegazioni.isEmpty ? _caso!.spiegazioni : _spiegazioni))
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              tileColor: const Color(0xFF141832),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: kOro.withValues(alpha: .5))),
              leading: const MedaglioneCeleste(icona: Icons.lightbulb_outline_rounded),
              title: Text(s, style: const TextStyle(color: kTesto, height: 1.35)),
              onTap: () => _accusa(s),
            ),
          ),
        TextButton(onPressed: () => _aggiornaCaso(() => _fase = _Fase.grandeIndizio), child: Text(tr('Rivedi gli indizi'), style: TextStyle(color: kSmorto))),
      ]);

  Widget _accusaVista() => _caso!.mistero ? _misteroVista() : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
        if (_ripresa) _riepilogo(),
        Text(tr('Chi è il colpevole?'), style: serif(19, color: kOroTitolo, spacing: .025)),
        const SizedBox(height: 4),
        Text(tr('Hai una sola accusa.'), style: TextStyle(color: kSmorto)),
        const SizedBox(height: 12),
        for (final s in _persone)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Opacity(
              opacity: _scartati.contains(s.nome) ? .5 : 1,
              child: ListTile(
                tileColor: const Color(0xFF141832),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: kOro.withValues(alpha: .5))),
                leading: const MedaglioneCeleste(icona: Icons.person_rounded),
                title: Text(s.nome, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                subtitle: Text(_scartati.contains(s.nome) ? tr('{ruolo} · scartato', {'ruolo': s.ruolo}) : s.ruolo, style: const TextStyle(color: kSmorto)),
                trailing: const Icon(Icons.gavel_rounded, color: Color(0xFFFF9B9B)),
                onTap: () => _accusa(s.nome),
              ),
            ),
          ),
        TextButton(onPressed: () => _aggiornaCaso(() => _fase = _Fase.grandeIndizio), child: Text(tr('Rivedi gli indizi'), style: TextStyle(color: kSmorto))),
      ]);

  Widget _moventeVista() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
        if (_ripresa) _riepilogo(),
        Text(tr('Quale movente ti sembra più plausibile?'), style: serif(19, color: kOroTitolo, spacing: .025)),
        const SizedBox(height: 4),
        Text(tr('La tua ipotesi · {testo}', {'testo': _accusato}), style: const TextStyle(color: kSmorto)),
        TextButton.icon(
          onPressed: () => _aggiornaCaso(() {
            _accusato = null;
            _fase = _Fase.accusa;
          }),
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(tr('Cambia ipotesi')),
        ),
        const SizedBox(height: 12),
        for (final m in _moventi)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              tileColor: const Color(0xFF141832),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0x59E1C287))),
              title: Text(m, style: const TextStyle(color: kTesto, height: 1.35)),
              trailing: const Icon(Icons.chevron_right, color: kOroChiaro),
              onTap: () => _conferma(_accusato!, m),
            ),
          ),
      ]);

  Widget _esito() => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 16), children: [
        Pannello(
          child: Column(children: [
            Icon(_colpevoleGiusto ? Icons.verified_rounded : Icons.help_outline_rounded,
                color: _colpevoleGiusto ? const Color(0xFF8EE6B0) : const Color(0xFFFF9B9B), size: 40),
            const SizedBox(height: 6),
            Text(_caso!.mistero
                ? (_colpevoleGiusto ? tr('Mistero risolto!') : tr('Non era questa la spiegazione'))
                : (_colpevoleGiusto ? tr('Caso risolto!') : tr('Il colpevole è sfuggito')), style: serif(24)),
            const SizedBox(height: 8),
            if (!_colpevoleGiusto)
              Text(tr('La tua ipotesi · {testo}', {'testo': _accusato}),
                  textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
            Text(_caso!.mistero ? tr('La spiegazione giusta: {s}', {'s': _caso!.colpevole}) : tr('Il colpevole era {colpevole}.', {'colpevole': _caso!.colpevole}),
                textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 16, fontWeight: FontWeight.w700)),
            if (_caso!.movente.isNotEmpty) ...[
              const SizedBox(height: 4),
              if (_moventeScelto != null && !_moventeGiusto)
                Text(tr('La tua ipotesi · {testo}', {'testo': _moventeScelto}),
                    textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
              Text(tr('Movente: {movente}', {'movente': _caso!.movente}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, height: 1.35)),
            ],
            if (_moventi.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(_moventeGiusto
                  ? (_colpevoleGiusto ? tr('Hai indovinato anche il movente.') : tr('Hai individuato il movente.'))
                  : tr('Il movente che hai scelto non era quello giusto.'),
                  style: TextStyle(color: _moventeGiusto ? const Color(0xFF8EE6B0) : kSmorto, fontSize: 13)),
            ],
            const SizedBox(height: 10),
            Text(tr('Indizi giudicati bene: {scelteGiuste} su {tuttiConScelta}', {'scelteGiuste': _scelteGiuste, 'tuttiConScelta': _tuttiConScelta.length}), style: const TextStyle(color: kSmorto)),
            const SizedBox(height: 8),
            if (_accredito?.confermato case final int n when n > 0)
              Monete(n, dimensione: 22)
            else if (_accredito != null)
              Text(_accredito!.testo(), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
          ]),
        ),
        const SizedBox(height: 14),
        if (AspettoRemoto.funzione('tavolo_indagini') && _primoCorvo(_caso!))
          _EsitoCorvo(caso: _caso!, appunti: _appunti, accusato: _accusato, movente: _moventeScelto),
        Text(tr('Come stavano davvero le cose'), style: serif(17, color: kOroTitolo)),
        const SizedBox(height: 8),
        if (!_perfetto && _caso!.indizioFinale.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(_caso!.indizioFinale,
                style: const TextStyle(color: kTesto, fontSize: 15, height: 1.4, fontStyle: FontStyle.italic)),
          ),
        for (final (n, capitolo) in _caso!.capitoli.indexed)
          if (capitolo.indizi.isNotEmpty)
            _BilancioCapitolo(numero: n, ordine: _ordine.prove[n], indizi: capitolo.indizi, scelte: _scelte),
        if (_caso!.epilogo.isNotEmpty) ...[
          const SizedBox(height: 14),
          Text(tr('Come è andata davvero'), style: serif(17, color: kOroTitolo)),
          const SizedBox(height: 6),
          Text(_caso!.epilogo, style: const TextStyle(color: kTesto, fontSize: 14.5, height: 1.45)),
          if (_caso!.episodio > 0 && _caso!.episodio < _caso!.episodi) ...[
            const SizedBox(height: 10),
            Text(tr('Ora si apre l\'episodio {n} di «{saga}».', {'n': _caso!.episodio + 1, 'saga': _caso!.sagaTitolo}),
                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
          ],
        ],
        const SizedBox(height: 14),
        PulsanteOro(tr('Un altro caso'), onTap: _lascia),
      ]);

  /// Saghe (9/12/2026): un episodio chiuso dice quale finire prima.
  String _avvisoBloccato(Map<String, dynamic> x, int prima) {
    final saga = x['saga'] is Map ? ((x['saga'] as Map)['titolo'] ?? '').toString() : '';
    return saga.isEmpty
        ? tr('Si apre quando finisci l\'episodio {n}.', {'n': prima})
        : tr('Si apre quando finisci l\'episodio {n} di «{saga}».', {'n': prima, 'saga': saga});
  }
}

/// Il filo rosso di un fascicolo. L'anello segnala il capitolo in lettura.
class _FiloIndagine extends CustomPainter {
  final int capitolo, totale;
  const _FiloIndagine(this.capitolo, this.totale);

  @override
  void paint(Canvas canvas, Size size) {
    final colore = Paint()..strokeWidth = 1.4;
    final passo = size.width / totale;
    final y = size.height / 2;
    canvas.drawLine(Offset(0, y), Offset(size.width, y), colore..color = const Color(0xFF705664));
    canvas.drawLine(Offset(0, y), Offset((capitolo + .5) * passo, y), colore..color = const Color(0xFFFF837A));
    for (var i = 0; i < totale; i++) {
      final punto = Offset((i + .5) * passo, y);
      canvas.drawCircle(punto, i == capitolo ? 4.5 : 2.8,
          colore..color = i <= capitolo ? const Color(0xFFFFCB98) : const Color(0xFFA698AD));
      if (i == capitolo) canvas.drawCircle(punto, 2.5, colore..color = const Color(0xFF842F49));
    }
  }

  @override
  bool shouldRepaint(_FiloIndagine old) => old.capitolo != capitolo || old.totale != totale;
}

class _FoglioCaso extends StatelessWidget {
  final Widget child;
  const _FoglioCaso({required this.child});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
    decoration: const BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
        colors: [Color(0xFF422937), Color(0xFF271C31), Color(0xFF19172B)]),
      borderRadius: BorderRadius.horizontal(left: Radius.circular(4), right: Radius.circular(13)),
      border: Border.fromBorderSide(BorderSide(color: Color(0xBBDEAE80))),
      boxShadow: [BoxShadow(color: Color(0xFFCE745E), offset: Offset(-3, 0))]),
    child: child,
  );
}
