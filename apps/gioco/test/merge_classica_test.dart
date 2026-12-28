import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  for (final prendiRemota in [true, false]) {
    test(
        'Due telefoni, serie corrente dalla copia scelta, record massimo, bonus una volta · remota $prendiRemota',
        () async {
      final prima = {
        'monete': 50,
        'gettoni': 3,
        'posseduti': ['bundle:passato'],
        'modi': {
          'classica': {
            'serie': 10,
            'record': 18,
            'giornoBonus': Modi.oggi(),
            'bonus': {'5': 25, '10': 25},
          }
        },
      };
      final dopo = {
        'monete': 100,
        'gettoni': 2,
        'posseduti': ['blu'],
        'modi': {
          'classica': {
            'serie': 4,
            'record': 15,
            'giornoBonus': Modi.oggi(),
            'bonus': {'10': 25, '15': 25},
          },
          'lampo': {'record': 95},
        },
      };
      final p = Progressi(prefs)..applica(prendiRemota ? prima : dopo);
      final invii = <String>[];
      Future<int?> invia(String voce, int n, String? rif) async {
        invii.add(rif!);
        return n;
      }

      p.movimentoMonete = invia;
      for (var i = 0; i < 2; i++) {
        p.ripristinaProfilo(prendiRemota ? dopo : prima,
            usaCopia: prendiRemota);
      }
      await p.salva();
      final nuovo = Progressi(prefs)..movimentoMonete = invia;
      final m = Modi(nuovo);
      expect(m.serieClassica, 4);
      expect(m.recordClassica, 18);
      expect(m.recordLampo, 95);
      expect(m.prossimaSogliaClassica, 20);
      expect(nuovo.posseduti, {'nessuna', 'blu'});
      expect(nuovo.monete, 100);
      expect(nuovo.gettoni, 2);
      expect(invii, isEmpty);
      for (var i = 5; i < 20; i++) {
        expect(await m.registraClassica(true), (i, 0));
      }
      expect(await m.registraClassica(true), (20, 25));
      expect(nuovo.monete, 125);
      expect(invii, ['${Modi.oggi()}-20']);
      expect(m.prossimaSogliaClassica, isNull);
    });
  }

  test('Profilo senza serie, riferimenti di giorni diversi e chiavi non valide',
      () {
    final p = Progressi(prefs);
    final m = Modi(p);
    void importa(Map<String, dynamic> dati) => p.ripristinaProfilo({
          'modi': {'classica': dati},
        }, usaCopia: false);
    importa({
      'serie': 6,
      'record': 9,
      'bonus': {'5': 25},
      'giornoBonus': '2025-01-01'
    });
    expect(m.serieClassica, 0);
    expect(m.recordClassica, 9);
    importa({
      'record': -5,
      'giornoBonus': Modi.oggi(),
      'bonus': {
        '10': 25,
        '0': 25,
        '15': 0,
        '20': -10,
        '25': 101,
        'x': 88,
      }
    });
    importa({
      'record': '18',
      'giornoBonus': '2025-01-02',
      'bonus': {'15': 25}
    });
    expect(m.recordClassica, 9);
    expect(m.prossimaSogliaClassica, 5);
    expect(p.modi['classica']['bonus'], {'10': 25});
  });
}
