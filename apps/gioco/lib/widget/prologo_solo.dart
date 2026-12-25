import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'movimento.dart';

/// L'ordine della storia segue gli oggetti effettivamente ritrovati. Se cambia
/// il percorso editoriale, nessuna frase può svelare la prossima soluzione.
const capitoliSolo = {
  'bicchiere': 'Nel bicchiere brilla una stella. Eppure qui il cielo è buio.',
  'ombrello': 'Apri l’ombrello. Sul tessuto cade una pioggia di stelle.',
  'forchetta':
      'Un colpo di forchetta sul vetro. La stanza risponde con un rintocco.',
  'orologio':
      'Le lancette girano al contrario. È la notte in cui sparì il cielo.',
  'sedia': 'Sulla sedia, un biglietto. «Ho nascosto il cielo per salvarlo.»',
  'gatto': 'Il gatto salta sul tavolo. Tra le zampe ha una briciola dorata.',
  'pane': 'Spezzi il pane. Le briciole disegnano il profilo di una serratura.',
  'chiave':
      'Giri la chiave. Dietro la porta c’è un’altra stanza, identica a questa.',
  'specchio': 'È uno specchio! Nel riflesso, una scritta. «Dammi luce.»',
  'candela': 'La fiamma si riflette mille volte. Il cielo è di nuovo tuo.',
};

class PrologoSolo extends StatelessWidget {
  final List<String> oggetti;
  final int totale;
  const PrologoSolo(this.oggetti, this.totale, {super.key});
  factory PrologoSolo.da(Gioco g) => PrologoSolo([
        for (final id in g.catalogo.solo.take(g.soloRisolti))
          g.catalogo.perId(id)?.parolaItaliana ?? ''
      ], g.catalogo.solo.length);
  @override
  Widget build(BuildContext context) {
    if (oggetti.isEmpty) return const SizedBox.shrink();
    final ferma = movimentoRidotto(context);
    final ultimo = oggetti.last;
    final coerente = oggetti.length <= capitoliSolo.length &&
        totale == capitoliSolo.length &&
        oggetti.indexed.every((x) => capitoliSolo.keys.elementAt(x.$1) == x.$2);
    return Column(children: [
      ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
              aspectRatio: 1.77,
              child: Stack(fit: StackFit.expand, children: [
                Image.asset('assets/grafica/prologo.webp',
                    fit: BoxFit.fill,
                    cacheWidth: 1024,
                    excludeFromSemantics: true),
                RepaintBoundary(
                    child: TweenAnimationBuilder<double>(
                  key: ValueKey(oggetti.length),
                  tween: Tween(begin: ferma ? 1 : 0, end: 1),
                  duration: ferma
                      ? Duration.zero
                      : const Duration(milliseconds: 1950),
                  builder: (_, t, __) =>
                      CustomPaint(painter: _Stanza(oggetti, totale, t)),
                )),
                Align(
                    alignment: const Alignment(0, .92),
                    child: Text('${oggetti.length} / $totale',
                        style: const TextStyle(
                            fontSize: 12,
                            color: kOroChiaro,
                            shadows: [
                              Shadow(color: Colors.black, blurRadius: 4)
                            ]))),
              ]))),
      const SizedBox(height: 6),
      Text(tr(coerente ? capitoliSolo[ultimo]! : 'La prima costellazione'),
          textAlign: TextAlign.center, style: serif(16, color: kOroChiaro)),
    ]);
  }
}

class _Stanza extends CustomPainter {
  final List<String> parole;
  final int totale;
  final double t;
  _Stanza(this.parole, this.totale, this.t);
  @override
  void paint(Canvas c, Size s) {
    c.scale(s.width / 600, s.height / 340);
    final aperta = parole.length == totale;
    final luce = aperta ? Curves.easeInOut.transform(t) : 0.0;
    const cuore = Offset(300, 144);
    final p = Paint();
    final arco = Path()
      ..moveTo(216, 249)
      ..lineTo(216, 107)
      ..arcToPoint(const Offset(384, 107), radius: const Radius.circular(84))
      ..lineTo(384, 249)
      ..close();
    c.save();
    c.clipPath(arco);
    p.shader = RadialGradient(colors: [
      Color.lerp(const Color(0xff291b50), const Color(0xfffdf5cd), luce)!,
      Color.lerp(const Color(0xff11132d), const Color(0xff7c65dc), luce)!,
      const Color(0xff080d25)
    ], radius: .65)
        .createShader(const Rect.fromLTWH(216, 25, 168, 224));
    c.drawPath(arco, p);
    p.shader = null;
    for (int i = 0; i < 64; i++) {
      final a = i * 2.4;
      final r = 11 + (i * 37 % 91) * (1 + luce * .46);
      c.drawCircle(cuore + Offset.fromDirection(a, r), i % 4 == 0 ? 1.5 : .85,
          p..color = Colors.white.withValues(alpha: .21 + .6 * luce));
    }
    c.restore();
    final phase = Curves.easeOutCubic.transform((t * 1.55).clamp(0, 1));
    for (int i = 0; i < limite; i++) {
      final angle = math.pi / 2 + (i + 1) * math.pi * 2 / 10;
      final centre = posizione(angle);
      final a = i == limite - 1 ? phase : 1.0;
      c.save();
      c.translate(centre.dx, centre.dy + (1 - a) * 58);
      c.scale(.55 + .45 * a);
      _sigillo(c, parole[i], a);
      c.restore();
    }
    final k = (parole.length - 1 + phase) / totale;
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = kOroChiaro;
    c.drawArc(Rect.fromCircle(center: cuore, radius: 36), -math.pi / 2,
        2 * math.pi * k, false, p);
    p..style = PaintingStyle.fill;
    final stella = Path();
    for (var i = 0; i < 16; i++) {
      final v = cuore +
          Offset.fromDirection(
              math.pi * i / 8,
              i.isOdd
                  ? 6
                  : i % 4 == 0
                      ? 13 + 18 * k
                      : 14);
      if (i == 0) {
        stella.moveTo(v.dx, v.dy);
      } else {
        stella.lineTo(v.dx, v.dy);
      }
    }
    c.drawPath(stella..close(),
        p..color = luce > .6 ? const Color(0xff55347e) : kOroChiaro);
    if (aperta) {
      for (int i = 0; i < 12; i++) {
        c.drawLine(
            cuore + Offset.fromDirection(i * math.pi / 6, 38),
            cuore + Offset.fromDirection(i * math.pi / 6, 38 + 115 * luce),
            p
              ..strokeWidth = 1.2
              ..color = kOroChiaro.withValues(alpha: .72 * luce));
      }
    }
  }

