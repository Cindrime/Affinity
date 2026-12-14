import 'dart:async';
import 'package:affinity/servizi/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final s = {
    'id': 'abc',
    'avversario': 'x',
    'mio': {},
    'suo': {},
    'esito': 'pari'
  };
  const amici = {'x'};
  final catalogo = {
    'reazioni': {
      'a': {'it': 'A', 'pt-BR': 'B'}
    }
  };
  test('Solo tra amici a sfida conclusa, una richiesta anche con doppio tocco',
      () async {
    final r = ReazioniSfide();
    await r.carica((via, dati) async {
      expect(via, 'sfida-reazioni');
      expect(dati, isNull);
      return (catalogo, null);
    }, 'pt');
    expect(r.testi, {'a': 'B'});
    expect(r.possibile(s, {}), isFalse);
    expect(r.possibile({...s, 'mio': null}, amici), isFalse);
    expect(
        r.possibile({
          ...s,
          'reazione': {'mia': false}
        }, amici),
        isFalse);
    final attesa = Completer<void>();
    int richieste = 0;
    Future<(Map<String, dynamic>?, String?)> invia(
        String via, Map<String, dynamic>? dati) async {
      richieste++;
      expect(via, 'sfida-reagisci');
      expect(dati, {'id': 'abc', 'reazione': 'a'});
      await attesa.future;
      return ({'ok': true}, null);
    }

    final primo = r.invia(invia, s, amici, 'a');
    expect(await r.invia(invia, s, amici, 'a'), isFalse);
    attesa.complete();
    expect(await primo, isTrue);
    expect(r.possibile(s, amici), isFalse);
    expect(richieste, 1);
  });
  test('Spenta, errore o rifiuto', () async {
    final r = ReazioniSfide();
    await r.carica(
        (_, __) async => ({...catalogo, 'attivo': false}, null), 'it');
    expect(r.testi, isEmpty);
    await r.carica((_, __) async => (null, 'errore'), 'it');
    expect(r.testi, isEmpty);
    await r.carica((_, __) async => (catalogo, null), 'it');
    expect(await r.invia((_, __) async => (null, 'errore'), s, amici, 'a'),
        isFalse);
    expect(r.possibile(s, amici), isTrue);
  });
}
