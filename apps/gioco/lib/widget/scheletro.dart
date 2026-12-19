import 'package:flutter/widgets.dart';
import '../tema.dart' show kOro, kCiano, kPannello, kInchiostro;
import '../servizi/ritmo.dart';
import '../servizi/lingua.dart';
import '../servizi/qualita_vfx.dart';

/// Per liste in attesa di dati. Un solo annuncio e un solo ciclo per lista.
class Scheletro extends StatelessWidget {
  final String? descrizione;
  final int? _righe;
  const Scheletro({super.key, this.descrizione}) : _righe = null;

  /// Dentro una lista già scorrevole, senza un secondo viewport.
  const Scheletro.inLinea({super.key, this.descrizione, required int righe})
      : assert(righe > 0),
        _righe = righe;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        label: descrizione ?? tr('Caricamento…'),
        excludeSemantics: true,
        child: ValueListenableBuilder(
          valueListenable: GraficaVfx.qualita,
          child: _righe != null
              ? Column(mainAxisSize: MainAxisSize.min, children: [
                  for (var i = 0; i < _righe!; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    _riga(i),
                  ],
                ])
              : ListView.separated(
                  primary: false,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: 6,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) => _riga(i),
                ),
          builder: (context, qualita, lista) {
            if (MediaQuery.disableAnimationsOf(context) ||
                MediaQuery.accessibleNavigationOf(context) ||
                MediaQuery.highContrastOf(context) ||
                qualita == QualitaVfx.eco) {
              return lista!;
            }
            return _Respiro(child: lista!);
          },
        ),
      );

  Widget _riga(int i) => Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [kPannello, kInchiostro]),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: const Color(0x44ACC2E0)),
        ),
        child: Row(children: [
          DecoratedBox(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: kOro.withValues(alpha: .42)),
              gradient: const RadialGradient(
                  colors: [Color(0x3768D5FF), Color(0x144469B5)]),
            ),
            child: const SizedBox.square(dimension: 34),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                _barra(i.isEven ? .65 : .8, 10, const Color(0x66D5E4FF)),
                const SizedBox(height: 8),
                _barra(.45, 7, kCiano.withValues(alpha: .26)),
              ])),
        ]),
      );

  Widget _barra(double quota, double altezza, Color colore) =>
      FractionallySizedBox(
        widthFactor: quota,
        child: Container(
            height: altezza,
            decoration: BoxDecoration(
                color: colore, borderRadius: BorderRadius.circular(6))),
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
  Widget build(BuildContext context) =>
      FadeTransition(opacity: _luce, child: widget.child);
}
