import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'movimento.dart';

String nomeFiguraClub(String nome) => switch (nome) {
      'Lira' => tr('Lira'),
      'Cigno' => tr('Cigno'),
      'Delfino' => tr('Delfino'),
      'Corona' => tr('Corona'),
      _ => nome,
    };

bool figuraClubNota(String nome) => _figure.containsKey(nome);

// Cinque nodi e legami specifici, non un percorso generato da un seme.
// Sono gli stessi nel cielo sopra i tetti e nel registro delle settimane.
const _figure = <String, (List<Offset>, List<(int, int)>)>{
  'Lira': (
    [
      Offset(12, 7),
      Offset(42, 19),
      Offset(78, 11),
      Offset(92, 43),
      Offset(55, 51)
    ],
    [(0, 1), (1, 2), (2, 3), (3, 4), (1, 4)]
  ),
  'Cigno': (
    [
      Offset(18, 50),
      Offset(49, 29),
      Offset(29, 8),
      Offset(69, 50),
      Offset(85, 7)
    ],
    [(0, 1), (1, 2), (1, 3), (1, 4)]
  ),
  'Delfino': (
    [
      Offset(9, 53),
      Offset(40, 25),
      Offset(58, 7),
      Offset(91, 16),
      Offset(73, 35)
    ],
    [(0, 1), (1, 2), (2, 3), (3, 4), (4, 1)]
  ),
  'Corona': (
    [
      Offset(7, 10),
      Offset(19, 39),
      Offset(48, 52),
      Offset(79, 40),
      Offset(93, 8)
    ],
    [(0, 1), (1, 2), (2, 3), (3, 4)]
  ),
};

class OsservatorioClub extends StatelessWidget {
  final Map dati;
  const OsservatorioClub({super.key, required this.dati});

  @override
  Widget build(BuildContext context) {
    final tappe = [
      tr('Terrazza'),
      tr('Biblioteca'),
      tr('Cupola'),
      tr('Planetario'),
      tr('Cittadella')
    ];
    final livello =
        ((dati['livello'] as num?)?.toInt() ?? 0).clamp(0, tappe.length - 1);
    final raccolta = dati['collezione'] as Map? ?? {};
    final raccolte = [
      for (final n in _figure.keys) (raccolta[n] as num?)?.toInt() ?? 0
    ];
    final luci = (dati['contributi'] as num?)?.toInt() ?? 0;
    final meta = (dati['prossima'] as num?)?.toInt();
    final titolo = tr('Osservatorio del club');
    final numero =
        luci == 1 ? tr('1 contributo') : tr('{n} contributi', {'n': luci});
    final sintesi = '${tappe[livello]} · $numero';
    final progresso = meta != null && livello + 1 < tappe.length && meta > 0;
    final prossima = progresso
        ? tr('{luogo} a {n} contributi',
            {'luogo': tappe[livello + 1], 'n': meta})
        : null;
    final accese = [
      for (var i = 0; i < 4; i++)
        if (raccolte[i] > 0)
          nomeFiguraClub(_figure.keys.elementAt(i)) +
              ' ×' +
              raccolte[i].toString()
    ];
    final maschera = [
      for (var i = 0; i < 4; i++)
        if (raccolte[i] > 0) 1 << i
    ].fold(0, (a, b) => a | b);
    return Pannello(
        padding: EdgeInsets.zero,
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ExcludeSemantics(
              child: RepaintBoundary(
                  child: AspectRatio(
                      aspectRatio: 2.55,
                      child: CustomPaint(
                        painter: _Panorama(livello, maschera),
                      )))),
          ExpansionTile(
            dense: true,
            title: Text(titolo, style: serif(18)),
            subtitle: Text(sintesi,
                style: const TextStyle(color: kTesto, fontSize: 13)),
            childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
            expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  tr('Ogni socio che risolve l’enigma del club aggiunge una luce al giorno. Le luci restano anche dopo la fine della settimana.'),
                  style: const TextStyle(color: kTesto, height: 1.35)),
              if (accese.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(tr('Figure completate'),
                    style: const TextStyle(color: kCiano)),
                Text(accese.join('  ·  '),
                    style: const TextStyle(color: kOroChiaro)),
              ],
            ],
          ),
          if (prossima != null)
            Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      LinearProgressIndicator(
                          value: (luci / meta!).clamp(0.0, 1.0),
                          backgroundColor: kBordoTasto,
                          color: kOro,
                          minHeight: 3),
                      const SizedBox(height: 6),
                      Text(prossima,
                          style:
                              const TextStyle(color: kOroChiaro, fontSize: 13)),
                    ])),
        ]));
  }
}

