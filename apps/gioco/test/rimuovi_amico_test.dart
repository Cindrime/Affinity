import 'package:affinity/servizi/account.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Conferma necessaria anche se il menu era già aperto', () async {
    var invii = 0;
    for (final (abilitato, ok) in [(false, true), (true, false)]) {
      final r = await rimuoviAmico('Ada',
          abilitato: () => abilitato,
          conferma: () async => ok,
          invia: (via, dati) async {
            invii++;
            return (null, null);
          });
      expect(r, isNull);
    }
    expect(invii, 0);
  });
  test('Usa solo il nickname confermato e sostituisce la lista dalla risposta',
      () async {
    String? rotta;
    Map<String, dynamic>? corpo;
    final r = await rimuoviAmico('Ada',
        abilitato: () => true,
        conferma: () async => true,
        invia: (via, dati) async {
          rotta = via;
          corpo = dati;
          return (
            {
              'ok': true,
              'amici': [
                {'nick': 'Lia'}
              ]
            },
            null
          );
        });
    expect(rotta, 'amico-togli');
    expect(corpo, {'nick': 'Ada'});
    expect(r, [
      {'nick': 'Lia'}
    ]);
  });
  test('Cambio account prima della conferma interrompe la richiesta', () async {
    var valido = true;
    final r = await rimuoviAmico('Ada',
        abilitato: () => valido,
        conferma: () async {
          valido = false;
          return true;
        },
        invia: (_, __) async => fail('Richiesta inattesa'));
    expect(r, isNull);
  });
  test('Errore o amico ancora presente non cancellano la lista locale',
      () async {
    for (final j in [
      null,
      {
        'ok': true,
        'amici': [
          {'nick': 'Ada'}
        ]
      },
      {
        'ok': true,
        'amici': [{}]
      }
    ]) {
      await expectLater(
          rimuoviAmico('Ada',
              abilitato: () => true,
              conferma: () async => true,
              invia: (_, __) async => (j, null)),
          throwsStateError);
    }
  });
}
