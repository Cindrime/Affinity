// Build 686 (13/12/2026): la prima partita guidata partiva prima della scelta «ospite o account»
// e il suo enigma (il primo di Solo) era troppo difficile per cominciare.
import 'package:affinity/main.dart';
import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Telefono nuovo: prima la scelta ospite/account, poi la partita guidata facilissima', (tester) async {
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    expect(SchermataIntro.daMostrare(g), isTrue);
    await tester.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataBenvenuto), findsOneWidget);
    expect(find.byType(SchermataIntro), findsNothing);
    final ospite = find.text('Entra come ospite');
    await tester.ensureVisible(ospite);
    await tester.runAsync(() async {
      await tester.tap(ospite);
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataIntro), findsOneWidget);
    final a = tester.widget<Allenamento>(find.byType(Allenamento));
    expect(a.enigma.id, 'intro-spiaggia');
    expect(a.guidata, isTrue);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 1));
  });

  testWidgets('Ospite che ha già visto la guida: dalla Benvenuto va dritto in Home', (tester) async {
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    await g.prefs.setBool('affinity-intro', true);
    expect(SchermataIntro.dopoLaScelta(g), isFalse);
  });
}
