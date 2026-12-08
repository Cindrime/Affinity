// «Invia un parere» e invito dopo la quinta partita (dicembre 2026).
// Con AFFINITY_FOTO=1 e --update-goldens salva anche le foto in test/foto_parere/.
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/admin.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/parere.dart';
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
    final dati = Directory.systemTemp.createTempSync('affinity-parere');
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
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('foto_parere/$nome.png'));
  }

  Future<void> chiudi(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  }

  test('invito: solo dalla quinta partita e una volta sola', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    expect(Parere.invitoDaMostrare(prefs, 4), isFalse);
    expect(Parere.invitoDaMostrare(prefs, 5), isTrue);
    await Parere.invitoVisto(prefs);
    expect(Parere.invitoDaMostrare(prefs, 6), isFalse);
  });

  testWidgets('Impostazioni → Invia un parere: stelle, testo e foto arrivano al server', (tester) async {
    final g = await prepara(tester);
    Map<String, dynamic>? mandato;
    Parere.inviaPerProva = (d) async {
      mandato = d;
      return null;
    };
    addTearDown(() => Parere.inviaPerProva = null);
    await mostra(tester, SchermataImpostazioni(gioco: g));
    await tester.scrollUntilVisible(find.byKey(const ValueKey('impostazioni-parere')), 200, scrollable: find.byType(Scrollable).first);
    await tester.pump(const Duration(milliseconds: 300));
    await scatta(tester, '1_impostazioni');
    await tester.tap(find.byKey(const ValueKey('impostazioni-parere')));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byKey(const ValueKey('riquadro-parere')), findsOneWidget);
    // senza stelle né testo il tasto Invia è spento
    expect(tester.widget<FilledButton>(find.byKey(const ValueKey('parere-invia'))).onPressed, isNull);
    await tester.tap(find.byKey(const ValueKey('parere-stella-4')));
    await tester.enterText(find.byKey(const ValueKey('parere-testo')), 'Bellissimo il Daily, ma vorrei più enigmi sul cinema.');
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Mi piace'), findsOneWidget);
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 400));
    await scatta(tester, '2_riquadro');
    await tester.tap(find.byKey(const ValueKey('parere-invia')));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    expect(mandato?['stelle'], 4);
    expect(mandato?['testo'], contains('cinema'));
    expect(mandato?['dove'], 'Impostazioni');
    expect(mandato?.containsKey('versione'), isTrue);
    expect(find.text('Grazie! Il tuo parere è arrivato: lo leggiamo tutto.'), findsOneWidget);
    await chiudi(tester);
  });

  testWidgets('riquadro con la foto della schermata allegata', (tester) async {
    await prepara(tester);
    final png = File('assets/grafica/arte/orizzonte.webp').existsSync() ? File('assets/grafica/arte/orizzonte.webp').readAsBytesSync() : Uint8List(0);
    await mostra(tester, Scaffold(backgroundColor: kInchiostro, body: Align(alignment: Alignment.bottomCenter, child: RiquadroParere(fotoProva: png))));
    await tester.tap(find.byKey(const ValueKey('parere-stella-5')));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Lo adoro!'), findsOneWidget);
    expect(find.text('Foto della schermata allegata'), findsOneWidget);
    await scatta(tester, '3_riquadro_foto');
    await tester.tap(find.byKey(const ValueKey('parere-togli-foto')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('parere-foto')), findsOneWidget);
    await chiudi(tester);
  });

  testWidgets('fine partita: invito alla quinta partita, poi mai più', (tester) async {
    final g = await prepara(tester);
    g.progressi.partite = 5;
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
    expect(find.byKey(const ValueKey('invito-parere')), findsOneWidget);
    expect(find.text('Dicci cosa ne pensi'), findsNothing, reason: 'è dentro un testo ricco');
    await scatta(tester, '4_fine_invito');
    await tester.tap(find.byKey(const ValueKey('invito-parere-chiudi')));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const ValueKey('invito-parere')), findsNothing);
    await chiudi(tester);
    await apriFine();
    expect(find.byKey(const ValueKey('invito-parere')), findsNothing);
    await chiudi(tester);
  });

  testWidgets('pannello admin: pareri con stelle, lingua, iPhone e versione', (tester) async {
    final g = await prepara(tester);
    await mostra(tester, SchermataAdmin(gioco: g, schedaIniziale: 17, dettaglio: true, pareriProva: {
      'media': 4.3,
      'votati': 3,
      'nuovi': 2,
      'pareri': [
        {'id': 'a', 'nick': 'luna_88', 'stelle': 5, 'testo': 'Il Daily è la prima cosa che apro la mattina!', 'lingua': 'it', 'telefono': 'iPhone 15 Pro', 'ios': '19.1', 'versione': '1.26.2+658', 'dove': 'Fine partita', 'foto': false, 'quando': '2026-12-08T15:40:00Z', 'stato': 'nuovo'},
        {'id': 'b', 'nick': null, 'stelle': 3, 'testo': 'In the duel the percentage froze for a few seconds.', 'lingua': 'en', 'telefono': 'iPhone 13', 'ios': '18.6', 'versione': '1.26.2+658', 'dove': 'Menu', 'foto': true, 'quando': '2026-12-08T14:02:00Z', 'stato': 'nuovo'},
        {'id': 'c', 'nick': 'pablo', 'stelle': 5, 'testo': '', 'lingua': 'es', 'telefono': 'iPhone 16', 'ios': '19.0', 'versione': '1.26.2+657', 'dove': 'Impostazioni', 'foto': false, 'quando': '2026-12-07T21:15:00Z', 'stato': 'letto'},
      ],
    }));
    expect(find.text('Pareri dei giocatori'), findsWidgets);
    expect(find.textContaining('iPhone 15 Pro'), findsOneWidget);
    expect(find.textContaining('ospite'), findsOneWidget);
    expect(find.text('Vedi la foto della schermata'), findsOneWidget);
    await scatta(tester, '5_admin_pareri');
    await chiudi(tester);
  });
}
