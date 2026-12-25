import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/versione_catalogo.dart';
import 'package:affinity/widget/home/sala_celeste.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'atlante_viste.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(caricaFontViste);
  final scheda = jsonDecode(
      File('../../eco/testi_approvati.json').readAsStringSync())['aehtra-498'];
  final natale = Enigma.daJson({
    'id': 'aehtra-498',
    'parola': scheda['parola'],
    'lingue': scheda['lingue'],
    ...scheda['lingue']['it'] as Map<String, dynamic>,
  });
  for (final l in Lingua.supportate) {
    for (final size in [const Size(320, 568), const Size(430, 932)]) {
      testWidgets('Fine partita · Natale · $l · $size', (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        addTearDown(tester.view.reset);
        addTearDown(() => Lingua.perProve('it', {}));
        Lingua.perProve(
            l,
            l == 'it'
                ? {}
                : testiCatalogo(
                    jsonDecode(
                        File('assets/lingue/$l.json').readAsStringSync()),
                    l));
        final enigma = natale.inLingua(l);
        expect(enigma.spiegazioni, scheda['lingue'][l]['spiegazioni']);
        await tester.pumpWidget(MaterialApp(
          debugShowCheckedModeBanner: false,
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(children: [
                DidascaliaCeleste(tr('Hai trovato la parola'),
                    dimensione: 10.5),
                PercheIndizi(enigma: enigma, usati: 3),
              ]),
            ),
          ),
        ));
        final etichetta = find.text(tr('Hai trovato la parola').toUpperCase());
        final paragrafo = tester.renderObject<RenderParagraph>(etichetta);
        expect(paragrafo.didExceedMaxLines, isFalse);
        expect(find.text(enigma.spiegazioni.first), findsNothing);
        final title = find.text(tr('Perché questi indizi?'));
        await tester.tap(title);
        await tester.pumpAndSettle();
        for (var i = 0; i < 5; i++) {
          final indizio =
              find.text(enigma.indizi[i] + (i < 3 ? '' : tr('  · non visto')));
          final semplice = find.text(enigma.spiegazioni[i]);
          expect(indizio, findsOneWidget);
          expect(semplice, findsOneWidget);
          expect(tester.getBottomLeft(indizio).dy,
              lessThanOrEqualTo(tester.getTopLeft(semplice).dy));
          await tester.ensureVisible(semplice);
          await tester.pumpAndSettle();
          expect(tester.getBottomRight(semplice).dy,
              lessThanOrEqualTo(size.height + 0.1));
        }
        expect(tester.takeException(), isNull);
      });
    }
  }
}
