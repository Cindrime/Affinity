import 'package:affinity/servizi/notifiche.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Lettura e modifica di un solo tipo senza altri campi', () async {
    final invii = <Map<String, dynamic>?>[];
    final s = PreferenzePush((via, dati) async {
      invii.add(dati);
      return ({'daily': true, 'tornei': true, 'amici': true, ...?dati}, null);
    });
    expect((await s.leggi())?['daily'], true);
    expect(await s.leggi({'amici': false}),
        {'daily': true, 'tornei': true, 'amici': false});
    expect(invii, [
      null,
      {'amici': false}
    ]);
  });
  test('Nessuna preferenza inventata in caso di errore o funzione spenta',
      () async {
    expect(
        await PreferenzePush((_, __) async => ({'attivo': false}, null))
            .leggi(),
        isNull);
    expect(await PreferenzePush((_, __) async => (null, 'errore')).leggi(),
        isNull);
    expect(await PreferenzePush((_, __) async => throw Exception()).leggi(),
        isNull);
  });
}
