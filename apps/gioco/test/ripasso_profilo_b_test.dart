import 'dart:async';
import 'package:affinity/widget/stemma.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Profilo $stato, movimento ridotto e tastiera', (t) async {
      final g = await apriVista(t, 'de', (g) {
        unawaited(g.prefs.setString('affinity-club', '{"acquisti":["cornice_stemma","stemma_animato"]}'));
        return SchermataProfilo(gioco: g);
      }, (req) async {
        if (req.url.path.endsWith('/stati-profilo')) {
          if (stato == 'errore') return http.Response('{"errore":"503"}', 503);
          if (stato == 'dati') return http.Response('{"frasi":{"test":{"de":"Test"}}}', 200);
        }
        if (req.url.path.endsWith('/profilo-pubblico')) {
          return http.Response('{"io":true,"statoId":"test"}', 200);
        }
        return http.Response('{}', 200);
      }, registrato: true);
      expect(find.text('Test'), stato == 'dati' ? findsOneWidget : findsNothing);
      expect(t.widget<AvatarCornice>(find.byType(AvatarCornice).first).vivo, isFalse);
      final nome = find.text('@${g.account.nick}');
      await t.ensureVisible(nome);
      await t.pump();
      await t.tap(nome);
      await t.pumpAndSettle();
      t.view.viewInsets = const FakeViewPadding(bottom: 220);
      await t.pumpAndSettle();
      expect(find.text(tr('Il tuo nickname')), findsOneWidget);
      final campo = find.byType(EditableText);
      await t.ensureVisible(campo);
      await t.pump();
      expect(t.getRect(campo).bottom, lessThanOrEqualTo(348));
      t.view.resetViewInsets();
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      expect(t.widget<Stemma>(find.byType(Stemma).first).animato, isFalse);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
