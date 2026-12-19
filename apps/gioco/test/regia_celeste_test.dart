import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/podio_celeste.dart';
import 'package:affinity/widget/regia_esito.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final modo in ['normale', 'salto', 'eco', 'ridotto', 'lettore']) {
    testWidgets('La regia mantiene disponibile il primo tocco · $modo',
        (t) async {
      final prima = GraficaVfx.qualita.value;
      addTearDown(() => GraficaVfx.qualita.value = prima);
      GraficaVfx.qualita.value =
          modo == 'eco' ? QualitaVfx.eco : QualitaVfx.standard;
      var fase = -1.0;
      var tocchi = 0;
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: MediaQuery(
          data: MediaQueryData(
              disableAnimations: modo == 'ridotto',
              accessibleNavigation: modo == 'lettore'),
          child: RegiaEsito(
              child: FaseEsito(
            inizio: 0,
            fine: 1,
            builder: (_, valore, child) {
              fase = valore;
              return child!;
            },
            child:
                Center(child: PulsanteOro('Continua', onTap: () => tocchi++)),
          )),
        ),
      ));
      await t.pump(const Duration(milliseconds: 500));
      if (modo == 'normale' || modo == 'salto') {
        expect(fase, closeTo(.25, .01));
        if (modo == 'normale') {
          await t.pump(const Duration(milliseconds: 1500));
          expect(fase, 1);
        }
      } else {
        expect(fase, 1);
      }
      await t.tap(find.text('Continua'));
      await t.pump();
      expect(fase, 1);
      expect(tocchi, 1);
    });
  }

  testWidgets(
      'Podio compatto con i profili giusti e alternativa per nomi lunghi',
      (t) async {
    var scelto = 0;
    Widget pagina(String nome) => MaterialApp(
        theme: temaAffinity,
        home: Center(
          child: SizedBox(
              width: 398,
              child: PodioCeleste(
                alternativa: const Text('Elenco'),
                posti: [
                  for (final i in [1, 2, 3])
                    (
                      nome: TextSpan(text: '$nome$i'),
                      punti: '843',
                      io: i == 2,
                      apri: () {
                        scelto = i;
                      }
                    )
                ],
              )),
        ));
    await t.pumpWidget(pagina('Re'));
    expect(find.byType(MedagliaPodio), findsNWidgets(3));
    for (final i in [2, 1, 3]) {
      await t.tap(find.text('Re$i', findRichText: true));
      expect(scelto, i);
    }
    await t.pumpWidget(pagina('Un nome che supera la larghezza della colonna'));
    expect(find.text('Elenco'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('L’attesa ridotta non tiene sveglio il rendering', (t) async {
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: const MediaQuery(
          data: MediaQueryData(disableAnimations: true),
          child: Center(child: AttesaCeleste()),
        )));
    await t.pump();
    expect(t.binding.transientCallbackCount, 0);
  });
}
