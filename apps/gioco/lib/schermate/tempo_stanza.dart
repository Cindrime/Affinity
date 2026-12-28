import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';

/// Una sola cadenza per stanza. Il conto è indicativo e non può cambiare
/// turno, assegnare punti o rivelare un indizio in anticipo.
class TempoStanza extends ValueNotifier<int> with WidgetsBindingObserver {
  TempoStanza() : super(0) {
    WidgetsBinding.instance.addObserver(this);
  }

  Timer? _timer;
  DateTime? _scadenza;
  Object? _fase;

  bool get _inPrimoPiano {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null || s == AppLifecycleState.resumed;
  }

  /// Si aggiorna soltanto alle risposte accettate, mai a ogni ricostruzione
  /// del campo di testo. Un cambio di fase può riutilizzare lo stesso numero.
  void allinea(Map s) {
    final attesa = (s['attesa'] as num? ?? 0).toInt();
    final bluff = s['bluff'] as Map?;
    final scelta = bluff?['fase'] == 'scelta';
    final fase = (s['codice'], s['round'], s['enigma'], attesa > 0, scelta);
    final secondi = s['finito'] == true || (s['round'] as num? ?? -1) < 0
        ? 0
        : attesa > 0
            ? attesa
            : (((scelta ? bluff!['secondi'] : null) ?? s['resta']) as num? ?? 0)
                .toInt()
                .clamp(0, 3600);
    if (_fase == fase && value == secondi && _timer != null) return;
    _fase = fase;
    _scadenza = DateTime.now().add(Duration(seconds: secondi));
    _avvia(secondi);
  }

  void _avvia(int secondi) {
    _timer?.cancel();
    _timer = null;
    value = secondi;
    if (secondi == 0 || !_inPrimoPiano) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      // tick tiene conto anche degli intervalli saltati.
      value = math.max(0, secondi - t.tick);
      if (value == 0) {
        t.cancel();
        _timer = null;
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _timer?.cancel();
      _timer = null;
    } else if (_timer == null && value > 0 && _scadenza != null) {
      final ms = _scadenza!.difference(DateTime.now()).inMilliseconds;
      _avvia((ms / 1000).ceil().clamp(0, value));
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }
}
