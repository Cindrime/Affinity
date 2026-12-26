part of 'party.dart';

/// Solo ricordi della partita corrente. I tentativi non vengono copiati.
/// Le due parole di Telepatia erano già visibili nel riepilogo del round.
class MomentoParty {
  final String titolo, testo, sorpresa;
  final int round;
  final String? ritratto;
  final Color colore;
  const MomentoParty(this.titolo, this.testo, this.sorpresa, this.round,
      {this.ritratto, this.colore = kCiano});
}

class MomentiParty {
  final _scene = <MomentoParty>[];
  List<MomentoParty> get scene => List.unmodifiable(_scene);
  int _round = 0;
  MomentoParty? _episodio;
  (GiocatoreParty, double)? _vicino;
  Map<GiocatoreParty, int> _prima = {};

  int variazione(GiocatoreParty g) => g.punti - (_prima[g] ?? g.punti);

  void apriRound(ImpostazioniParty imp, int round) {
    _round = round;
    _episodio = null;
    _vicino = null;
    _prima = {for (final g in imp.giocatori) g: g.punti};
  }

  void telepatia(Map<GiocatoreParty, String> risposte) {
    if (risposte.length < 2 || risposte.length != _prima.length) return;
    final parole = risposte.values.toSet();
    if (parole.length == 1) {
      _episodio = MomentoParty(
          tr('Una mente sola'),
          tr('In {n} avete scritto la stessa parola.', {'n': risposte.length}),
          Lingua.cita(parole.single),
          _round);
    } else if (parole.length == 2 && risposte.length >= 3) {
      for (final r in risposte.entries) {
        if (risposte.values.where((p) => p == r.value).length != 1) continue;
        final comune = parole.firstWhere((p) => p != r.value);
        _episodio = MomentoParty(
            tr('Fuori dal coro'),
            tr('Tutti {parola}. E {nome}?',
                {'nome': r.key.nome, 'parola': Lingua.cita(comune)}),
            Lingua.cita(r.value),
            _round,
            ritratto: r.key.ritratto,
            colore: const Color(0xFFFFAED0));
        break;
      }
    }
  }

  void impostore(GiocatoreParty g) {
    _episodio = MomentoParty(tr('Sotto copertura'),
        tr('L’impostore l’ha fatta franca.'), g.nome, _round,
        ritratto: g.ritratto, colore: const Color(0xFFFFAED0));
  }

  void tentativo(GiocatoreParty g, double pct, bool esatto,
      {required bool primo}) {
    if (esatto && primo) {
      _episodio = MomentoParty(tr('Colpo di fulmine'),
          tr('Soluzione al primo tentativo!'), g.nome, _round,
          ritratto: g.ritratto, colore: kOroChiaro);
    } else if (!esatto && pct >= 90 && pct < 100 && pct > (_vicino?.$2 ?? 0)) {
      _vicino = (g, pct);
    }
  }

  void chiudiRound(ImpostazioniParty imp) {
    if (_prima.length < 2 || _scene.length == 3) return;
    final ord = [...imp.giocatori]..sort((a, b) => b.punti.compareTo(a.punti));
    final g = ord.first;
    final posto = 1 + _prima.values.where((p) => p > _prima[g]!).length;
    if (!imp.squadre && posto > 1 && g.punti > ord[1].punti) {
      _episodio ??= MomentoParty(
          tr('Cambio al vertice'),
          tr('Dal {posto} posto in testa in un solo round.',
              {'posto': etichettaPosizione(posto, Lingua.codice.value)}),
          g.nome,
          _round,
          ritratto: g.ritratto,
          colore: kOroChiaro);
    }
    if (_vicino case (final chi, final pct)) {
      _episodio ??= MomentoParty(
          tr('A un soffio'),
          tr('{nome} ha sfiorato la soluzione.', {'nome': chi.nome}),
          formattaPct(pct),
          _round,
          ritratto: chi.ritratto);
    }
    final scena = _episodio;
    if (scena != null && !_scene.any((s) => s.titolo == scena.titolo))
      _scene.add(scena);
  }
}

/// Nessun timer infinito e nessun cambio automatico durante la lettura assistita,
/// un dialogo o il passaggio dell'app in secondo piano.
class FinaleParty extends StatefulWidget {
  final List<MomentoParty> scene;
  final VoidCallback podio;
  const FinaleParty({super.key, required this.scene, required this.podio});

  @override
  State<FinaleParty> createState() => _FinalePartyState();
}

class _FinalePartyState extends State<FinaleParty> with WidgetsBindingObserver {
  int _indice = 0;
  Timer? _timer;
  bool _chiuso = false, _attivo = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _attivo =
        !movimentoRidotto(context) && ModalRoute.isCurrentOf(context) != false;
    _attendi();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _attendi();

  void _attendi() {
    _timer?.cancel();
    final stato = WidgetsBinding.instance.lifecycleState;
    if (!_chiuso &&
        _attivo &&
        (stato == null || stato == AppLifecycleState.resumed)) {
      _timer = Timer(const Duration(milliseconds: 4600), _avanti);
    }
  }

  void _podio() {
    if (_chiuso || ModalRoute.isCurrentOf(context) == false) return;
    _chiuso = true;
    _timer?.cancel();
    widget.podio();
  }

  void _avanti() {
    if (_indice + 1 == widget.scene.length) return _podio();
    setState(() => _indice++);
    _attendi();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = widget.scene[_indice];
    final fermo = movimentoRidotto(context);
    return Center(
        child: SingleChildScrollView(
            primary: false,
            padding: const EdgeInsets.all(18),
            child: Pannello(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
              Semantics(
                  liveRegion: true,
                  key: ValueKey(_indice),
                  child: Column(children: [
                    Text(tr('Momenti della serata'),
                        style: serif(20), textAlign: TextAlign.center),
                    Text(tr('Round {numero}', {'numero': m.round}),
                        style: const TextStyle(fontSize: 12, color: kSmorto)),
                    PalcoParty(
                        colore: m.colore,
                        child: SizedBox(
                            height: 120,
                            width: double.infinity,
                            child: Center(
                                child: m.ritratto == null
                                    ? Icon(Icons.auto_awesome,
                                        color: m.colore, size: 56)
                                    : AvatarCornice(
                                        cornice: 'nessuna',
                                        ritratto: m.ritratto!,
                                        dimensione: 78,
                                        vivo: false)))),
                    Text(m.titolo,
                        textAlign: TextAlign.center,
                        style: serif(26, color: kOroChiaro)),
                    const SizedBox(height: 8),
                    Text(m.testo,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kTesto, fontSize: 16)),
                    const SizedBox(height: 8),
                    TweenAnimationBuilder<double>(
                        tween: Tween(begin: fermo ? 1 : 0, end: 1),
                        duration: fermo
                            ? Duration.zero
                            : const Duration(milliseconds: 950),
                        builder: (_, t, child) => Opacity(
                            opacity: const Interval(.55, 1).transform(t),
                            child: child),
                        child: Text(m.sorpresa,
                            textAlign: TextAlign.center,
                            style: serif(28, color: m.colore))),
                  ])),
              const SizedBox(height: 20),
              if (_indice + 1 < widget.scene.length) ...[
                PulsanteOro(tr('Prossimo momento'), onTap: _avanti),
                TextButton(onPressed: _podio, child: Text(tr('Vai al podio'))),
              ] else
                PulsanteOro(tr('Vai al podio'), onTap: _podio),
            ]))));
  }
}
