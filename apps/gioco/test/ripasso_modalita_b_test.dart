import 'dart:async';
import 'dart:convert';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_a_test.dart' show apriProposte;

void main() {
  for (final n in [0, 40, -1]) {
    testWidgets('Proposte, movimento ridotto e margini sicuri con $n', (t) async {
      t.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
      t.view.padding = const FakeViewPadding(top: 24, bottom: 16);
      final risposta = Completer<http.Response>();
      await apriProposte(t, 'fr', () => risposta.future);
      expect(find.text(tr('Caricamento…')), findsOneWidget);
      risposta.complete(http.Response(jsonEncode(n < 0 ? {'errore':'503'} : {
        'proposte': [for (var i = 0; i < n; i++) {'parola':'test$i', 'stato':'approvata'}],
      }), n < 0 ? 503 : 200));
      await t.pump();
      await t.pump();
      if (n > 0) {
        final ultima = find.text('«test39»');
        expect(ultima, findsNothing);
        await t.scrollUntilVisible(ultima, 250);
        expect(ultima, findsOneWidget);
      } else {
        expect(find.text(n == 0 ? tr('Non hai ancora proposto enigmi.') : tr('Riprova')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      expect(t.getRect(find.text(tr('Le mie proposte'))).top, greaterThanOrEqualTo(24));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
