import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // L'italiano è scritto nel codice. Riutilizza lo scanner del progetto per
  // includere anche trN, i cataloghi e le stringhe Dart con escape.
  final risultato = Process.runSync('python3', [
    '-B',
    '-c',
    '''
import json,sys
sys.path.insert(0,'tool/lingue')
from controlla import frasi_del_codice
print(json.dumps(sorted(frasi_del_codice())))
'''
  ]);
  if (risultato.exitCode != 0) throw StateError(risultato.stderr.toString());
  final chiavi =
      (jsonDecode(risultato.stdout as String) as List).cast<String>().toSet();
  test('Lo scanner della Lega restituisce le divisioni concrete', () {
    expect(chiavi, isNot(contains(r"${d?['divisione'] ?? 'Bronzo'}")));
    expect(chiavi, containsAll(['Bronzo', 'Argento', 'Oro', 'Diamante']));
  });
  final campi = RegExp(r'\{\w+\}');
  List<String> segnaposti(String s) =>
      campi.allMatches(s).map((m) => m[0]!).toList()..sort();
  for (final lingua in ['en', 'es', 'fr', 'de', 'pt']) {
    test('Catalogo $lingua, copertura italiana e segnaposti', () {
      final dati =
          jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync())
              as Map;
      expect(chiavi, isNotEmpty);
      for (final k in chiavi) {
        final t = dati[k];
        expect(t, isA<String>(), reason: k);
        expect((t as String).trim(), isNotEmpty, reason: k);
        expect(segnaposti(t), segnaposti(k), reason: k);
        expect('{'.allMatches(t).length, '}'.allMatches(t).length, reason: k);
        if (k.length > 4 &&
            k.contains(RegExp('[A-Z]')) &&
            k == k.toUpperCase()) {
          expect(t, t.toUpperCase(), reason: k);
        }
        if (k.contains('Daily')) expect(t, contains('Daily'), reason: k);
        // il nome si scrive come in italiano: «Surrexi» nelle frasi, «SURREXI» solo nelle scritte tutte maiuscole
        // (18/12/2026: prima le traduzioni lo volevano sempre maiuscolo, diverso dall'italiano)
        if (k.contains('Surrexi')) {
          expect(t, isNot(matches(RegExp(r'\bSURREXI\b'))), reason: k);
        }
      }
    });
  }
}
