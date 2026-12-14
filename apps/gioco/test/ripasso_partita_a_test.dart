import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

Future<void> apriPartita(WidgetTester t, String lingua) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = 1.3;
  addTearDown(t.view.reset);
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 503)));
  await t.runAsync(() => Lingua.scegli(lingua));
  final stato = Gioco.statoMotore.value;
  addTearDown(() => Gioco.statoMotore.value = stato);
  Gioco.statoMotore.value = null;
  await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
  await t.pump();
  Navigator.of(t.element(find.byType(SchermataBenvenuto))).push(PageRouteBuilder<void>(
    pageBuilder: (context, animazione, secondaria) => SchermataPartita(gioco: g, enigma: g.catalogo.base.first,
        modo: Modo.classic, titolo: tr('Classica'), allenamentoOffline: true),
  ));
  await t.pump();
  await t.pump(const Duration(seconds: 1));
}

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Partita $lingua al 130%, avviso accessibile e nuova digitazione', (t) async {
      await apriPartita(t, lingua);
      final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
      await t.ensureVisible(find.text(tr('Inserisci una parola…')));
      await t.pump();
      final campo = find.bySemanticsLabel(tr('Parola scritta'));
      expect(t.getSemantics(campo).value, tr('vuota'));
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      tastiera.onDettata!('zzzzzzzzzzzzzzzzzzzz');
      await t.pump();
      await t.pump(const Duration(milliseconds: 500));
      await t.ensureVisible(find.byTooltip(tr("Segnala parola sconosciuta")));
      await t.pump();
      expect(t.getSemantics(campo).value, contains('zzzzzz'));
      expect(t.getSize(find.byTooltip(tr('Segnala parola sconosciuta'))).shortestSide,
          greaterThanOrEqualTo(44));
      tastiera.onLettera('a');
      await t.pump();
      expect(t.getSemantics(campo).value, 'a');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
