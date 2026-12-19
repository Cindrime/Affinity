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
