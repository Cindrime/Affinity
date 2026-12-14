// Surrexi spenta dall'admin: ai giocatori il tasto centrale della barra in basso non si mostra (niente «in viaggio»
// davanti ai revisori Apple); l'admin lo vede sempre; riaccesa dal pannello ricompare per tutti, senza nuova build.
// Con SURREXI_FOTO=/cartella salva anche le foto della Home.
import 'dart:io';
import 'package:package_info_plus/package_info_plus.dart';
import 'dart:ui' as ui;
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/servizi/disponibilita_aethra.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/testing.dart';
import 'package:http/http.dart' as http;
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    // La home legge la versione per le Novità, senza un canale nativo nel test.
    PackageInfo.setMockInitialValues(
      appName: 'Allusive', packageName: 'test.app', version: '1.0.0',
      buildNumber: '1', buildSignature: '',
    );
    for (final (famiglia, file) in [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      final font = FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'));
      await font.load();
    }
  });
  tearDown(() => serviziSurrexi.value = ServiziSurrexi.spenti);

  Future<void> foto(WidgetTester tester, String nome) async {
    final dir = Platform.environment['SURREXI_FOTO'];
    if (dir == null) return;
    await tester.runAsync(() async {
      final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(const ValueKey('foto')));
      final img = await b.toImage(pixelRatio: 2);
      final dati = await img.toByteData(format: ui.ImageByteFormat.png);
      File('$dir/$nome.png').writeAsBytesSync(dati!.buffer.asUint8List());
    });
  }

  Future<void> apri(WidgetTester tester, {required bool admin}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    g.account.admin = admin;
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('foto'),
      child: MaterialApp(theme: temaAffinity, home: SchermataHome(gioco: g))));
    await tester.pump(const Duration(milliseconds: 500));
  }

  testWidgets('Spenta: il giocatore non vede Surrexi, la barra ha 4 voci', (tester) async {
    await apri(tester, admin: false);
    expect(find.bySemanticsLabel('Parla con Surrexi'), findsNothing);
    expect(find.bySemanticsLabel('Surrexi è in viaggio'), findsNothing);
    for (final v in ['Home', 'Modalità', 'Shop', 'Club']) {
      expect(find.byTooltip(v), findsOneWidget); // la barra ha solo icone: la voce si trova dal nome
    }
    await foto(tester, 'spenta_giocatore');
  });

  testWidgets('Spenta: l\'admin la vede ancora', (tester) async {
    await apri(tester, admin: true);
    // il ritratto non ha più la scritta sotto (non ci stava nel cerchio): si riconosce dal nome per VoiceOver
    expect(find.bySemanticsLabel('Surrexi è in viaggio'), findsOneWidget);
    await foto(tester, 'spenta_admin');
  });

  testWidgets('Riaccesa dal pannello: ricompare al giocatore senza riavviare', (tester) async {
    await apri(tester, admin: false);
    expect(find.bySemanticsLabel('Parla con Surrexi'), findsNothing);
    serviziSurrexi.value = const ServiziSurrexi(chat: 'monete');
    await tester.pump();
    expect(find.bySemanticsLabel('Parla con Surrexi'), findsOneWidget);
    await foto(tester, 'accesa_giocatore');
  });

  testWidgets('Senza Mira: Infinito e «Fai scrivere un caso» non si vedono; accesi dal server compaiono da soli', (tester) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final g = await preparaGioco(tester, server: MockClient((req) async => http.Response('{}', 200)));
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('foto'), child: MaterialApp(theme: temaAffinity, home: SchermataModalita(gioco: g))));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Infinito'), findsNothing);
    await foto(tester, 'modalita_senza_infinito');
    serviziSurrexi.value = const ServiziSurrexi(creazioni: true);
    await tester.pump();
    expect(find.text('Infinito'), findsOneWidget);
    await foto(tester, 'modalita_con_infinito');

    serviziSurrexi.value = ServiziSurrexi.spenti;
    await tester.pumpWidget(RepaintBoundary(key: const ValueKey('foto'), child: MaterialApp(theme: temaAffinity, home: SchermataDetective(gioco: g))));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Fai scrivere un caso a Surrexi'), findsNothing);
    await foto(tester, 'detective_senza_scrivi');
    serviziSurrexi.value = const ServiziSurrexi(creazioni: true);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Fai scrivere un caso a Surrexi'), findsOneWidget);
  });
}
