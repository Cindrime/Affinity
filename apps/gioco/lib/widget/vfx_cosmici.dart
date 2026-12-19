import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../servizi/ritmo.dart';
import '../servizi/qualita_vfx.dart';

/// Accende un contenuto una volta quando entra nella schermata.
class ApparizioneCosmica extends StatelessWidget {
  final Widget child;
  const ApparizioneCosmica({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
        valueListenable: GraficaVfx.qualita,
        child: child,
        builder: (context, qualita, contenuto) {
          if (qualita == QualitaVfx.eco || MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context)) return contenuto!;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0.0, end: 1.0),
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            child: contenuto,
            builder: (context, fase, figlio) => Opacity(
              opacity: .6 + .4 * fase,
              child: Transform.translate(offset: Offset(0, 7 * (1 - fase)), child: figlio),
            ),
          );
        },
      );
}

/// Fondo animato dietro al contenuto. Nessuna intercettazione dei tocchi.
class NebulosaViva extends StatelessWidget {
  final Color? accento;
  final String scena;
  const NebulosaViva({super.key, this.accento, this.scena = ''});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
    valueListenable: GraficaVfx.qualita,
    builder: (context, q, _) => q == QualitaVfx.eco || (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false)
      ? const SizedBox.shrink()
      : IgnorePointer(child: RepaintBoundary(child: _Nebulosa(qualita: q, accento: accento, scena: scena))),
  );
}
class _Nebulosa extends StatefulWidget {
  final QualitaVfx qualita;
  final Color? accento;
  final String scena;
  const _Nebulosa({required this.qualita, this.accento, required this.scena});
  @override
  State<_Nebulosa> createState() => _NebulosaState();
}
class _NebulosaState extends State<_Nebulosa> {
  // un giro ogni 40 secondi: 10 disegni al secondo bastano (20 con Ultra e Cinematic), a vista non cambia nulla
  late final CicloRitmo _a = CicloRitmo(40, fpsMassimi: 10)..repeat();
  @override
  void dispose() { _a.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    _a.fpsMassimi = widget.qualita == QualitaVfx.standard ? 10 : 20;
    return CustomPaint(painter: _Cielo(TickerMode.of(context) ? _a : kAlwaysDismissedAnimation, widget.qualita, widget.accento, widget.scena), size: Size.infinite);
  }
}
class _Cielo extends CustomPainter {
  final Animation<double> a;
  final QualitaVfx q;
  final Color? accento;
  // Le coordinate delle stelle non cambiano tra fotogrammi o tra pagine.
  static final _stelle = _creaStelle();
  static List<(double, double, double)> _creaStelle() {
    final r = math.Random(271);
    return List.generate(GraficaVfx.particelle(QualitaVfx.cinematic),
        (_) => (r.nextDouble(), r.nextDouble(), r.nextDouble() * 2 * math.pi));
  }

