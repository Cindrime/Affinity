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
  Duration get transitionDuration => const Duration(milliseconds: 260);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 210);

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondaryAnimation, Widget child) {
    if (movimentoRidotto(context)) return child;
    if (route.settings case IngressoOrbe origine) {
      final curva = animation.drive(CurveTween(curve: Curves.easeOutCubic));
      return FadeTransition(
        opacity: animation.drive(CurveTween(curve: const Interval(0, .68, curve: Curves.easeOut))),
        child: ClipPath(
          clipper: _AperturaOrbe(origine, curva),
          child: ScaleTransition(
            alignment: origine.centro,
            scale: curva.drive(Tween(begin: .91, end: 1.0)),
            child: child,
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
}

class _AperturaOrbe extends CustomClipper<Path> {
  final IngressoOrbe origine;
  final Animation<double> fase;
  _AperturaOrbe(this.origine, this.fase) : super(reclip: fase);

  @override
  Path getClip(Size size) {
    if (fase.value == 1) return Path()..addRect(Offset.zero & size);
    final centro = origine.centro.alongSize(size);
    final dx = math.max(centro.dx, size.width - centro.dx);
    final dy = math.max(centro.dy, size.height - centro.dy);
    final fine = math.sqrt(dx * dx + dy * dy) + 1;
    final r = origine.raggio * size.shortestSide;
    return Path()..addOval(Rect.fromCircle(
      center: centro, radius: r + (fine - r) * fase.value,
    ));
  }

  @override
  bool shouldReclip(_AperturaOrbe old) => origine != old.origine || fase != old.fase;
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