  int get limite => math.min(10, parole.length);
  Offset posizione(double angle) =>
      const Offset(300, 144) + Offset.fromDirection(angle, 1).scale(66, 86);

  static const _segni = <String, IconData>{
    'bicchiere': Icons.local_drink_outlined,
    'ombrello': Icons.umbrella_outlined,
    'forchetta': Icons.restaurant,
    'orologio': Icons.schedule,
    'sedia': Icons.chair_alt_rounded,
    'gatto': Icons.pets,
    'pane': Icons.bakery_dining,
    'chiave': Icons.key,
  };
  void _sigillo(Canvas c, String parola, double a) {
    final p = Paint()..color = const Color(0xff141531);
    c.drawCircle(Offset.zero, 15, p);
    p
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = kOroChiaro.withValues(alpha: a);
    c.drawCircle(Offset.zero, 15, p);
    if (parola == 'specchio') {
      c.drawOval(const Rect.fromLTWH(-6, -10, 12, 15), p);
      c.drawLine(const Offset(0, 5), const Offset(0, 11), p..strokeWidth = 3);
      c.drawLine(
          const Offset(-2, -2), const Offset(2, -6), p..strokeWidth = 1.5);
    } else if (parola == 'candela') {
      c.drawRect(
          const Rect.fromLTWH(-3, 0, 6, 9), p..style = PaintingStyle.fill);
      c.drawPath(
          Path()
            ..moveTo(0, -11)
            ..quadraticBezierTo(-7, -1, 0, -1)
            ..quadraticBezierTo(6, -1, 0, -11),
          p);
    } else {
      final icona = _segni[parola] ?? Icons.auto_awesome;
      final tp = TextPainter(
          textDirection: TextDirection.ltr,
          text: TextSpan(
              text: String.fromCharCode(icona.codePoint),
              style: TextStyle(
                  fontFamily: icona.fontFamily, fontSize: 21, color: p.color)))
        ..layout();
      tp.paint(c, Offset(-tp.width / 2, -tp.height / 2));
      tp.dispose();
    }
  }

  @override
  bool shouldRepaint(_Stanza old) =>
      old.t != t || old.parole != parole || old.totale != totale;
}

/// Consultabile anche da chi ha già terminato il percorso prima dell'aggiornamento.
Future<void> riapriPrologo(BuildContext context, Gioco g) async {
  final storia = PrologoSolo.da(g);
  if (storia.oggetti.isEmpty) return;
  var i = storia.oggetti.length - 1;
  await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: const Color(0xff141630),
      sheetAnimationStyle:
          movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
      builder: (c) => SafeArea(child: StatefulBuilder(builder: (c, cambia) {
            final locale = MaterialLocalizations.of(c);
            return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Row(children: [
                    Expanded(
                        child: Text(tr('La prima costellazione'),
                            style: serif(20, color: kOroChiaro))),
                    IconButton(
                        onPressed: () => Navigator.pop(c),
                        tooltip: tr('Chiudi'),
                        icon: const Icon(Icons.close))
                  ]),
                  ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 510),
                      child: PrologoSolo(
                          storia.oggetti.take(i + 1).toList(), storia.totale)),
                  const SizedBox(height: 8),
                  Row(children: [
                    IconButton(
                        tooltip: locale.previousPageTooltip,
                        onPressed: i > 0 ? () => cambia(() => i--) : null,
                        icon: const Icon(Icons.chevron_left)),
                    Expanded(
                        child: Semantics(
                            liveRegion: true,
                            child: Text(
                                g.catalogo.perId(g.catalogo.solo[i])?.parola ??
                                    '',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                    color: kCiano,
                                    fontWeight: FontWeight.w600)))),
                    IconButton(
                        tooltip: locale.nextPageTooltip,
                        onPressed: i < storia.oggetti.length - 1
                            ? () => cambia(() => i++)
                            : null,
                        icon: const Icon(Icons.chevron_right))
                  ])
                ]));
          })));
}
