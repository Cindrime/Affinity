import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'figure_celesti.dart' show FiguraAstrale, figureAstrali, stellaPolare;

/// Il lago dell'Avventura. La figura è un'incisione del tema e non modifica
/// l'Atlante. Si accende una luce sulla riva per ogni tappa superata. Dopo
/// il boss il notturno diventa un'alba. Nessun ticker durante lo scorrimento.
class MondiVivi extends StatelessWidget {
  final String tema;
  final int superati;
  final bool boss;
  const MondiVivi(
      {super.key,
      required this.tema,
      required this.superati,
      required this.boss});

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: RepaintBoundary(
          child: CustomPaint(painter: _Lago(tema, superati.clamp(0, 10), boss)),
        ),
      );
}

enum _Riva { torri, bosco, picchi, mare, cielo }

class _Lago extends CustomPainter {
  final String tema;
  final int luci;
  final bool alba;
  _Lago(this.tema, this.luci, this.alba);

  FiguraAstrale get figura => figureAstrali[tema] ?? stellaPolare;
  _Riva get riva => switch (tema) {
        'Grandi città' ||
        'Oggetti di tutti i giorni' ||
        'Mobili e stanze' ||
        'Mestieri' ||
        'Libri e cultura' ||
        'Mezzi di trasporto' =>
          _Riva.torri,
        'Savana e foreste' ||
        'Animali di casa e del bosco' ||
        'Piccole creature' ||
        'Verdure e cucina' ||
        'Colazione e cose dolci' =>
          _Riva.bosco,
        'Fiumi e acque' ||
        "Sapori di mare e d'estate" ||
        'Viaggi e grandi distanze' ||
        'Bagno e pulizia' =>
          _Riva.mare,
        'Montagna e neve' ||
        'Vulcani, vette e pianeti' ||
        'Paesi e terre del mondo' ||
        'Sport' =>
          _Riva.picchi,
        _ => _Riva.cielo,
      };

