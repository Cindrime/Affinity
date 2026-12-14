import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/servizi/missioni.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Posta, il premio giornaliero si ritira una volta sola', (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataHome(gioco: g),
        (req) async => http.Response('{}', 404));
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    Future<void> tocca(Finder comando) async {
      await t.ensureVisible(comando);
      await t.pump();
      await t.tap(comando);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> apriPosta() async {
      await tocca(find.byKey(const ValueKey('menu-home')));
      await tocca(find.text('Posta'));
      expect(find.byType(SchermataPosta), findsOneWidget);
    }

    final saldo = g.progressi.monete;
    final giorno = Obiettivi.accessoDiOggi(g.progressi)!;
    final premio = Obiettivi.premiAccesso[giorno - 1];
    await apriPosta();
    expect(find.text('Premio del giorno'), findsOneWidget);
    expect(g.progressi.monete, saldo);
    await tocca(find.text('Ritira'));
    expect(g.progressi.monete, saldo + premio);
    expect(Obiettivi.accessoDiOggi(g.progressi), isNull);
    expect(find.text('Ritira'), findsNothing);
    await tocca(find.byTooltip('Indietro'));
    await apriPosta();
    expect(find.text('Ritira'), findsNothing);
    expect(g.progressi.monete, saldo + premio);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });
}
