// Interruttore «Guadagni» (8/12/2026, Andrei): spento = un giocatore normale non vede NESSUN tasto, prezzo,
// offerta o accenno a pubblicità, video con premio, Plus a pagamento o acquisti, nemmeno in grigio.
// Con AFFINITY_FOTO=1 e --update-goldens salva anche le foto in test/foto_guadagni/.
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/servizi/dati.dart';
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

/// Parole che con «Guadagni» spento non devono comparire da nessuna parte.
final _vietate = RegExp(r'[Vv]ideo|[Pp]ubblicit|€|\bPlus\b|App Store|[Aa]bbonament|Pacchetti di monete|Ripristina acquisti|Togli');

void main() {
  final foto = Platform.environment['AFFINITY_FOTO'] == '1';
  setUpAll(() async {
    await _font('AffinitySans', ['assets/caratteri/DMSans.ttf']);
    await _font('AffinitySerif', ['assets/caratteri/CormorantGaramond.ttf']);
    final d = '${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts';
    await _font('Roboto', ['Roboto-Regular.ttf', 'Roboto-Medium.ttf', 'Roboto-Bold.ttf'].map((f) => '$d/$f').toList());
    await _font('MaterialIcons', ['$d/MaterialIcons-Regular.otf']);
  });

  Future<Gioco> prepara(WidgetTester tester, {required bool guadagni}) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final dati = Directory.systemTemp.createTempSync('affinity-guadagni');
    addTearDown(() => dati.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dati.path);
    SharedPreferences.setMockInitialValues({
      'affinity-percorso-ospite-solo': 10,
      'affinity-percorso-ospite-vittorie': 10,
      // l'ultima scelta del pannello, come se arrivasse dal server
      'pub-regole': jsonEncode({'guadagni': guadagni, 'interstiziali': true, 'interstizialiDal': '2026-01-01'}),
      'surrexi-servizi': jsonEncode({'chat': 'spenta', 'plus': 'spenta'}),
    });
    late Gioco g;
    await tester.runAsync(() async => g = await Gioco.carica());
    return g;
  }

  /// Tutti i testi a schermo (anche fuori vista, con lo schermo alto).
  List<String> testi(WidgetTester tester) => [
        for (final w in tester.widgetList(find.byWidgetPredicate((w) => w is Text || w is RichText, skipOffstage: false)))
          if (w is Text) (w.data ?? w.textSpan?.toPlainText() ?? '') else (w as RichText).text.toPlainText(),
      ];

  Future<void> mostra(WidgetTester tester, Widget schermata, String nome) async {
    await tester.pumpWidget(RepaintBoundary(child: MaterialApp(debugShowCheckedModeBanner: false, theme: temaAffinity, home: schermata)));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> scatta(WidgetTester tester, String nome) async {
    if (!foto) return;
    await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('foto_guadagni/$nome.png'));
  }

  void nessunaVietata(WidgetTester tester, String dove) {
    final trovate = testi(tester).where(_vietate.hasMatch).toList();
    expect(trovate, isEmpty, reason: '$dove: $trovate');
  }

  testWidgets('Shop: nessun video, prezzo, offerta o Plus a pagamento in nessuna scheda', (tester) async {
    final g = await prepara(tester, guadagni: false);
    await mostra(tester, SchermataNegozio(gioco: g), 'shop');
    final schede = find.byType(ChoiceChip);
    expect(schede, findsNWidgets(3), reason: 'la scheda «Monete» sparisce del tutto');
    for (var i = 0; i < 3; i++) {
      await tester.tap(schede.at(i));
      await tester.pump(const Duration(seconds: 1));
      nessunaVietata(tester, 'Shop scheda $i');
      await scatta(tester, 'shop_$i');
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Ruota: giro del giorno gratis, senza video', (tester) async {
    final g = await prepara(tester, guadagni: false);
    await mostra(tester, SchermataRuota(gioco: g), 'ruota');
    nessunaVietata(tester, 'Ruota');
    expect(find.text('Una volta al giorno'), findsOneWidget);
    // con le monete guadagnate solo giocando le probabilità non sono obbligatorie: niente scritta
    expect(find.textContaining('Probabilità di ogni premio'), findsNothing);
    await scatta(tester, 'ruota');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Ruota con «Guadagni» acceso: le probabilità si vedono (Apple 3.1.1)', (tester) async {
    final g = await prepara(tester, guadagni: true);
    await mostra(tester, SchermataRuota(gioco: g), 'ruota-guadagni');
    expect(find.textContaining('Probabilità di ogni premio'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Impostazioni: niente «Preferenze sulla pubblicità»', (tester) async {
    final g = await prepara(tester, guadagni: false);
    await mostra(tester, SchermataImpostazioni(gioco: g), 'impostazioni');
    nessunaVietata(tester, 'Impostazioni');
    await scatta(tester, 'impostazioni');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Fine del Daily vinto: niente «Raddoppia con un video»', (tester) async {
    final g = await prepara(tester, guadagni: false);
    final e = g.catalogo.base.first;
    final p = Partita(e, g.sasd, modo: Modo.daily)..prova(e.parola);
    expect(p.risolta, isTrue);
    await mostra(tester, Builder(builder: (c) => Scaffold(body: Center(child: TextButton(
        onPressed: () => mostraFineGioco(c, p, g, const Ricompensa(monete: 40, bonusDaily: 40)), child: const Text('apri'))))), 'fine');
    await tester.tap(find.text('apri'));
    await tester.pump(const Duration(seconds: 1));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    nessunaVietata(tester, 'Fine Daily');
    await scatta(tester, 'fine_daily');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('Acceso: tornano video, «Togli pubblicità» e la scheda Monete', (tester) async {
    final g = await prepara(tester, guadagni: true);
    await mostra(tester, SchermataNegozio(gioco: g), 'shop-acceso');
    expect(find.byType(ChoiceChip), findsNWidgets(4));
    expect(testi(tester).any((t) => t.contains('Togli pubblicità')), isTrue);
    expect(testi(tester).any((t) => t.contains('Guarda un video')), isTrue);
    await scatta(tester, 'shop_acceso');
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
  });
}