  final String scena;
  _Cielo(this.a, this.q, this.accento, this.scena): super(repaint: a);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final t = a.value * math.pi * 2;
    _luceScena(canvas, size, t);
    final p = Paint();
    for (var i = 0; i < 2; i++) {
      final c = Offset(size.width * (.5 + .31 * math.sin(t + i * 2.8)), size.height * (.36 + .23 * math.cos(t + i * 2.1)));
      final rad = size.shortestSide * .76;
      if (rad <= 0) return;
      p.shader = RadialGradient(colors: [accento?.withValues(alpha: i == 0 ? .19 : .10) ?? (i == 0 ? const Color(0x235F49D2) : const Color(0x229C45BB)), Colors.transparent]).createShader(Rect.fromCircle(center: c, radius: rad));
      canvas.drawCircle(c, rad, p);
    }
    p.shader = null;
    for (var i = 0; i < GraficaVfx.particelle(q); i++) {
      final (x, y, phase) = _stelle[i];
      // Due piani di profondità sul battito condiviso. Il pulviscolo
      // più vicino percorre un arco più ampio delle stelle lontane.
      final vicina = i % 7 == 0;
      final passo = vicina ? .023 : .006;
      final center = Offset(size.width * (x + passo * math.sin(t + phase)),
          size.height * (y + passo * math.cos(t + phase)));
      final bagliore = .5 + .5 * math.sin(t * (vicina ? 5 : 3) + phase);
      final tinta = vicina ? const Color(0xFFFFE0A2) : const Color(0xFFCEDEFF);
      if (vicina) {
        p.color = tinta.withValues(alpha: .035 + .065 * bagliore);
        canvas.drawCircle(center, 3.2 + 1.5 * bagliore, p);
        if (bagliore > .65) {
          p.color = tinta.withValues(alpha: bagliore - .65);
          final d = Offset(0, 5 * bagliore);
          canvas.drawLine(center - d, center + d, p);
          canvas.drawLine(center - const Offset(3, 0), center + const Offset(3, 0), p);
        }
      }
      p.color = tinta.withValues(alpha: .09 + (vicina ? .54 : .24) * bagliore);
      canvas.drawCircle(center, vicina ? 1.25 : .65, p);
    }
    // Due meteore brevi per ciclo, senza lampi a pieno schermo.
    final m = (a.value * 2) % 1;
    if (m < .075) {
      final u = m / .075;
      final pos = Offset(size.width * (.92 - .65 * u), size.height * (.08 + .23 * u));
      final end = pos + const Offset(45, -20);
      p..strokeWidth = 1.5..strokeCap = StrokeCap.round
       ..shader = LinearGradient(colors: [const Color(0xFFDCEBFF).withValues(alpha: .6 * math.sin(u * math.pi)), Colors.transparent]).createShader(Rect.fromPoints(pos, end));
      canvas.drawLine(pos, end, p);
    }
  }

  // Lo stesso orologio delle stelle guida le sorgenti laterali. Il centro
  // resta libero per il testo, senza aggiungere filtri o livelli fuori schermo.
  void _luceScena(Canvas canvas, Size size, double t) {
    final (colore, quota, altezza) = switch (scena) {
      'lanterne' || 'cittadella' || 'castello' => (const Color(0xFFFFAB54), .53, .25),
      'emporio' || 'profilo' || 'passaporto' => (const Color(0xFFFFD682), .22, .39),
      'lega' || 'torneo' || 'anfiteatro' || 'party' => (const Color(0xFF75E2FF), .14, .45),
      'atlante' || 'avventura' || 'stagione' => (const Color(0xFF96ABFF), .27, .18),
      _ => (null, 0.0, 0.0),
    };
    if (colore == null) return;
    final pennello = Paint();
    for (final lato in [-1, 1]) {
      final fase = t + lato * 1.7;
      final fiamma = scena == 'lanterne' || scena == 'cittadella' || scena == 'castello';
      final intensita = fiamma
          ? .115 + .024 * math.sin(31 * fase) + .018 * math.sin(49 * fase)
          : .09 + .045 * math.sin(3 * fase);
      final x = size.width * (.5 + lato * (.46 + .045 * math.sin(fase)));
      final y = size.height * (quota + (fiamma ? .005 : .065) * math.cos(2 * fase));
      final area = Rect.fromCenter(center: Offset(x, y), width: size.shortestSide * .76, height: size.height * altezza * 2);
      pennello.shader = ui.Gradient.radial(area.center, area.shortestSide / 2, [
        colore.withValues(alpha: intensita), colore.withValues(alpha: 0),
      ]);
      canvas.drawRect(area, pennello);
      if (fiamma) {
        for (var i = 0; i < 6; i++) {
          final u = (a.value * (6 + i) + .38 * i) % 1;
          final pos = Offset(x + 14 * math.sin(4 * u + i * 7), y - size.height * .18 * u);
          pennello..shader = null..color = const Color(0xFFFFDE97).withValues(alpha: .44 * math.sin(math.pi * u));
          canvas.drawCircle(pos, .7 + .25 * (i % 3), pennello);
        }
      }
    }
  }
  @override
  bool shouldRepaint(covariant _Cielo oldDelegate) => oldDelegate.q != q || oldDelegate.a != a || oldDelegate.accento != accento || oldDelegate.scena != scena;
}

