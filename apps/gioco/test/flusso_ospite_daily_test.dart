import 'dart:convert';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (famiglia, file) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond')
    ]) {
      await (FontLoader(famiglia)
            ..addFont(rootBundle.load('assets/caratteri/$file.ttf')))
          .load();
    }
  });

  for (final daOggi in [false, true]) {
  testWidgets('Primo accesso ospite, guida e primo Daily, da Oggi: $daOggi', (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    late Enigma daily;
    var letture = 0;
    final g = await preparaGioco(t, server: MockClient((req) async {
      if (req.url.path != '/api/daily') return http.Response('{}', 404);
      letture++;
      return http.Response.bytes(utf8.encode(jsonEncode({
        'giorno': Progressi.giorno(DateTime.now()),
        'enigma': daily.toJson(),
      })), 200);
    }));
    daily = g.catalogo.base.firstWhere((e) => e.parola == 'chiave');
    Future<void> avanza() async {
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> tocca(Finder comando) async {
      await t.ensureVisible(comando);
      await t.tap(comando);
      await avanza();
    }

    Future<void> risolvi(String parola) async {
      Finder tasto(String testo) => find.descendant(
          of: find.byType(Tastiera), matching: find.text(testo));
      for (final c in parola.split('')) {
        await t.tap(tasto(c));
        await t.pump();
      }
      await t.runAsync(() => t.tap(tasto('Invia')));
      await avanza();
    }

    await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await avanza();
    await tocca(find.text('Entra come ospite'));
    expect(find.byType(SchermataIntro), findsOneWidget);
    await risolvi(primoEnigma.parola);
    await tocca(find.text('Continua'));
    expect(find.byType(SchermataHome), findsOneWidget);
    expect(g.account.registrato, isFalse);
    await tocca(find.byTooltip('Modalità'));
    expect(find.byType(SchermataAltreModalita), findsOneWidget);
    expect(find.text('Dopo il Solo'), findsWidgets);
    await t.binding.handlePopRoute();
    await avanza();

    // Il Daily si sblocca solo dopo Solo. Simuliamo le dieci soluzioni
    // con il normale salvataggio, senza cambiare la regola di accesso.
    for (final id in g.catalogo.solo) {
      final e = g.catalogo.perId(id)!;
      await g.risoltoInSolo(e, e.parola);
    }
    expect(g.prossimoSolo, isNull);
    await tocca(daOggi ? find.byKey(const ValueKey('home-oggi')) : find.byTooltip('Modalità'));
    await tocca(find.text('Gioca il Daily'));
    final pagina = t.widget<SchermataPartita>(find.byType(SchermataPartita));
    expect(pagina.modo, Modo.daily);
    expect(letture, greaterThan(0));
    expect(pagina.enigma.id, daily.id);
    await risolvi(daily.parola);
    // Il salvataggio locale del risultato usa I/O reale.
    final fine = find.text('HAI TROVATO LA PAROLA');
    for (var i = 0; i < 40 && fine.evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 250));
    }
    expect(fine, findsOneWidget);
    expect(g.progressi.dailyFatta(g.oggiDaily), isTrue);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  });
  }
}
