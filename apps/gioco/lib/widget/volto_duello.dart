import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/catalogo_3d.dart';
import '../servizi/qualita_vfx.dart';
import 'avatar.dart';
import 'movimento.dart';
import 'scultura_3d.dart';

/// Solo i ritratti noti al catalogo locale. Niente URL o nomi file dal rivale.
String? bustoDuello(Object? id) {
  if (id is! String ||
      !AspettoRemoto.funzione('gesti_ritratto') ||
      !AspettoRemoto.funzione('collezione_3d') ||
      !AspettoRemoto.funzione('sculture_3d')) return null;
  final volto = Ritratto.tutti.where((r) => r.id == id).firstOrNull;
  if (volto == null || modelloPerImmagine(volto.immagine) == null) return null;
  return volto.immagine;
}

/// Le due corsie restano miniature. Il solo visore in partita è quello dell'orbe.
/// L'accento segue il primo superamento di una soglia, non il polling.
class VoltoCorsia extends StatelessWidget {
  final String percorso;
  final double record;
  const VoltoCorsia({super.key, required this.percorso, required this.record});
  static int fascia(double x) => x >= 95
      ? 3
      : x >= 80
          ? 2
          : x >= 50
              ? 1
              : 0;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: GraficaVfx.qualita,
        builder: (context, _, child) {
          final fermo = movimentoRidotto(context) || GraficaVfx.riserva.value;
          final n = fascia(record);
          return TweenAnimationBuilder<double>(
            key: ValueKey((percorso, n)),
            duration: fermo ? Duration.zero : const Duration(milliseconds: 540),
            tween: Tween(begin: fermo ? 1 : .86, end: 1),
            curve: n > 0 ? Curves.elasticOut : Curves.easeOutCubic,
            builder: (_, v, w) => Transform.scale(scale: v, child: w),
            child: child,
          );
        },
        child: ClipOval(
            child: Miniatura3D(
                percorso: percorso,
                lato: 20,
                cacheWidth: 80,
                alternativa: Image.asset(percorso,
                    width: 20, height: 20, cacheWidth: 80))),
      );
}

Widget? voltoInScena(String id, Reazione3D gesto, double lato) {
  final percorso = bustoDuello(id);
  if (percorso == null) return null;
  return SizedBox.square(
      dimension: lato,
      child: ClipOval(
          child: Scultura3D(
              percorso: percorso,
              stile: Stile3D.ritratto,
              reazione: gesto,
              alternativa:
                  Image.asset(percorso, cacheWidth: 144, fit: BoxFit.cover))));
}
