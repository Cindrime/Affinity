import 'package:affinity/schermate/party.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Party a squadre: punti sommati per squadra e solo con 4 o 6 giocatori', () {
    final imp = ImpostazioniParty()..squadre = true;
    imp.giocatori = [for (var i = 0; i < 4; i++) GiocatoreParty('G$i', 'r')..squadra = i % 2..punti = (i + 1) * 10];
    expect(puntiSquadra(imp, 0), 10 + 30);
    expect(puntiSquadra(imp, 1), 20 + 40);
    expect(squadrePossibili(2), isFalse);
    expect(squadrePossibili(3), isFalse);
    expect(squadrePossibili(4), isTrue);
    expect(squadrePossibili(5), isFalse);
    expect(squadrePossibili(6), isTrue);
  });

  test('Pagella: ogni giocatore ha un titolo diverso, in ordine di tavolo', () {
    final a = GiocatoreParty('Anna', 'r')..segna('mare', 92)..segna('sole', 40);
    final b = GiocatoreParty('Bruno', 'r')..segna('vento', 70)..segna('nube', 75)..trovate = 2;
    final c = GiocatoreParty('Carla', 'r')..segna('luna', 80)..segna('stella', 81)..segna('cielo', 82);
    final d = GiocatoreParty('Dario', 'r');
    final p = pagella([a, b, c, d]);
    expect(p.map((v) => v.g.nome), ['Anna', 'Bruno', 'Carla', 'Dario']);
    expect(p.map((v) => v.titolo).toSet().length, 4);
    expect(p[0].titolo, 'Il Poeta');
    expect(p[1].titolo, 'Il Detective');
    expect(p[2].titolo, 'Il Costante');
    expect(d.media, 0);
  });
}
