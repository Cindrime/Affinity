import 'dart:convert';
import 'package:affinity/schermate/club.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/stemma.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Club $stato, margini e movimento ridotto', (t) async {
      var letture = 0;
      await apriVista(t, 'de', (g) => SchermataClub(gioco: g), (req) async {
        if (!req.url.path.endsWith('/club')) return http.Response('{}', 200);
        if (++letture == 1 && stato == 'errore') return http.Response('{"errore":"503"}', 503);
        if (stato != 'dati') return http.Response('{}', 200);
        return http.Response(jsonEncode({'club': {
          'nome': 'Test', 'sigla': 'TS', 'acquisti': ['stemma_animato'],
          'ruolo': 'capo', 'livello': 4, 'xp': 41, 'xpProssimo': 64, 'lega': 1,
          'cassa': 420, 'posizione': 3, 'punti': 0, 'obiettivo': 2400,
          'diario': [{'t': '2026-12-14T16:07:00', 'testo': 'Test'}],
          'serie': 4, 'membri': [], 'missioni': [], 'giorni': {}, 'stelle': [],
        }}), 200);
      }, registrato: true);
      if (stato == 'errore') {
        await t.tap(find.text(tr('Riprova')));
        await t.pumpAndSettle();
        expect(letture, 2);
      }
      if (stato == 'dati') {
        final stemma = find.byType(Stemma).first;
        expect(t.widget<Stemma>(stemma).animato, isFalse);
        expect(t.getRect(stemma).top, greaterThanOrEqualTo(24));
        final attivita = find.text(tr('Attività'));
        await t.scrollUntilVisible(attivita, 100, scrollable: find.byType(Scrollable).first);
        await t.pumpAndSettle();
        await t.tap(attivita);
        await t.pumpAndSettle();
        final data = find.textContaining('16:07');
        await t.scrollUntilVisible(data, 220, scrollable: find.byType(Scrollable).last);
        expect(t.widget<Text>(data).data, contains('Dez'));
      } else {
        final campo = find.byType(EditableText).first;
        await t.showKeyboard(campo);
        t.view.viewInsets = const FakeViewPadding(bottom: 220);
        await t.pumpAndSettle();
        expect(t.getRect(campo).bottom, lessThanOrEqualTo(348));
        t.view.resetViewInsets();
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
