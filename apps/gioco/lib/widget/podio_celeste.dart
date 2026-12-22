import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:flutter/material.dart';
import '../tema.dart';

/// Tre gradini nello spazio delle tre righe. Con nomi lunghi o testo
/// ingrandito la classifica torna in colonna, senza tagliare le etichette.
class PodioCeleste extends StatelessWidget {
  final List<({TextSpan nome, String punti, bool io, VoidCallback apri})> posti;
  final Widget alternativa;

  const PodioCeleste({super.key, required this.posti, required this.alternativa})
      : assert(posti.length == 3);

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, limiti) {
    final scala = MediaQuery.textScalerOf(context);
    const stile = TextStyle(color: kTesto, fontFamily: 'AffinitySans', fontSize: 14, fontWeight: FontWeight.w600);
    const cifre = TextStyle(fontFamily: 'AffinitySans', fontSize: 14, fontWeight: FontWeight.w700,
      fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]);
    final larghezza = limiti.maxWidth / 3 - 12;
    bool entra(TextSpan span) {
      final painter = TextPainter(text: span, textScaler: scala,
        textDirection: Directionality.of(context), maxLines: 1)..layout(maxWidth: larghezza);
      final ok = !painter.didExceedMaxLines && painter.height <= 23;
      painter.dispose();
      return ok;
    }

    if (larghezza < 103 || scala.scale(14) > 16 || MediaQuery.boldTextOf(context) ||
        posti.any((p) => !entra(TextSpan(style: stile, children: [p.nome])) ||
          !entra(TextSpan(style: cifre, text: p.punti)))) {
      return alternativa;
    }

    Widget gradino(int posto, double dislivello) {
      final p = posti[posto - 1];
      final colore = const [kOroChiaro, Color(0xFFD8E6FF), Color(0xFFF3B48A)][posto - 1];
      return Expanded(child: IndexedSemantics(index: posto - 1, child: Padding(
        padding: EdgeInsets.fromLTRB(2, dislivello, 2, 0),
        child: Semantics(
          sortKey: OrdinalSortKey(posto.toDouble()),
          selected: p.io, button: true, container: true,
          child: CustomPaint(
            painter: _Piedistallo(colore, p.io),
            child: Material(type: MaterialType.transparency, child: InkWell(
              onTap: p.apri, borderRadius: BorderRadius.circular(14),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Column(children: [
                  const SizedBox(height: 6),
                  MedagliaPodio(posto, lato: 46),
                  const SizedBox(height: 12),
                  Text.rich(p.nome, style: stile, maxLines: 1),
                  const SizedBox(height: 2),
                  Text(p.punti, style: cifre.copyWith(color: colore), maxLines: 1),
                ]),
              ),
            )),
          ),
        ),
      )));
    }

    return Padding(padding: const EdgeInsets.only(bottom: 6),
      child: SizedBox(height: 151, child: Row(crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [gradino(2, 18), gradino(1, 0), gradino(3, 29)])));
  });
}

class _Piedistallo extends CustomPainter {
  final Color metallo;
  final bool mio;
  const _Piedistallo(this.metallo, this.mio);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final luce = mio ? kCiano : metallo;
    final bordo = Paint()..style = PaintingStyle.stroke..strokeWidth = .9
      ..color = luce.withValues(alpha: mio ? 1 : .68);
    final alone = Rect.fromCenter(center: Offset(w / 2, 30), width: 94, height: 60);
    canvas.drawOval(alone, Paint()..shader = RadialGradient(colors: [
      luce.withValues(alpha: mio ? .62 : .39), luce.withValues(alpha: 0),
    ]).createShader(alone));
    // La lastra superiore sale verso il fondo, il bordo sfaccettato resta luminoso.
    final lastra = Path()..moveTo(1, 54)..lineTo(14, 43)..lineTo(w - 14, 43)
      ..lineTo(w - 1, 54)..lineTo(w / 2, 59)..close();
    canvas.drawPath(lastra, Paint()..shader = LinearGradient(colors: [
      const Color(0xFF141832), luce, const Color(0xFF141832),
    ]).createShader(Rect.fromLTWH(0, 43, w, 16)));
    canvas.drawPath(lastra, bordo);
    final fronte = Path()..moveTo(1, 54)..lineTo(w / 2, 59)..lineTo(w - 1, 54)
      ..lineTo(w - 1, h - 9)..lineTo(w - 9, h - 1)..lineTo(9, h - 1)..lineTo(1, h - 9)..close();
    canvas.drawPath(fronte, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color.lerp(kInchiostro, luce, .22)!, const Color(0xFF17162F), kInchiostro],
    ).createShader(Rect.fromLTRB(0, 54, w, h)));
    canvas.drawPath(fronte, bordo);
    canvas.drawLine(Offset(w * .25, h - 6), Offset(w * .75, h - 6), bordo);
    canvas.drawCircle(Offset(w / 2, h - 6), 2, Paint()..color = luce);
  }

  @override
  bool shouldRepaint(_Piedistallo oldDelegate) => oldDelegate.metallo != metallo || oldDelegate.mio != mio;
}
