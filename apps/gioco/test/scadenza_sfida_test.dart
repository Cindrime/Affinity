import 'package:affinity/servizi/sfida_diretta.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 14);
  final ms = ora.millisecondsSinceEpoch;
  EsitoLinkSfida controlla(String query, {bool presente = true}) =>
      controllaSfida(Uri.parse('https://cindrime.eu/e/abc$query'), ora,
          presente: presente);
  test('Link storico o ancora valido, anche senza rete', () {
    expect(controlla(''), EsitoLinkSfida.valido);
    expect(controlla('?scade=${ms + 1}'), EsitoLinkSfida.valido);
  });
  test('Scadenza inclusiva, ambigua o non valida', () {
    for (final q in [
      '?scade=$ms',
      '?scade=${ms - 1}',
      '?scade=x',
      '?scade=${ms + 1}&scade=$ms'
    ]) {
      expect(controlla(q), EsitoLinkSfida.scaduto);
    }
  });
  test('Enigma assente e scadenza prioritaria', () {
    expect(controlla('', presente: false), EsitoLinkSfida.mancante);
    expect(controlla('?scade=$ms', presente: false), EsitoLinkSfida.scaduto);
  });
}
