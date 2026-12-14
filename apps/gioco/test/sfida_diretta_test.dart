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

  test('Enigmi web e app, componenti vuoti, alterati o lunghi', () {
    for (final base in ['https://cindrime.eu/e/', 'affinity://enigma/']) {
      expect(richiestaSfida(Uri.parse('$base${'x' * 80}')), isNotNull);
      for (final id in ['', 'a/b', '%2F', 'a%20b', 'x' * 81, 'x?e=a&e=b']) {
        expect(richiestaSfida(Uri.parse('$base$id')), isNull);
      }
    }
  });

  test('Codici amici sul dominio ufficiale e nel link app', () {
    for (final base in ['https://cindrime.eu/a/', 'affinity://amico/']) {
      expect(codiceAmicoDaLink(Uri.parse('${base}ab-12')), 'AB-12');
      for (final id in ['', '%2F', 'abc/123', 'x' * 21, 'a%20b']) {
        expect(codiceAmicoDaLink(Uri.parse('$base$id')), isNull);
      }
    }
    expect(codiceAmicoDaLink(Uri.parse('https://altro.test/a/AB')), isNull);
  });

  test('Schede Daily coerenti con il formato del server', () {
    const base = 'https://cindrime.eu/daily/scheda/';
    for (final lingua in ['it', 'en', 'fr', 'es', 'de', 'pt-BR']) {
      expect(schedaDailyValida(Uri.parse('$base$lingua/abc-1/0/5')), isTrue);
    }
    for (final parte in ['', 'it//1/2', 'pt/a/1/2', 'it/a/2/3', 'it/a/1/0',
      'it/a/1/6', 'it/%2F/1/1', 'it/${'x' * 81}/0/2', 'it/a/1/2/b']) {
      expect(schedaDailyValida(Uri.parse('$base$parte')), isFalse);
    }
  });
}
