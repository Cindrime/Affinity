import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../tema.dart';
import 'regia_esito.dart';

enum Trionfo { eclissi, rimonta, battaglia, grado, infinity, torneo }

/// Livello decorativo, senza transizioni di pagina né orologi propri. La
/// RegiaEsito esterna lo interrompe al tocco, in Eco e con movimento ridotto.
class LuceTrionfo extends StatelessWidget {
  final Trionfo scena;
  final int avversari;
  const LuceTrionfo(this.scena, {super.key, this.avversari = 0});

  @override
  Widget build(BuildContext context) {
    if (!RegiaEsito.attiva(context)) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: FaseEsito(
          inizio: .03,
          fine: switch (scena) {
            Trionfo.eclissi => .73,
            Trionfo.rimonta || Trionfo.battaglia => .82,
            _ => 1,
          },
          builder: (_, fase, __) => fase >= 1
              ? const SizedBox.shrink()
              : CustomPaint(painter: _Disegno(scena, avversari, fase)),
        ),
      ),
    );
  }
}

class _Disegno extends CustomPainter {
  final Trionfo scena;
  final int avversari;
  final double t;
  _Disegno(this.scena, this.avversari, this.t);

  static const _giro = math.pi * 2;
  static const _viola = Color(0xFFB4A3FF);
  static const _oro = Color(0xFFFFDB93);

  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty || t <= 0 || t >= 1) return;
    c.clipRect(Offset.zero & s);
    final u = Curves.easeInOutCubic.transform(t);
    final luce = math.min(1.0, math.min(t * 7, (1 - t) * 4));
    final p = Paint()..strokeCap = StrokeCap.round;
    void filo(Color tinta, double alpha, [double spessore = 1]) {
      p
        ..style = PaintingStyle.stroke
        ..strokeWidth = spessore
        ..color = tinta.withValues(alpha: alpha * luce);
    }

    void scintilla(Offset o, double r, Color colore) {
      p
        ..style = PaintingStyle.fill
        ..color = colore.withValues(alpha: .16 * luce);
      c.drawCircle(o, r * 1.48, p);
      c.drawPath(
          Path()
            ..moveTo(o.dx, o.dy - r * 1.25)
            ..lineTo(o.dx + r * .19, o.dy - r * .21)
            ..lineTo(o.dx + r, o.dy)
            ..lineTo(o.dx + r * .19, o.dy + r * .21)
            ..lineTo(o.dx, o.dy + r * 1.25)
            ..lineTo(o.dx - r * .19, o.dy + r * .21)
            ..lineTo(o.dx - r, o.dy)
            ..lineTo(o.dx - r * .19, o.dy - r * .21)
            ..close(),
          p..color = colore.withValues(alpha: luce));
    }

    final m = s.center(Offset.zero);
    switch (scena) {
      case Trionfo.eclissi:
        // La corona si accende al passaggio dell'ombra, dietro la parola.
        final r = math.min(s.width * .21, s.height * .28);
        final sole = Offset(m.dx, s.height * .33);
        final disco = Rect.fromCircle(center: sole, radius: r);
        final congiunzione = math.sin(t * math.pi);
        p
          ..style = PaintingStyle.fill
          ..color = _oro.withValues(alpha: .28 * luce);
        c.drawOval(disco, p);
        c.save();
        c.clipPath(Path()..addOval(disco));
        c.drawCircle(sole + Offset(r * (t - .49) * 3, 0), r * .985,
            p..color = kInchiostro.withValues(alpha: .94 * luce));
        c.restore();
        filo(_oro, .75, .8 + congiunzione);
        c.drawOval(disco, p);
        for (int i = 0; i < 36; i++) {
          final d = Offset.fromDirection(_giro * i / 36);
          filo(_oro, .62 * congiunzione);
          c.drawLine(sole + d * (r + 3),
              sole + d * (r + 3 + congiunzione * (i % 3 == 0 ? 11 : 4)), p);
        }
        scintilla(
            sole + Offset.fromDirection(-math.pi * (1 - t), r), 7, kOroChiaro);

      case Trionfo.rimonta:
      case Trionfo.battaglia:
        // Le traiettorie si incrociano dietro il sigillo, sopra il titolo.
        final centro = Offset(m.dx, 25);
        final rx = math.max(0.0, m.dx - 8);
        if (scena == Trionfo.rimonta) {
          for (final verso in [-1, 1]) {
            final tinta = verso == 1 ? kOroChiaro : kCiano;
            Offset traccia(double fase) =>
                centro +
                Offset(
                  rx * math.cos(fase * math.pi) * verso,
                  math.sin(fase * math.pi) * 19 * verso,
                );
            final percorso = Path()..moveTo(traccia(0).dx, traccia(0).dy);
            for (int j = 1; j <= 18; j++) {
              final o = traccia(u * j / 18);
              percorso.lineTo(o.dx, o.dy);
            }
            filo(tinta, .7, 1.5);
            c.drawPath(percorso, p);
            scintilla(traccia(u), 6, tinta);
          }
        } else {
          final n = avversari.clamp(1, 9);
          for (int i = 0; i < n; i++) {
            final a = _giro * i / n + .32;
            final d = Offset(rx * math.cos(a), 20 * math.sin(a));
            final tinta = i.isEven ? kCiano : _viola;
            final v = Curves.easeInCubic
                .transform(((t - .08 * (i % 3)) / .55).clamp(0, 1));
            if (v >= 1) continue;
            final o = centro + d * (1 - v);
            filo(tinta, .55, 1.2);
            c.drawLine(o, o + d * (.22 * v), p);
            c.drawCircle(o, 4 * (1 - v), p);
            scintilla(o, 2.4, tinta);
          }
          if (t > .54) {
            final onda = Curves.easeOutCubic.transform((t - .54) / .46);
            filo(_oro, .85, 1.6);
            c.drawOval(
                Rect.fromCenter(
                    center: centro, width: rx * 2 * onda, height: 42 * onda),
                p);
          }
        }

      case Trionfo.grado:
      case Trionfo.infinity:
        final r = s.shortestSide * .42;
        if (scena == Trionfo.grado) {
          // Un terzo d'orbita per ciascuno dei tre enigmi superati.
          for (int i = 0; i < 3; i++) {
            final inizio = -math.pi / 2 + i * _giro / 3;
            final arco = _giro /
                3 *
                Curves.easeOutCubic
                    .transform(((t - i * .11) / .68).clamp(0, 1));
            filo(_oro, .85, 2);
            c.drawArc(
                Rect.fromCircle(center: m, radius: r), inizio, arco, false, p);
            scintilla(
                m + Offset.fromDirection(inizio + arco, r), 6, kOroChiaro);
          }
        } else {
          // Due scie disegnano i lobi del simbolo infinito da un'unica origine.
          for (final verso in [-1, 1]) {
            final tinta = verso == 1 ? kOroChiaro : kCiano;
            final linea = Path()..moveTo(m.dx, m.dy);
            var fine = m;
            for (int i = 1; i <= 42; i++) {
              final a = math.pi *
                  i /
                  42 *
                  Curves.easeInOut.transform((t * 1.2).clamp(0, 1));
              fine = m +
                  Offset(
                      verso * 1.1 * r * math.sin(a), r * .48 * math.sin(2 * a));
              linea.lineTo(fine.dx, fine.dy);
            }
            filo(tinta, .18, 6);
            c.drawPath(linea, p);
            filo(tinta, .97, 1.6);
            c.drawPath(linea, p);
            scintilla(fine, 7, tinta);
          }
        }

      case Trionfo.torneo:
        // Alloro attorno alla coppa, dal gambo alle stelle della corona.
        final r = math.min(m.dx * .76, m.dy * 1.46);
        for (final verso in [-1, 1]) {
          Offset punto(double v) {
            final a = v * 1.9;
            return m +
                Offset(verso * r * (.22 + .76 * math.sin(a)),
                    m.dy * (.8 - 1.45 * v));
          }

          final ramo = Path()..moveTo(punto(0).dx, punto(0).dy);
          final crescita = Curves.easeOutCubic.transform(u);
          for (int i = 1; i <= 24; i++) {
            final o = punto(i * crescita / 24);
            ramo.lineTo(o.dx, o.dy);
          }
          filo(_oro, .86, 1.1);
          c.drawPath(ramo, p);
          for (int i = 1; i <= 9; i++) {
            final v = i / 10;
            if (v > crescita) break;
            final o = punto(v);
            final foglia = Offset(verso * (i.isOdd ? 8 : -3.5), -8) *
                ((crescita - v) * 10).clamp(0, 1);
            final punta = o + foglia;
            final centro = o + foglia * .5;
            final d = Offset(-foglia.dy, foglia.dx) * .32;
            c.drawPath(
                Path()
                  ..moveTo(o.dx, o.dy)
                  ..quadraticBezierTo(
                      centro.dx + d.dx, centro.dy + d.dy, punta.dx, punta.dy)
                  ..quadraticBezierTo(
                      centro.dx - d.dx, centro.dy - d.dy, o.dx, o.dy),
                p
                  ..style = PaintingStyle.fill
                  ..color = _oro.withValues(alpha: .9 * luce));
          }
          scintilla(punto(crescita), 5, kOroChiaro);
        }
    }
  }

  @override
  bool shouldRepaint(_Disegno old) =>
      old.t != t || old.scena != scena || old.avversari != avversari;
}
