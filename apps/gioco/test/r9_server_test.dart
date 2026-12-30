import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String path;
  _Percorsi(this.path);
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('R9 dal server, una richiesta per coppia, esatta locale e ripiego sicuro', (tester) async {
    final dir = Directory.systemTemp.createTempSync('r9');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    final invii = <Map>[];
    var cents = 4321;
    final finto = MockClient((r) async {
      if (r.url.path == '/api/affinita/disponibilita') {
        return http.Response(jsonEncode({'r9': Gioco.versioneR9, 'privata': false}), 200);
      }
      if (r.url.path != '/api/affinita/r9') return http.Response('{}', 404);
      invii.add(jsonDecode(r.body) as Map);
      if (cents == -1) throw const SocketException('offline');
      return http.Response(jsonEncode({'versione': Gioco.versioneR9, 'centesimi': cents}), 200);
    });
    await http.runWithClient(() async {
      final g = (await tester.runAsync(Gioco.carica))!;
      final e = g.catalogo.tutti.firstWhere((x) => x.parola == 'montagna');
      final base = g.sasd.valuta(e, 'gatto');
      expect((await g.valutaEnigma(e,'gatto')).percentuale, base.percentuale);
      expect(invii, isEmpty);
      await g.aggiornaAffinitaPrivata();
      expect(g.r9Disponibile,isTrue);
      expect((await g.valutaEnigma(e,'montagna')).esatta,isTrue);
      expect(invii, isEmpty);
      final voti = await Future.wait([g.valutaEnigma(e,'gatto'), g.valutaEnigma(e,'gatto')]);
      expect(voti.map((v)=>v.percentuale),[43.21,43.21]);
      expect(invii.single,{'enigma':e.id,'parola':'gatto','lingua':'it','versione':Gioco.versioneR9});
      for (final n in [10000,-1]) {
        cents = n;
        expect((await g.valutaEnigma(e,'gatto')).percentuale,base.percentuale);
      }
    }, () => finto);
  });
}
