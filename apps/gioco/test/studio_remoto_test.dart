// Catalogo Studio dal pannello admin (6/12/2026): premi, skin dei personaggi, bundle, titoli meritati.
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/servizi/studio_remoto.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _BundleFinto extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async => ByteData.sublistView(Uint8List.fromList([1, 2, 3]));
}

String _iso(DateTime d) => d.toUtc().toIso8601String();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Progressi p;
  final ora = DateTime.now();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    p = Progressi(await SharedPreferences.getInstance());
    StudioRemoto.giocatore = null;
    AspettoRemoto.scegliSkin({});
  });

  Map<String, dynamic> premio(String tipo, Map<String, dynamic> regola, {String stato = 'pubblicato', DateTime? dal, DateTime? al, int? prezzo}) => {
        'tipo': tipo, 'nome': {'it': 'Coppa di ghiaccio', 'en': 'Ice Cup'}, 'rarita': 'Epica', 'regola': regola, 'img': 'a' * 24, 'stato': stato,
        if (dal != null) 'dal': _iso(dal), if (al != null) 'al': _iso(al), 'prezzo': prezzo,
      };

  test('i premi del pannello entrano nella bacheca giusta e si vincono con la regola', () {
    AspettoRemoto.imposta(premi: {
      'x_coppa': premio('coppa', {'misura': 'risolti', 'soglia': 3}),
      'x_emblema': premio('emblema', {'misura': 'manuale'}),
      'x_bozza': premio('medaglia', {'misura': 'risolti', 'soglia': 1}, stato: 'bozza'),
    });
    expect(premiTrofei.map((x) => x.id), contains('x_coppa'));
    expect(premiBadge.map((x) => x.id), contains('x_emblema'));
    final coppa = premiTrofei.firstWhere((x) => x.id == 'x_coppa');
    expect(coppa.nome, 'Coppa di ghiaccio');
    expect(coppa.immagine, 'assets/remoti/x_coppa.png');
    expect(coppa.come, 'Risolvi 3 enigmi');
    expect(coppa.vinto(p), isFalse);
    p.vittorie = 3;
    expect(coppa.vinto(p), isTrue);
    // «manuale»: solo se regalato
    final emblema = premiBadge.firstWhere((x) => x.id == 'x_emblema');
    expect(emblema.vinto(p), isFalse);
    p.posseduti.add('x_emblema');
    expect(emblema.vinto(p), isTrue);
  });

  test('premio di un evento: si vince solo nel periodo, ma una volta vinto resta per sempre', () async {
    final dal = ora.subtract(const Duration(days: 3)), al = ora.add(const Duration(days: 3));
    AspettoRemoto.imposta(premi: {'x_ev': premio('medaglia', {'misura': 'vittorieEvento', 'soglia': 2}, dal: dal, al: al)});
    final m = StudioRemoto.premio('x_ev')!;
    String q(DateTime d) => d.toIso8601String().substring(0, 16);
    p.storico = [
      {'r': true, 'q': q(ora.subtract(const Duration(days: 1)))},
      {'r': false, 'q': q(ora.subtract(const Duration(days: 1)))},
      {'r': true, 'q': q(ora.subtract(const Duration(days: 10)))}, // prima dell'evento: non conta
    ];
    expect(m.valore(p), 1);
    p.storico.add({'r': true, 'q': q(ora)});
    expect(m.vinto(p), isTrue);
    // evento finito: chi l'ha vinto (segnato in premiStudio) lo tiene, gli altri non lo vedono più
    p.premiStudio = {'x_ev': ora.millisecondsSinceEpoch};
    AspettoRemoto.imposta(premi: {'x_ev': premio('medaglia', {'misura': 'vittorieEvento', 'soglia': 2}, dal: dal, al: ora.subtract(const Duration(minutes: 1)))});
    expect(StudioRemoto.premio('x_ev')!.vinto(p), isTrue);
    expect(StudioRemoto.di('medaglie', p).map((x) => x.id), ['x_ev']);
    final altro = Progressi(await SharedPreferences.getInstance());
    expect(StudioRemoto.di('medaglie', altro), isEmpty);
  });

  test('un premio ritirato non si vince più ma resta a chi lo aveva', () {
    AspettoRemoto.imposta(premi: {'x_r': premio('trofeo', {'misura': 'risolti', 'soglia': 1}, stato: 'ritirato')});
    p.vittorie = 10;
    expect(StudioRemoto.premio('x_r')!.vinto(p), isFalse);
    expect(StudioRemoto.di('trofei', p), isEmpty);
    p.posseduti.add('x_r');
    expect(StudioRemoto.di('trofei', p).length, 1);
  });

  test('skin: quella dell\'evento la vedono tutti, quella scelta vince, «originale» la toglie', () async {
    final bundle = BundleAspetto(_BundleFinto());
    final evento = Uint8List.fromList([7]), mia = Uint8List.fromList([8]);
    AspettoRemoto.imposta(immagini: {
      AspettoRemoto.percorsoCatalogo('skin_natale', 'base'): evento,
      AspettoRemoto.percorsoCatalogo('skin_mia', 'base'): mia,
    }, premi: {
      'skin_natale': {'tipo': 'skin', 'personaggio': 'nyx', 'evento': true, 'stato': 'pubblicato', 'pose': {'base': 'b' * 24},
        'dal': _iso(ora.subtract(const Duration(days: 1))), 'al': _iso(ora.add(const Duration(days: 1)))},
      'skin_mia': {'tipo': 'skin', 'personaggio': 'nyx', 'stato': 'pubblicato', 'pose': {'base': 'c' * 24}, 'prezzo': 100},
    });
    Future<List<int>> nyx(String posa) async => (await bundle.load('assets/grafica/personaggi/nyx_$posa.png')).buffer.asUint8List();
    expect(await nyx('base'), [7]);
    expect(await nyx('parla'), [7], reason: 'posa mancante = la principale');
    expect((await bundle.load('assets/grafica/personaggi/atlas_base.png')).buffer.asUint8List(), [1, 2, 3]);
    p.cosmetiche['skin_nyx'] = 'skin_mia';
    StudioRemoto.applicaSkin(p);
    expect(await nyx('base'), [8]);
    p.cosmetiche['skin_nyx'] = 'originale';
    StudioRemoto.applicaSkin(p);
    expect(await nyx('base'), [1, 2, 3]);
  });

  test('bundle: in vendita nel periodo, consegna il contenuto, una volta sola', () {
    AspettoRemoto.imposta(bundle: {
      'bundle_natale': {'nome': {'it': 'Scrigno'}, 'prezzo': 900, 'valore': 1500, 'limite': 1,
        'contenuto': [{'tipo': 'oggetto', 'id': 'orbe_aurora'}, {'tipo': 'gettoni', 'n': 5}, {'tipo': 'scudi', 'n': 1}],
        'al': _iso(ora.add(const Duration(days: 2)))},
      'bundle_finito': {'nome': {'it': 'Vecchio'}, 'prezzo': 10, 'contenuto': [], 'al': _iso(ora.subtract(const Duration(days: 1)))},
    });
    expect(StudioRemoto.bundle.map((b) => b.id), ['bundle_natale']);
    final b = StudioRemoto.bundle.single;
    expect(b.sconto, 40);
    final g0 = p.gettoni;
    b.consegna(p);
    expect(p.posseduti, contains('orbe_aurora'));
    expect(p.gettoni, g0 + 5);
    expect(b.comprato(p), isTrue);
  });

  test('i titoli si meritano, non si comprano', () {
    final cacciatore = Titolo.tutti.firstWhere((t) => t.id == 'cacciatore');
    expect(cacciatore.sbloccato(p), isFalse);
    expect(cacciatore.come, 'Risolvi 50 enigmi');
    p.vittorie = 50;
    expect(cacciatore.sbloccato(p), isTrue);
    // chi l'aveva comprato prima lo tiene
    final oracolo = Titolo.tutti.firstWhere((t) => t.id == 'oracolo');
    p.posseduti.add('oracolo');
    expect(oracolo.sbloccato(p), isTrue);
    for (final t in Titolo.tutti) {
      expect(t.misura, isNotNull, reason: t.id);
    }
  });

  test('fase 2: sfondi (anche animati) e ritratti del pannello, non nella bacheca', () {
    AspettoRemoto.imposta(premi: {
      'x_lago': {...premio('sfondo', {'misura': 'manuale'}, prezzo: 1500), 'video': 'b' * 24},
      'x_volpe': premio('ritratto', {'misura': 'manuale'}, prezzo: 500),
      'x_gufo': premio('ritratto', {'misura': 'manuale'}),
    });
    final lago = StudioRemoto.premio('x_lago')!;
    expect(lago.categoria, 'sfondi');
    expect(lago.video, 'b' * 24);
    expect(StudioRemoto.di('sfondi', p).map((x) => x.id), ['x_lago']);
    expect(premiBacheca.any((x) => x.id == 'x_lago' || x.id == 'x_volpe'), isFalse);
    expect(lago.vinto(p), isFalse);
    p.posseduti.add('x_lago');
    expect(lago.vinto(p), isTrue);
    // ritratti: si trovano per id (anche per gli altri giocatori) e hanno il loro prezzo
    expect(Ritratto.per('x_volpe').prezzo, 500);
    expect(Ritratto.per('x_volpe').immagine, AspettoRemoto.percorsoCatalogo('x_volpe'));
    expect(Ritratto.per('x_gufo').prezzo, 0);
    expect(Ritratto.per('sconosciuto').id, Ritratto.tutti.first.id);
  });
}
