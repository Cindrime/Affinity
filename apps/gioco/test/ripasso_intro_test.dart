import 'package:affinity/schermate/intro.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'package:affinity/schermate/allenamento.dart';
void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('intro offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataIntro(gioco: g, dopo: const SizedBox()),
          (req) async => http.Response('{}', 503));
      final allenamento = find.byType(Allenamento);
      final partita = t.widget<Allenamento>(allenamento);
      expect(partita.titolo, tr('La prima parola'));
      expect(partita.enigma.indizi, isNotEmpty);
      partita.onFine!(lingua == 'de' ? 'vinta' : 'svelata', 1, 0);
      await t.pump();
      final azioni = partita.azioni(t.element(allenamento));
      await t.pumpWidget(Directionality(textDirection: TextDirection.ltr, child: azioni));
      expect(find.text(tr('Continua')), findsOneWidget);
      expect(find.text(tr('+20 monete di benvenuto')), lingua == 'de' ? findsOneWidget : findsNothing);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
