import 'package:affinity/servizi/regia_surrexi.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Le battute recenti non si ripetono se cambiano solo parole e percentuali', () {
    final regia = RegiaSurrexi();
    regia.ricorda('Prova «mare», sei al 93,58%!');
    expect(regia.nuova('Prova «sole», sei al 12%.'), isFalse);
    expect(regia.nuova('Ripensa al primo indizio.'), isTrue);
    expect(RegiaSurrexi().nuova('Prova «sole», sei al 12%.'), isTrue);
    expect(RegiaSurrexi.letturaMs('Ok'), 3200);
    expect(RegiaSurrexi.letturaMs('Lungo ' * 60), 8500);
  });

  testWidgets('Un cambio di app interrompe il cancella tenuto premuto', (t) async {
    var cancellazioni = 0;
    await t.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(
      body: Tastiera(onLettera: (_) {}, onInvio: () {},
        onCancella: () => cancellazioni++),
    )));
    final dito = await t.startGesture(t.getCenter(find.bySemanticsLabel('Cancella')));
    await t.pump(const Duration(milliseconds: 600));
    expect(cancellazioni, greaterThan(1));
    final prima = cancellazioni;
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await t.pump(const Duration(seconds: 1));
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump(const Duration(seconds: 1));
    await dito.up();
    expect(cancellazioni, prima);
  });

  testWidgets('Mille pressioni su dieci aperture, senza doppi invii o tasti fantasma', (t) async {
    var lettere = 0, invii = 0, cancellazioni = 0;
    for (var sessione = 1; sessione <= 10; sessione++) {
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(
        body: Tastiera(onLettera: (_) => lettere++, onInvio: () => invii++,
            onCancella: () => cancellazioni++),
      )));
      final posizioni = [
        t.getCenter(find.text('a')),
        t.getCenter(find.text('b')),
        t.getCenter(find.bySemanticsLabel('Cancella')),
        t.getCenter(find.text('Invia')),
      ];
      for (var i = 0; i < 25; i++) {
        for (final punto in posizioni) {
          await t.tapAt(punto);
          await t.pump(const Duration(milliseconds: 50));
        }
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.tapAt(posizioni.last);
      await t.pump(const Duration(milliseconds: 200));
      expect(lettere, 50 * sessione);
      expect(invii, 25 * sessione);
      expect(cancellazioni, 25 * sessione);
    }
  });
}
