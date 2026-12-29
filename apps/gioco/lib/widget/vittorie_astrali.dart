import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../tema.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import 'figure_celesti.dart';
import 'regia_esito.dart';

enum Impresa { ultimoSecondo, record, cometa, eclissi, rinascita, mondo }

/// Confronto omogeneo con le vittorie locali sullo stesso enigma e nello
/// stesso modo. Il primo elemento è l'esito appena salvato da Gioco.fine.
Impresa? impresaDi(Partita p, List<Map<String, dynamic>> storico,
    {int? restano}) {
  if (!p.risolta || p.tentativi.isEmpty) return null;
  if (restano == 1) return Impresa.ultimoSecondo;
  bool stessa(Map<String, dynamic> x) =>
      x['id'] == p.enigma.id &&
      x['m'] == p.modo.name &&
      x['l'] == storico.first['l'] &&
      x['libera'] == storico.first['libera'] &&
      x['r'] == true &&
      x['s'] is int;
  if (storico.isNotEmpty &&
      (storico.first['l'] == null || storico.first['l'] == p.enigma.lingua) &&
      stessa(storico.first)) {
    final prima = storico.skip(1).where(stessa);
    if (prima.isNotEmpty &&
        prima.every((x) => (x['s'] as int) > (storico.first['s'] as int)))
      return Impresa.record;
  }
  if (p.tentativi.length == 1) return Impresa.cometa;
  if (p.tentativi.length >= 8) return Impresa.rinascita;
  if (p.tentativi.first.percentuale < 10) return Impresa.eclissi;
  return null;
}

class GestoVittoria extends StatelessWidget {
  final Impresa tipo;
  const GestoVittoria(this.tipo, {super.key});
  @override
  Widget build(BuildContext context) => IgnorePointer(
      child: RepaintBoundary(
          child: FaseEsito(
              inizio: 0,
              fine: 1,
              builder: (_, fase, __) =>
                  CustomPaint(painter: _Impresa(tipo, fase)))));
}

class _Impresa extends CustomPainter {
  final Impresa tipo;
  final double fase;
  _Impresa(this.tipo, this.fase);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = kOroChiaro
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.6;
    final t = Curves.easeOutCubic.transform(fase);
    final centro = Offset(s.width * .5, s.height * .18);
    final r = math.min(s.width * .054, s.height * .08);
    void stella(Offset o, double d) {
      final v = Path();
      for (int i = 0; i < 8; i++) {
        final b =
            o + Offset.fromDirection(math.pi * i / 4, d * (i.isOdd ? .22 : 1));
        if (i == 0) {
          v.moveTo(b.dx, b.dy);
        } else {
          v.lineTo(b.dx, b.dy);
        }
      }
      c.drawPath(
          v..close(),
          p
            ..style = PaintingStyle.fill
            ..color = kOroChiaro);
    }

