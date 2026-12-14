import 'package:affinity/widget/tastiera.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Sessanta aggiornamenti per lingua riusano gli accenti', () {
    final viste = Set<Object>.identity();
    for (final lingua in Tastiera.accentiPerLingua.keys) {
      for (var frame = 0; frame < 60; frame++) {
        viste.add(Tastiera.varianti(lingua));
      }
    }
    expect(viste.length, 6);
    final italiano = Tastiera.varianti('it');
    expect(italiano['e'], containsAll(['è', 'é']));
    expect(() => italiano.clear(), throwsUnsupportedError);
    expect(() => italiano['e']!.clear(), throwsUnsupportedError);
    expect(Tastiera.varianti('sconosciuta'), same(italiano));
  });
}
