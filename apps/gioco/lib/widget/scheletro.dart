import 'package:flutter/widgets.dart';
import '../servizi/ritmo.dart';
import '../servizi/lingua.dart';
import '../servizi/qualita_vfx.dart';

/// Per liste in attesa di dati. Un solo annuncio e un solo ciclo per lista.
class Scheletro extends StatelessWidget {
  const Scheletro({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    label: tr('Caricamento…'),
    excludeSemantics: true,
    child: ValueListenableBuilder(
      valueListenable: GraficaVfx.qualita,
      child: ListView.separated(
        primary: false,
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        itemCount: 6,
        separatorBuilder: (_, __) => const SizedBox(height: 16),
        itemBuilder: (_, i) => Row(children: [
          const DecoratedBox(
            decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0x42FFFFFF)),
            child: SizedBox.square(dimension: 44),
          ),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _barra(i.isEven ? .65 : .8),
            const SizedBox(height: 8),
            _barra(.45),
          ])),
        ]),
      ),
      builder: (context, qualita, lista) {
        if (MediaQuery.disableAnimationsOf(context) ||
            MediaQuery.accessibleNavigationOf(context) ||
            qualita == QualitaVfx.eco) {
          return lista!;
        }
        return _Respiro(child: lista!);
      },
    ),
  );

  Widget _barra(double quota) => FractionallySizedBox(
    widthFactor: quota,
    child: Container(height: 12, decoration: BoxDecoration(
      color: const Color(0x42FFFFFF), borderRadius: BorderRadius.circular(6))),
  );
}

class _Respiro extends StatefulWidget {
  final Widget child;
  const _Respiro({required this.child});

  @override
  State<_Respiro> createState() => _RespiroState();
}

class _RespiroState extends State<_Respiro> {
  // 15/12/2026 (telefono bollente): prima un AnimationController infinito, ridisegnato a ogni fotogramma
  // dello schermo (fino a 120 al secondo) per tutta l'attesa; ora batte col Ritmo comune, che rallenta,
  // si ferma dopo il riposo e in Eco
  late final ciclo = CicloRitmo(.95)..repeat(reverse: true);
  late final _luce = ciclo.drive(Tween<double>(begin: .55, end: 1));

  @override
  void dispose() {
    ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _luce, child: widget.child);
}
