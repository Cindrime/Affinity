import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/premi.dart' show Cosmetico;
import '../servizi/grafica_nuova.dart';
import '../servizi/qualita_vfx.dart';

/// Effetto di vittoria (pacchetto Studio 4): un'esplosione di scintille del colore scelto,
/// una volta sola. Con «riduci movimento» attivo non si vede.
class EffettoVittoriaAnimato extends StatefulWidget {
  final Color colore;

  /// Motivo (0 scintille, 1 anelli, 2 stelle, 3 spirale, 4 pioggia) e velocità (Studio 6).
  final int motivo;
  final double velocita;

  /// Altezza del centro dell'esplosione (0 in alto, 1 in basso).
  final double centroY;
  const EffettoVittoriaAnimato({super.key, required this.colore, this.motivo = 0, this.velocita = 1, this.centroY = .16});
  EffettoVittoriaAnimato.di(Cosmetico c, {super.key, this.centroY = .16})
      : colore = c.colore,
        motivo = c.motivo,
        velocita = c.velocita;
  @override
  State<EffettoVittoriaAnimato> createState() => _EffettoVittoriaAnimatoState();
}

class _EffettoVittoriaAnimatoState extends State<EffettoVittoriaAnimato> with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: Duration(milliseconds: (1900 / widget.velocita.clamp(.5, 2)).round()));
  late final List<_Scintilla> _s;
  final _alone = GraficaNuova.se('assets/grafica/effetti/alone_premio.png');
  final _esplosione = GraficaNuova.se('assets/grafica/effetti/esplosione_stelle.png');

  @override
  void initState() {
    super.initState();
    final r = math.Random();
    _s = [
      for (var i = 0; i < (GraficaVfx.qualita.value == QualitaVfx.standard ? 34 : 46); i++)
        _Scintilla(
          angolo: r.nextDouble() * math.pi * 2,
          velocita: .35 + r.nextDouble() * .65,
          raggio: 1.6 + r.nextDouble() * 3,
          bianca: r.nextDouble() < .3,
        ),
    ];
    GraficaVfx.qualita.addListener(_aggiorna);
  }

  bool _ridotto = true;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ridotto = (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false);
    _aggiorna();
  }

  void _aggiorna() {
    if (_ridotto || GraficaVfx.qualita.value == QualitaVfx.eco) {
      if (!_a.isCompleted) _a.value = 1;
    } else if (_a.isDismissed && !_a.isAnimating) {
      _a.forward();
    }
  }

  @override
  void dispose() {
    GraficaVfx.qualita.removeListener(_aggiorna);
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if ((MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false)) return const SizedBox.shrink();
    // Misure e immagini rimangono identiche per tutta la celebrazione.
    // Solo le trasformazioni, le trasparenze e le scintille seguono il tempo.
    return IgnorePointer(child: RepaintBoundary(child: LayoutBuilder(builder: (_, box) {
      final lato = math.min(box.maxWidth, box.maxHeight) * .78;
      final y = widget.centroY * box.maxHeight;
      Widget? figura(String? file, double d) => file == null ? null : Image.asset(
        file, width: d, height: d, excludeFromSemantics: true, gaplessPlayback: true,
      );
      final stelle = figura(_esplosione, lato);
      final alone = figura(_alone, lato * .8);
      return AnimatedBuilder(
        animation: _a,
        builder: (_, __) {
          if (_a.isCompleted) return const SizedBox.shrink();
          final t = _a.value;
          final scintille = CustomPaint(
            painter: _Pittore(_s, t, widget.colore, widget.motivo, widget.centroY), size: Size.infinite);
          if (stelle == null && alone == null) return scintille;
          return Stack(fit: StackFit.expand, children: [
            if (stelle != null)
              Positioned(top: y - lato / 2, left: (box.maxWidth - lato) / 2, child: Opacity(opacity: .42 * (1 - t),
                child: Transform.scale(scale: .35 + Curves.easeOutCubic.transform(t) * 1.05, child: stelle))),
            if (alone != null)
              Positioned(top: y - lato * .4, left: box.maxWidth / 2 - lato * .4, child: Opacity(
                opacity: .31 * (t < .2 ? t / .2 : 1 - (t - .2) / .8).clamp(0, 1).toDouble(),
                child: Transform.rotate(angle: t * .6, child: alone))),
            scintille,
          ]);
        },
      );
    })));
  }
}

