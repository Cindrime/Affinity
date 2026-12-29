import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/animation.dart';
import 'effetti.dart';

/// La traccia segue la posizione della scena anche dopo il ritorno in primo piano.
class SonoroSblocco {
  final AnimationController tempo;
  final String asset;
  AudioPlayer? _audio;
  bool _pronto = false, _inPrimoPiano = true, _avviato = false;
  SonoroSblocco(this.tempo, this.asset);

  Future<void> avvia() async {
    if (_avviato) return;
    _avviato = true;
    unawaited(Effetti.primoPianoSblocco(true));
    if (!Effetti.suoni || (!kIsWeb && Platform.environment.containsKey('FLUTTER_TEST'))) return;
    Effetti.sessione.addListener(_cambiaUscita);
    final audio = _audio = Effetti.creaLettore();
    try {
      await audio.setSource(AssetSource('suoni/$asset'));
      if (audio != _audio) return;
      _pronto = true;
      await _allinea();
    } catch (_) {
      // La scena prosegue anche se il dispositivo non ha un'uscita audio.
    }
  }

  void _cambiaUscita() => unawaited(_allinea());

  void primoPiano(bool attivo) {
    _inPrimoPiano = attivo;
    unawaited(_allinea());
  }

  Future<void> _allinea() async {
    final audio = _audio;
    if (audio == null || !_pronto) return;
    try {
      if (!Effetti.sessione.disponibile || !_inPrimoPiano || tempo.isCompleted) {
        await audio.pause();
        return;
      }
      await audio.seek(tempo.duration! * tempo.value);
      if (audio == _audio && Effetti.sessione.disponibile && _inPrimoPiano && !tempo.isCompleted) await audio.resume();
    } catch (_) { /* Lo sblocco prosegue in silenzio se il lettore non è pronto. */ }
  }

  void termina() {
    if (!_avviato) return;
    _avviato = false;
    Effetti.sessione.removeListener(_cambiaUscita);
    final audio = _audio;
    _audio = null;
    _pronto = false;
    if (audio != null) unawaited(audio.dispose());
    unawaited(Effetti.primoPianoSblocco(false));
  }
}
