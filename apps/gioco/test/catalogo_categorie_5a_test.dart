import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/catalogo_categorie_5a.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const t = {
    'Arte': ['Teatro'],
  };
  final dati = jsonDecode(
    File('assets/dati/categorie.json').readAsStringSync(),
  ) as Map<String, dynamic>;

  test('Il catalogo incluso conserva tutte le associazioni', () {
    final c = leggiCategorieIncluse(dati)!;
    expect(c.tassonomia, dati['tassonomia']);
    expect({
      for (final e in c.parole.entries) e.key: [e.value.$1, e.value.$2],
    }, dati['parole']);
  });

  test('Una parola finale errata invalida tutto il catalogo incluso', () {
    final parole = dati['parole'] as Map;
    for (final errore in [
      null,
      [],
      ['Arte'],
      ['Arte', ' '],
      ['Arte', false],
      ['inesistente', 'Teatro'],
    ]) {
      expect(
        leggiCategorieIncluse({
          ...dati,
          'parole': {...parole.cast<String, dynamic>(), 'x': errore},
        }),
        isNull,
      );
    }
  });

  test('Compatibilità delle copie locali e delle risposte del server', () {
    const vecchia = {'tassonomia': t};
    expect(leggiTassonomia(vecchia, locale: true), t);
    expect(leggiTassonomia(vecchia), isNull);
    expect(leggiTassonomia({...vecchia, 'versione': 1}), t);
    expect(leggiTassonomia({...vecchia, 'version': 1}, locale: true), t);
    expect(
      leggiTassonomia({
        ...vecchia,
        'conteggi': {},
        'proposte': 0,
        'senzaCategoria': 0,
      }),
      t,
    );
  });

  test('Versioni errate o discordanti non sostituiscono le categorie', () {
    for (final v in [null, 0, 2, '1', 1.0, true]) {
      for (final versione in [
        {'version': v},
        {'versione': v},
        {'version': 1, 'versione': v},
        {'version': v, 'versione': 1},
      ]) {
        final copia = {...versione, 'tassonomia': t};
        expect(leggiTassonomia(copia, locale: true), isNull);
        expect(leggiTassonomia(copia), isNull);
      }
    }
  });

  test('Scarta anche la prima aggiunta se la seconda è malformata', () {
    for (final v in [
      null,
      1,
      'Teatro',
      [null],
      [' '],
      [{}],
    ]) {
      expect(
        leggiTassonomia({
          'version': 1,
          'tassonomia': {...t, 'Musica': v},
        }),
        isNull,
      );
    }
  });
}