  static const oro = Color(0xFFFFDC98), notte = Color(0xFF0F1130);
  Color get tinta => figura.colore;
  double get quota => luci / 10;
  Color get aurora => alba ? oro : Color.lerp(tinta, oro, quota * .32)!;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final w = size.width, h = size.height;
    final seme =
        tema.codeUnits.fold<int>(17, (v, c) => (v * 31 + c) & 0x7fffffff);
    final rnd = math.Random(seme);
    final r = math.min(w * .136, h * .068);
    final luna = Offset(w * .245, h * .755);
    final sponda = h * .845;
    final cielo = Offset(w * .77, h * .475);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    // Le tre radure cadono negli spazi vuoti dello zig-zag dei livelli.
    _alone(canvas, cielo, r * 3.8, tinta.withAlpha(40 + luci * 3));
    _alone(canvas, luna, r * 3.4, aurora.withAlpha(alba ? 164 : 58 + luci * 5));
    _alone(canvas, Offset(w * .23, h * .18), r * 3.5,
        aurora.withAlpha(alba ? 105 : 14 + luci * 4));
    for (final (i, y) in [.29, .59, .785].indexed) {
      _velo(canvas, w, y * h, i.isOdd, i == 2 ? aurora : tinta,
          17 + luci + (alba ? 12 : 0));
    }
    for (var i = 0; i < 80; i++) {
      final o = Offset(w * rnd.nextDouble(), rnd.nextDouble() * sponda);
      canvas.drawCircle(o, .4 + rnd.nextDouble(),
          Paint()..color = tinta.withAlpha(50 + rnd.nextInt(105)));
    }
    for (var i = 0; i < luci; i++) {
      // Una scintilla per tappa, ai margini del sentiero.
      final x = math.sin(i * 1.1) >= 0 ? .08 : .92;
      final p = Offset(
          w * (x + .04 * math.cos(i * 1.9)), h * (1 - (84 + i * 86) / 900));
      _alone(canvas, p, 26, aurora.withAlpha(115));
      _stella(canvas, p, i == luci - 1 ? 7 : 4, oro);
    }
    if (alba) {
      final orizzonte = Rect.fromLTWH(0, sponda - 2 * r, w, 2 * r);
      canvas.drawRect(
          orizzonte,
          Paint()
            ..shader = ui.Gradient.linear(
                orizzonte.topCenter,
                orizzonte.bottomCenter,
                [oro.withAlpha(0), const Color(0x65FD927D)]));
    }
    _pianeta(canvas, cielo, r * .8);
    _incisione(canvas, luna, r);
    _profilo(canvas, w, sponda, r, rnd);
    _riflesso(canvas, size, luna.dx, sponda, rnd);
    if (alba) _corona(canvas, Offset(w * .234, h * .185), r);
    canvas.restore();
  }

  void _alone(Canvas c, Offset o, double r, Color colore) {
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(o, r, [colore, colore.withAlpha(0)]));
  }

  void _stella(Canvas c, Offset o, double r, Color colore) {
    final stella = Path();
    for (var i = 0; i < 8; i++) {
      final a = i * math.pi / 4;
      final k = i.isEven ? r : r * .22;
      final p = o + Offset(.8 * k * math.cos(a), k * math.sin(a));
      if (i == 0) {
        stella.moveTo(p.dx, p.dy);
      } else {
        stella.lineTo(p.dx, p.dy);
      }
    }
    c.drawPath(stella..close(), Paint()..color = colore);
  }

  void _velo(
      Canvas c, double w, double y, bool inverti, Color colore, int alfa) {
    c.save();
    c.translate(inverti ? w : 0, y);
    if (inverti) c.scale(-1, 1);
    final freddo = Color.lerp(colore, const Color(0xFF7662FF), .65)!;
    for (final d in [0.0, 8.0, 28.0]) {
      final curva = Path()
        ..moveTo(0, -d)
        ..cubicTo(w * .37, -158 + d, w * .64, 62 - d, w, -92 - d);
      final nastro = Path.from(curva)
        ..relativeLineTo(0, -190)
        ..lineTo(0, -264)
        ..close();
      c.drawPath(
          nastro,
          Paint()
            ..shader = ui.Gradient.linear(
                Offset(w * .45, -169), Offset(w * .52, -34), [
              freddo.withAlpha(0),
              freddo.withAlpha(alfa),
              colore.withAlpha(alfa)
            ], const [
              0,
              .64,
              1
            ]));
      c.drawPath(
          curva,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = d == 0 ? 1 : .65
            ..shader = ui.Gradient.linear(Offset.zero, Offset(w, 0), [
              colore.withAlpha(0),
              colore.withAlpha(3 * alfa),
              freddo.withAlpha(0)
            ], const [
              0,
              .53,
              1
            ]));
    }
    c.restore();
  }

  void _incisione(Canvas c, Offset o, double r) {
    final inchiostro = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8;
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(
              o.translate(-r * .36, -r * .62), r * 1.6, [
            aurora.withAlpha(75),
            notte.withAlpha(160),
            aurora.withAlpha(90)
          ], const [
            0,
            .66,
            1
          ]));
    c.drawCircle(o, r, inchiostro..color = tinta.withAlpha(112));
    final bordo = Rect.fromCircle(center: o, radius: r + 4);
    for (var i = 0; i < 10; i++) {
      // Dieci archi, uno per livello. La luce avanza in senso orario.
      c.drawArc(
          bordo,
          i * math.pi / 5 - math.pi / 2 + .03,
          math.pi / 5 - .06,
          false,
          inchiostro
            ..strokeWidth = i < luci ? 1.6 : .7
            ..color = i < luci ? oro : tinta.withAlpha(50));
    }
    final k = r * .018;
    Offset punto(Offset p) => o + (p - const Offset(50, 35)) * k;
    final tratto = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.1
      ..color = aurora.withAlpha(124 + luci * 10);
    for (final segmento in figura.tratti) {
      final punti = segmento.map(punto).toList();
      c.drawPath(Path()..addPolygon(punti, false), tratto);
      for (final p in punti) {
        c.drawCircle(p, 1.2, Paint()..color = oro.withAlpha(144 + luci * 9));
      }
    }
    if (alba) {
      for (var i = 0; i < 36; i++) {
        final v = Offset.fromDirection(i * math.pi / 18);
        c.drawLine(
            o + v * (r + 8),
            o + v * (r + 12 + (i.isEven ? 12 : 0)),
            inchiostro
              ..color = oro.withAlpha(96)
              ..strokeWidth = .8);
      }
    }
  }

  void _pianeta(Canvas c, Offset o, double r) {
    final polo = o.translate(r * .63, -r * .7);
    c.drawCircle(
        o,
        r,
        Paint()
          ..shader = ui.Gradient.radial(polo, 1.8 * r, [
            aurora.withAlpha(170),
            tinta.withAlpha(50),
            notte.withAlpha(118)
          ], const [
            0,
            .48,
            1
          ]));
    c.drawArc(
        Rect.fromCircle(center: o, radius: r),
        -2.05,
        2.45,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = aurora.withAlpha(155));
    if (riva == _Riva.cielo || alba) {
      c.save();
      c.translate(o.dx, o.dy);
      c.rotate(-.43);
      for (final d in [1.65, 1.8]) {
        c.drawArc(
            Rect.fromCenter(
                center: Offset.zero, width: r * d * 2, height: r * .61),
            -.45,
            math.pi + .9,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = tinta.withAlpha(120));
      }
      c.restore();
    }
  }

  void _profilo(Canvas c, double w, double y, double r, math.Random rnd) {
    final picchi = riva == _Riva.picchi;
    for (var l = 0; l < 2; l++) {
      final base = y + l * 12;
      final profilo = Path()..moveTo(0, base);
      final pendio = Paint()..color = tinta.withAlpha(l == 0 ? 46 : 23);
      final n = (picchi ? 8 : 13) + l * 3;
      for (var i = 0; i < n; i++) {
        final x = w * i / n, d = w / n;
        final vx = x + d * (.1 + .68 * rnd.nextDouble());
        // La conca centrale lascia libera l'incisione anche in formato stretto.
        final conca = ((vx / w - .245).abs() - .108).clamp(0, .22) / .22;
        final h = r *
            (.22 + conca * (.42 + rnd.nextDouble()) * (picchi ? 1.42 : .78)) *
            (1 - l * .26);
        final vertice = Offset(vx, base - h);
        final valle = base - (.6 + rnd.nextDouble() * .2) * h;
        profilo.lineTo(vertice.dx, vertice.dy);
        profilo.lineTo(x + d, valle);
        c.drawPath(
            Path()
              ..moveTo(vertice.dx, vertice.dy)
              ..lineTo(x, base - .58 * h)
              ..lineTo(vx + d * .18, base - .68 * h)
              ..close(),
            pendio);
      }
      profilo
        ..lineTo(w, y + 14)
        ..lineTo(0, y + 14)
        ..close();
      c.drawPath(
          profilo,
          Paint()
            ..shader = ui.Gradient.linear(Offset(0, base - r * 2),
                Offset(0, base), [tinta.withAlpha(90), notte.withAlpha(168)]));
    }
    final bruno = Paint()..color = notte.withAlpha(201);
    if (riva == _Riva.bosco || riva == _Riva.torri) {
      final torri = riva == _Riva.torri;
      for (var i = 0; i < 27; i++) {
        final x = w * i / 26,
            h = r * (.22 + rnd.nextDouble() * .88 + (i > 18 ? .5 : 0));
        if (x > w * .1 && x < w * .41) continue;
        final d = r * .16;
        if (torri) {
          c.drawRect(Rect.fromLTRB(x - d, y - h, x + d, y + 14), bruno);
          if (i.isEven)
            c.drawPath(
                Path()
                  ..moveTo(x - d, y - h)
                  ..lineTo(x, y - h - d * 2.7)
                  ..lineTo(x + d, y - h)
                  ..close(),
                bruno);
          for (var j = 0; j < 4; j++) {
            if (j * 7 > h || (i + j * 3) % 11 > luci) continue;
            c.drawRect(Rect.fromLTWH(x - d * .4, y - h + 5 + j * 7, 2, 3),
                Paint()..color = oro.withAlpha(152));
          }
        } else {
          c.drawLine(
              Offset(x, y + 14), Offset(x, y - h), bruno..strokeWidth = 2);
          for (var j = 0; j < 4; j++) {
            final a = y - h + j * h * .18, b = a + h * .54;
            final ampiezza = h * (.12 + j * .043);
            c.drawPath(
                Path()
                  ..moveTo(x, a)
                  ..lineTo(x - ampiezza, b)
                  ..lineTo(x, b - 4)
                  ..lineTo(x + ampiezza, b)
                  ..close(),
                bruno);
          }
        }
      }
    }
  }

  void _riflesso(Canvas c, Size size, double x, double y, math.Random rnd) {
    final rivaY = y + 14;
    final lago = Rect.fromLTRB(0, rivaY, size.width, size.height);
    if (lago.isEmpty) return;
    c.drawRect(
        lago,
        Paint()
          ..shader = ui.Gradient.linear(lago.topCenter, lago.bottomCenter, [
            aurora.withAlpha(42 + luci * 3),
            notte.withAlpha(144),
            notte.withAlpha(0)
          ], const [
            0,
            .46,
            1
          ]));
    final mare = riva == _Riva.mare;
    final p = Paint()..strokeCap = StrokeCap.round;
    for (var i = 0; i < (mare ? 90 : 50); i++) {
      final t = rnd.nextDouble(), d = 2 + rnd.nextDouble() * (mare ? 27 : 14);
      final a = x + (rnd.nextDouble() - .5) * (35 + t * 90);
      final b = rivaY + t * lago.height;
      c.drawLine(
          Offset(a - d, b),
          Offset(a + d, b),
          p
            ..strokeWidth = .7 + t * .65
            ..color =
                aurora.withAlpha(((1 - t) * (38 + rnd.nextInt(120))).round()));
    }
    if (mare) {
      for (var i = 0; i < 7; i++) {
        final a = rivaY + i * lago.height * .12;
        final onda = Path()..moveTo(0, a);
        for (var j = 0; j < 10; j++) {
          final d = size.width / 10;
          onda.relativeQuadraticBezierTo(d * .5, i.isEven ? 5 : -5, d, 0);
        }
        c.drawPath(
            onda,
            p
              ..color = tinta.withAlpha(56 - i * 6)
              ..style = PaintingStyle.stroke);
      }
    }
  }

  void _corona(Canvas c, Offset o, double r) {
    _alone(c, o, r * 1.4, oro.withAlpha(84));
    for (var i = -2; i <= 2; i++) {
      final a = o + Offset.fromDirection(-math.pi / 2 + i * .39, r * .81);
      final b = o + Offset.fromDirection(-math.pi / 2 + i * .39, r * 1.34);
      c.drawLine(
          a,
          b,
          Paint()
            ..color = oro.withAlpha(180)
            ..strokeWidth = 1);
      _stella(c, b, i == 0 ? 8 : 4, oro);
    }
    _stella(c, o, r * .53, oro);
    c.drawCircle(
        o,
        r * .68,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = oro.withAlpha(145));
  }

  @override
  bool shouldRepaint(_Lago old) =>
      tema != old.tema || luci != old.luci || alba != old.alba;
}
