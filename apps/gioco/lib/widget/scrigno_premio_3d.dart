import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/grafica_nuova.dart';
import '../servizi/qualita_vfx.dart';
import 'icona_ricompensa.dart';
import 'movimento.dart';
import 'scultura_3d.dart';

/// Lo scrigno si apre dopo l'accredito. Il coperchio appartiene al GLB.
/// Per l'oggetto che sale dal fondo basta una miniatura dello stesso premio,
/// così non servono due contesti grafici per una sola scena.
class ScrignoPremio3D extends StatelessWidget {
  final Bottino premio;
  final double lato;
  const ScrignoPremio3D({super.key, required this.premio, this.lato = 120});

  static const _aperto = 'assets/grafica/ricompense/scrigno_aperto.png';
  static final _condizioni = Listenable.merge([
    GraficaVfx.qualita,
    GraficaVfx.protezione,
    AspettoRemoto.versione,
  ]);

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: lato,
        child: ExcludeSemantics(
            child: ListenableBuilder(
          listenable: _condizioni,
          builder: (context, _) {
            final alternativa = GraficaNuova.c(_aperto)
                ? Image.asset(_aperto, fit: BoxFit.contain)
                : const Center(
                    child: Text('🧰', style: TextStyle(fontSize: 56)));
            if (movimentoRidotto(context) ||
                GraficaVfx.protezione.value != null ||
                !AspettoRemoto.funzione('sculture_3d') ||
                !AspettoRemoto.funzione('collezione_3d') ||
                AspettoRemoto.immagine(_aperto) != null ||
                AspettoRemoto.immagine(percorsoRicompensa(Bottino.scrigno)) !=
                    null) {
              return alternativa;
            }
            return _Apertura(
                premio: premio, lato: lato, alternativa: alternativa);
          },
        )),
      );
}

class _Apertura extends StatefulWidget {
  final Bottino premio;
  final double lato;
  final Widget alternativa;
  const _Apertura(
      {required this.premio, required this.lato, required this.alternativa});

  @override
  State<_Apertura> createState() => _AperturaState();
}

class _AperturaState extends State<_Apertura>
    with SingleTickerProviderStateMixin {
  late final _volo = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1180),
  );

  void _apri() {
    if (mounted) _volo.forward(from: 0);
  }

  @override
  void dispose() {
    _volo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final percorso = percorsoRicompensa(widget.premio);
    final lato = widget.lato;
    return Stack(fit: StackFit.expand, children: [
      Scultura3D(
        percorso: percorsoRicompensa(Bottino.scrigno),
        alternativa: widget.alternativa,
        stile: Stile3D.scrigno,
        priorita: 10,
        impulso: 1,
        onPronto: _apri,
      ),
      AnimatedBuilder(
        animation: _volo,
        child: Miniatura3D(
          lato: lato * .32,
          percorso: percorso,
          alternativa:
              Image.asset(percorso, width: lato * .32, height: lato * .32),
        ),
        builder: (_, immagine) {
          // Il coperchio ruota per 650 ms. Il premio oltrepassa il
          // bordo anteriore solo quando c'è abbastanza spazio.
          final t = const Interval(.34, 1, curve: Curves.easeOutCubic)
              .transform(_volo.value);
          if (t <= 0) return const SizedBox.shrink();
          return Center(
            child: Transform.translate(
              offset: Offset(-.09 * lato * t, (.095 - .28 * t) * lato),
              child: Transform.scale(
                scale: t * (1 + .68 * (1 - t)),
                child: DecoratedBox(
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: Color(0x99FFC652), blurRadius: 13)
                    ],
                  ),
                  child: immagine,
                ),
              ),
            ),
          );
        },
      ),
    ]);
  }
}
