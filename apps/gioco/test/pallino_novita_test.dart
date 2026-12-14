import 'dart:convert';
import 'package:affinity/servizi/novita.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 14, 12);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Home e impostazioni condividono la risposta, apertura e aggiornamento',
      () async {
    var richieste = 0;
    String testo = 'x';
    final lettore = LettoreNovita((via) async {
      richieste++;
      return (
        stato: 200,
        dati: utf8.encode(jsonEncode({
          'novita': [
            {
              'versione': '1',
              'testi': {'it': testo, 'en': 'y'}
            }
          ]
        }))
      );
    }, installata: () async => '1');
    final prefs = await SharedPreferences.getInstance();
    final home = lettore.carica('it', ora);
    final menu = lettore.carica('it', ora);
    expect(identical(home, menu), isTrue);
    final n = (await home)!;
    expect(n.daVedere(prefs), isTrue);
    expect(richieste, 1);
    await (await menu)!.segnaViste(prefs);
    await prefs.reload();
    expect(n.daVedere(prefs), isFalse);
    final inglese = (await lettore.carica('en', ora))!;
    expect(inglese.daVedere(prefs), isTrue);
    await inglese.segnaViste(prefs);
    expect(n.daVedere(prefs), isFalse);
    testo = 'z';
    final nuova = await lettore.carica('it', ora.add(const Duration(days: 1)));
    expect(nuova!.daVedere(prefs), isTrue);
    expect(NovitaDelGiorno('2', 'it', n.voci).daVedere(prefs), isTrue);
  });
  test('Interruttore spento o errore non mostrano il pallino', () async {
    for (final stato in [200, 404, 503, 0]) {
      final lettore = LettoreNovita((_) async {
        if (stato == 0) throw Exception();
        return (
          stato: stato,
          dati: utf8.encode(
              '{"attivo":false,"novita":[{"versione":"1","testi":{"it":"x"}}]}')
        );
      }, installata: () async => '1');
      expect(await lettore.carica('it', ora), isNull);
    }
  });
}
