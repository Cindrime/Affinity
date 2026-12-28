import 'dart:io';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets(
      'Due ore virtuali, aperture e chiusure consecutive senza ticker residui',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t);
    final enigmi = g.catalogo.liberi
        .where((e) => RegExp(r'^[a-z]{3,15}$').hasMatch(e.parola))
        .take(120)
        .toList();
    expect(enigmi, isNotEmpty);
    final cache = PaintingBinding.instance.imageCache;
    final tempi = <int>[];
    final schermate = <WeakReference<State>>[];
    var esiti = 0, risolte = 0;
    for (var i = 0; i < 120; i++) {
      final e = enigmi[i % enigmi.length];
      final inizio = Stopwatch()..start();
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity,
          home: SchermataPartita(
              gioco: g,
              enigma: e,
              modo: Modo.classic,
              classica: true,
              allenamentoOffline: true,
              onFine: (p) {
                if (p.risolta) risolte++;
                esiti++;
              })));
      await t.pump();
      tempi.add(inizio.elapsedMilliseconds);
      schermate.add(WeakReference(t.state(find.byType(SchermataPartita))));
      Future<void> scrivi(String testo) async {
        final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
        for (final c in testo.split('')) {
          tastiera.onLettera(c);
        }
        await t.pump();
        tastiera.onInvio();
        await t.pump();
      }

      await t.pump(const Duration(seconds: 15));
      await scrivi(e.parola == 'candela' ? 'tavolo' : 'candela');
      await t.pump(const Duration(seconds: 30));
      if (esiti == i) await scrivi(e.parola);
      expect(esiti, i + 1);
      expect(risolte, i + 1);
      await t.pump(const Duration(seconds: 5));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 10));
      await t.pump();
      // Consenti al decoder immagini e alle future native di completarsi
      // anche mentre il tempo dei timer di gioco è accelerato.
      await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)));
      await t.pump();
      expect(t.takeException(), isNull);
      expect(t.binding.transientCallbackCount, 0);
      if (const {30, 60, 120}.contains(i + 1)) {
        tempi.sort();
        debugPrint(
            'SESSIONE ${i + 1} min virtuali, RSS processo ${ProcessInfo.currentRss ~/ 1048576} MiB, cache ${cache.currentSizeBytes ~/ 1024} KiB, stati vivi ${schermate.where((s) => s.target != null).length}, in attesa ${cache.pendingImageCount}, immagini attive ${cache.liveImageCount}, apertura mediana ${tempi[tempi.length ~/ 2]} ms, ticker ${t.binding.transientCallbackCount}');
        expect(
            cache.currentSizeBytes, lessThanOrEqualTo(cache.maximumSizeBytes));
        tempi.clear();
      }
    }
    expect(esiti, 120);
  }, timeout: const Timeout(Duration(minutes: 8)));
}