class _Scintilla {
  final double angolo, velocita, raggio;
  final bool bianca;
  const _Scintilla({required this.angolo, required this.velocita, required this.raggio, required this.bianca});
}

class _Pittore extends CustomPainter {
  final List<_Scintilla> s;
  final double t;
  final Color colore;
  final int motivo;
  final double centroY;
  _Pittore(this.s, this.t, this.colore, this.motivo, this.centroY);

  void _stella(Canvas canvas, Offset c, double r, Paint p) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4 - math.pi / 2, rr = i.isEven ? r * 2.2 : r * .6;
      final q = c + Offset(math.cos(a) * rr, math.sin(a) * rr);
      if (i == 0) {
        path.moveTo(q.dx, q.dy);
      } else {
        path.lineTo(q.dx, q.dy);
      }
    }
    canvas.drawPath(path..close(), p);
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1 || size.isEmpty) return;
    final centro = Offset(size.width / 2, size.height * centroY);
    final portata = size.shortestSide * .75;
    final e = Curves.easeOutCubic.transform(t);
    final dissolvi = (1 - t).clamp(0, 1).toDouble();
    // alone
    canvas.drawCircle(
      centro,
      portata * .35 * e,
      Paint()
        ..shader = RadialGradient(colors: [colore.withValues(alpha: .32 * dissolvi), colore.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: centro, radius: math.max(1, portata * .35 * e))),
    );
    if (motivo == 1) {
      // anelli che si allargano
      for (var k = 0; k < 3; k++) {
        final tt = ((t - k * .12) / (1 - k * .12)).clamp(0, 1).toDouble();
        if (tt <= 0) continue;
        canvas.drawCircle(
          centro,
          portata * .7 * Curves.easeOut.transform(tt),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3 * (1 - tt) + .5
            ..color = (k == 1 ? Colors.white : colore).withValues(alpha: (1 - tt) * .9),
        );
      }
    }
    // Un primo fronte luminoso, seguito dalle scintille con inerzie differenti.
    final penna = Paint();
    if (motivo != 1 && t < .32) {
      final onda = t / .32;
      canvas.drawCircle(centro, portata * .48 * Curves.easeOutCubic.transform(onda),
          penna..style = PaintingStyle.stroke..strokeWidth = 2.4 - 1.8 * onda
            ..color = colore.withValues(alpha: .64 * (1 - onda)));
    }
    penna.style = PaintingStyle.fill;
    for (var i = 0; i < s.length; i++) {
      final x = s[i];
      Offset p;
      switch (motivo) {
        case 3: // spirale
          final a = x.angolo + e * 4;
          final d = portata * x.velocita * e * .85;
          p = centro + Offset(math.cos(a) * d, math.sin(a) * d);
        case 4: // pioggia dall'alto
          final xx = (i / s.length) * size.width + math.sin(x.angolo * 3) * 20;
          p = Offset(xx, -20 + (size.height * .55) * e * (.6 + x.velocita * .6));
        default:
          final d = portata * x.velocita * e;
          p = centro + Offset(math.cos(x.angolo) * d, math.sin(x.angolo) * d + 40 * t * t);
      }
      final bagliore = .85 + .15 * math.sin(t * 14 + x.angolo);
      // Il centro coincide con il titolo e deve restare leggibile anche
      // nel primo fotogramma, quando tutte le particelle sono sovrapposte.
      final distanza = (p - centro).distanceSquared;
      final apertura = (distanza / (portata * portata * .035)).clamp(0.0, 1.0);
      final luce = dissolvi * bagliore * apertura;
      final c = (x.bianca ? Colors.white : colore).withValues(alpha: luce);
      final r = x.raggio * (1 - .4 * t) * bagliore;
      canvas.drawCircle(p, r * 2.6, penna..color = c.withValues(alpha: .18 * luce));
      if (motivo == 2 || (motivo == 0 && x.bianca)) {
        _stella(canvas, p, r, penna..color = c);
      } else {
        canvas.drawCircle(p, r, penna..color = c);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Pittore o) => o.t != t || o.colore != colore || o.motivo != motivo || o.centroY != centroY;
}
