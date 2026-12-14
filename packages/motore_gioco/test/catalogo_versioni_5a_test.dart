import 'dart:convert';
import 'dart:io';

import 'package:motore_gioco/motore_gioco.dart';
import 'package:motore_gioco/src/traduzioni_catalogo_5a.dart';
import 'package:test/test.dart';

void main() {
  const cartella = '../../apps/gioco/assets/dati';
  final cat = File('$cartella/enigmi.json').readAsStringSync();
  final lingue = File('$cartella/enigmi_lingue.json').readAsStringSync();
  final dati = jsonDecode(cat) as Map<String, dynamic>;
  final tr = jsonDecode(lingue) as Map<String, dynamic>;

  test('Dati reali invariati e versione storica accettata', () {
    expect(leggiTraduzioni(lingue, avvisa: fail), tr);
    final precedente = {...dati}..remove('version');
    final base = Catalogo.daJson(jsonEncode(precedente));
    final attuale = Catalogo.daJson(cat, lingue: lingue);
    expect(attuale.tutti.map((e) => e.id), base.tutti.map((e) => e.id));
    expect(attuale.tutti.map((e) => e.parola), base.tutti.map((e) => e.parola));
    expect(attuale.tutti.where((e) => !e.internazionale).length, 5);
  });

  test('Versioni incompatibili o discordanti vengono respinte', () {
    for (final k in ['version', 'versione']) {
      for (final v in [null, '1', 1.0, true, 2]) {
        expect(
          () => Catalogo.daJson(jsonEncode({...dati, k: v})),
          throwsFormatException,
        );
      }
    }
  });

  test(
    'Una traduzione non può sostituire la soluzione o gli indizi italiani',
    () {
      final base = Catalogo.daJson(cat);
      final primo = base.tutti.first;
      final id = primo.id;
      final altra = base.tutti.last.id;
      final riga = tr[id] as Map<String, dynamic>;
      for (final difetto in [
        {'parola': 'altra'},
        {'id': 'x'},
        {'lingue': {}},
        {
          'lingue': {
            ...riga['lingue'] as Map,
            'it': {
              'accettate': ['altra']
            }
          }
        },
        {'motivoPortata': 1},
      ]) {
        final testo = jsonEncode({
          ...tr,
          id: {...riga, ...difetto},
        });
        final c = Catalogo.daJson(cat, lingue: testo);
        expect(c.perId(id)!.parola, primo.parola);
        expect(c.perId(id)!.indizi, primo.indizi);
        expect(c.perId(id)!.internazionale, isFalse);
        expect(c.perId(altra)!.haLingua('de'), isTrue);
      }
    },
  );

  test('File danneggiato: solo italiano e un avviso anonimo', () {
    for (final testo in [
      '{segreto',
      'null',
      '[]',
      '{}',
      '{"a":null,"b":false}',
    ]) {
      final log = <String>[];
      expect(leggiTraduzioni(testo, avvisa: log.add), isEmpty);
      expect(log, ['enigmi_lingue.json incompatibile']);
      final c = Catalogo.daJson(cat, lingue: testo);
      expect(c.tutti, isNotEmpty);
      expect(c.tutti.where((e) => e.internazionale), isEmpty);
    }
  });
}
