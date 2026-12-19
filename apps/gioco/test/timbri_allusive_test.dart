import 'dart:io';
import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/servizi/musica_remota.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

class _Percorsi extends Fake
    with MockPlatformInterfaceMixin
    implements PathProviderPlatform {
  final String cartella;
  _Percorsi(this.cartella);
  @override
  Future<String?> getApplicationSupportPath() async => cartella;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Il cambio di due brani conserva la potenza fino alla fine', () {
    expect(Effetti.livelliIncrocio(0, 1), (0.0, 1.0));
    expect(Effetti.livelliIncrocio(1, 1), (1.0, 0.0));
    var precedente = 0.0;
    for (var passo = 1; passo <= 20; passo++) {
      final (entra, esce) = Effetti.livelliIncrocio(passo / 20, 1);
      expect(entra, greaterThan(precedente));
      expect(entra * entra + esce * esce, closeTo(1, .000001));
      // Somma in fase, al massimo volume della musica remota.
      expect((entra + esce) * .55 * 1.15, lessThan(1));
      precedente = entra;
    }
  });

  test('Il primo ingresso dal silenzio mantiene il secondo piatto muto', () {
    expect(Effetti.livelliIncrocio(.5, 0), (.5, 0.0));
    expect(Effetti.livelliIncrocio(.1, 0).$1, lessThan(.1));
    expect(Effetti.livelliIncrocio(.9, 0).$1, greaterThan(.9));
  });

  test('Un solo scaricamento in parallelo e ripristino del brano rimosso',
      () async {
    final cartella = await Directory.systemTemp.createTemp('allusive-audio-');
    final precedente = PathProviderPlatform.instance;
    PathProviderPlatform.instance = _Percorsi(cartella.path);
    addTearDown(() async {
      PathProviderPlatform.instance = precedente;
      await cartella.delete(recursive: true);
    });
    var chiamate = 0;
    const brano =
        BranoRemoto('luna', 'Luna', '/musica/luna.m4a?v=2', null, null);
    final server = MockClient((req) async {
      expect(req.url.path, endsWith('/musica/luna.m4a'));
      chiamate++;
      return http.Response.bytes(List.filled(2048, chiamate), 200);
    });
    await http.runWithClient(() async {
      final file = File('${cartella.path}/musica/${brano.nomeFile}');
      final richieste = await Future.wait([
        MusicaRemota.sorgente(brano),
        MusicaRemota.sorgente(brano),
      ]);
      expect(richieste, everyElement(isNotNull));
      expect(chiamate, 1);
      expect((await file.readAsBytes()).first, 1);
      await file.delete();
      expect(await MusicaRemota.sorgente(brano, scarica: false), isNull);
      expect(chiamate, 1);
      expect(await MusicaRemota.sorgente(brano), isNotNull);
      expect(chiamate, 2);
      expect((await file.readAsBytes()).first, 2);
    }, () => server);
  });

  test('Le cinque firme sonore sono dichiarate e pesano meno di 75 KiB',
      () async {
    expect(
        await File('pubspec.yaml').readAsString(), contains('- assets/suoni/'));
    var totale = 0;
    for (final nome in [
      'party_tick',
      'party_round',
      'party_podio',
      'costellazione',
      'surrexi'
    ]) {
      final audio = await File('assets/suoni/$nome.mp3').readAsBytes();
      expect(audio.take(3), 'ID3'.codeUnits);
      expect(audio.lengthInBytes, greaterThan(1024), reason: nome);
      totale += audio.lengthInBytes;
    }
    expect(totale, lessThan(75 * 1024));
  });
}
