import 'package:affinity/schermate/intro.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (family, font) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond'),
    ]) {
      await (FontLoader(family)
            ..addFont(rootBundle.load('assets/caratteri/$font.ttf')))
          .load();
    }
  });

  testWidgets('La prima frase di Surrexi è interamente sopra la tastiera',
      (t) async {
    await apriVista(t, 'it',
        (g) => SchermataIntro(gioco: g, dopo: const SizedBox()),
        (req) async => http.Response('{}', 503));
    t.platformDispatcher.textScaleFactorTestValue = 1;
    t.view.padding = FakeViewPadding.zero;
    for (final misura in [const Size(320, 568), const Size(430, 932)]) {
      t.view.physicalSize = misura;
      await t.pump();
      final saluto = find.textContaining('Sono Surrexi.');
      expect(t.getRect(saluto).bottom,
          lessThanOrEqualTo(t.getRect(find.byType(SingleChildScrollView).first).bottom));
      expect(find.text('Salta').hitTestable(), findsOneWidget);
      expect(find.text('Altro indizio').hitTestable(), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
