import 'dart:io';
import 'package:affinity/widget/icona_ricompensa.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Le coppie della barra e i premi hanno un file e una voce in guida', () {
    final guida = File('../../docs/GRAFICA_ICONE.md').readAsStringSync();
    for (final path in [
      for (var i = 1; i <= 8; i++) 'assets/grafica/icone/I$i.png',
      for (final b in Bottino.values) percorsoRicompensa(b),
    ]) {
      expect(File(path).lengthSync(), greaterThan(0), reason: path);
      expect(guida, contains(path.split('/').last));
    }
  });
  test('Varianti coerenti nei comandi piccoli', () {
    for (final voce in {
      'coach_scelte': ['check_circle', 'auto_awesome'],
      'pannello_account': ['close'],
      'copertina_caso': ['chevron_right'],
      'costellazione_tentativi': ['star', 'auto_awesome'],
    }.entries) {
      final src = File('lib/widget/${voce.key}.dart').readAsStringSync();
      for (final nome in voce.value) {
        expect(src, contains('Icons.${nome}_rounded'));
        expect(src, isNot(contains('Icons.$nome,')));
      }
    }
  });
}