/// Anello energetico GPU (runtime shader Flutter) con fallback al disegno 2D.
class NucleoCosmico extends StatelessWidget {
  final Color colore;
  final double potenza;
  const NucleoCosmico({super.key, required this.colore, this.potenza = .4});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
    valueListenable: GraficaVfx.qualita,
    builder: (context, q, _) => q == QualitaVfx.eco || (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false)
      ? const SizedBox.shrink()
      : IgnorePointer(child: RepaintBoundary(child: _Nucleo(colore: colore, potenza: potenza))),
  );
}
class _Nucleo extends StatefulWidget {
  final Color colore;
  final double potenza;
  const _Nucleo({required this.colore, required this.potenza});
  @override
  State<_Nucleo> createState() => _NucleoState();
}
class _NucleoState extends State<_Nucleo> {
  static Future<ui.FragmentProgram>? _programma;
  ui.FragmentShader? _shader;
  // l'anello del nucleo si muove piano: 12 disegni al secondo bastano (16/12/2026, prima 20)
  late final CicloRitmo _a = CicloRitmo(60, fpsMassimi: 12)..repeat();
  @override
  void initState() { super.initState(); _carica(); }
  Future<void> _carica() async {
    try {
      final p = await (_programma ??= ui.FragmentProgram.fromAsset('shaders/nucleo_cosmico.frag'));
      if (!mounted) return;
      setState(() => _shader = p.fragmentShader());
    } catch (_) { /* Il pittore di riserva resta attivo. */ }
  }
  @override
  void dispose() { _a.dispose(); _shader?.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => CustomPaint(painter: _NucleoPainter(TickerMode.of(context) ? _a : kAlwaysDismissedAnimation, _shader, widget.colore, widget.potenza), size: Size.infinite);
}
class _NucleoPainter extends CustomPainter {
  final Animation<double> a;
  final ui.FragmentShader? shader;
  final Color col;
  final double power;
  _NucleoPainter(this.a, this.shader, this.col, this.power): super(repaint: a);
  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final s = shader;
    if (s != null) {
      s.setFloat(0, size.width); s.setFloat(1, size.height);
      s.setFloat(2, a.value * 60); s.setFloat(3, power.clamp(0, 1).toDouble());
      s.setFloat(4, col.r); s.setFloat(5, col.g); s.setFloat(6, col.b);
      // 16/12/2026 (telefono ancora tiepido in Home): lo shader fa calcoli per ogni pixel che disegna.
      // Prima copriva tutto il riquadro, ma la luce sta solo nella corona tra il 25% e il 54% del lato
      // (fuori resta sotto l'1%): si disegna solo quella corona, un terzo di pixel in meno.
      final lato = math.min(size.width, size.height);
      canvas.drawCircle(size.center(Offset.zero), lato * .395, Paint()
        ..shader = s
        ..style = PaintingStyle.stroke
        ..strokeWidth = lato * .29);
    } else {
      final c = size.center(Offset.zero);
      final radius = size.shortestSide * .39;
      final p = Paint()..style = PaintingStyle.stroke..strokeWidth = 2..strokeCap = StrokeCap.round..color = col.withValues(alpha: .55);
      for (var i = 0; i < 4; i++) {
        canvas.drawArc(Rect.fromCircle(center: c, radius: radius), a.value * math.pi * 16 + i * math.pi / 2, .38, false, p);
      }
    }
  }
  @override
  bool shouldRepaint(covariant _NucleoPainter o) => o.shader != shader || o.col != col || o.power != power || o.a != a;
}

