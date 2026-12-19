import 'package:affinity/servizi/effetti.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  test('Due tracce attive non richiedono frame o letture periodiche', () async {
    final messenger = binding.defaultBinaryMessenger;
    const canale = 'xyz.luan/audioplayers';
    var letture = 0;
    for (final nome in ['$canale.global', '$canale.global/events']) {
      messenger.setMockMethodCallHandler(
          MethodChannel(nome), (_) async => null);
    }
    messenger.setMockMethodCallHandler(const MethodChannel(canale),
        (call) async {
      if (call.method == 'create') {
        final id = call.arguments['playerId'];
        messenger.setMockMethodCallHandler(
            MethodChannel('$canale/events/$id'), (_) async => null);
      } else if (call.method == 'getCurrentPosition') {
        letture++;
        return 420;
      }
      return null;
    });

    final lettori = [Effetti.creaLettore(), Effetti.creaLettore()];
    for (final p in lettori) {
      await p.resume();
      expect(p.state, PlayerState.playing);
    }
    for (var i = 0; i < 120; i++) {
      binding.handleBeginFrame(Duration(microseconds: i * 8333));
      binding.handleDrawFrame();
      await Future<void>.delayed(Duration.zero);
    }
    expect(letture, 0);
    expect(binding.transientCallbackCount, 0);
    for (final p in lettori) {
      expect(await p.getCurrentPosition(), const Duration(milliseconds: 420));
      await p.pause();
      await p.resume();
      await p.dispose();
    }
    expect(letture, 2);
    expect(binding.transientCallbackCount, 0);
  });

  test('Brano da tre minuti, nessun controllo al centro della traccia', () {
    const durata = Duration(minutes: 3);
    expect(Effetti.attesaCambioBrano(const Duration(seconds: 2), durata),
        const Duration(seconds: 172));
    expect(Effetti.attesaCambioBrano(const Duration(seconds: 174), durata),
        Duration.zero);
    expect(Effetti.attesaCambioBrano(const Duration(seconds: 180), durata),
        Duration.zero);
  });

  test('Durata sconosciuta o arrotondata non provoca un ciclo di letture', () {
    expect(Effetti.attesaCambioBrano(null, null), const Duration(seconds: 2));
    expect(Effetti.attesaCambioBrano(Duration.zero, Duration.zero),
        const Duration(seconds: 2));
    expect(
        Effetti.attesaCambioBrano(
            Duration.zero, const Duration(milliseconds: 6001)),
        const Duration(milliseconds: 200));
  });
}
