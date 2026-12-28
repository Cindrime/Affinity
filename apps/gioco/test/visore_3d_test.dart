import 'dart:typed_data' show Endian;
import 'dart:convert';
import 'dart:async';

import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

/// Simula il solo canale nativo, senza richiedere un dispositivo iOS o Android.
class _Piattaforma extends WebViewPlatform {
  late _Controller controller;
  late _Navigazione navigazione;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) =>
      controller = _Controller(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) =>
      navigazione = _Navigazione(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) =>
      _Vista(params);
}

class _Vista extends PlatformWebViewWidget {
  _Vista(super.params) : super.implementation();
  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Navigazione extends PlatformNavigationDelegate {
  _Navigazione(super.params) : super.implementation();
  late NavigationRequestCallback verifica;
  @override
  Future<void> setOnNavigationRequest(NavigationRequestCallback cb) async {
    verifica = cb;
  }

  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback cb) async {}
}

class _Controller extends PlatformWebViewController {
  _Controller(super.params) : super.implementation();

  final script = <String>[];
  Completer<void>? blocco;
  late JavaScriptChannelParams canale;
  bool rimosso = false;
  String pagina = "";
  void evento(String nome) =>
      canale.onMessageReceived(JavaScriptMessage(message: nome));
  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}
  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    pagina = html;
  }

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    canale = params;
  }

  @override
  Future<void> removeJavaScriptChannel(String name) async {
    rimosso = name == canale.name;
  }

  @override
  Future<void> runJavaScript(String javaScript) async {
    script.add(javaScript);
    if (javaScript.contains('_glb.push')) await blocco?.future;
  }
}

void main() {
  late _Piattaforma piattaforma;
  late ValueNotifier<String> comandi;
  late List<bool> stati;
  late int errori;
  const modello = 'assets/modelli3d/0102.glb';
  final dati = ByteData(130000)
    ..setUint32(0, 0x46546c67, Endian.little)
    ..setUint32(4, 2, Endian.little)
    ..setUint32(8, 130000, Endian.little);

  Widget visore(String asset, {String? stile}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Visore3D(
          asset: asset,
          decorazione: stile,
          descrizione: 'Coppa',
          anteprima: const Text('Anteprima'),
          comando: comandi,
          onPronto: stati.add,
          onErrore: () => errori++,
        ),
      );

  setUp(() {
    piattaforma = _Piattaforma();
    WebViewPlatform.instance = piattaforma;
    stati = [];
    comandi = ValueNotifier('');
    errori = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler('flutter/assets', (richiesta) async {
      final chiave = utf8.decode(Uint8List.sublistView(richiesta!));
      if (chiave.endsWith('visore.html'))
        return const StringCodec()
            .encodeMessage('<html><canvas></canvas></html>');
      return chiave == modello ? dati : null;
    });
  });
  tearDown(() {
    rootBundle.evict('assets/modelli3d/visore.html');
    comandi.dispose();
  });

  testWidgets('GLB a blocchi, comandi verificati, pausa e rilascio del visore',
      (tester) async {
    await tester.pumpWidget(visore(modello));
    await tester.pump();
    final c = piattaforma.controller;
    final naviga = piattaforma.navigazione.verifica;
    expect(
        await naviga(const NavigationRequest(
            url: 'https://example.org/', isMainFrame: true)),
        NavigationDecision.prevent);
    c.evento('loaded');
    expect(stati, [false]);
    expect(find.text('Anteprima'), findsOneWidget);
    await tester.runAsync(() async {
      c.evento('ready');
      c.evento('ready');
      for (int i = 0;
          i < 200 && !c.script.any((s) => s.contains('.load('));
          i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    final parti = c.script.where((s) => s.contains('_glb.push')).toList();
    expect(c.script.first, contains('.chunks(130000)'));
    expect(c.script.last, contains('.load(window._glb.finish())'));
    expect(parti.length, 3);
    expect(parti.every((s) => s.length < 66000), isTrue);
    expect(parti.map((s) => s.split('"')[1]).join(),
        base64Encode(Uint8List.sublistView(dati)));
    c.evento('loaded');
    await tester.pump();
    expect(stati, [false, true]);
    expect(find.text('Anteprima'), findsNothing);
    comandi.value = '1:left';
    comandi.value = '2:left';
    comandi.value = '3:arbitrario';
    expect(c.script.where((s) => s.contains('left')).length, 2);
    expect(c.script.last, contains('left'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    comandi.value = '4:right';
    expect(c.script.last, contains('pause'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(c.script.last, contains('resume'));
    await tester.pumpWidget(const SizedBox.shrink());
    expect(c.script.last, contains('dispose'));
    expect(c.rimosso, isTrue);
    c.evento('error');
    expect(errori, 0);
  });

  for (final annulla in [false, true]) {
    testWidgets('Pausa fra i blocchi e ${annulla ? "chiusura" : "ripresa"}',
        (tester) async {
      await tester.pumpWidget(visore(modello));
      await tester.pump();
      final c = piattaforma.controller;
      c.blocco = Completer<void>();
      c.evento('ready');
      await tester.pump();
      int parti() => c.script.where((s) => s.contains('_glb.push')).length;
      expect(parti(), 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      c.blocco!.complete();
      await tester.pump(const Duration(seconds: 40));
      expect(parti(), 1);
      expect(c.script.last, contains('pause'));
      if (annulla) await tester.pumpWidget(const SizedBox.shrink());
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(parti(), annulla ? 1 : 3);
      expect(c.script.last, contains(annulla ? 'dispose' : '.load('));
      expect(errori, 0);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets(
      'Teca con profilo locale, memoria e pausa prima del primo fotogramma',
      (tester) async {
    await tester.pumpWidget(visore(modello, stile: 'teca'));
    await tester.pump();
    final c = piattaforma.controller;
    expect(c.pagina, contains('data-scena="teca" data-gesto="coppa"'));
    c.evento('ready');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    expect(c.script.last, contains('pause'));
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(c.script.last, contains('resume'));
    tester.binding.handleMemoryPressure();
    await tester.pump();
    expect(c.script.last, contains('dispose'));
    expect(find.text('Anteprima'), findsOneWidget);
    expect(errori, 1);
    c.evento('loaded');
    expect(stati, isNot(contains(true)));
  });
  testWidgets('Timeout sospeso in background, anteprima in caso di errore',
      (tester) async {
    await tester.pumpWidget(visore(modello));
    await tester.pump();
    final c = piattaforma.controller;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 35));
    expect(errori, 0);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 21));
    expect(errori, 1);
    expect(find.text('Anteprima'), findsOneWidget);
    expect(c.rimosso, isTrue);
    await tester.pumpWidget(visore('https://example.org/0102.glb'));
    expect(errori, 2);
    expect(piattaforma.controller, same(c));
  });
}
