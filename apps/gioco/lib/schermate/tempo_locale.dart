import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Una scadenza reale per i turni locali. In pausa nessun timer, suono o
/// cambio di turno. Al rientro si recupera solo lo stato attuale. Se la
/// scadenza è segreta basta un'unica sveglia, senza anticipi o vibrazioni.
class TempoLocale with WidgetsBindingObserver {
  TempoLocale(int secondi, this.aggiorna,
      {this.segreto = false, DateTime Function()? ora})
      : assert(secondi > 0),
        _restano = secondi,
        _ora = ora ?? DateTime.now {
    _fine = _ora().add(Duration(seconds: secondi));
    WidgetsBinding.instance.addObserver(this);
    final stato = WidgetsBinding.instance.lifecycleState;
    if (stato == null || stato == AppLifecycleState.resumed) _programma();
  }

  final void Function(int restano) aggiorna;
  final bool segreto;
  final DateTime Function() _ora;
  late final DateTime _fine;
  int _restano;
  Timer? _timer;
  bool _chiuso = false;

  void _programma() {
    final ms =
        _fine.difference(_ora()).inMilliseconds.clamp(0, _restano * 1000);
    final attesa = segreto ? ms : math.max(0, ms - (_restano - 1) * 1000);
    _timer = Timer(Duration(milliseconds: attesa), () {
      _timer = null;
      _allinea(segreto ? 0 : _restano - 1);
    });
  }

  void _allinea(int massimo) {
    final ms = _fine.difference(_ora()).inMilliseconds;
    final nuova = (ms / 1000).ceil().clamp(0, massimo);
    final cambiata = nuova != _restano;
    _restano = nuova;
    if (nuova == 0) {
      dispose();
    } else {
      _programma();
    }
    if (cambiata && (!segreto || nuova == 0)) aggiorna(nuova);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_chiuso) return;
    if (state != AppLifecycleState.resumed) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null) {
      _allinea(_restano);
    }
  }

  void dispose() {
    if (_chiuso) return;
    _chiuso = true;
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _timer = null;
  }
}
