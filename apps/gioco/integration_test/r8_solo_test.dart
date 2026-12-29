// Installazione pulita, iPhone offline, prima di qualsiasi altra prova R8.
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/r8_locale.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Solo · due coppie nuove dalla tastiera entro 3000 ms', (tester) async {
    expect(R8Locale.attivo, isTrue);
    final gioco = await Gioco.carica();
    expect(gioco.account.registrato, isFalse);
    expect(gioco.linguaMotore, 'it');
    final enigma = gioco.catalogo.tutti.firstWhere((e) => e.id == 'gen-0081176623181d6a7881');
    await tester.pumpWidget(MaterialApp(home: SchermataPartita(
      gioco: gioco, enigma: enigma, modo: Modo.classic, percorsoSolo: true, classica: true,
    )));
    await tester.pump();
    for (final w in ['pianoforte', 'poltrona']) {
      // Gli stessi callback dei tasti e di Invia. Nessuna chiamata diretta al plugin.
      final tastiera = tester.widget<Tastiera>(find.byType(Tastiera));
      for (final lettera in w.split('')) {
        tastiera.onLettera(lettera);
      }
      await tester.pump();
      tastiera.onInvio();
      // Il tempo è misurato nella partita. Margine solo per il rendering del rapporto.
      await tester.pump(const Duration(milliseconds: 3500));
    }
    await tester.tap(find.byKey(const Key('r8-solo')));
    for (var i = 0; i < 25 && find.byKey(const Key('r8-report')).evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final text = tester.widget<SelectableText>(find.byKey(const Key('r8-report'))).data!;
    expect(text, contains('OK · native-ed · cold · 4 codifiche'), reason: text);
    expect(text, contains('OK · native-ed · warm · 2 codifiche'), reason: text);
    expect(text, isNot(contains('NO ·')), reason: text);
  });
}
