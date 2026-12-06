import 'package:affinity/schermate/admin_aspetto.dart' show misureFlux;
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _BundleFinto extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('il bundle dà l\'immagine approvata e, se manca, l\'originale', () async {
    final bundle = BundleAspetto(_BundleFinto());
    AspettoRemoto.imposta(immagini: {'assets/grafica/arte/neurale.webp': Uint8List.fromList([9, 9])});
    expect((await bundle.load('assets/grafica/arte/neurale.webp')).buffer.asUint8List(), [9, 9]);
    expect((await bundle.load('assets/grafica/arte/atlante.webp')).buffer.asUint8List(), [1, 2, 3]);
    AspettoRemoto.imposta();
    expect((await bundle.load('assets/grafica/arte/neurale.webp')).buffer.asUint8List(), [1, 2, 3]);
  });

  test('le scritte approvate sostituiscono l\'originale', () {
    AspettoRemoto.imposta(scritte: {'home.solo': 'Da solo'});
    expect(Scritte.t('home.solo', 'Solo Mode'), 'Da solo');
    expect(Scritte.t('home.party', 'Party Mode'), 'Party Mode');
    AspettoRemoto.imposta();
    expect(Scritte.t('home.solo', 'Solo Mode'), 'Solo Mode');
  });

  test('le voci fuori dal loro periodo non valgono (temi delle feste)', () async {
    await AspettoRemoto.applica({
      'scritte': {
        'home.cielo': {'testo': 'Natale', 'dal': '2099-12-08T00:00:00Z'},
        'home.prima': {'testo': 'Ieri', 'al': '2000-01-01T00:00:00Z'},
        'home.storie': {'testo': 'Racconti'},
      },
      'immagini': {},
    }, salva: false);
    expect(Scritte.t('home.cielo', 'Dal cielo di oggi'), 'Dal cielo di oggi');
    expect(Scritte.t('home.prima', 'La tua prima costellazione'), 'La tua prima costellazione');
    expect(Scritte.t('home.storie', 'Storie'), 'Racconti');
  });

  test('ogni scritta del catalogo ha una chiave unica e valida', () {
    final chiavi = Scritte.catalogo.map((v) => v.chiave).toList();
    expect(chiavi.toSet().length, chiavi.length);
    for (final v in Scritte.catalogo) {
      expect(RegExp(r'^[a-z0-9_.-]{2,80}$').hasMatch(v.chiave), isTrue, reason: v.chiave);
      expect(v.originale.length, lessThanOrEqualTo(v.max), reason: v.chiave);
    }
  });

  test('misure per FLUX: stessa forma, multipli di 16 tra 256 e 1536', () {
    expect(misureFlux(900, 1575), (768, 1344));
    expect(misureFlux(1080, 216), (1344, 272));
    expect(misureFlux(256, 256), (1024, 1024));
    expect(misureFlux(720, 1280), (752, 1344));
  });
}
