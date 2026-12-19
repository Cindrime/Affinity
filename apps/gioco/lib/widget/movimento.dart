import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/qualita_vfx.dart';

bool movimentoRidotto(BuildContext context) =>
    GraficaVfx.qualita.value == QualitaVfx.eco ||
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.accessibleNavigationOf(context);

/// L'ingresso segue l'animazione della rotta anche se il giocatore torna
/// indietro a metà. Il contenuto rimane stabile durante il passaggio.
class TransizioneScena extends PageTransitionsBuilder {
  const TransizioneScena();

  @override
  Duration get transitionDuration => const Duration(milliseconds: 320);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (movimentoRidotto(context)) return child;
    if (route.settings case IngressoOrbe origine) {
      final curva = animation.drive(CurveTween(curve: Curves.easeInOutCubic));
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, .68, curve: Curves.easeOut))),
        child: CustomPaint(
          foregroundPainter: _PassaggioOrbe(origine, curva),
          child: ClipPath(
            clipper: _AperturaOrbe(origine, curva),
            child: ScaleTransition(
              alignment: origine.centro,
              scale: curva.drive(Tween(begin: .91, end: 1.0)),
              child: child,
            ),
          ),
        ),
      );
    }
    final fase = animation.drive(CurveTween(curve: Curves.easeOutCubic));
    return FadeTransition(
      opacity: animation.drive(CurveTween(curve: const Interval(0, .84, curve: Curves.easeOut))),
      child: ScaleTransition(
        alignment: const Alignment(0, -.25),
        scale: fase.drive(Tween(begin: .982, end: 1.0)),
        child: child,
      ),
    );
  }
}

/// Geometria relativa all'area del navigatore, valida anche dopo una rotazione.
/// Solo la partita avviata direttamente dall'orbe usa questo passaggio.
class IngressoOrbe extends RouteSettings {
  final Alignment centro;
  final double raggio;
  const IngressoOrbe(this.centro, this.raggio);

  Rect cerchio(Size size, double t) {
    final c = centro.alongSize(size);
    final dx = math.max(c.dx, size.width - c.dx);
    final dy = math.max(c.dy, size.height - c.dy);
    final fine = math.sqrt(dx * dx + dy * dy) + 1;
    final r = raggio * size.shortestSide;
    return Rect.fromCircle(center: c, radius: r + (fine - r) * t);
  }
}

class _AperturaOrbe extends CustomClipper<Path> {
  final IngressoOrbe origine;
  final Animation<double> fase;
  _AperturaOrbe(this.origine, this.fase) : super(reclip: fase);

  @override
  Path getClip(Size size) {
    if (fase.value == 1) return Path()..addRect(Offset.zero & size);
    return Path()..addOval(origine.cerchio(size, fase.value));
  }

  @override
  bool shouldReclip(_AperturaOrbe old) => origine != old.origine || fase != old.fase;
}

/// La luce segue lo stesso bordo del ritaglio, anche tornando indietro.
/// Nessun controller dedicato e nessuna pittura dopo l'ingresso.
class _PassaggioOrbe extends CustomPainter {
  final IngressoOrbe origine;
  final Animation<double> fase;
  _PassaggioOrbe(this.origine, this.fase) : super(repaint: fase);

  @override
  void paint(Canvas canvas, Size size) {
    final t = fase.value;
    if (t <= 0 || t >= 1 || size.isEmpty) return;
    final bordo = origine.cerchio(size, t);
    final r = bordo.width / 2;
    final forza = 1 - t;
    final luce = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..shader = const SweepGradient(colors: [
        Color(0xFFFFEDB1), Color(0xAA80D9FF), Color(0xFFFFD798),
        Color(0xFFF9F2D5), Color(0xFFB2ADFF), Color(0xFFFFEDB1),
      ]).createShader(bordo);
    canvas.drawOval(bordo, luce);
    luce..shader = null..strokeWidth = 8..color = const Color(0xFFFFD18B).withValues(alpha: .13 * forza);
    canvas.drawOval(bordo, luce);
    luce..strokeCap = StrokeCap.round..strokeWidth = 1.4;
    for (var i = 0; i < 24; i++) {
      final asse = Offset.fromDirection(i * 2.39996);
      final punta = bordo.center + asse * (r - 3 - (i * 13 % 47));
      final lunghezza = (5 + i % 7) * (1 + t * 3);
      luce.color = (i.isEven ? const Color(0xFFFFE9AE) : const Color(0xFFACEAFF))
          .withValues(alpha: .75 * forza);
      canvas.drawLine(punta, punta - asse * lunghezza, luce);
    }
  }

  @override
  bool shouldRepaint(_PassaggioOrbe old) => old.fase != fase || old.origine != origine;
}

/// Scala solo la superficie disegnata, lasciando invariata la zona di tocco.
class SuperficieTattile extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;
  final Color? highlightColor, hoverColor, focusColor;
  const SuperficieTattile({super.key, required this.child, required this.onTap,
    required this.borderRadius, this.highlightColor, this.hoverColor, this.focusColor});

  @override
  State<SuperficieTattile> createState() => _StatoSuperficie();
}

class _StatoSuperficie extends State<SuperficieTattile> {
  bool _premuto = false;

  @override
  Widget build(BuildContext context) {
    final fermo = movimentoRidotto(context);
    final premuto = _premuto && widget.onTap != null && !fermo;
    return AnimatedScale(
      scale: premuto ? .976 : 1,
      curve: Curves.easeOutCubic,
      duration: fermo ? Duration.zero : Duration(milliseconds: premuto ? 65 : 155),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onHighlightChanged: (v) {
            if (mounted && v != _premuto) setState(() => _premuto = v);
          },
          borderRadius: widget.borderRadius,
          splashFactory: NoSplash.splashFactory,
          highlightColor: widget.highlightColor,
          hoverColor: widget.hoverColor,
          focusColor: widget.focusColor,
          onTap: widget.onTap,
          child: widget.child,
        ),
      ),
    );
  }
}
