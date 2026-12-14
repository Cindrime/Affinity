import 'package:affinity/schermate/sociale.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('sociale offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => lingua == 'de'
          ? SchermataAttivita(gioco: g)
          : SchermataProfiloPubblico(gioco: g, nick: 'test'),
          (req) async => req.url.path.endsWith('/attivita-amici')
              ? http.Response('{"ok":true,"attivita":[]}', 200)
              : http.Response('{}', 503), registrato: true);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text(tr(lingua == 'de'
          ? 'Ancora niente: quando i tuoi amici trovano parole, vincono duelli o entrano in un club, lo vedi qui.'
          : 'Riprova')), findsOneWidget);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
