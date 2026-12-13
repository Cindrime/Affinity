// Domanda sulla fascia d'età (13/12/2026): una volta dopo la terza partita, solo se l'admin l'ha accesa.
// Con AFFINITY_FOTO=1 e --update-goldens salva anche le foto in test/foto_eta/.
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/admin.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/eta.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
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
  final foto = Platform.environment['AFFINITY_FOTO'] == '1';
  setUpAll(() async {
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  Future<Gioco> prepara(WidgetTester tester) async {
    tester.view.physicalSize = const Size(780, 1688);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final dati = Directory.systemTemp.createTempSync('affinity-eta');
    addTearDown(() => dati.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dati.path);
    SharedPreferences.setMockInitialValues({
      'affinity-percorso-ospite-solo': 10,
      'affinity-percorso-ospite-vittorie': 10,
    });
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    return g;
  }

  Future<void> mostra(WidgetTester tester, Widget schermata) async {
    await tester.pumpWidget(RepaintBoundary(child: MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: schermata)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> scatta(WidgetTester tester, String nome) async {
    if (!foto) return;
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('foto_eta/$nome.png'));
  }

  Future<void> chiudi(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }


  test('domanda: solo con interruttore acceso, dalla terza partita, una volta sola', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(Eta.daChiedere(prefs, 5, accesa: false), isFalse, reason: 'interruttore spento di base');
    expect(Eta.attiva, isFalse);
    expect(Eta.daChiedere(prefs, 2, accesa: true), isFalse);
    expect(Eta.daChiedere(prefs, 3, accesa: true), isTrue);
    await Eta.rifiutata(prefs);
    expect(Eta.daChiedere(prefs, 9, accesa: true), isFalse, reason: 'chiusa senza rispondere: mai più');
    expect(Eta.categoria(prefs), isNull);
    await prefs.setString(Eta.chiave, '14-17');
    expect(Eta.categoria(prefs), 'minore');
    await prefs.setString(Eta.chiave, '45+');
    expect(Eta.categoria(prefs), 'adulto');
    await prefs.setString(Eta.chiave, 'nd');
    expect(Eta.categoria(prefs), isNull);
    expect(FasciaEta.daCodice('1990'), FasciaEta.sconosciuta);
  });

  testWidgets('fine terza partita: pop-up, scelta salvata; «meno di 14» manda solo il conteggio anonimo', (tester) async {
    final g = await prepara(tester);
    AspettoRemoto.imposta(regole: {'funzioni.domanda_eta': true});
    addTearDown(() => AspettoRemoto.imposta());
    final mandati = <Map<String, dynamic>?>[];
    Eta.serverPerProva = (c) async {
      mandati.add(c);
      return (<String, dynamic>{'ok': true, 'fascia': null}, null);
    };
    addTearDown(() => Eta.serverPerProva = null);
    g.progressi.partite = 3;
    final e = g.catalogo.base.first;
    Future<void> apriFine() async {
      final p = Partita(e, g.sasd, modo: Modo.classic)..prova(e.parola);
      await mostra(tester, Builder(builder: (c) => Scaffold(body: Center(child: TextButton(
          onPressed: () => mostraFineGioco(c, p, g, const Ricompensa(monete: 20)), child: const Text('apri'))))));
      await tester.tap(find.text('apri'));
      await tester.pump(const Duration(seconds: 1));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 1));
    }
    await apriFine();
    expect(find.byKey(const ValueKey('eta-18-24')), findsNothing, reason: 'prima la fine partita');
    // chiude la fine partita: arriva la domanda
    final esci = find.text('Home');
    if (esci.evaluate().isNotEmpty) {
      await tester.tap(esci.first);
    } else {
      Navigator.of(tester.element(find.byType(Scaffold).last)).pop(false);
    }
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('eta-18-24')), findsOneWidget);
    expect(find.text('Quanti anni hai?'), findsOneWidget);
    expect(find.text('Preferisco non dirlo'), findsOneWidget);
    await scatta(tester, '1_domanda');
    await tester.tap(find.byKey(const ValueKey('eta-sotto14')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    expect(g.prefs.getString(Eta.chiave), 'sotto14');
    expect(Eta.categoria(g.prefs), 'minore');
    // ospite: al server solo +1 anonimo, nessuna fascia
    expect(mandati, [{'conta': 1}]);
    await chiudi(tester);
    // mai più
    mandati.clear();
    await apriFine();
    final esci2 = find.text('Home');
    if (esci2.evaluate().isNotEmpty) await tester.tap(esci2.first);
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('eta-18-24')), findsNothing);
    await chiudi(tester);
  });

  testWidgets('Impostazioni → La tua età: cambia fascia (uscire da «meno di 14» toglie il conteggio)', (tester) async {
    final g = await prepara(tester);
    AspettoRemoto.imposta(regole: {'funzioni.domanda_eta': true});
    addTearDown(() => AspettoRemoto.imposta());
    final mandati = <Map<String, dynamic>?>[];
    Eta.serverPerProva = (c) async {
      mandati.add(c);
      return (<String, dynamic>{'ok': true}, null);
    };
    addTearDown(() => Eta.serverPerProva = null);
    await tester.runAsync(() => Eta.scegli(g, FasciaEta.sotto14));
    mandati.clear();
    await mostra(tester, SchermataImpostazioni(gioco: g));
    await tester.scrollUntilVisible(find.byKey(const ValueKey('impostazioni-eta')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Meno di 14 anni'), findsOneWidget);
    await scatta(tester, '2_impostazioni');
    await tester.tap(find.byKey(const ValueKey('impostazioni-eta')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await scatta(tester, '3_cambia');
    await tester.tap(find.byKey(const ValueKey('eta-25-34')));
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(milliseconds: 300));
    expect(g.prefs.getString(Eta.chiave), '25-34');
    expect(mandati, [{'conta': -1}], reason: 'ospite: la fascia aspetta l\'account');
    expect(find.text('25-34 anni'), findsOneWidget);
    await chiudi(tester);
  });

  testWidgets('pannello admin (Numeri): solo conteggi per fascia', (tester) async {
    final g = await prepara(tester);
    await mostra(tester, SchermataAdmin(gioco: g, schedaIniziale: 5, dettaglio: true, numeriProva: {
      'registrati': 412, 'nuovi7': 37, 'attivi7': 190, 'monete': 51230, 'dailyOggi': 88, 'sospettiOggi': 0, 'parole': 640,
      'giorni': [for (var i = 0; i < 7; i++) {'giorno': '2026-12-0${i + 1}', 'partite': 120 + i * 9, 'giocatori': 60 + i * 3}],
      'difficili': [],
      'eta': {
        'fasce': [
          {'id': 'sotto14', 'nome': 'Sotto i 14 anni', 'n': 6},
          {'id': '14-17', 'nome': '14-17 anni', 'n': 21},
          {'id': '18-24', 'nome': '18-24 anni', 'n': 64},
          {'id': '25-34', 'nome': '25-34 anni', 'n': 71},
          {'id': '35-44', 'nome': '35-44 anni', 'n': 38},
          {'id': '45+', 'nome': '45 anni e più', 'n': 25},
          {'id': 'nd', 'nome': 'Preferisce non dirlo', 'n': 19},
        ],
        'registrati': 412, 'sconosciuta': 180, 'risposte': 244, 'minorenni': 27,
      },
    }));
    await tester.scrollUntilVisible(find.byKey(const ValueKey('admin-eta')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Età dei giocatori'), findsOneWidget);
    expect(find.textContaining('27 minorenni'), findsOneWidget);
    await scatta(tester, '4_admin');
    await chiudi(tester);
  });

  testWidgets('registrazione: avviso «chiedi a un genitore» solo con interruttore acceso', (tester) async {
    final g = await prepara(tester);
    // spento: niente avviso anche per chi ha detto meno di 14
    await g.prefs.setString(Eta.chiave, 'sotto14');
    await mostra(tester, SchermataBenvenuto(gioco: g));
    expect(find.byKey(const ValueKey('avviso-genitori')), findsNothing);
    await chiudi(tester);
    AspettoRemoto.imposta(regole: {'funzioni.avviso_genitori': true});
    addTearDown(() => AspettoRemoto.imposta());
    await mostra(tester, SchermataBenvenuto(gioco: g));
    expect(find.byKey(const ValueKey('avviso-genitori')), findsOneWidget);
    await scatta(tester, '5_registrazione_sotto14');
    await chiudi(tester);
    // senza risposta: riga breve; 18+: niente
    await g.prefs.remove(Eta.chiave);
    await mostra(tester, SchermataBenvenuto(gioco: g));
    expect(find.byKey(const ValueKey('avviso-genitori-breve')), findsOneWidget);
    await chiudi(tester);
    await g.prefs.setString(Eta.chiave, '18-24');
    await mostra(tester, SchermataBenvenuto(gioco: g));
    expect(find.byKey(const ValueKey('avviso-genitori')), findsNothing);
    expect(find.byKey(const ValueKey('avviso-genitori-breve')), findsNothing);
    await chiudi(tester);
  });
}
