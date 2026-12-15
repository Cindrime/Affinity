import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('mappa offline $lingua', (t) async {
      await apriVista(t, lingua, (g) => SchermataMappa(gioco: g, prova: lingua == 'fr' ? const {} : null),
          (req) async => http.Response('{}', 503));
      final vista = find.byType(InteractiveViewer);
      await t.pump();
      final matrice = t.widget<InteractiveViewer>(vista).transformationController!.value;
      final centro = MatrixUtils.transformPoint(matrice, const Offset(850, 850));
      expect(centro, t.getSize(vista).center(Offset.zero));
      expect(find.text(tr('Senza connessione: la mappa mondiale si aggiorna quando torni online.')),
          lingua == 'de' ? findsOneWidget : findsNothing);
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
