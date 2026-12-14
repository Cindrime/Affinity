import 'dart:async';
import 'package:flutter/material.dart';
import '../servizi/indirizzo_server.dart';
import '../tema.dart';

/// Lascia interattiva la schermata, anche se la scrittura è stata rifiutata.
class AvvisoSolaLettura extends StatefulWidget {
  const AvvisoSolaLettura({super.key});
  @override
  State<AvvisoSolaLettura> createState() => _StatoAvviso();
}

class _StatoAvviso extends State<AvvisoSolaLettura> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    avvisoSolaLettura.addListener(_aggiorna);
    _programma();
  }

  void _aggiorna() => setState(_programma);
  void _programma() {
    _timer?.cancel();
    if (avvisoSolaLettura.value != null) {
      _timer = Timer(
          const Duration(seconds: 5), () => avvisoSolaLettura.value = null);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    avvisoSolaLettura.removeListener(_aggiorna);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final testo = avvisoSolaLettura.value;
    if (testo == null) return const SizedBox.shrink();
    return IgnorePointer(
        child: SafeArea(
            child: Align(
                alignment: Alignment.topCenter,
                child: Semantics(
                    liveRegion: true,
                    child: Material(
                        color: const Color(0xFF1C1838),
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Text(testo,
                                textAlign: TextAlign.center,
                                style:
                                    const TextStyle(color: kOroChiaro))))))));
  }
}
