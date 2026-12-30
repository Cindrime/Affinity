import '../widget/filo_di_luce.dart';
import 'package:flutter/material.dart';
import '../widget/nascita_orbe.dart';
import '../widget/movimento.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/listino.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import '../widget/tastiera.dart';
import '../servizi/lingua.dart';

/// Idea 34: il tutorial con Mira, la guida. Una partita vera, guidata passo per passo, su un enigma facile.
class SchermataTutorial extends StatefulWidget {
  final Gioco gioco;
  const SchermataTutorial({super.key, required this.gioco});

  static bool daMostrare(Gioco g) => g.prefs.getBool('affinity-tutorial') != true;
  static Future<void> fatto(Gioco g) => g.prefs.setBool('affinity-tutorial', true);

  @override
  State<SchermataTutorial> createState() => _SchermataTutorialState();
}

class _SchermataTutorialState extends State<SchermataTutorial> {
  bool _vuoto = false;
  late final Enigma _e;
  int _passo = 0, _indizi = 1;
  String _scritto = '';
  final List<(String, double)> _tentativi = [];
  bool _trovata = false;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    final facili = g.catalogo.liberi
        .where((e) => !e.parola.contains(' ') && Progressi.valoreDifficolta(g.difficoltaDi(e)) <= 850)
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    final candidato = g.prossimoSolo ?? facili.firstOrNull ?? g.catalogo.base.firstOrNull;
    if (candidato == null || candidato.indizi.isEmpty) {
      _vuoto = true;
      return;
    }
    _e = candidato;
  }

  // Le battute di Mira, una per passo
  String get _battuta => switch (_passo) {
        0 => tr(
            'Ciao, sono Mira! Ti mostro come si gioca in un minuto. C\'è una parola segreta: la trovi scrivendo parole che le somigliano.'),
        1 => tr('Questo è il primo indizio. Scrivi una parola che ti viene in mente e premi Invio.'),
        2 => _tentativi.isEmpty
            ? ''
            : tr('Vedi la percentuale? Dice quanto «{first}» è vicina alla parola segreta. Più è alta, più scotti. Prova ancora!',
                {'first': _tentativi.first.$1}),
        3 => tr('Bloccato? Il tasto Indizio ne apre un altro, più chiaro. Meno indizi usi, più punti prendi.'),
        4 => _trovata
            ? tr(
                'Bravissimo, era «{parola}»! Ogni parola trovata ti dà punti e monete. Ogni giorno c\'è il Daily, uguale per tutti.',
                {'parola': _e.parola})
            : tr('Era «{parola}». Nessun problema: anche le sconfitte allenano.', {'parola': _e.parola}),
        _ => tr(
            'Ultima cosa: nel Party giocate in tanti sullo stesso telefono, nelle Stanze sfidi gli altri online. Buon divertimento!'),
      };

  bool _valutando = false;
  Future<void> _invia() async {
    if (_valutando) return;
    final w = _scritto.trim();
    if (w.isEmpty) return;
    _valutando = true;
    final Affinita a;
    try {
      a = await g.valutaEnigma(_e, w);
    } finally {
      _valutando = false;
    }
    if (!mounted || _scritto.trim() != w || _trovata) return;
    if (a.percentuale == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(tr("Non conosco «{w}»: prova un'altra parola", {'w': w}))));
    }
    setState(() {
      _scritto = '';
      if (a.percentuale == null) return;
      _tentativi.insert(0, (a.parola, a.percentuale!));
      if (a.esatta) {
        _trovata = true;
        _passo = 4;
        Effetti.suono('trovata');
      } else {
        if (_passo == 1) {
          _passo = 2;
        } else if (_passo == 2 && _tentativi.length >= 3) {
          _passo = 3;
        }
        if (_tentativi.length >= 8) _passo = 4;
      }
    });
    if (a.esatta) {
      final tappe = _tentativi.reversed.indexed.map((voce) => Tentativo(voce.$2.$1, voce.$2.$2, voce.$1 + 1)).toList();
      await g.risoltoInSolo(_e, w, tentativi: tappe);
      if (mounted) setState(() {});
    }
  }

  bool _uscita = false;

  Future<void> _fine() async {
    if (_uscita) return;
    _uscita = true;
    if (SchermataTutorial.daMostrare(g)) {
      await SchermataTutorial.fatto(g);
      await g.progressi.guadagna('tutorial', 20);
    }
    if (mounted && ModalRoute.isCurrentOf(context) == true) Navigator.of(context).pop();
  }

  Widget _guida(bool gioca) {
    final altezza = MediaQuery.sizeOf(context).height;
    final compatto = gioca && (altezza < 680 || MediaQuery.textScalerOf(context).scale(15) > 18);
    final guida = Image.asset(kImgPersonaggio('aehtra', _passo.isEven ? 'parla' : 'base'),
        excludeFromSemantics: true,
        gaplessPlayback: true,
        fit: BoxFit.contain,
        width: gioca ? 74 : null,
        height: gioca ? 90 : (altezza * .27).clamp(115.0, 245.0));
    final battuta = Pannello(
      padding: EdgeInsets.all(gioca ? 12 : 18),
      child: Semantics(
          liveRegion: true,
          child: ParoleIntere(_battuta,
              allineamento: gioca ? TextAlign.start : TextAlign.center,
              stile: TextStyle(color: kTesto, fontSize: gioca ? 15 : 17, height: 1.36))),
    );
    final contenuto = !gioca
        ? Column(children: [
            DecoratedBox(
              decoration: const BoxDecoration(gradient: RadialGradient(
                colors: [Color(0x65399CD7), Color(0x25424FC1), Color(0x00424FC1)],
              )),
              child: SizedBox(width: double.infinity, child: Center(child: guida)),
            ),
            battuta,
          ])
        : compatto
            ? battuta
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [guida, const SizedBox(width: 8), Expanded(child: battuta)]);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: movimentoRidotto(context)
          ? contenuto
          : TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              builder: (_, t, child) => Opacity(opacity: .45 + .55 * t, child: child),
              child: contenuto,
            ),
    );
  }

  Widget _tentativo(String parola, double p, bool ultimo) {
    final colore = coloreAffinita(p);
    return Semantics(
        liveRegion: ultimo,
        container: true,
        child: Container(
          margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
              color: const Color(0xE513102C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ultimo ? colore : kBordoTasto)),
          child: Column(children: [
            Row(children: [
              Expanded(child: Text(parola, style: const TextStyle(color: kTesto, fontSize: 16))),
              const SizedBox(width: 6),
              Text(formattaPct(p), style: TextStyle(color: colore, fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 5),
            ExcludeSemantics(
                child: LinearProgressIndicator(
                    value: (p / 100).clamp(0, 1),
                    color: colore,
                    backgroundColor: const Color(0xFF393254),
                    borderRadius: BorderRadius.circular(2))),
          ]),
        ));
  }

  @override
  Widget build(BuildContext context) {
    if (_vuoto) {
      return Scaffold(
          body: Cosmo(
              scena: 'atlante',
              child: SafeArea(
                  child: Center(
                child: SingleChildScrollView(
                    padding: const EdgeInsets.all(22),
                    child: Pannello(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.menu_book_rounded, color: kOro, size: 38),
                        const SizedBox(height: 12),
                        Text(tr('Catalogo non disponibile.'), style: serif(21), textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: () => Navigator.maybePop(context), child: Text(tr('Indietro'))),
                      ]),
                    )),
              ))));
    }
    final gioca = _passo >= 1 && _passo <= 3;
    return Scaffold(
      body: Cosmo(
        scena: 'atlante',
        child: SafeArea(
            child: Center(
                child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: LayoutBuilder(builder: (_, spazio) {
            final basso = gioca && spazio.maxHeight < 510;
            final contenuto = Column(children: [
              // «Überspringen» può lasciare una sola lettera per riga al titolo.
              // In quel caso il comando va a capo e conserva l'area di tocco.
              Padding(
                padding: const EdgeInsets.only(left: 14, right: 4),
                child: TestataScena(arte: 'atlante', child: SizedBox(width: double.infinity, child: OverflowBar(
                  alignment: MainAxisAlignment.spaceBetween,
                  overflowAlignment: OverflowBarAlignment.end,
                  spacing: 8,
                  children: [
                    Semantics(header: true, child: FittedBox(fit: BoxFit.scaleDown,
                        child: Text(tr('Come si gioca'), maxLines: 1, style: serif(24, color: kAvorio)))),
                    TextButton(
                      style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                      onPressed: _fine,
                      child: Text(tr('Salta'), style: const TextStyle(color: kOroChiaro)),
                    ),
                  ],
                ))),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 2),
                child: FiloDiLuce(passo: _passo),
              ),
              Expanded(
                  child: CustomScrollView(key: ValueKey(_passo), slivers: [
                if (!gioca)
                  SliverLayoutBuilder(
                      builder: (_, vincoli) => SliverToBoxAdapter(
                          child: ConstrainedBox(
                              constraints: BoxConstraints(minHeight: vincoli.viewportMainAxisExtent),
                              child: Center(child: _guida(false)))))
                else
                  SliverList.list(children: [
                    _guida(true),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _indizi; i++)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Text('${i + 1}. ${_e.indizi[i]}',
                            style: const TextStyle(color: kOroTitolo, fontSize: 17, fontWeight: FontWeight.w600, height: 1.3)),
                      ),
                    for (final (i, (w, p)) in _tentativi.indexed) _tentativo(w, p, i == 0),
                  ]),
              ])),
              if (gioca) ...[
                if (_passo == 3 && _indizi < _e.indizi.length)
                  TextButton.icon(
                    onPressed: () => setState(() => _indizi++),
                    icon: const Icon(Icons.lightbulb_outline, color: kOro),
                    label: Text(tr('Indizio'), style: TextStyle(color: kOro)),
                  ),
                Container(
                  height: 48,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  alignment: Alignment.centerLeft,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                      color: const Color(0xFF141832),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFF8A7049))),
                  child: Semantics(
                      label: tr('Parola scritta'),
                      value: _scritto,
                      excludeSemantics: _scritto.isNotEmpty,
                      child: SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          reverse: true,
                          child: Text(_scritto.isEmpty ? tr('Scrivi una parola…') : _scritto,
                              style: TextStyle(color: _scritto.isEmpty ? const Color(0xFFC0BBDC) : kTesto, fontSize: 18)))),
                ),
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Tastiera(
                    altezzaTasto: basso ? 34 : null,
                    onLettera: (l) => setState(() => _scritto += l),
                    onCancella: () => setState(() {
                      if (_scritto.isNotEmpty) _scritto = _scritto.substring(0, _scritto.length - 1);
                    }),
                    onInvio: _invia,
                  ),
                ),
              ] else ...[
                if (_trovata && _passo == 4 && g.catalogo.solo.contains(_e.id))
                  Flexible(
                      child: FittedBox(
                          fit: BoxFit.scaleDown, child: MappaSolo(semi: g.semiCostellazioniSolo, completate: g.soloRisolti))),
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: PulsanteOro(
                    _passo == 0
                        ? tr('Proviamo!')
                        : _passo == 4
                            ? tr('Avanti')
                            : SchermataTutorial.daMostrare(g)
                                ? switch (Listino.benvenuto) {
                                    0 => tr('Gioca'),
                                    1 => "${tr('Gioca')} (+${trN(1, '{n} moneta', '{n} monete')})",
                                    final n => tr('Inizia a giocare (+20 monete)').replaceFirst('20', Lingua.numero(n)),
                                  }
                                : tr('Torna al gioco'),
                    onTap: () => _passo >= 5 ? _fine() : setState(() => _passo++),
                  ),
                ),
              ],
            ]);
            if (!basso) return contenuto;
            return SingleChildScrollView(
              child: SizedBox(height: 510, child: contenuto),
            );
          }),
        ))),
      ),
    );
  }
}
