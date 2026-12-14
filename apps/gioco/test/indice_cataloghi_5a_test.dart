import 'dart:convert';
import 'dart:io';

import 'package:affinity/servizi/versione_catalogo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const nome = 'temi.json';
  Object? carica(String file) =>
      jsonDecode(File('assets/dati/$file').readAsStringSync());

  test('Indice e temi distribuiti sono leggibili senza alterazioni', () {
    final indice = carica('versioni_cataloghi.json');
    for (final f in [
      nome,
      'plurali.json',
      'sinonimi.json',
      'enigmi.json',
      'enigmi_lingue.json',
    ]) {
      verificaFormato(indice, f);
    }
    final dati = carica(nome);
    expect(temiCatalogo(dati), dati);
  });

  test('Indice e singola voce richiedono versioni intere coerenti', () {
    const file = {
      nome: {'version': 1},
    };
    verificaFormato({'version': 1, 'versione': 1, 'file': file}, nome);
    for (final errore in [
      null,
      [],
      {},
      {'version': 2},
      {'version': 1.0},
      {'version': '1'},
      {'version': 1, 'versione': 2},
    ]) {
      final indice = errore is Map
          ? {...errore.cast<String, dynamic>(), 'file': file}
          : errore;
      expect(() => verificaFormato(indice, nome), throwsFormatException);
      expect(
        () => verificaFormato({
          'version': 1,
          'file': {nome: errore},
        }, nome),
        throwsFormatException,
      );
    }
    expect(
      () => verificaFormato({'version': 1, 'file': file}, 'ignoto'),
      throwsFormatException,
    );
  });

  test('Una voce errata non nasconde gli altri temi', () {
    expect(temiCatalogo([]), isEmpty);
    expect(
      temiCatalogo({
        'a': 'Sole',
        'b': null,
        'c': {},
        'd': false,
        'e': ' ',
        ' ': 'tema',
      }),
      {'a': 'Sole'},
    );
  });
}
