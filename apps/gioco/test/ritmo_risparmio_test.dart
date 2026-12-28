import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Il timer comune salta solo i battiti inutilizzati da tutti',
      (t) async {
    final stato = t.binding.handleAppLifecycleStateChanged;
    stato(AppLifecycleState.resumed);
    Ritmo.configura(fps: 20, riposoSecondi: 10);
    Ritmo.tocco();
    final a = CicloRitmo(40, fpsMassimi: 10);
    final b = CicloRitmo(60, fpsMassimi: 5);
    void libero() {}
    addTearDown(() {
      a.dispose();
      b.dispose();
      Ritmo.togli(libero);
      GraficaVfx.simula();
      stato(AppLifecycleState.resumed);
    });
    a.addListener(() {});
    b.addListener(() {});
    expect(Ritmo.battitiAlSecondo, 10);
    expect(Ritmo.fps, 20);
    Ritmo.aggiungi(libero);
    expect(Ritmo.battitiAlSecondo, 20);
    Ritmo.togli(libero);
    b.fpsMassimi = 7; // Passi di due e tre battiti, non combinabili.
    expect(Ritmo.battitiAlSecondo, 20);
    b.fpsMassimi = 5;
    a.stop();
    expect(Ritmo.battitiAlSecondo, 5);
    a.repeat();
    stato(AppLifecycleState.paused);
    expect(Ritmo.battitiAlSecondo, 0);
    stato(AppLifecycleState.resumed);
    expect(Ritmo.battitiAlSecondo, 10);
    GraficaVfx.simula(calore: 2);
    expect(Ritmo.battitiAlSecondo, 0);
    GraficaVfx.simula();
    expect(Ritmo.battitiAlSecondo, 10);
    a.dispose();
    b.dispose();
    expect(Ritmo.battitiAlSecondo, 0);
  });

  testWidgets('Una callback può sostituirsi mentre il timer sta notificando',
      (t) async {
    var chiamate = 0;
    final ciclo = CicloRitmo(3);
    addTearDown(ciclo.dispose);
    void prima() {
      ciclo.removeListener(prima);
      ciclo.addListener(() => chiamate++);
    }

    ciclo.addListener(prima);
    await t.pump(const Duration(milliseconds: 50));
    expect(chiamate, 0);
    await t.pump(const Duration(milliseconds: 100));
    expect(chiamate, 2);
  });
}
