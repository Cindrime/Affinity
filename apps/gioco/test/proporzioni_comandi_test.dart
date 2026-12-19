import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final scala in [1.0, 1.3]) {
    testWidgets('Pannello e comando principale a scala $scala', (t) async {
      final piccolo = scala > 1;
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = piccolo ? const Size(320, 568) : const Size(430, 932);
      addTearDown(t.view.reset);
      var tocchi = 0;
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scala)),
          child: Center(
            child: Pannello(
              child: PulsanteOro('Prossimo enigma', onTap: () => tocchi++),
            ),
          ),
        ),
      ));
      await t.pumpAndSettle();
      final pulsante = find.byType(PulsanteOro);
      final area = t.getRect(pulsante);
      expect(area.height, inInclusiveRange(48, 50));
      await t.tapAt(area.bottomCenter - const Offset(0, 3));
      await t.pumpAndSettle();
      expect(tocchi, 1);
      expect(t.takeException(), isNull);

      final sfondo = find.descendant(
        of: find.byType(Pannello),
        matching: find.byType(Container),
      ).first;
      final decorazione = t.widget<Container>(sfondo).decoration! as BoxDecoration;
      // Anche sopra un'illustrazione bianca il testo secondario deve restare leggibile.
      for (final colore in decorazione.gradient!.colors) {
        final base = Color.alphaBlend(colore, Colors.white);
        final rapporto = (kSmorto.computeLuminance() + .05) /
            (base.computeLuminance() + .05);
        expect(rapporto, greaterThanOrEqualTo(4.5));
      }
    });
  }
}
