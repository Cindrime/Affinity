import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/testi_server.dart';
import 'package:flutter_test/flutter_test.dart';

// QA 7/12: i messaggi del server (scritti in italiano) arrivano nella lingua del giocatore.
void main() {
  final modelli = jsonDecode(File('assets/lingue/server.json').readAsStringSync()) as Map<String, dynamic>;
  setUp(() => TestiServer.perProve(modelli));
  tearDown(() => Lingua.perProve('it', const {}));

  test('ogni modello ha le 5 lingue con gli stessi segnaposto', () {
    final seg = RegExp(r'\{v\d+\}');
    for (final e in modelli.entries) {
      final it = seg.allMatches(e.key).map((m) => m[0]).toSet();
      for (final l in ['en', 'es', 'pt', 'fr', 'de']) {
        final v = (e.value as Map)[l] as String?;
        expect(v, isNotNull, reason: '${e.key} [$l]');
        expect(seg.allMatches(v!).map((m) => m[0]).toSet(), it, reason: '${e.key} [$l]');
      }
    }
  });

  test('errori, regali e diretta nella lingua del giocatore', () {
    Lingua.perProve('de', const {});
    expect(trServer('Enigma sconosciuto.'), isNot('Enigma sconosciuto.'));
    final regalo = trServer('Hai vinto la sfida contro @luca_92!');
    expect(regalo, contains('@luca_92'));
    expect(regalo, isNot(contains('Hai vinto')));
    final diretta = trServer("ha risolto l'enigma 3 · 120 punti");
    expect(diretta, contains('3'));
    expect(diretta, contains('120'));
    expect(diretta, isNot(contains('risolto')));
    Lingua.perProve('en', const {});
    expect(trServer('Vittoria nel 2 contro 2: +40 monete!'), contains('40'));
    expect(trServer('Vittoria nel 2 contro 2: +40 monete!'), isNot(contains('Vittoria')));
    // una frase sconosciuta resta com'è; in italiano non cambia nulla
    expect(trServer('frase mai vista'), 'frase mai vista');
    Lingua.perProve('it', const {});
    expect(trServer('Enigma sconosciuto.'), 'Enigma sconosciuto.');
  });
}
