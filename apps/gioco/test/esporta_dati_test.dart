import 'dart:convert';
import 'package:affinity/servizi/dati_account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final dati = <String, dynamic>{
    'version': 1,
    'token': 'privato',
    'profilo': {'nome': 'É', 'chiave': 'privato'},
    'badge': {
      'posseduti': ['badge_a', 'privato'],
      'inviati': []
    },
    'partite': {
      'storico': [
        {
          'id': 'x',
          'token': 'privato',
          'q': {'k': 'privato'}
        }
      ]
    }
  };
  test('GET senza parametri e solo campi previsti anche nello storico',
      () async {
    String? via;
    final s = await esportaDatiPersonali(
        leggi: (p) async {
          via = p;
          return (dati, null);
        },
        stessaSessione: () => true);
    expect(via, 'esporta-dati');
    expect(s, isNot(contains('privato')));
    expect(jsonDecode(s!)['profilo'], {'nome': 'É'});
    expect(jsonDecode(s)['partite']['storico'], [
      {'id': 'x'}
    ]);
  });
  test('Cambio di sessione durante la lettura annulla la condivisione',
      () async {
    var valida = true;
    expect(
        await esportaDatiPersonali(
            leggi: (_) async {
              valida = false;
              return (dati, null);
            },
            stessaSessione: () => valida),
        isNull);
  });
  test('Funzione spenta, errore o formato inatteso', () async {
    for (final j in [
      {...dati, 'attivo': false},
      {...dati, 'version': 2},
      {...dati, 'profilo': null}
    ]) {
      expect(
          await esportaDatiPersonali(
              leggi: (_) async => (j, null), stessaSessione: () => true),
          isNull);
    }
    expect(
        await esportaDatiPersonali(
            leggi: (_) async => throw Exception(), stessaSessione: () => true),
        isNull);
  });
}
