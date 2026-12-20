import 'package:affinity/servizi/sfida_diretta.dart';
import 'package:affinity/widget/condividi.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? link(
          {String lingua = 'it',
          String id = 'D-1.2',
          bool attiva = true,
          bool risolta = true,
          int indizi = 2}) =>
      linkSchedaDaily(
          attiva: attiva,
          lingua: lingua,
          id: id,
          risolta: risolta,
          indizi: indizi);
  test('Solo lingua, id, esito e conteggio nel link pubblico', () {
    for (final l in ['it', 'en', 'de', 'es', 'fr', 'pt']) {
      final codice = l == 'pt' ? 'pt-BR' : l;
      expect(link(lingua: l),
          'https://cindrime.eu/daily/scheda/$codice/D-1.2/1/2');
      expect(link(lingua: l, risolta: false, indizi: 5),
          'https://cindrime.eu/daily/scheda/$codice/D-1.2/0/5');
    }
  });
  test(
      'Interruttore spento o dati non validi conservano la condivisione precedente',
      () {
    expect(link(attiva: false), isNull);
    expect(link(lingua: 'xx'), isNull);
    for (final id in ['', '../x', 'a?b', 'a#b', 'a' * 81]) {
      expect(link(id: id), isNull);
    }
    for (final n in [0, 6]) {
      expect(link(indizi: n), isNull);
    }
  });
  test('Scheda pubblica e apertura web indicano lo stesso Daily', () {
    final link = linkSchedaDaily(
        attiva: true,
        lingua: 'pt',
        id: 'aehtra-2',
        risolta: true,
        indizi: 2,
        giorno: '2028-02-29');
    expect(link,
        'https://cindrime.eu/daily/scheda/pt-BR/aehtra-2/1/2?giorno=2028-02-29');
    final invito = invitoDaily(Uri.parse(link!));
    expect(invito, (id: 'aehtra-2', lingua: 'pt', giorno: '2028-02-29'));
    expect(
        invitoDaily(Uri.parse(
            'https://cindrime.eu/gioco/?daily=aehtra-2&l=pt&giorno=2028-02-29')),
        invito);
  });
  test('Date impossibili, duplicati e inviti ambigui non aprono una partita',
      () {
    for (final url in [
      'https://cindrime.eu/daily/scheda/it/id/1/2?giorno=2027-02-29',
      'https://cindrime.eu/gioco/?daily=id&l=it&giorno=2026-03-32',
      'https://cindrime.eu/gioco/?daily=id&l=it&daily=id',
      'https://cindrime.eu/gioco/?daily=id&l=it&e=id',
      'https://altro.test/gioco/?daily=id&l=it',
      'https://cindrime.eu/gioco/?daily=id&l=xx',
    ]) {
      expect(invitoDaily(Uri.parse(url)), isNull);
      expect(richiestaSfida(Uri.parse(url)), isNull);
    }
  });
}
