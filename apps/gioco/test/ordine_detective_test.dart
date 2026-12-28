import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:affinity/schermate/ordine_detective.dart';
import 'package:affinity/servizi/creazioni.dart';
import 'package:flutter_test/flutter_test.dart';

dynamic _leggi(String percorso) =>
    jsonDecode(File('../../$percorso').readAsStringSync());

Iterable<Map> _catalogo() sync* {
  for (final saga in ['eredita-del-corvo', 'misteri-dicembre']) {
    for (final e in _leggi('eco/saghe/$saga.json')['episodi']) {
      yield e['lingue'];
    }
  }
  for (final r
      in _leggi('docs/revisioni-detective/casi-11-16.json')['revisioni']) {
    yield {
      'it': r['caso'],
      for (final v in r['traduzioni']) v['lingua']: v,
    };
  }
}

Caso _controlla(Map j) {
  final c = Caso.daJson(j, (_) => true)!;
  final nomi = c.sospettati.map((s) => s.nome).toSet();
  expect(nomi, hasLength(c.sospettati.length));
  expect(c.capitoli, hasLength(j['capitoli'].length));
  expect(c.indizioFinale.trim(), isNotEmpty);
  for (final cap in c.capitoli) {
    final prove = cap.indizi.map((i) => i.testo.trim()).toSet();
    expect(prove, isNot(contains('')));
    expect(prove, hasLength(cap.indizi.length));
  }
  final tutte = c.capitoli.expand((cap) => cap.indizi);
  expect(tutte.any((p) => p.vero), isTrue);
  expect(tutte.any((p) => !p.vero), isTrue);
  if (c.mistero) {
    expect(c.spiegazioni.toSet(), hasLength(c.spiegazioni.length));
    expect(c.spiegazioni, contains(c.colpevole));
  } else {
    expect(nomi, contains(c.colpevole));
    expect(c.movente, isNotEmpty);
    expect(c.moventiFalsi, isNotEmpty);
    expect(c.moventiFalsi, isNot(contains(c.movente)));
  }
  return c;
}

void main() {
  test('Detective · prove e piste coerenti tra le sei edizioni', () {
    final catalogo = _catalogo().toList();
    expect(catalogo.length, greaterThanOrEqualTo(13));
    for (final gruppo in catalogo) {
      expect(
          gruppo.keys, unorderedEquals(['it', 'en', 'es', 'fr', 'pt', 'de']));
      final base = _controlla(gruppo['it']);
      for (final j in gruppo.values) {
        final c = _controlla(j);
        expect(c.sospettati.map((x) => x.nome),
            base.sospettati.map((x) => x.nome));
        expect(c.mistero, base.mistero);
        if (c.mistero) {
          expect(c.spiegazioni.indexOf(c.colpevole),
              base.spiegazioni.indexOf(base.colpevole));
        } else {
          expect(c.colpevole, base.colpevole);
        }
        expect(c.capitoli.map((cap) => cap.indizi.map((p) => p.vero)),
            base.capitoli.map((cap) => cap.indizi.map((p) => p.vero)));
        final ordine = OrdineDetective.nuovo(c, casuale: Random(45));
        final copia = Caso.daJson(c.toJson(), (_) => true)!;
        final riaperto = OrdineDetective.riprendi(
            copia, jsonDecode(jsonEncode(ordine.dati)));
        expect(riaperto.dati, ordine.dati);
        expect(riaperto.persone, unorderedEquals(c.sospettati.asMap().keys));
        expect(
            riaperto.spiegazioni, unorderedEquals(c.spiegazioni.asMap().keys));
        for (final (n, cap) in c.capitoli.indexed) {
          expect(riaperto.prove[n], unorderedEquals(cap.indizi.asMap().keys));
        }
      }
    }
    for (final c in _leggi('contenuti/casi-lingue.json')) {
      _controlla(c);
    }
  });

  test('Corvo · la posizione nella lista non indica più la soluzione', () {
    final casuale = Random(53);
    final episodi =
        _catalogo().take(5).map((v) => _controlla(v['it'])).toList();
    var primo = 0, utile = 0, capitoli = 0;
    for (final c in episodi) {
      final vecchio = OrdineDetective.riprendi(c, {
        'persone': [0, 0, 9, 2],
        'prove': [null]
      });
      expect(vecchio.persone, c.sospettati.asMap().keys);
      expect(vecchio.prove.first, c.capitoli.first.indizi.asMap().keys);
      for (var n = 0; n < 200; n++) {
        final o = OrdineDetective.nuovo(c, casuale: casuale);
        if (c.sospettati[o.persone.first].nome == c.colpevole) primo++;
        for (final (i, cap) in c.capitoli.indexed) {
          capitoli++;
          if (cap.indizi[o.prove[i].first].vero) utile++;
        }
      }
    }
    expect(primo, inInclusiveRange(180, 320));
    expect(utile / capitoli, inInclusiveRange(.45, .70));
    print(
        'Corvo · primo sospettato $primo/1000, prima prova utile $utile/$capitoli');
  });
}
