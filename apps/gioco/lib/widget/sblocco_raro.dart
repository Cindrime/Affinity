import 'dart:async' show Timer;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/premi.dart';
import '../servizi/effetti.dart';
import '../tema.dart';
import 'effetto_vittoria.dart';
import 'portale_premio.dart';
import 'scultura_3d.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/lingua.dart';
import '../servizi/ritmo.dart';

/// Pacchetto Studio 6: lo sblocco di un premio Epico o più raro si vede a schermo intero,
/// con raggi che girano, scintille del colore della rarità e il premio che entra in scena.
/// Si chiude toccando o da solo dopo qualche secondo.
Future<void> mostraSbloccoRaro(BuildContext context, PremioStudio x) async {
  final fermo = MediaQuery.disableAnimationsOf(context) ||
      MediaQuery.accessibleNavigationOf(context) || GraficaVfx.qualita.value == QualitaVfx.eco;
  if (ModalRoute.of(context)?.isCurrent == true) Effetti.suono('raro');
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: tr('Chiudi'),
    barrierColor: const Color(0xE6050611),
    transitionDuration: Duration(milliseconds: fermo ? 0 : 380),
    pageBuilder: (c, _, __) => ValueListenableBuilder<QualitaVfx>(
      valueListenable: GraficaVfx.qualita,
      builder: (context, q, _) => _Sblocco(x: x, fermo: q == QualitaVfx.eco ||
          MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context)),
    ),
    transitionBuilder: (_, a, __, figlio) => FadeTransition(opacity: a, child: figlio),
  );
}

String _intestazione(String r) => switch (r) {
      'Epica' => tr('SBLOCCO EPICO'),
      'Leggendaria' => tr('SBLOCCO LEGGENDARIO'),
      'Mitica' => tr('SBLOCCO MITICO'),
      'Infinity' => tr('SBLOCCO INFINITY'),
      _ => tr('NUOVO PREMIO'),
    };

class _Sblocco extends StatefulWidget {
  final PremioStudio x;
  final bool fermo;
  const _Sblocco({required this.x, required this.fermo});
  @override
  State<_Sblocco> createState() => _SbloccoState();
}

class _SbloccoState extends State<_Sblocco> {
  // batte col Ritmo comune (30 al secondo) invece che a ogni fotogramma dello schermo (fino a 120)
  late final CicloRitmo _a = CicloRitmo(6);

  Timer? _chiusura;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // L'auto-chiusura appartiene soltanto a questo dialogo. Non interrompe
    // VoiceOver, un altro pannello o il premio successivo.
    if (ModalRoute.isCurrentOf(context) != true || MediaQuery.accessibleNavigationOf(context)) {
      _chiusura?.cancel();
      _chiusura = null;
    } else {
      _chiusura ??= Timer(const Duration(milliseconds: 4200), _continua);
    }
  }

  void _continua() {
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _chiusura?.cancel();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final x = widget.x, col = x.colore;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _continua,
      child: Material(
        type: MaterialType.transparency,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: widget.fermo ? kAlwaysDismissedAnimation : _a,
            builder: (_, __) => RepaintBoundary(child: CustomPaint(size: Size.infinite, painter: _Raggi(col, widget.fermo ? 0 : _a.value))),
          ),
          if (!widget.fermo) Positioned.fill(child: EffettoVittoriaAnimato(
            colore: col, centroY: .46,
            motivo: switch (x.rarita) {'Epica' => 1, 'Leggendaria' => 2, 'Mitica' => 3, 'Infinity' => 4, _ => 0},
          )),
          if (!widget.fermo) Positioned.fill(child: PortalePremio(rarita: x.rarita, colore: col)),
          SafeArea(child: SingleChildScrollView(
            padding: const EdgeInsets.all(18),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(_intestazione(x.rarita), textAlign: TextAlign.center, style: TextStyle(color: col, letterSpacing: 4, fontSize: 14, fontWeight: FontWeight.w800)),
            const SizedBox(height: 18),
            TweenAnimationBuilder<double>(
              key: ValueKey(widget.fermo),
              tween: Tween(begin: widget.fermo ? 1 : .2, end: 1),
              duration: widget.fermo ? Duration.zero : const Duration(milliseconds: 680),
              curve: Curves.easeOutBack,
              builder: (_, s, figlio) => Transform.scale(scale: s, child: figlio),
              child: Container(
                decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: col.withValues(alpha: .55), blurRadius: 60, spreadRadius: 6)]),
                child: x.categoria == 'avatar'
                    ? ClipOval(child: Image.asset(x.immagine, width: 190, height: 190, fit: BoxFit.cover, excludeFromSemantics: true))
                    : SizedBox.square(
                        dimension: 220,
                        child: ExcludeSemantics(child: Scultura3D(
                          percorso: x.immagine, priorita: 10, stile: Stile3D.premio,
                          alternativa: Image.asset(x.immagine, width: 220, height: 220, excludeFromSemantics: true),
                        )),
                      ),
              ),
            ),
            const SizedBox(height: 18),
            Text(x.nome, textAlign: TextAlign.center, style: serif(28)),
            const SizedBox(height: 6),
            Text(x.come, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 14)),
            const SizedBox(height: 26),
            DecoratedBox(
              decoration: BoxDecoration(color: kInchiostro, borderRadius: BorderRadius.circular(26),
                border: Border.all(color: col.withValues(alpha: .6))),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text(tr('Tocca per continuare'), textAlign: TextAlign.center,
                  style: const TextStyle(color: kTesto, fontSize: 14, fontWeight: FontWeight.w600))),
            ),
          ]))),
        ]),
      ),
    );
  }
}

/// Raggi di luce che girano lentamente dietro al premio.
class _Raggi extends CustomPainter {
  final Color col;
  final double t;
  _Raggi(this.col, this.t);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero).translate(0, -30);
    final r = size.longestSide * .7;
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(t * math.pi * 2 / 3);
    final paint = Paint()
      ..shader = RadialGradient(colors: [col.withValues(alpha: .38), col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: Offset.zero, radius: r));
    const n = 14;
    for (var i = 0; i < n; i++) {
      final a = i * math.pi * 2 / n;
      final p = Path()
        ..moveTo(0, 0)
        ..lineTo(math.cos(a - .09) * r, math.sin(a - .09) * r)
        ..lineTo(math.cos(a + .09) * r, math.sin(a + .09) * r)
        ..close();
      canvas.drawPath(p, paint);
    }
    canvas.restore();
    canvas.drawCircle(c, 150, Paint()..shader = RadialGradient(colors: [col.withValues(alpha: .35), col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: 150)));
  }

  @override
  bool shouldRepaint(covariant _Raggi o) => o.t != t || o.col != col;
}
