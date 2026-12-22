import 'package:affinity/schermate/amici.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_amici_a_test.dart' show amiciDiProva;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Sfida conclusa, avviso condiviso prima della scelta', (t) async {
    await apriVista(t, 'fr', (g) => SchermataAmici(gioco: g), (req) async {
      switch (req.url.path.split('/').last) {
        case 'amici':
          return amiciDiProva();
        case 'sfide':
          return http.Response(
              '{"sfide":[{"id":"a","avversario":"test","mio":{},"suo":{},"esito":"pari"}]}',
              200);
        case 'sfida-reazioni':
          return http.Response('{"reazioni":{"a":{"fr":"XYZ"}}}', 200);
      }
      return http.Response('{}', 200);
    }, registrato: true);
    await t.tap(find.text(tr('Sfide')));
    await t.pumpAndSettle();
    final avviso = find.text('Une réaction pour deux. La première envoyée compte.');
    expect(avviso, findsOneWidget);
    expect(t.getBottomLeft(avviso).dy, lessThan(t.getTopLeft(find.text('XYZ')).dy));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 21));
  });

  for (final stato in ['dati', 'vuoto', 'errore']) {
    testWidgets('Amici $stato, tastiera e aggiornamento periodico', (t) async {
      var n = 0;
      await apriVista(t, 'fr', (g) => SchermataAmici(gioco: g), (req) async {
        if (!req.url.path.endsWith('/amici')) return http.Response('{}', 200);
        n++;
        if (stato == 'errore') return http.Response('{"errore":"503"}', 503);
        if (stato == 'vuoto') return http.Response('{"amici":[]}', 200);
        return amiciDiProva();
      }, registrato: true);
      if (stato == 'errore') {
        expect(find.text(tr('Riprova')), findsWidgets);
      } else {
        final campo = find.byType(EditableText).first;
        await t.scrollUntilVisible(find.byType(EditableText), 120,
          scrollable: find.descendant(of: find.byType(ListView).first, matching: find.byType(Scrollable)).first);
        await t.ensureVisible(campo);
        await t.pump();
        await t.showKeyboard(campo);
        t.view.viewInsets = const FakeViewPadding(bottom: 220);
        await t.pumpAndSettle();
        expect(t.getRect(campo).bottom, lessThanOrEqualTo(348));
        t.view.resetViewInsets();
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump(const Duration(seconds: 20));
      await t.pump();
      expect(n, 2);
      await t.tap(find.text(tr('Sfide')));
      await t.pump();
      await t.pump();
      expect(find.text(tr('Nessuna sfida. Sfida un amico dalla scheda Amici!')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 21));
      expect(n, 2);
    });
  }
}