class FiguraClub extends StatelessWidget {
  final String nome;
  final int giorni;
  const FiguraClub({super.key, required this.nome, required this.giorni});

  @override
  Widget build(BuildContext context) {
    final n = giorni.clamp(0, 5).toDouble();
    return ExcludeSemantics(
        child: RepaintBoundary(
            child: TweenAnimationBuilder<double>(
      tween: Tween(begin: n, end: n),
      duration: movimentoRidotto(context)
          ? Duration.zero
          : const Duration(milliseconds: 500),
      builder: (context, t, _) => SizedBox(
          height: 108,
          width: double.infinity,
          child: CustomPaint(
            painter: _Forma(nome, t),
          )),
    )));
  }
}

class _Forma extends CustomPainter {
  final String nome;
  final double acceso;
  const _Forma(this.nome, this.acceso);

  @override
  void paint(Canvas c, Size s) {
    final f = _figure[nome];
    if (f == null) return;
    final (nodi, legami) = f;
    final k = math.min(s.width / 100, s.height / 60);
    c.save();
    c.translate((s.width - 100 * k) / 2, (s.height - 60 * k) / 2);
    c.scale(k);
    final p = Paint()..strokeWidth = 1;
    for (final (a, b) in legami) {
      p.color = Color.lerp(const Color(0x60669CD7), kCiano,
          (acceso - math.max(a, b)).clamp(0, 1))!;
      c.drawLine(nodi[a], nodi[b], p);
    }
    for (final (i, n) in nodi.indexed) {
      final t = (acceso - i).clamp(0.0, 1.0);
      if (t > 0) c.drawCircle(n, 7 * t, p..color = const Color(0x376FEAFF));
      c.drawCircle(n, 2.7, p..color = Color.lerp(kSmorto, kOro, t)!);
      c.drawCircle(
          n, 1.8, p..color = Color.lerp(kInchiostro, Colors.white, t)!);
      if (t > 0) {
        c.drawLine(
            n - Offset(0, 5 * t), n + Offset(0, 5 * t), p..color = kOroChiaro);
        c.drawLine(n - Offset(4 * t, 0), n + Offset(4 * t, 0), p);
      }
    }
    c.restore();
  }

  @override
  bool shouldRepaint(_Forma old) => old.acceso != acceso || old.nome != nome;
}

/// Il profilo dell'edificio cresce per aggiunte. Disegno statico, nessun
/// controller o texture da mantenere in vita fuori dallo schermo.
class _Panorama extends CustomPainter {
  final int livello, figure;
  const _Panorama(this.livello, this.figure);

