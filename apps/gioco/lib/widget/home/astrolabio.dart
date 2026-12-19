part of '../../schermate/home.dart';

/// Scala incisa fuori dall'orbe. Le tacche principali si accendono con
/// i progressi già mostrati nel testo di Solo o del selettore Classificata.
class _Astrolabio extends CustomPainter {
  const _Astrolabio(this.diametro, this.tappe, this.totale);

  final double diametro;
  final int tappe, totale;

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    final r = diametro * .54;
    final anello = Rect.fromCircle(center: centro, radius: r);
    final metallo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const SweepGradient(colors: [
        Color(0xAAD8BE8A), Color(0x22786FAF), Color(0x88BCADEF),
        Color(0x22786FAF), Color(0xAAD8BE8A),
      ]).createShader(anello);
    // Piccole aperture lungo l'asse verticale lasciano respiro al selettore.
    const pi = math.pi;
    for (final lato in [0.0, pi]) {
      canvas.drawArc(anello, lato - 1.39, 2.78, false, metallo);
    }
    final oro = Paint()..color = const Color(0xFFFFE0A2);
    final fondo = Paint()..color = const Color(0xD51A152D);
    final bordo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = const Color(0xFFEAC98D);
    for (var i = 0; i < totale; i++) {
      final angolo = (i + .5) * 2 * pi / totale - pi / 2;
      final punto = centro + Offset.fromDirection(angolo, r);
      final attiva = i < tappe;
      canvas.drawCircle(punto, attiva ? 3.2 : 2.5, attiva ? oro : fondo);
      canvas.drawCircle(punto, attiva ? 3.2 : 2.5, bordo);
    }
  }

  @override
  bool shouldRepaint(_Astrolabio old) =>
      old.diametro != diametro || old.tappe != tappe || old.totale != totale;
}

/// L'oro sfuma alle estremità come nelle incisioni della barra inferiore.
class _TitoloOggi extends StatelessWidget {
  const _TitoloOggi({this.largo = false});
  final bool largo;

  @override
  Widget build(BuildContext context) {
    Widget lato(bool sinistro) => Expanded(child: Container(
      height: 1,
      decoration: BoxDecoration(gradient: LinearGradient(
        begin: sinistro ? Alignment.centerLeft : Alignment.centerRight,
        end: sinistro ? Alignment.centerRight : Alignment.centerLeft,
        colors: const [Color(0x00EEC47D), Color(0xCCF8D38D)],
      )),
    ));
    return Semantics(header: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      lato(true),
      Flexible(flex: 2, fit: FlexFit.loose, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(tr('Oggi'), textAlign: TextAlign.center,
          style: serif(largo ? 24 : 19, color: kOroTitolo).copyWith(shadows: const [])),
      )),
      lato(false),
    ]));
  }
}

/// Reagisce alla pressione senza competere con i gesti del pulsante o
/// dell'elenco. Il contenuto resta lo stesso durante il breve movimento.
class _PressioneHome extends StatefulWidget {
  final Widget child;
  const _PressioneHome({required this.child});

  @override
  State<_PressioneHome> createState() => _PressioneHomeState();
}

class _PressioneHomeState extends State<_PressioneHome> {
  int? _dito;
  Offset _inizio = Offset.zero;

  void _rilascia(PointerEvent e) {
    if (_dito == e.pointer) setState(() => _dito = null);
  }

