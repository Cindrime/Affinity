import 'package:affinity/schermate/partita.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/orbi.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Lampo aggiorna solo il tempo e conclude una volta', (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final gioco = await preparaGioco(t);
    var esiti = 0;
    await t.pumpWidget(MaterialApp(
      theme: temaAffinity,
      home: SchermataPartita(
        gioco: gioco,
        enigma: gioco.catalogo.base.first,
        modo: Modo.classic,
        classica: true,
        allenamentoOffline: true,
        limite: const Duration(seconds: 61),
        onFine: (_) => esiti++,
      ),
    ));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('1:01'), findsOneWidget);
    final tastiera = find.byType(Tastiera);
    final orbe = find.byType(OrbAffinita);
    final tastiere = <Widget>{t.widget(tastiera)};
    final orbi = <Widget>{t.widget(orbe)};
    for (var i = 60; i > 0; i--) {
      await t.pump(const Duration(seconds: 1));
      expect(find.text('${i ~/ 60}:${(i % 60).toString().padLeft(2, '0')}'),
          findsOneWidget);
      tastiere.add(t.widget(tastiera));
      orbi.add(t.widget(orbe));
    }
    expect(esiti, 0);
    await t.pump(const Duration(seconds: 1));
    expect(find.text('0:00'), findsOneWidget);
    expect(esiti, 1);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
    expect(esiti, 1);
    expect([tastiere.length, orbi.length], [1, 1]);
  });
}
