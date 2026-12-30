import 'dart:async';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/posizione_lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Un profilo escluso dalla Lega non compare al posto zero',
      (t) async {
    await apriVista(
        t,
        'it',
        (g) => SchermataLega(gioco: g),
        (_) async => http.Response(
            '{"lega":2,"posizione":0,"membri":[{"nick":"luna","punti":67,"io":false}]}',
            200),
        registrato: true);
    expect(find.text('Come si ottengono i punti?'), findsOneWidget);
    expect(find.textContaining('sei 0°'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
  for (final lingua in ['it', 'en', 'fr', 'de', 'es', 'pt']) {
    testWidgets('Lega e riepilogo con sorpasso in $lingua', (t) async {
      final g = await apriVista(
          t,
          lingua,
          (g) => SchermataLega(gioco: g),
          (_) async => http.Response(
              '{"lega":2,"posizione":1,"membri":[{"nick":"luna","punti":67,"io":true}]}',
              200),
          registrato: true);
      final regole = find.text(tr('Come si ottengono i punti?'));
      if (lingua != 'it')
        expect(tr('Come si ottengono i punti?'),
            isNot('Come si ottengono i punti?'));
      await t.ensureVisible(regole);
      await t.pumpAndSettle();
      await t.tap(regole);
      await t.pumpAndSettle();
      expect(find.text(tr('Punti di Lega')), findsOneWidget);
      await t.tap(find.text(tr('Chiudi')));
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      if (lingua == 'it' || lingua == 'en')
        t.view.physicalSize = const Size(430, 932);
      final e = g.catalogo.base.first;
      final p = Partita(e, g.sasd)..prova(e.parola);
      final r = Completer<EsitoLega?>();
      final ctx = t.element(find.byType(SchermataLega));
      unawaited(mostraFineGioco(ctx, p, g,
          Ricompensa(esperienza: 100, monete: 32, esitoLega: r.future)));
      await t.pumpAndSettle();
      final punti = tr('Lega · +{n} punti', {'n': 68});
      expect(find.text(punti), findsNothing);
      r.complete((guadagno: 68, posizionePrima: 12, posizioneDopo: 3));
      await t.pumpAndSettle();
      final risultato = find.byType(RisultatoLega);
      for (final voce in [
        punti,
        etichettaPosizione(12, lingua),
        etichettaPosizione(3, lingua)
      ]) {
        expect(find.descendant(of: risultato, matching: find.text(voce)),
            findsOneWidget);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