  @override
  Widget build(BuildContext context) {
    final premuto = _dito != null;
    final fermo = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context) ||
        GraficaVfx.qualita.value == QualitaVfx.eco;
    return Listener(
      onPointerDown: (e) {
        if (_dito != null || e.buttons != 1) return;
        _inizio = e.position;
        setState(() => _dito = e.pointer);
      },
      onPointerMove: (e) {
        if ((e.position - _inizio).distanceSquared > 144) _rilascia(e);
      },
      onPointerCancel: _rilascia,
      onPointerUp: _rilascia,
      child: AnimatedScale(
        scale: premuto && !fermo ? .972 : 1,
        duration: fermo ? Duration.zero : Duration(milliseconds: premuto ? 80 : 155),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Primo percorso Solo. Lo spazio è condiviso fra le due righe e il
/// disegno, così nessuna delle tre parti esce dai limiti del palco.
class _PrimaCostellazione extends StatelessWidget {
  final int risolti, totale;
  const _PrimaCostellazione({required this.risolti, required this.totale});

  @override
  Widget build(BuildContext context) {
    final titolo = Scritte.t('home.prima', tr('La tua prima costellazione'));
    final tappe = math.max(0, totale);
    final fatti = risolti.clamp(0, tappe);
    final invito = fatti == tappe
        ? tr('Classica')
        : tr('Ancora {n} per la Classica', {'n': tappe - fatti});
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: titolo,
      value: '$fatti/$tappe. $invito',
      child: SizedBox(
        height: 88,
        width: double.infinity,
        child: LayoutBuilder(builder: (context, limiti) {
          final compatta = limiti.maxHeight < 78 || limiti.maxWidth < 320;
          return DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0x00100E27), Color(0xD3100E27), Color(0xD3100E27), Color(0x00100E27)],
                stops: [0, .22, .78, 1],
              ),
            ),
            child: Column(children: [
              Expanded(flex: 36, child: FittedBox(
                fit: BoxFit.scaleDown,
                child: ScrittaStile(titolo,
                  chiave: 'home.prima',
                  maxLines: 1,
                  textAlign: TextAlign.center,
                  style: serif(compatta ? 19 : 22, spacing: .025).copyWith(
                    shadows: const [Shadow(color: Colors.black, offset: Offset(0, 1), blurRadius: 3)],
                  ),
                ),
              )),
              Expanded(flex: 34, child: SizedBox(
                width: math.min(380.0, limiti.maxWidth * .92),
                child: CustomPaint(painter: _StelleSolo(fatti, tappe)),
              )),
              Expanded(flex: 30, child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('$fatti/$tappe', style: const TextStyle(
                    color: kOroChiaro, fontSize: 14, fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  Text(invito, style: TextStyle(
                    color: kTesto, fontSize: compatta ? 13 : 14, fontWeight: FontWeight.w500)),
                ]),
              )),
            ]),
          );
        }),
      ),
    );
  }
}

class _StelleSolo extends CustomPainter {
  final int fatti, tappe;
  const _StelleSolo(this.fatti, this.tappe);

  @override
  void paint(Canvas canvas, Size size) {
    if (tappe == 0 || size.isEmpty) return;
    final passo = size.width / tappe;
    final r = math.min(7.5, math.min(size.height * .28, passo * .34));
    const quote = [.5, .37, .6, .44, .57, .36, .51, .61, .38, .5];
    Offset centro(int i) => Offset((i + .5) * passo, quote[i % quote.length] * size.height);
    final oro = Paint()..color = const Color(0xFFFFD185);
    final base = Paint()..color = const Color(0xFF211E3A);
    final tratto = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.15;
    for (var i = 1; i < tappe; i++) {
      tratto.color = i < fatti ? oro.color : const Color(0xA29B9CC6);
      canvas.drawLine(centro(i - 1), centro(i), tratto);
    }
    // Profilo concavo, più alto che largo. Il prossimo nodo è cerchiato.
    final stella = Path()
      ..moveTo(0, -r)
      ..quadraticBezierTo(r * .16, -r * .15, r * .86, 0)
      ..quadraticBezierTo(r * .16, r * .15, 0, r)
      ..quadraticBezierTo(-r * .16, r * .15, -r * .86, 0)
      ..quadraticBezierTo(-r * .16, -r * .15, 0, -r)
      ..close();
    for (var i = 0; i < tappe; i++) {
      final punto = centro(i);
      final profilo = stella.shift(punto);
      tratto.color = i <= fatti ? oro.color : const Color(0xFFB5B8D7);
      if (i == fatti) canvas.drawCircle(punto, r * 1.25, tratto);
      canvas.drawPath(profilo, i < fatti ? oro : base);
      canvas.drawPath(profilo, tratto);
    }
  }

  @override
  bool shouldRepaint(_StelleSolo old) => fatti != old.fatti || tappe != old.tappe;
}