    for (final verso in [-1, 1]) {
      final o = centro + Offset(verso * s.width * .395, 0);
      switch (tipo) {
        case Impresa.mondo:
          // Due archi di cinque luci chiudono il sentiero dei dieci livelli.
          final inizio = verso == 1 ? -math.pi / 2 : 1.5 * math.pi;
          final angolo = verso * math.pi * 1.6;
          c.drawArc(Rect.fromCircle(center: o, radius: r), inizio, angolo * t,
              false, p..style = PaintingStyle.stroke);
          for (var i = 0; i <= 4; i++) {
            if (t >= i / 4) {
              stella(o + Offset.fromDirection(inizio + angolo * i / 4, r),
                  r * .34);
            }
          }
          stella(o, r * .60 * t);
        case Impresa.ultimoSecondo:
          c.drawArc(Rect.fromCircle(center: o, radius: r), -math.pi / 2,
              2 * math.pi * t, false, p..style = PaintingStyle.stroke);
          c.drawLine(
              o,
              o + Offset.fromDirection(2 * math.pi * t - math.pi / 2, r * .76),
              p);
          stella(o, r * .35);
        case Impresa.record:
          c.save();
          c.translate(o.dx, o.dy);
          c.scale(r * t);
          c.drawPath(
              Path()
                ..moveTo(-1, -.4)
                ..lineTo(-.45, 0)
                ..lineTo(0, -.8)
                ..lineTo(.45, 0)
                ..lineTo(1, -.4)
                ..lineTo(.72, .48)
                ..lineTo(-.72, .48)
                ..close(),
              p);
          c.restore();
          stella(o - Offset(0, r), r * .25);
        case Impresa.cometa:
          final b = Offset.lerp(centro + Offset(0, -s.height * .3), o, t)!;
          c.drawLine(
              b,
              b +
                  Offset(-verso * (1 - t) * s.width * .35,
                      -s.height * .19 * (1 - t)),
              p);
          stella(b, r);
        case Impresa.rinascita:
          for (int i = 0; i < 6; i++) {
            stella(
                o + Offset.fromDirection(i * math.pi / 3 + t, r * (4 - 3 * t)),
                r * .26);
          }
          stella(o, t * r * .55);
        case Impresa.eclissi:
          final luna = Path()
            ..addOval(Rect.fromCircle(center: o, radius: r * .85));
          final ombra = Path()
            ..addOval(Rect.fromCircle(
                center: o + Offset(verso * r * t * .78, 0), radius: r * .82));
          c.drawPath(Path.combine(PathOperation.difference, luna, ombra),
              p..color = kOroChiaro);
          stella(o + Offset(-verso * r * .64, -r * .63), r * .55);
      }
    }
  }

  @override
  bool shouldRepaint(_Impresa old) => old.tipo != tipo || old.fase != fase;
}

/// La parola approda allo stesso punto che il giocatore ritroverà in Raccolta.
class StellaTrovata extends StatelessWidget {
  final Gioco gioco;
  final Enigma enigma;
  const StellaTrovata(this.gioco, this.enigma, {super.key});
  @override
  Widget build(BuildContext context) {
    final tema = gioco.temaDi(enigma) ?? 'Varie';
    final vinte = gioco.progressi.risolti;
    if (!vinte.contains(enigma.id)) return const SizedBox.shrink();
    final elenco = tavoleAttive(gioco)[tema] ?? [];
    final pagina = pagineAstrali(tema, elenco, vinte)
        .where((p) => p.risolti.contains(enigma.id))
        .firstOrNull;
    if (pagina == null) return const SizedBox.shrink();
    final i = pagina.enigmi.indexWhere((e) => e.id == enigma.id);
    final n = elenco.where((e) => vinte.contains(e.id)).length;
    final nome = tr(pagina.figura.nome);
    return Material(
        color: Colors.transparent,
        child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTap: () =>
                esploraFigura(context, gioco, tema, elenco, ultima: enigma.id),
            child: Row(children: [
              SizedBox(
                  width: n == elenco.length ? 112 : 84,
                  height: n == elenco.length ? 80 : 60,
                  child: LayoutBuilder(builder: (_, box) {
                    final pos =
                        IncisioneAstrale.schermo(box.biggest, pagina.punti[i]);
                    return Stack(
                        fit: StackFit.expand,
                        clipBehavior: Clip.none,
                        children: [
                          QuadroAstrale(pagina, selezione: i),
                          FaseEsito(
                              inizio: .24,
                              fine: .89,
                              builder: (_, t, child) => Opacity(
                                  opacity: 1 - t,
                                  child: Transform.translate(
                                      offset: Offset.lerp(
                                          const Offset(68, -46),
                                          pos - box.biggest.center(Offset.zero),
                                          t)!,
                                      child: Transform.scale(
                                          scale: 1 - t * .7, child: child))),
                              child: Center(
                                  child: FittedBox(
                                      child: Text(enigma.parola,
                                          style:
                                              serif(17, color: kOroChiaro))))),
                        ]);
                  })),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('$nome  ·  $n/${elenco.length}',
                      style: serif(16, color: kOroChiaro))),
              const Icon(Icons.chevron_right, size: 19, color: kOroChiaro),
            ])));
  }
}
