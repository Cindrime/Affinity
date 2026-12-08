// Supporto (dicembre 2026): dal pannello admin si elimina l'account di un giocatore che lo chiede
// (doppia conferma scrivendo il nome utente) o gli si rimanda il codice per una nuova password.
// Foto (facoltative): FOTO=1 flutter test --update-goldens test/admin_elimina_account_test.dart
import 'dart:io';
import 'package:affinity/schermate/admin.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String d;
  _Percorsi(this.d);
  @override
  Future<String?> getApplicationSupportPath() async => d;
  @override
  Future<String?> getApplicationDocumentsPath() async => d;
  @override
  Future<String?> getTemporaryPath() async => d;
}

Future<void> _font(String famiglia, List<String> file) async {
  final l = FontLoader(famiglia);
  var n = 0;
  for (final f in file) {
    final x = File(f);
    if (x.existsSync()) {
      l.addFont(Future.value(ByteData.view(x.readAsBytesSync().buffer)));
      n++;
    }
  }
  if (n > 0) await l.load();
}

void main() {
  final fare = Platform.environment['FOTO'] == '1';
  setUpAll(() async {
    if (!fare) return;
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  testWidgets('giocatori: cerca, menu con Elimina account e codice password, doppia conferma; admin senza tasti', (tester) async {
    tester.view.physicalSize = const Size(1290, 2796);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('admin').path);
    SharedPreferences.setMockInitialValues({});
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    final utenti = [
      {'nick': 'marco_b', 'codice': 'AFF-7Q2K', 'email': 'marco.bianchi@esempio.it', 'provider': 'email', 'creato': '2026-12-01', 'app': {'livello': 6, 'parole': 212, 'punti': 2140, 'monete': 830}},
      {'nick': 'giulia', 'codice': 'AFF-3M9X', 'email': 'g.rossi@esempio.it', 'provider': 'apple', 'creato': '2026-11-30', 'app': {'livello': 3, 'parole': 88, 'punti': 950, 'monete': 240}},
      {'nick': 'andrei', 'codice': 'AFF-0001', 'email': 'andrei@esempio.it', 'provider': 'email', 'admin': true, 'creato': '2026-11-01'},
    ];
    Widget pannello() => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: temaAffinity,
          home: SchermataAdmin(gioco: g, utentiProva: utenti, schedaIniziale: 7, dettaglio: true),
        );
    Future<void> aspetta() async {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await tester.pumpWidget(pannello());
    await aspetta();
    final cerca = find.byWidgetPredicate((w) => w is TextField && (w.decoration?.labelText ?? w.decoration?.hintText ?? '').contains('Cerca'));
    await tester.scrollUntilVisible(cerca, 300, scrollable: find.byType(Scrollable).first);
    await tester.enterText(cerca, 'marco');
    await aspetta();
    expect(find.text('@marco_b'), findsWidgets);
    expect(find.textContaining('marco.bianchi@esempio.it'), findsOneWidget);

    // menu del giocatore: c'è «Elimina account» e «Manda il codice per una nuova password»
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await aspetta();
    expect(find.text('Elimina account'), findsOneWidget);
    expect(find.text('Manda il codice per una nuova password'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_elimina/1_menu_giocatore.png'));

    await tester.tap(find.text('Elimina account'));
    await aspetta();
    expect(find.text('Eliminare l\'account di @marco_b?'), findsOneWidget);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_elimina/2_prima_conferma.png'));
    await tester.tap(find.text('Continua'));
    await aspetta();
    expect(find.text('Ultima conferma'), findsOneWidget);
    // finché il nome non è giusto il tasto è spento
    TextButton tasto() => tester.widget<TextButton>(find.ancestor(of: find.text('Elimina per sempre'), matching: find.byType(TextButton)));
    expect(tasto().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('conferma-elimina')), 'marco');
    await tester.pump();
    expect(tasto().onPressed, isNull);
    await tester.enterText(find.byKey(const Key('conferma-elimina')), 'marco_b');
    await tester.pump();
    expect(tasto().onPressed, isNotNull);
    if (fare) await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto_elimina/3_scrivi_nome.png'));
    await tester.tap(find.text('Annulla').last);
    await aspetta();

    // account Apple: niente codice password (non ha password), ma si può eliminare
    await tester.enterText(cerca, 'giulia');
    await aspetta();
    expect(find.textContaining('· Apple'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await aspetta();
    expect(find.text('Elimina account'), findsOneWidget);
    expect(find.text('Manda il codice per una nuova password'), findsNothing);
    await tester.tapAt(const Offset(20, 20));
    await aspetta();

    // gli admin non si eliminano da qui
    await tester.enterText(cerca, 'andrei');
    await aspetta();
    await tester.tap(find.byIcon(Icons.more_vert).first);
    await aspetta();
    expect(find.text('Elimina account'), findsNothing);
    expect(find.text('Manda il codice per una nuova password'), findsNothing);
  });
}
