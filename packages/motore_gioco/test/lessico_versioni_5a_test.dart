import 'dart:convert';
import 'dart:typed_data';

import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

void main() {
  Sasd carica({Object? plurali = const [], Object? sinonimi = const {}}) =>
      Sasd.daDati(
        vocabolario: 'auto',
        vettori: Uint8List.fromList([1]),
        plurali: jsonEncode(plurali),
        sinonimi: jsonEncode(sinonimi),
      );

  test('Dizionari vuoti ammessi e gruppi validi accettati', () {
    carica();
    carica(plurali: [
      ['casa', 'case']
    ], sinonimi: {
      'auto': ['macchina']
    });
  });

  test('Ogni plurale richiede esattamente due parole', () {
    for (final valore in [
      null,
      {},
      ['ab'],
      [null],
      [[]],
      [
        ['a']
      ],
      [
        ['a', 'b', 'c']
      ],
      [
        ['a', 1]
      ],
      [
        [' ', 'b']
      ]
    ]) {
      expect(() => carica(plurali: valore), throwsFormatException);
    }
  });

  test('Sinonimi senza conversioni implicite in testo', () {
    for (final valore in [
      null,
      [],
      {
        ' ': ['a']
      },
      {'auto': []},
      {'auto': 'a'},
      {
        'auto': ['a', null]
      },
      {
        'auto': [1]
      },
      {
        'auto': [' ']
      },
      {
        'auto': [{}]
      }
    ]) {
      expect(() => carica(sinonimi: valore), throwsFormatException);
    }
  });
}
