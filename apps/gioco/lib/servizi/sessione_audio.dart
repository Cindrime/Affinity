import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// La visibilità dell'app e la disponibilità dell'uscita audio sono indipendenti.
/// Il distacco delle cuffie prevale anche se iOS poi concede la ripresa.
class SessioneAudio extends ChangeNotifier {
  static const canale = MethodChannel('allusive/sessione_audio');
  bool _davanti = true, _interrotta = false, _manuale = false, _rientro = false;
  bool get disponibile => _davanti && !_interrotta && !_manuale;
  bool get ripresaManuale => _davanti && (_interrotta ? _rientro : _manuale);

  void osservaIOS() {
    canale.setMethodCallHandler((evento) async {
      switch (evento.method) {
        case 'scollegata':
          _manuale = true;
        case 'iniziata':
          _rientro = false;
          _interrotta = true;
        case 'terminata':
          _interrotta = false;
          if (evento.arguments != true) _manuale = true;
        default:
          return;
      }
      notifyListeners();
    });
  }

  void primoPiano(bool attivo) {
    if (_davanti == attivo) return;
    _davanti = attivo;
    if (attivo && _interrotta) {
      // iOS può sospendere il processo durante una chiamata senza inviare
      // l'evento finale. In assenza di consenso non usare l'altoparlante.
      _rientro = true;
    }
    notifyListeners();
  }

  void riprendi() {
    if (!ripresaManuale) return;
    _interrotta = false;
    _manuale = false;
    notifyListeners();
  }
}

/// Fattore indipendente dal mix della partita e dalla dissolvenza tra brani.
/// Una vecchia notifica di fine non deve alzare il volume sulla frase nuova.
class DissolvenzaVoce {
  DissolvenzaVoce(this.aggiorna);
  final VoidCallback aggiorna;
  Timer? _timer;
  Object? _proprietario;
  double _livello = 1;
  double get livello => _livello;

  void inizia(Object chi, {required bool sfuma}) {
    _proprietario = chi;
    _portaA(.24, passi: sfuma ? 5 : 0);
  }

  void termina(Object chi, {required bool sfuma}) {
    if (_proprietario != chi) return;
    _proprietario = null;
    _portaA(1, passi: sfuma ? 14 : 0);
  }

  void annulla() {
    _timer?.cancel();
    _proprietario = null;
    _livello = 1;
  }

  void _portaA(double obiettivo, {required int passi}) {
    _timer?.cancel();
    final prima = _livello;
    if (prima == obiettivo) return;
    if (passi == 0) {
      _livello = obiettivo;
      return;
    }
    _timer = Timer.periodic(const Duration(milliseconds: 25), (timer) {
      final x = (timer.tick / passi).clamp(0.0, 1.0);
      if (x == 1) timer.cancel();
      _livello = x == 1
          ? obiettivo
          : prima + (obiettivo - prima) * x * x * (3 - 2 * x);
      aggiorna();
    });
  }
}
