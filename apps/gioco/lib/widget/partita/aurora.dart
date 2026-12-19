import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../servizi/qualita_vfx.dart';
import '../../tema.dart';
import '../regia_esito.dart';

/// La luce di fondo segue il record, la breve scia segue l'ultima parola.
/// Solo il livello decorativo si riavvia a ogni tentativo valido.
class AuroraTentativo extends StatelessWidget {
  final double record, ultimo, diametro;
  final int? impulso;
  final bool risolta;

  const AuroraTentativo({
    super.key,
    required this.record,
    required this.ultimo,
    required this.diametro,
    required this.impulso,
    required this.risolta,
  });

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: ValueListenableBuilder<QualitaVfx>(
            valueListenable: GraficaVfx.qualita,
            builder: (context, qualita, _) {
              final ferma = impulso == null ||
                  qualita == QualitaVfx.eco ||
                  MediaQuery.disableAnimationsOf(context) ||
                  MediaQuery.accessibleNavigationOf(context);
              final tinta =
                  risolta ? kOroChiaro : temperaturaAffinita(record).$2;
              final scia =
                  risolta ? kOroChiaro : temperaturaAffinita(ultimo).$2;
              Widget cielo(double fase) => CustomPaint(
                    painter: _Aurora(
                      fase: fase,
                      tinta: tinta,
                      scia: scia,
                      raggio: diametro / 2,
                      forza: risolta ? 1 : (record / 100).clamp(0, 1),
                      versoEsterno: risolta || ultimo >= record,
                    ),
                  );
              if (ferma) return cielo(1);
              return TweenAnimationBuilder<double>(
                key: ValueKey(impulso),
                tween: Tween(begin: 0, end: 1),
                duration: Duration(milliseconds: risolta ? 840 : 620),
                builder: (_, fase, __) => cielo(fase),
              );
            },
          ),
        ),
      );
}

/// La stessa luce si riapre dietro la soluzione, sul tempo delle tre stelle.
class AuroraEsito extends StatelessWidget {
  const AuroraEsito({super.key});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
            child: FaseEsito(
          inizio: .05,
          fine: .49,
          builder: (_, fase, __) => CustomPaint(
            painter: _Aurora(
              fase: fase,
              tinta: kOro,
              scia: kOroChiaro,
              raggio: 0,
              forza: 1,
              versoEsterno: true,
            ),
          ),
        )),
      );
}

class _Aurora extends CustomPainter {
  final Color tinta, scia;
  final double fase, raggio, forza;
  final bool versoEsterno;

  const _Aurora({
    required this.fase,
    required this.tinta,
    required this.scia,
    required this.raggio,
    required this.forza,
    required this.versoEsterno,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final meta = size.width / 2;
    if (meta <= raggio + 12 || size.height < 12) return;
    final ampiezza = fase == 1 ? 0.0 : math.sin(math.pi * fase);
    final durata = Curves.easeOutCubic.transform(fase);
    final corsa = versoEsterno ? durata : 1 - durata;
    final tratto = meta - raggio;
    final pennello = Paint();
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(meta, size.height * .5);
    // Alone ellittico senza filtri di sfocatura né superfici fuori schermo.
    canvas.save();
    canvas.scale(meta, size.height * .5);
    final tintaViva = Color.lerp(tinta, scia, ampiezza)!;
    final alpha = .07 + .12 * forza + .1 * ampiezza;
    const unita = Rect.fromLTRB(-1, -1, 1, 1);
    pennello.shader = RadialGradient(
      radius: .5,
      colors: [
        tintaViva.withValues(alpha: alpha * .45),
        tintaViva.withValues(alpha: alpha),
        tintaViva.withValues(alpha: 0),
      ],
      stops: const [0, .38, 1],
    ).createShader(unita);
    canvas.drawOval(unita, pennello);
    canvas.restore();
    if (ampiezza > 0) {
      pennello.shader = null;
      pennello.strokeCap = StrokeCap.round;
      final raggi = 2 + (forza * 4).round();
      // Scie corte, finite. In caso di calo si richiudono verso l'orbe.
      for (final lato in [-1, 1]) {
        for (var i = 0; i < raggi; i++) {
          final x = lato * (raggio + tratto * corsa * (1 - i * .095));
          final y = (i.isEven ? 1 : -1) *
              size.height *
              (.04 + .067 * i) *
              math.sin(corsa * 2.45);
          final punta = Offset(x, y);
          final direzione = versoEsterno ? lato : -lato;
          pennello
            ..strokeWidth = 1.15
            ..color = scia.withValues(alpha: ampiezza * .45);
          canvas.drawLine(
              punta,
              punta.translate(-direzione * tratto * .19 * ampiezza, 0),
              pennello);
          canvas.drawCircle(punta, 1.1 + .6 * forza,
              pennello..color = kOroChiaro.withValues(alpha: ampiezza * .85));
        }
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Aurora old) =>
      fase != old.fase ||
      raggio != old.raggio ||
      tinta != old.tinta ||
      scia != old.scia ||
      forza != old.forza ||
      versoEsterno != old.versoEsterno;
}
