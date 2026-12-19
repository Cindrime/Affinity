import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/widget/fregio_esito.dart';
import 'package:affinity/widget/regia_esito.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final modalita in [
    'attiva',
    'salto',
    'eco',
    'ridotta',
    'lettore',
    'coperta'
  ]) {
    testWidgets('Un solo accento all’arrivo dei premi · $modalita', (t) async {
      final prima = GraficaVfx.qualita.value;
      addTearDown(() => GraficaVfx.qualita.value = prima);
      GraficaVfx.qualita.value = QualitaVfx.standard;
      var suoni = 0, tocchi = 0;
      await t.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            disableAnimations: modalita == 'ridotta',
            accessibleNavigation: modalita == 'lettore',
          ),
          child: RegiaEsito(
            allArrivo: () => suoni++,
            child: Scaffold(
              body: Center(
                child: GestureDetector(
                  onTap: () => tocchi++,
                  child: const FregioEsito(
                    vittoria: true,
                    child: Text('Hai trovato la parola'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ));
      await t.pump(const Duration(milliseconds: 400));
      final titolo = find.text('Hai trovato la parola');
      if (modalita == 'salto') {
        await t.tap(titolo);
        await t.pump();
        expect(tocchi, 1);
      }
      if (modalita == 'eco') {
        GraficaVfx.qualita.value = QualitaVfx.eco;
        await t.pump();
      }
      if (modalita == 'coperta') {
        showDialog<void>(
          context: t.element(titolo),
          builder: (_) => const AlertDialog(content: Text('Aiuto')),
        );
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 1000));
      expect(suoni, 0);
      await t.pump(const Duration(milliseconds: 65));
      expect(suoni, modalita == 'attiva' ? 1 : 0);
      await t.pump(const Duration(milliseconds: 180));
      await t.pump(const Duration(seconds: 3));
      expect(suoni, modalita == 'attiva' ? 1 : 0);
      expect(t.binding.transientCallbackCount, 0);
      await t.pumpWidget(const SizedBox());
    });
  }

  testWidgets('Il fregio si ritira quando il titolo ha bisogno di spazio',
      (t) async {
    await t.pumpWidget(const Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(textScaler: TextScaler.linear(2)),
        child: Center(
          child: SizedBox(
            width: 230,
            child: FregioEsito(vittoria: false, child: Text('La parola era')),
          ),
        ),
      ),
    ));
    expect(find.text('La parola era'), findsOneWidget);
    expect(find.byType(FaseEsito), findsNothing);
    expect(t.takeException(), isNull);
  });
}
