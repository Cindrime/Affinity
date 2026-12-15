import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Le anteprime delle skin sono caricate alla misura dello schermo', (t) async {
    await apriVista(t, 'de', (g) => SchermataNegozio(gioco: g),
        (_) async => http.Response('{}', 503));
    final reparto = find.text(tr('Aspetto')).first;
    await t.ensureVisible(reparto);
    await t.pump();
    await t.tap(reparto);
    await t.pump(const Duration(seconds: 1));
    await t.ensureVisible(find.text(SkinOrbe.tutte.first.nome).first);
    await t.pump();
    final immagini = t.widgetList<Image>(find.byType(Image)).where((w) =>
        w.width == 80 && w.height == 70).toList();
    expect(immagini, isNotEmpty);
    final limitate = immagini.where((w) => w.image is ResizeImage &&
        (w.image as ResizeImage).width == (80 * t.view.devicePixelRatio).ceil());
    expect(limitate.length, immagini.length);
    expect(find.text(SkinOrbe.tutte.last.nome), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
