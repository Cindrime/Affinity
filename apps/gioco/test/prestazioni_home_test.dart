import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('La Home riusa il ritratto durante gli aggiornamenti', (t) async {
    final prima = serviziSurrexi.value;
    addTearDown(() => serviziSurrexi.value = prima);
    await apriVista(t, 'fr', (g) => SchermataHome(gioco: g),
        (_) async => http.Response('{}', 503));
    serviziSurrexi.value = const ServiziSurrexi(chat: 'monete');
    await t.pump();
    final foto = find.byWidgetPredicate((w) => w is Image &&
        w.image is AssetImage &&
        (w.image as AssetImage).assetName == 'assets/studio/vivo/aehtra.webp');
    final home = t.element(find.byType(SchermataHome));
    var precedente = t.widget<Image>(foto);
    var cambi = 0;
    for (var i = 0; i < 10; i++) {
      home.markNeedsBuild();
      await t.pump();
      final corrente = t.widget<Image>(foto);
      if (!identical(precedente, corrente)) cambi++;
      precedente = corrente;
    }
    expect(cambi, 0);
    serviziSurrexi.value = ServiziSurrexi.spenti;
    await t.pumpAndSettle();
    expect(foto, findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