  @override
  void paint(Canvas c, Size s) {
    c.save();
    c.scale(s.width / 360, s.height / 142);
    final p = Paint();
    const cielo = Rect.fromLTWH(0, 0, 360, 142);
    c.drawRect(
        cielo,
        Paint()
          ..shader = const RadialGradient(
              center: Alignment(.08, .72),
              radius: .85,
              colors: [
                Color(0xFFFBA772),
                Color(0xFF77467E),
                Color(0xFF283267),
                Color(0xFF0D102B)
              ]).createShader(cielo));
    final r = math.Random(71);
    for (var i = 0; i < 92; i++) {
      c.drawCircle(Offset(r.nextDouble() * 360, r.nextDouble() * 100),
          r.nextDouble() * .82, p..color = const Color(0xCBE2ECFF));
    }
    void tratto(double x, double y, double a, double b, Color colore,
        [double w = 1]) {
      c.drawLine(
          Offset(x, y),
          Offset(a, b),
          p
            ..color = colore
            ..strokeWidth = w);
    }

    void riquadro(double x, double y, double w, double h, Color colore) {
      c.drawRect(Rect.fromLTWH(x, y, w, h), p..color = colore);
    }

    for (var i = 0; i < 4; i++) {
      if (figure & (1 << i) == 0) continue;
      c.save();
      c.translate(i * 84 + 21, i == 0 || i == 3 ? 15 : 6);
      _Forma(_figure.keys.elementAt(i), 5).paint(c, const Size(66, 40));
      c.restore();
    }
    const notte = Color(0xFF121331),
        bordo = Color(0xFFAC8D80),
        oro = Color(0xFFFFDB9D);
    for (var j = 0; j < 2; j++) {
      final monti = Path()..moveTo(0, 142);
      for (var i = 0; i <= 24; i++) {
        monti.lineTo(
            i * 15,
            74 +
                24 * j +
                r.nextDouble() * 22 +
                16 * math.sin(math.pi * i / 24));
      }
      monti.lineTo(360, 142);
      c.drawPath(monti, p..color = j == 0 ? const Color(0xB7443262) : notte);
    }
    // Terrazza con balaustra, treppiede e cannocchiale.
    riquadro(36, 125, 288, 18, notte);
    for (var x = 36.0; x <= 324; x += 9) {
      tratto(x, 113, x, 126, bordo, 1.2);
    }
    tratto(36, 113, 324, 113, oro, 1.5);
    tratto(36, 125, 324, 125, bordo);
    void cupola(double x, double y, double raggio) {
      final arco = Rect.fromCircle(center: Offset(x, y), radius: raggio);
      final vernice = Paint()
        ..shader = const LinearGradient(colors: [
          Color(0xFF55488E),
          Color(0xFF212856),
          Color(0xFF100F31)
        ]).createShader(arco);
      c.drawArc(arco, math.pi, math.pi, true, vernice);
      for (final k in [1.0, .62, .22]) {
        c.drawArc(
            Rect.fromCenter(
                center: Offset(x, y),
                width: 2 * raggio * k,
                height: 2 * raggio),
            math.pi,
            math.pi,
            false,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = bordo
              ..strokeWidth = .9);
      }
      tratto(x, y - raggio, x, y - raggio - 8, oro);
      c.drawCircle(Offset(x, y - raggio - 8), 2, p..color = oro);
    }

    void sala(double x, double y, double w, int n) {
      riquadro(x, y, w, 143 - y, notte);
      tratto(x - 2, y, x + w + 2, y, oro, 2);
      tratto(x, y + 4, x + w, y + 4, bordo);
      for (var i = 0; i < n; i++) {
        final a = x + (i + .5) * w / n;
        final colore = i.isEven ? oro : const Color(0xFF79BDD7);
        c.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(a - 2.7, y + 9, 5.4, 11),
                const Radius.circular(3)),
            p..color = colore);
        tratto(a, y + 9, a, y + 21, notte, .8);
      }
    }

    if (livello >= 1) {
      sala(96, 102, 168, 12);
      if (livello >= 2) {
        cupola(180, 88, 34);
        sala(144, 88, 72, 5);
      }
      if (livello >= 3) {
        c.save();
        c.translate(180, 68);
        c.rotate(-.25);
        final orbita =
            Rect.fromCenter(center: Offset.zero, width: 128, height: 28);
        c.drawOval(
            orbita,
            Paint()
              ..style = PaintingStyle.stroke
              ..color = kCiano);
        c.drawCircle(const Offset(64, 0), 4, p..color = kOroChiaro);
        c.restore();
      }
      if (livello >= 4) {
        for (final x in [89.0, 271.0]) {
          cupola(x, 82, 17);
          sala(x - 17, 82, 34, 3);
        }
      }
    }
    final x = livello == 0 ? 180.0 : 55.0;
    for (final d in [-12, 0, 12]) {
      tratto(x, 97, x + d, 125, notte, 3);
      tratto(x, 97, x + d, 125, bordo, .8);
    }
    tratto(x - 14, 104, x + 16, 87, notte, 6);
    tratto(x, 95, x + 16, 86, oro, 5);
    tratto(x + 14, 81, x + 20, 91, notte, 3);
    tratto(0, 137, 360, 137, bordo);
    c.restore();
  }

  @override
  bool shouldRepaint(_Panorama old) =>
      old.livello != livello || old.figure != figure;
}
