import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/servizi/pubblicita.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Quarta serata online, doppio tocco a tetto già raggiunto',
      (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataParty(gioco: g),
        (_) async => http.Response('{}', 503),
        registrato: true);
    g.account.economiaAttiva = true;
    final prima = g.progressi.monete;
    var richieste = 0;
    g.progressi.movimentoMonete = (voce, n, rif) async {
      expect(voce, 'party-fine');
      expect(n, 30);
      richieste++;
      return 0;
    };
    t.view.physicalSize = const Size(430, 932);
    await t.pumpAndSettle();
    Future<void> premi(String testo) async {
      final comando = find.text(testo);
      if (comando.evaluate().isEmpty) {
        await t.scrollUntilVisible(comando, 150,
            scrollable: find.byType(Scrollable).first);
      }
      await t.ensureVisible(comando);
      await t.pumpAndSettle();
      await t.tap(comando);
      await t.pumpAndSettle();
    }

    for (final voce in [
      'Caos',
      'Caos totale',
      'Gran finale',
      'Bomba',
      'Inizia la serata',
      'Via!'
    ]) {
      await premi(voce);
    }
    for (var i = 0; i < 3; i++) {
      await t.pump(const Duration(seconds: 55));
      await t.pumpAndSettle();
      if (i < 2) await premi('Nuova bomba');
    }
    await premi('Classifica');
    await premi('Il podio!');
    final fine = find.widgetWithText(PulsanteOro, 'Fine serata');
    await t.scrollUntilVisible(fine, 130,
        scrollable: find.byType(Scrollable).first);
    expect(find.text('Fine serata (+30 monete)'), findsNothing);
    final chiudi = t.widget<PulsanteOro>(fine).onTap!;
    chiudi();
    chiudi();
    await t.pumpAndSettle();
    expect(richieste, 1);
    expect(g.progressi.monete, prima);
    expect(find.text('Nessuna moneta accreditata'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Shop, il video completato mostra le monete effettive del server',
      (t) async {
    final g = await apriVista(t, 'it', (g) {
      g.pubblicita.regole.value = const RegolePubblicita(guadagni: true);
      return SchermataNegozio(gioco: g);
    },
        (req) async => req.url.path.endsWith('/premio-circuito')
            ? http.Response('{"senzaVideoFino":4102444800000}', 200)
            : http.Response('{}', 200),
        registrato: true);
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    g.account.economiaAttiva = true;
    final prima = g.progressi.monete;
    final movimenti = <(String, int)>[];
    g.progressi.movimentoMonete = (voce, n, rif) async {
      movimenti.add((voce, n));
      g.progressi.monete += 7;
      return 7;
    };
    final guarda = find.descendant(
        of: find.widgetWithText(Pannello, 'Monete gratis'),
        matching: find.widgetWithText(PulsanteOro, 'Guarda'));
    await t.scrollUntilVisible(guarda, 250,
        scrollable: find
            .descendant(
                of: find.byKey(const PageStorageKey(0)),
                matching: find.byType(Scrollable))
            .first);
    t.widget<PulsanteOro>(guarda).onTap!();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(movimenti, [('video', 25)]);
    expect(g.progressi.monete, prima + 7);
    expect(find.text('+7 monete!'), findsOneWidget);
    expect(find.text('+25 monete!'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
