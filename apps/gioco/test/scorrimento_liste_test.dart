import 'package:affinity/schermate/lega.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final sistema in [TargetPlatform.iOS, TargetPlatform.android]) {
    testWidgets('Lega vuota, trascinamento e aggiornamento su $sistema', (t) async {
      var letture = 0;
      await apriVista(t, 'it', (g) => ScrollConfiguration(
        behavior: _Piattaforma(sistema), child: SchermataLega(gioco: g)), (req) async {
        if (req.url.path.endsWith('/lega')) letture++;
        return http.Response('{"membri":[]}', 200);
      }, registrato: true);
      t.view.physicalSize = const Size(820, 1180);
      await t.pumpAndSettle();
      final lista = find.descendant(of: find.byType(SchermataLega),
          matching: find.byType(Scrollable)).first;
      final posizione = t.state<ScrollableState>(lista).position;
      expect(posizione.maxScrollExtent, 0);
      expect(letture, 1);
      final dito = await t.startGesture(t.getCenter(lista));
      await dito.moveBy(const Offset(0, 40));
      await t.pump();
      await dito.moveBy(const Offset(0, 540));
      await t.pump();
      expect(posizione.pixels, sistema == TargetPlatform.iOS ? lessThan(0) : equals(0));
      await dito.up();
      await t.pumpAndSettle();
      expect(letture, 2);
      expect(posizione.pixels, 0);
      await t.pumpWidget(const SizedBox());
    });
  }
}

// Varia soltanto la piattaforma, lasciando la fisica predefinita di Flutter.
class _Piattaforma extends ScrollBehavior {
  final TargetPlatform sistema;
  const _Piattaforma(this.sistema);
  @override
  TargetPlatform getPlatform(BuildContext context) => sistema;
}
