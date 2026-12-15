import 'dart:async';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Future<void> apriProposte(WidgetTester t, String lingua, Future<http.Response> Function() risposta) async {
  t.view.physicalSize = const Size(320, 568);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final g = await preparaGioco(t, server: MockClient((req) async {
    if (req.url.path.endsWith('/proposte')) return risposta();
    return http.Response('{}', 503);
  }));
  await t.runAsync(() => Lingua.scegli(lingua));
  final stato = Gioco.statoMotore.value;
  addTearDown(() => Gioco.statoMotore.value = stato);
  Gioco.statoMotore.value = null;
  await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
  await t.pump();
  g.account.token = 'test';
  Navigator.of(t.element(find.byType(SchermataBenvenuto))).push(PageRouteBuilder<void>(
    pageBuilder: (c, a, b) => SchermataMieProposte(gioco: g),
  ));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Proposte $lingua, errore, attesa e lista vuota', (t) async {
      final risposta = Completer<http.Response>();
      var richieste = 0;
      await apriProposte(t, lingua, () async {
        if (++richieste == 1) return http.Response('{"errore":"503"}', 503);
        return risposta.future;
      });
      final riprova = find.text(tr('Riprova'));
      await t.tap(riprova);
      await t.tap(riprova);
      await t.pump();
      expect(richieste, 2);
      expect(find.bySemanticsLabel(tr('Caricamento…')), findsOneWidget);
      risposta.complete(http.Response('{"proposte":[]}', 200));
      await t.pump();
      await t.pump();
      expect(find.text(tr('Non hai ancora proposto enigmi.')), findsOneWidget);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
