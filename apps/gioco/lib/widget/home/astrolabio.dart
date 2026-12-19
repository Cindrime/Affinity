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
        Color(0xFFFFE6A7), Color(0x38786FAF), Color(0xEAC2ACFF),
        Color(0x38786FAF), Color(0xFFFFE6A7),
      ]).createShader(anello);
    // Piccole aperture lungo l'asse verticale lasciano respiro al selettore.
    const pi = math.pi;
    for (final lato in [0.0, pi]) {
      canvas.drawArc(anello, lato - 1.39, 2.78, false, metallo);
      for (var i = -10; i <= 10; i++) {
        final a = lato + i * pi / 24;
        final base = centro + Offset.fromDirection(a, r);
        canvas.drawLine(base, base + Offset.fromDirection(a, i % 3 == 0 ? 5 : 2), metallo);
      }
    }
    final oro = Paint()..color = const Color(0xFFFFE0A2);
    final fondo = Paint()..color = const Color(0xFF211737);
    final bordo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.15
      ..color = const Color(0xFFEAC98D);
    for (var i = 0; i < totale; i++) {
      final angolo = (i + .5) * 2 * pi / totale - pi / 2;
      final punto = centro + Offset.fromDirection(angolo, r);
      final attiva = i < tappe;
      canvas.drawCircle(punto, 3.2, attiva ? oro : fondo);
      canvas.drawCircle(punto, 3.2, bordo);
      if (attiva) canvas.drawCircle(punto, 1.4, Paint()..color = Colors.white);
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
    const stella = Icon(Icons.auto_awesome, size: 12, color: kOroChiaro);
    return Semantics(header: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      lato(true),
      stella,
      Flexible(flex: 2, fit: FlexFit.loose, child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Text(tr('Oggi'), textAlign: TextAlign.center,
          style: serif(largo ? 26 : 20, color: kOroTitolo)),
      )),
      stella,
      lato(false),
    ]));
  }
}
