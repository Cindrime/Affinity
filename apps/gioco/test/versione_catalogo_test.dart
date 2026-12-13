import 'package:affinity/servizi/versione_catalogo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Stagioni accetta solo la versione intera 1', () {
    expect(catalogoV1({'version': 1}), isTrue);
    expect(catalogoV1({}), isFalse);
    for (final valore in [null, 0, 2, 1.0, '1', true]) {
      expect(catalogoV1({'version': valore}), isFalse);
    }
  });

  test('Categorie richiede anche la corrispondenza con versione', () {
    bool valida(Map<String, dynamic> dati) =>
        catalogoV1(dati, verificaVersioneIt: true);
    expect(valida({'version': 1, 'versione': 1}), isTrue);
    expect(valida({'version': 1}), isFalse);
    expect(valida({'versione': 1}), isFalse);
    expect(valida({'version': 1, 'versione': 2}), isFalse);
  });
}
