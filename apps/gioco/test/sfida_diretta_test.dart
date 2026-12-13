import 'package:flutter_test/flutter_test.dart';
import 'package:affinity/servizi/sfida_diretta.dart';

void main() {
  test('Solo link dell’app o del dominio ufficiale', () {
    for (final s in ['affinity://enigma/abc','https://cindrime.eu/e/abc','https://cindrime.eu/gioco/?e=abc']) {
      expect(richiestaSfida(Uri.parse(s))?.path, '/e/abc');
    }
    expect(richiestaSfida(Uri.parse('https://altro.test/e/abc')), isNull);
    expect(richiestaSfida(Uri.parse('https://cindrime.eu/e/a%2Fb')), isNull);
  });
}
