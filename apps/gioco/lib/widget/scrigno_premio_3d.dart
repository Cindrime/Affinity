import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/grafica_nuova.dart';
import '../servizi/qualita_vfx.dart';
import 'icona_ricompensa.dart';
import 'movimento.dart';
import 'scultura_3d.dart';

/// Lo scrigno si apre dopo l'accredito. Il coperchio appartiene al GLB.
/// In volo il premio è una miniatura. A fine corsa prende il posto dello
/// scrigno, così i due GLB non hanno mai bisogno di due visori insieme.
class ScrignoPremio3D extends StatelessWidget {
  final Bottino premio;
  final double lato;
  const ScrignoPremio3D({super.key, required this.premio, this.lato = 120});

  static const _aperto = 'assets/grafica/ricompense/scrigno_aperto.png';
  static final _condizioni = Listenable.merge([
    GraficaVfx.qualita,
    GraficaVfx.riserva,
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
                GraficaVfx.riserva.value ||
                GraficaVfx.protezione.value != null ||
                !AspettoRemoto.funzione('sculture_3d') ||
                !AspettoRemoto.funzione('collezione_3d') ||
                AspettoRemoto.immagine(_aperto) != null ||
                AspettoRemoto.immagine(percorsoRicompensa(Bottino.scrigno)) !=
                    null) {
              return alternativa;
            }
            return _Apertura(
                key: ValueKey(premio),
                premio: premio,
                lato: lato,
                alternativa: alternativa);
          },
        )),
      );
}

class _Apertura extends StatefulWidget {
  final Bottino premio;
  final double lato;
  final Widget alternativa;
  const _Apertura(
      {super.key,
      required this.premio,
      required this.lato,
      required this.alternativa});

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
    if (!mounted || !_volo.isDismissed) return;
    _volo.forward().then((_) {
      if (mounted) setState(() {});
    });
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
    final diametro = lato * .82;
    final illustrazione = Image.asset(percorso,
        width: diametro, height: diametro, fit: BoxFit.contain);
    Widget alone(Widget immagine) => DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            gradient:
                RadialGradient(colors: [Color(0x99FFC652), Color(0x00FFC652)]),
          ),
          child: immagine,
        );
    if (_volo.isCompleted) {
      return Center(
          child: alone(SizedBox.square(
        dimension: diametro,
        child: Scultura3D(
            percorso: percorso,
            stile: Stile3D.premio,
            priorita: 10,
            alternativa: illustrazione),
      )));
    }
    return Stack(fit: StackFit.expand, children: [
      Scultura3D(
        percorso: percorsoRicompensa(Bottino.scrigno),
        alternativa: widget.alternativa,
        stile: Stile3D.scrigno,
        priorita: 10,
        impulso: 1,
        onPronto: (pronto) {
          if (pronto) _apri();
        },
      ),
      AnimatedBuilder(
        animation: _volo,
        child: alone(Miniatura3D(
          lato: diametro,
          percorso: percorso,
          alternativa: illustrazione,
        )),
        builder: (_, immagine) {
          // Il coperchio ruota per 650 ms. Il premio oltrepassa il
          // bordo anteriore solo quando c'è abbastanza spazio.
          final t = const Interval(.34, .72, curve: Curves.easeOutCubic)
              .transform(_volo.value);
          if (t <= 0) return const SizedBox.shrink();
          final primoPiano = const Interval(.65, 1, curve: Curves.easeInOut)
              .transform(_volo.value);
          return Center(
            child: Transform.translate(
              offset:
                  Offset(-.09 * t, .095 - .28 * t) * (lato * (1 - primoPiano)),
              child: Transform.scale(
                scale: .42 * t + .58 * primoPiano,
                child: immagine,
              ),
            ),
          );
        },
      ),
    ]);
  }
}