enum EventoVfx { indizio, freddo, vicino, soluzione, perfetto }

/// Effetti discreti nel solo spazio dell'orbe: non coprono input o indizi.
class ImpulsoCosmico extends StatelessWidget {
  final EventoVfx evento;
  final Color temperatura;
  final double percentuale;
  const ImpulsoCosmico({super.key, required this.evento,
    this.temperatura = const Color(0xFFC09BFF), this.percentuale = 0});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
    valueListenable: GraficaVfx.qualita,
    builder: (context, q, _) => q == QualitaVfx.eco || (MediaQuery.maybeDisableAnimationsOf(context) ?? false)
      ? const SizedBox.shrink()
      : IgnorePointer(child: RepaintBoundary(child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1), duration: const Duration(milliseconds: 850),
        builder: (_, t, __) => CustomPaint(painter: _Impulso(t, evento, GraficaVfx.particelle(q), temperatura, percentuale), size: Size.infinite),
      ))),
  );
}
class _Impulso extends CustomPainter {
  final double t;
  final EventoVfx e;
  final int n;
  final Color temperatura;
  final double percentuale;
  _Impulso(this.t, this.e, this.n, this.temperatura, this.percentuale);
  @override
  void paint(Canvas canvas, Size size) {
    if (t >= 1 || size.isEmpty) return;
    final col = switch (e) {
      EventoVfx.indizio => const Color(0xFF81E9FF), EventoVfx.freddo => const Color(0xFF859ACD),
      EventoVfx.vicino => temperatura, EventoVfx.soluzione => const Color(0xFF66E9AE),
      EventoVfx.perfetto => const Color(0xFFFFDA82),
    };
    final c = size.center(Offset.zero);
    final r = size.shortestSide * .48;
    final u = Curves.easeOutCubic.transform(t);
    final p = Paint()..color = col.withValues(alpha: (1-t) * .8)..style = PaintingStyle.stroke..strokeWidth = 1.5;
    canvas.drawCircle(c, r * (.58 + u * .36), p);
    if (e == EventoVfx.soluzione || e == EventoVfx.perfetto) canvas.drawCircle(c, r * (.42 + u * .5), p);
    final vittoria = e == EventoVfx.soluzione || e == EventoVfx.perfetto;
    final record = e == EventoVfx.vicino;
    final calore = (percentuale / 100).clamp(0.0, 1.0).toDouble();
    // Un secondo battito solo sul nuovo record caldo o sulla soluzione.
    // L'onda rimane sul bordo, senza attraversare il numero al centro.
    if ((vittoria || (record && calore >= .75)) && t > .28) {
      final onda = (t - .28) / .72;
      final luce = math.sin(onda * math.pi) * .75;
      canvas.drawCircle(c, r * (.82 + .19 * onda), Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = (vittoria ? const Color(0xFFFFDA82) : col).withValues(alpha: luce));
    }
    final count = e == EventoVfx.freddo ? 8 : record ? (n * (.35 + .65 * calore)).round() : n;
    final random = math.Random(140 + e.index);
    for (var i = 0; i < count; i++) {
      final angle = random.nextDouble() * math.pi * 2;
      final d = e == EventoVfx.indizio ? r * (1 - .5 * u) : r * (.66 + .33 * u);
      final q = c + Offset.fromDirection(angle, d * (.75 + random.nextDouble() * .25));
      final tail = q - Offset.fromDirection(angle, 2 + (record ? 4 + 8 * calore : 8) * (1-t));
      canvas.drawLine(tail, q, p);
      p.style = PaintingStyle.fill;
      canvas.drawCircle(q, 1.2, p);
      p.style = PaintingStyle.stroke;
    }
  }
  @override
  bool shouldRepaint(covariant _Impulso o) => o.t != t || o.e != e || o.n != n ||
      o.temperatura != temperatura || o.percentuale != percentuale;
}
