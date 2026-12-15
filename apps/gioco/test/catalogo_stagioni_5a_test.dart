import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/catalogo_stagioni_5a.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dati = jsonDecode(
    File('assets/dati/stagioni.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  final storie = dati['stagioni'] as List;
  final prima = storie.first as Map<String, dynamic>;
  String titolo(Map<String, dynamic> s) => s['titolo'] as String;

  test('Il calendario distribuito conserva ordine, inizio e durata', () {
    final c = calendarioStagioni(dati, titolo)!;
    expect(c.inizio, DateTime.parse(dati['inizio']));
    expect(c.durata, dati['giorni']);
    expect(c.storie, storie.map((s) => s['titolo']));
  });

  test(
    'Rifiuta versioni discordanti, date normalizzate e durate non valide',
    () {
      for (final errore in [
        {'version': 2},
        {'versione': 0},
        {'inizio': '2026-02-29'},
        {'inizio': '2026-13-01'},
        {'inizio': '2026-01-01T12:00:00Z'},
        {'inizio': null},
        {'stagioni': []},
        {'stagioni': {}},
        for (final giorni in [null, 0, -1, 0.5, 28.0, '28']) {'giorni': giorni},
      ]) {
        expect(
          calendarioStagioni({...dati, ...errore}, titolo),
          isNull,
          reason: errore.toString(),
        );
      }
      expect(
        calendarioStagioni({...dati, 'inizio': '2028-02-29'}, titolo)!.inizio,
        DateTime(2028, 2, 29),
      );
    },
  );

  test('Una storia guasta in fondo non produce un calendario parziale', () {
    for (final errore in [
      null,
      {'titolo': ' '},
      {'capitoli': []},
      {
        'capitoli': [null],
      },
      {
        'capitoli': [
          {'titolo': 'Capitolo', 'testo': ' '},
        ],
      },
      {
        'capitoli': [
          {'titolo': false, 'testo': 'Testo'},
        ],
      },
    ]) {
      final ultima = errore == null ? null : {...prima, ...errore};
      expect(
        calendarioStagioni({
          ...dati,
          'stagioni': [...storie, ultima],
        }, titolo),
        isNull,
      );
    }
  });
}
