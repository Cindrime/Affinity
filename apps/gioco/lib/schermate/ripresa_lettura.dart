import 'dart:async';
import 'package:flutter/widgets.dart';
import '../servizi/lingua.dart';

/// Solo letture idempotenti. Nessuna ripetizione di regali o altre scritture.
mixin RipresaLettura<T extends StatefulWidget> on State<T> {
  Timer? _timer;
  bool _occupato = false;
  int _secondi = 5;

  Future<void> leggi(Future<String?> Function() richiesta) async {
    if (_occupato || !mounted) return;
    _timer?.cancel();
    _occupato = true;
    try {
      final errore = await richiesta();
      if (!mounted) return;
      final rete = tr('Nessuna connessione con il server. Riprova tra poco.');
      if (errore == rete || (errore?.startsWith('$rete\n[') == true &&
          !errore!.startsWith('$rete\n[HTTP '))) {
        _programma(richiesta);
      } else {
        _secondi = 5;
      }
    } finally {
      _occupato = false;
    }
  }

  void _programma(Future<String?> Function() richiesta) {
    _timer = Timer(Duration(seconds: _secondi), () {
      if (!mounted) return;
      final stato = WidgetsBinding.instance.lifecycleState;
      if ((stato != null && stato != AppLifecycleState.resumed) ||
          ModalRoute.isCurrentOf(context) == false) {
        _programma(richiesta);
        return;
      }
      if (_secondi < 40) _secondi *= 2;
      leggi(richiesta);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
