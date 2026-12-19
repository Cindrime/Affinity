import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final size in const [Size(320, 568), Size(430, 932)]) {
    testWidgets('Esito $size: progressi visibili e una sola uscita', (t) async {
      t.view.physicalSize = size;
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final g = await preparaGioco(t);
      final e = g.catalogo.base.first;
      final p = Partita(e, g.sasd)..prova(e.parola);
      final nav = GlobalKey<NavigatorState>();
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        navigatorKey: nav,
        home: const SizedBox(),
      ));
      nav.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('Partita di prova')),
      ));
      await t.pumpAndSettle();
      final esito = mostraFineGioco(t.element(find.text('Partita di prova')),
          p, g, const Ricompensa(esperienza: 85));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final prossimo = find.widgetWithText(PulsanteOro, 'Prossimo enigma');
      for (final voce in ['Tentativi', 'Indizi usati', 'Punti esperienza', '+85']) {
        expect(t.getBottomLeft(find.text(voce)).dy, lessThan(t.getTopLeft(prossimo).dy));
      }
      final premi = t.widget<PulsanteOro>(prossimo).onTap!;
      premi();
      premi();
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(await esito, isTrue);
      expect(find.text('Partita di prova'), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
