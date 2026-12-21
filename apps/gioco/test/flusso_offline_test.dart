import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Allenamento offline e ripresa automatica della Lega', (t) async {
    var rete = false;
    var tentativi = 0;
    final g = await apriVista(t, 'it', (g) => SchermataLega(gioco: g), (req) async {
      if (req.url.path.endsWith('/lega')) tentativi++;
      if (!rete) throw http.ClientException('offline');
      return http.Response('{"lega":1,"posizione":1,"membri":[{"nick":"test","io":true,"punti":1,"partite":1}]}', 200);
    }, registrato: true);
    expect(find.text('Riprova'), findsOneWidget);
    expect(find.text('Nessuna connessione con il server. Riprova tra poco.'), findsOneWidget);
    expect(find.textContaining('ClientException'), findsNothing);
    t.view.physicalSize = const Size(430, 932);
    final e = g.catalogo.base.firstWhere((e) => e.parola == 'chiave');
    Navigator.of(t.element(find.byType(SchermataLega))).push(PageRouteBuilder<void>(
      pageBuilder: (_, a, b) => SchermataPartita(gioco: g, enigma: e,
          modo: Modo.classic, allenamentoOffline: true, unoSolo: true),
    ));
    await t.pump();
    await t.pump(const Duration(seconds: 6));
    Finder tasto(String testo) => find.descendant(
        of: find.byType(Tastiera), matching: find.text(testo));
    for (final c in e.parola.split('')) {
      await t.tap(tasto(c));
      await t.pump();
    }
    await t.runAsync(() => t.tap(tasto('Invia')));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    for (var i = 0; i < 40 && find.text('Continua').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 250));
    }
    await t.pump(const Duration(seconds: 1));
    expect(find.text('HAI TROVATO LA PAROLA'), findsOneWidget);
    expect(tentativi, 1);
    await t.ensureVisible(find.text('Continua'));
    await t.pump();
    await t.tap(find.text('Continua'));
    await t.pumpAndSettle();
    for (var i = 0; i < 20 && find.byType(SchermataLega).evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 25)));
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Riprova'), findsOneWidget);
    rete = true;
    await t.pump(const Duration(seconds: 5));
    await t.pumpAndSettle();
    expect(find.text('Riprova'), findsNothing);
    expect(find.text('@test'), findsOneWidget);
    await t.pump(const Duration(seconds: 20));
    expect(tentativi, 2);
    await t.pumpWidget(const SizedBox());
  });
}
