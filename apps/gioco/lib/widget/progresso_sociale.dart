import 'package:flutter/widgets.dart';

/// Usato nei pannelli del Club e del profilo. La quota e la lettura vocale
/// riflettono subito i dati reali, anche durante l'ingresso della luce.
class ProgressoSociale extends StatelessWidget {
  final double valore;
  final double altezza;
  final Color colore;
  final Color fondo;
  final String? etichetta;

  const ProgressoSociale({
    super.key,
    required this.valore,
    required this.altezza,
    required this.colore,
    this.fondo = const Color(0xFF2A2350),
    this.etichetta,
  });

  @override
  Widget build(BuildContext context) {
    final quota = valore.isFinite ? valore.clamp(0.0, 1.0) : 0.0;
    final fermo = MediaQuery.disableAnimationsOf(context) ||
        !TickerMode.valuesOf(context).enabled;
    return Semantics(
      label: etichetta,
      value: '${(quota * 100).round()}%',
      child: SizedBox(
        height: altezza,
        child: DecoratedBox(
          decoration: BoxDecoration(
              color: fondo, borderRadius: BorderRadius.circular(99)),
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: fermo ? quota : 0.0, end: quota),
            curve: Curves.easeOutCubic,
            duration: fermo ? Duration.zero : const Duration(milliseconds: 540),
            builder: (_, v, child) => FractionallySizedBox(
              widthFactor: v,
              alignment: AlignmentDirectional.centerStart,
              child: child,
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    colore.withValues(alpha: .6),
                    colore,
                    Color.lerp(colore, const Color(0xFFFFFFFF), .65)!
                  ],
                  stops: const [0, .89, 1],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
