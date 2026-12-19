import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'avatar.dart';

/// Mostra gli XP già assegnati. La lettura accessibile annuncia subito il
/// livello finale, anche mentre la scia attraversa la soglia precedente.
class ProgressoEsito extends StatelessWidget {
  final Progressi progressi;
  final int guadagno;
  final bool nuovoLivello, anima;
  const ProgressoEsito(
      {super.key,
      required this.progressi,
      required this.guadagno,
      required this.nuovoLivello,
      required this.anima});

  @override
  Widget build(BuildContext context) {
    final livello = progressi.livello;
    final massimo = livello >= 99;
    final esito = massimo ? 1.0 : progressi.progressoLivello;
    final prima = (progressi.punti - guadagno).clamp(0, progressi.punti);
    final partenza = massimo && !nuovoLivello ? 1.0 : (prima % 400) / 400;
    final titolo = tr('Liv. {livello}', {'livello': livello});
    final descrizione = massimo
        ? titolo
        : "$titolo · ${tr('{puntiAlProssimo} XP al livello {livello}', {
                'puntiAlProssimo': progressi.puntiAlProssimo,
                'livello': livello + 1
              })}";
    final colore = nuovoLivello ? kOro : kCiano;
    return Semantics(
      label: descrizione,
      excludeSemantics: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
        child: Row(children: [
          if (nuovoLivello)
            const Icon(Icons.keyboard_double_arrow_up_rounded,
                color: kOro, size: 18),
          Flexible(
              child: Text(titolo,
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: colore))),
          const SizedBox(width: 8),
          Expanded(
              flex: 3,
              child: RepaintBoundary(
                child: TweenAnimationBuilder<double>(
                  key: ValueKey(anima),
                  tween: Tween(begin: anima ? 0 : 1, end: 1),
                  duration: anima
                      ? const Duration(milliseconds: 1150)
                      : Duration.zero,
                  builder: (_, fase, __) {
                    final salto = nuovoLivello && !massimo;
                    final fine = salto ? .66 : 1.0;
                    final t = Interval(.26, fine, curve: Curves.easeOutCubic)
                        .transform(fase);
                    final valore = salto && fase >= fine
                        ? esito *
                            Interval(fine, 1, curve: Curves.easeOutCubic)
                                .transform(fase)
                        : partenza + ((salto ? 1 : esito) - partenza) * t;
                    return CustomPaint(
                        size: const Size(double.infinity, 14),
                        painter: _SciaXp(valore, colore, fase));
                  },
                ),
              )),
        ]),
      ),
    );
  }
}

class _SciaXp extends CustomPainter {
  final double valore, fase;
  final Color colore;
  const _SciaXp(this.valore, this.colore, this.fase);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.width < 14) return;
    final y = size.height / 2;
    final inizio = Offset(5, y), fine = Offset(size.width - 5, y);
    final testa = Offset.lerp(inizio, fine, valore)!;
    final penna = Paint()
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(inizio, fine, penna..color = const Color(0x55B1C5FF));
    if (valore > 0) canvas.drawLine(inizio, testa, penna..color = colore);
    for (final t in [.25, .5, .75, 1.0]) {
      canvas.drawCircle(Offset.lerp(inizio, fine, t)!, 2.2,
          penna..color = t <= valore ? kTesto : kSmorto);
    }
    final r = 4 + math.sin(fase * math.pi) * 2;
    canvas.drawCircle(
        testa, r + 1, penna..color = colore.withValues(alpha: .28));
    canvas.drawPath(
        Path()
          ..moveTo(testa.dx, y - r)
          ..lineTo(testa.dx + 3, y)
          ..lineTo(testa.dx, y + r)
          ..lineTo(testa.dx - 3, y)
          ..close(),
        penna..color = kOroChiaro);
  }

  @override
  bool shouldRepaint(_SciaXp o) =>
      o.valore != valore || o.fase != fase || o.colore != colore;
}

/// Il totale rimane fermo mentre tre piccoli conii raggiungono il saldo del premio.
class MoneteEsito extends StatelessWidget {
  final int totale;
  final bool anima;
  const MoneteEsito(this.totale, {super.key, required this.anima});
  @override
  Widget build(BuildContext context) {
    final saldo = Monete(totale, dimensione: 17);
    if (!anima) return saldo;
    return RepaintBoundary(
        child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 1100),
      child: saldo,
      builder: (_, t, child) =>
          CustomPaint(foregroundPainter: _Conii(t), child: child),
    ));
  }
}

class _Conii extends CustomPainter {
  final double fase;
  const _Conii(this.fase);
  @override
  void paint(Canvas canvas, Size size) {
    if (fase < .36 || fase >= 1) return;
    final centro = Offset(17 * 1.35 / 2, size.height / 2);
    final penna = Paint();
    for (var i = 0; i < 3; i++) {
      final t = (fase - .36 - .10 * i) / .32;
      if (t <= 0 || t >= 1) continue;
      final arco = math.sin(t * math.pi);
      final punto =
          centro + Offset((-26 + i * 18) * (1 - t), -18 * (1 - t) - 8 * arco);
      final disco =
          Rect.fromCenter(center: punto, width: 3 + arco * 6, height: 9);
      canvas.drawOval(disco, penna..color = kOro.withValues(alpha: arco));
      canvas.drawCircle(
          punto, 1.8, penna..color = kInchiostro.withValues(alpha: .75 * arco));
    }
    if (fase > .68) {
      final t = (fase - .68) / .32;
      canvas.drawCircle(
          centro,
          10 + 10 * t,
          penna
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.6
            ..color = kOroChiaro.withValues(alpha: .75 * (1 - t)));
    }
  }

  @override
  bool shouldRepaint(_Conii o) => o.fase != fase;
}
