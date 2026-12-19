import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/creazioni.dart';
import 'package:affinity/widget/modalita/campo_parola.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Avventura inquadra la tappa attiva e riparte dal nuovo mondo',
      (t) async {
    await apriVista(t, 'it', (g) {
      final primo = mondiAvventura(g).first;
      for (final e in primo.livelli.take(8)) {
        g.progressi.avventura[e.id] = 2;
      }
      return SchermataAvventura(gioco: g);
    }, (_) async => http.Response('{}', 503));
    await t.pumpAndSettle();
    expect(find.text('9').hitTestable(), findsOneWidget);
    final secondo = find.text('Mondo 2');
    await t.ensureVisible(secondo);
    await t.pumpAndSettle();
    await t.tap(secondo);
    await t.pumpAndSettle();
    expect(find.text('1').hitTestable(), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('Detective tiene la lacuna sopra la tastiera in un caso lungo',
      (t) async {
    final caso = Caso('Il vetro', 'Un racconto lungo. ' * 35, const [
      CapitoloCaso('Vedo una ___ accesa.', 'candela', 'Fa luce'),
    ]);
    await apriVista(
        t,
        'it',
        (g) => SchermataDetective(gioco: g, casoProva: caso),
        (_) async => http.Response('{}', 503));
    final frase = find.textContaining('Vedo una');
    expect(t.getBottomLeft(frase).dy,
        lessThan(t.getTopLeft(find.byType(CampoParola)).dy));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
      'Detective conta le prove decise senza contare due volte i ripensamenti',
      (t) async {
    const caso = Caso('Il vetro', 'Al museo', [
      CapitoloCaso('Una candela accesa.', null, '', [
        IndizioGiallo('Cera tiepida', true),
        IndizioGiallo('Finestra aperta', false),
      ]),
    ]);
    await apriVista(
        t,
        'it',
        (g) => SchermataDetective(gioco: g, casoProva: caso),
        (_) async => http.Response('{}', 503));
    expect(find.text('0/2'), findsOneWidget);
    for (final nome in ['Tieni', 'Scarta']) {
      final scelta = find.text(nome).first;
      await t.ensureVisible(scelta);
      await t.pumpAndSettle();
      await t.tap(scelta);
      await t.pumpAndSettle();
      await t.scrollUntilVisible(find.text('Indizi del capitolo'), -120,
          scrollable: find.byType(Scrollable).first);
      await t.pumpAndSettle();
      expect(find.text('1/2'), findsOneWidget);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
