import 'ritmo_visibile.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/ritmo.dart';

/// Neve, coriandoli, cuori, petali, foglie o stelle cadenti dei temi delle feste (dicembre 2026).
///
/// Pensato per non scaldare il telefono: batte col [Ritmo] comune (si ferma in background e dopo 15 s
/// senza tocchi), si ridisegna al massimo 20 volte al secondo (30 con Ultra/Cinematic), e con la
/// grafica Eco (scelta o automatica per calore e Risparmio energetico) o «Riduci movimento» resta
/// ferma: poche particelle disegnate una volta sola, che non costano niente.
class ParticelleFesta extends StatelessWidget {
  final String tipo;
  final Color colore, accento;
  const ParticelleFesta({super.key, required this.tipo, required this.colore, required this.accento});

  static int quante(QualitaVfx q) => switch (q) {
        QualitaVfx.eco => 22,
        QualitaVfx.standard => 40,
        QualitaVfx.ultra => 64,
        QualitaVfx.cinematic => 90,
      };

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
        valueListenable: GraficaVfx.qualita,
        builder: (context, q, _) {
          final ferma = q == QualitaVfx.eco ||
              (MediaQuery.maybeAccessibleNavigationOf(context) ?? false) ||
              (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
              ModalRoute.isCurrentOf(context) == false;
          return RitmoVisibile(child: IgnorePointer(child: RepaintBoundary(child: _Particelle(tipo: tipo, colore: colore, accento: accento, qualita: q, ferma: ferma))));
        },
      );
}

class _Particelle extends StatefulWidget {
  final String tipo;
  final Color colore, accento;
  final QualitaVfx qualita;
  final bool ferma;
  const _Particelle({required this.tipo, required this.colore, required this.accento, required this.qualita, required this.ferma});
  @override
  State<_Particelle> createState() => _ParticelleState();
}

class _ParticelleState extends State<_Particelle> {
  // un ciclo ogni 24 secondi; ogni particella fa 1, 2 o 3 discese per ciclo, così il giro si richiude senza salti
  late final CicloRitmo _a = CicloRitmo(24, fpsMassimi: 15);

  @override
  void initState() {
    super.initState();
    _sincronizza();
  }

  @override
  void didUpdateWidget(_Particelle old) {
    super.didUpdateWidget(old);
    _sincronizza();
  }

  void _sincronizza() {
    // 16/12/2026: 15 disegni al secondo in Standard (prima 20): la neve scende piano, a vista è uguale
    _a.fpsMassimi = widget.qualita.index >= QualitaVfx.ultra.index ? 30 : 15;
    if (widget.ferma) {
      _a.stop();
    } else if (!_a.isAnimating) {
      _a.repeat();
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.infinite,
        painter: PittoreFesta(
          widget.ferma || !TickerMode.valuesOf(context).enabled ? const AlwaysStoppedAnimation(.37) : _a,
          widget.tipo,
          widget.colore,
          widget.accento,
          ParticelleFesta.quante(widget.qualita),
        ),
      );
}

/// Il disegno vero e proprio (pubblico per le prove e le anteprime).
class PittoreFesta extends CustomPainter {
  final Animation<double> a;
  final String tipo;
  final Color colore, accento;
  final int n;
  PittoreFesta(this.a, this.tipo, this.colore, this.accento, this.n) : super(repaint: a);

  static final _cuore = Path()
    ..moveTo(0, .35)
    ..cubicTo(-.1, .2, -.5, .1, -.5, -.15)
    ..cubicTo(-.5, -.42, -.15, -.5, 0, -.25)
    ..cubicTo(.15, -.5, .5, -.42, .5, -.15)
    ..cubicTo(.5, .1, .1, .2, 0, .35)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = a.value, giro = math.pi * 2;
    final r = math.Random(tipo.hashCode & 0xffff);
    final p = Paint()..isAntiAlias = true;
    final colori = [colore, accento, Color.lerp(colore, accento, .5)!, Colors.white];
    final stelle = tipo == 'stelle';
    for (var i = 0; i < (stelle ? (n / 6).ceil() : n); i++) {
      final x0 = r.nextDouble(), y0 = r.nextDouble(), fase = r.nextDouble();
      final discese = 1 + r.nextInt(3), oscilla = 1 + r.nextInt(2);
      final grande = r.nextDouble(), alfa = .45 + .5 * r.nextDouble();
      final colorePart = tipo == 'coriandoli' ? colori[r.nextInt(colori.length)] : colore;
      if (stelle) {
        // stelle cadenti: brevi scie in diagonale, ciascuna visibile per un tratto del suo ciclo
        final u = (t * discese + fase) % 1;
        if (u > .22) continue;
        final k = u / .22;
        final inizio = Offset(size.width * (x0 * 1.2 - .1), size.height * y0 * .55);
        final dir = Offset(size.width * .32, size.height * .14);
        final testa = inizio + dir * k, coda = inizio + dir * math.max(0, k - .35);
        p
          ..shader = LinearGradient(colors: [colore.withValues(alpha: 0), colore.withValues(alpha: alfa * (1 - k))]).createShader(Rect.fromPoints(coda, testa))
          ..strokeWidth = 1.2 + grande * 1.4
          ..strokeCap = StrokeCap.round;
        canvas.drawLine(coda, testa, p);
        p.shader = null;
        continue;
      }
      // salita leggera per nessuno: tutto scende, con un'oscillazione laterale
      final y = ((y0 + t * discese) % 1) * (size.height + 40) - 20;
      final x = x0 * size.width + math.sin((t * oscilla + fase) * giro) * (12 + 18 * grande);
      final ruota = (t * oscilla * (i.isEven ? 1 : -1) + fase) * giro;
      p.color = colorePart.withValues(alpha: alfa);
      canvas.save();
      canvas.translate(x, y);
      switch (tipo) {
        case 'coriandoli':
          canvas.rotate(ruota);
          canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: 3 + 3 * grande, height: 6 + 4 * grande), p);
        case 'cuori':
          canvas.rotate(math.sin(ruota) * .4);
          canvas.scale(8 + 8 * grande);
          canvas.drawPath(_cuore, p);
        case 'petali':
          canvas.rotate(ruota);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 5 + 4 * grande, height: 9 + 5 * grande), p);
        case 'foglie':
          canvas.rotate(ruota);
          p.color = Color.lerp(colore, accento, grande)!.withValues(alpha: alfa);
          canvas.drawOval(Rect.fromCenter(center: Offset.zero, width: 6 + 4 * grande, height: 12 + 6 * grande), p);
        default: // neve
          canvas.drawCircle(Offset.zero, 1.1 + 2.4 * grande * grande, p);
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(PittoreFesta old) => old.tipo != tipo || old.colore != colore || old.accento != accento || old.n != n || old.a != a;
}
