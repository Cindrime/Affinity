import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Cento sospensioni senza duplicare orologi o richieste',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    Ritmo.avvia();
    Ritmo.tocco();
    final animazione = CicloRitmo(1);
    var letture = 0, battiti = 0;
    final richieste =
        CicloMultiplayer(const Duration(seconds: 2), (_) => letture++);
    animazione.addListener(() => battiti++);
    Ritmo.registraVideo();
    try {
      for (var i = 0; i < 100; i++) {
        transizione(AppLifecycleState.inactive);
        transizione(AppLifecycleState.paused);
        final pausa = battiti;
        await t.pump(const Duration(minutes: 1));
        expect(battiti, pausa);
        expect(letture, 2 * i);
        GraficaVfx.simula(calore: i % 4, risparmio: i % 5 == 0);
        transizione(AppLifecycleState.resumed);
        expect(letture, 2 * i + 1);
        expect(Ritmo.sveglio.value, i % 4 == 0 && i % 5 != 0);
        await t.pump(const Duration(milliseconds: 200));
        if (!Ritmo.sveglio.value) expect(battiti, pausa);
        GraficaVfx.simula();
        Ritmo.tocco();
        final ripresa = battiti;
        await t.pump(const Duration(seconds: 2));
        expect(battiti - ripresa, 40);
        expect(letture, 2 * i + 2);
      }
    } finally {
      richieste.cancel();
      animazione.dispose();
      Ritmo.rimuoviVideo();
      GraficaVfx.simula();
      transizione(AppLifecycleState.resumed);
    }
    final fine = battiti;
    await t.pump(const Duration(minutes: 2));
    expect(letture, 200);
    expect(battiti, fine);
  });
}
