import 'package:flutter_test/flutter_test.dart';
import 'package:affinity/servizi/singolari_6a.dart';

void main() {
  test('Una sola partita mantiene il numero nelle sei lingue', () {
    for (final l in ['it','en','es','fr','de','pt']) {
      for (final k in ['Risolvi {n} casi Detective','Gioca {n} tornei']) {
        expect(testoBadge(l,k,1), contains('{n}'));
        expect(testoBadge(l,k,2), isNull);
      }
    }
    expect(testoBadge('pt','Maestro dei sinonimi',null),'Mestre dos sinônimos');
  });
}
