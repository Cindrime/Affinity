import 'dart:io';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/sfida_diretta.dart';
import 'package:app_links/app_links.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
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


void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  test('Sfide e amici dai canali di avvio e di app aperta', () async {
    final chiamate = <Uri>[];
    final server = MockClient((req) async {
      chiamate.add(req.url);
      return http.Response('{"version":1,"saltaIntroduzione":true}', 200);
    });
    final dir = Directory.systemTemp.createTempSync('flusso-link');
    final precedente = PathProviderPlatform.instance;
    addTearDown(() {
      PathProviderPlatform.instance = precedente;
      dir.deleteSync(recursive: true);
    });
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    final g = await http.runWithClient(Gioco.carica, () => server);
    chiamate.clear();
    final id = g.catalogo.liberi.first.id;
    const canale = MethodChannel('com.llfbandit.app_links/messages');
    const eventi = EventChannel('com.llfbandit.app_links/events');
    final messaggi = binding.defaultBinaryMessenger;
    late String iniziale;
    messaggi.setMockMethodCallHandler(canale, (call) async {
      expect(call.method, 'getInitialLink');
      return iniziale;
    });
    messaggi.setMockMethodCallHandler(
        MethodChannel(eventi.name, eventi.codec), (call) async => null);
    final ricevuti = <Uri>[];
    final ascolto = AppLinks().uriLinkStream.listen(ricevuti.add);
    await Future<void>.delayed(Duration.zero);
    for (final link in [
      'https://cindrime.eu/e/$id', 'affinity://enigma/$id',
      'https://cindrime.eu/a/ab-12', 'affinity://amico/ab-12',
    ]) {
      iniziale = link;
      final amico = link.endsWith('ab-12');
      final risultato = await http.runWithClient(() => sfidaIniziale(g), () => server);
      expect(risultato, amico ? isNull : equals(id));
      await messaggi.handlePlatformMessage(
          eventi.name, eventi.codec.encodeSuccessEnvelope(link), null);
      await Future<void>.delayed(Duration.zero);
      final uri = ricevuti.removeLast();
      expect(uri.toString(), link);
      if (amico) {
        expect(codiceAmicoDaLink(uri), 'AB-12');
        expect(richiestaSfida(uri), isNull);
      } else {
        expect(richiestaSfida(uri)?.path, '/e/$id');
        expect(codiceAmicoDaLink(uri), isNull);
      }
    }
    expect(chiamate.where((u) => u.path.startsWith('/e/')).map((u) => u.path),
        ['/e/$id', '/e/$id']);
    await ascolto.cancel();
    await Future<void>.delayed(Duration.zero);
  });
}
