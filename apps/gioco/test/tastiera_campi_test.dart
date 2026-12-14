import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/parere.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final pagina in ['accesso', 'nickname', 'club', 'annuncio', 'parere']) {
    testWidgets('$pagina con tastiera su 375 × 667', (t) async {
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(375, 667);
      addTearDown(t.view.reset);
      final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
      final home = switch (pagina) {
        'annuncio' => SchermataClub(gioco: g, prova: const {
          'club': {
            'nome': 'Test', 'sigla': 'TS', 'stemma': {'f': 0,'s': 6,'c1': 1,'c2': 0},
            'annuncio': '', 'motto': '', 'ruolo': 'capo', 'livello': 4, 'xp': 41,
            'xpProssimo': 64, 'lega': 1, 'cassa': 420, 'boostFino': 0, 'posizione': 3,
            'punti': 0, 'obiettivo': 2400, 'serie': 4, 'membri': [], 'missioni': [],
            'giorni': {}, 'stelle': [], 'diario': [], 'req': {},
          },
        }),
        'club' => SchermataClub(gioco: g, prova: const {}),
        'parere' => const Scaffold(resizeToAvoidBottomInset: false, body: Align(
          alignment: Alignment.bottomCenter, child: RiquadroParere())),
        _ => SchermataBenvenuto(gioco: g),
      };
      Future<void> avanza() async {
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        await t.pump(const Duration(milliseconds: 400));
      }
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home: home));
      await avanza();
      if (pagina == 'accesso' || pagina == 'nickname') {
        final scelta = find.text(tr(pagina == 'accesso' ? 'Ho già un account' : 'Crea account'));
        await t.ensureVisible(scelta);
        await t.tap(scelta);
        await avanza();
      }
      if (pagina == 'annuncio') {
        final gestione = find.text(tr('Gestione'));
        await t.drag(find.byType(ListView).first, const Offset(-850, 0));
        await avanza();
        await t.ensureVisible(gestione);
        await t.tap(gestione);
        await avanza();
        final scrivi = find.text(tr('Scrivi'));
        await t.ensureVisible(scrivi);
        await t.tap(scrivi);
        await avanza();
      }
      final primo = find.byType(TextField).first;
      await t.ensureVisible(primo);
      await t.showKeyboard(primo);
      t.view.viewInsets = const FakeViewPadding(bottom: 300);
      await avanza();
      void visibile() {
        final attivo = find.byWidgetPredicate((w) => w is EditableText && w.focusNode.hasFocus);
        expect(attivo, findsOneWidget);
        final r = t.getRect(attivo);
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(367));
        expect(t.takeException(), isNull);
      }
      visibile();
      if (pagina == 'parere' || pagina == 'annuncio') {
        expect(t.widget<TextField>(primo).textInputAction, TextInputAction.newline);
      } else {
        final passi = pagina == 'nickname' ? 3 : 1;
        for (var i = 0; i < passi; i++) {
          await t.testTextInput.receiveAction(TextInputAction.next);
          await avanza();
          visibile();
          expect(t.widget<EditableText>(find.byType(EditableText).at(i+1)).focusNode.hasFocus, isTrue);
        }
        if (pagina != 'accesso') {
          await t.testTextInput.receiveAction(TextInputAction.done);
          await avanza();
          expect(t.testTextInput.isVisible, isFalse);
        }
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
