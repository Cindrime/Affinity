import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

Enigma enigma(String id, {String? portata, List<String> spiegazioni = const []}) => Enigma.daJson({
      'id': id,
      'parola': 'parola$id',
      'indizi': ['a', 'b', 'c', 'd', 'e'],
      if (portata != null) 'portata': portata,
      if (spiegazioni.isNotEmpty) 'spiegazioni': spiegazioni,
    });

void main() {
  test('senza etichetta un enigma vale come internazionale', () {
    expect(enigma('1').internazionale, isTrue);
    expect(enigma('1').nomePortata, '🌍 Internazionale');
    expect(enigma('2', portata: 'DE').internazionale, isFalse);
    expect(enigma('2', portata: 'de').nomePortata, 'Solo tedesco');
  });

  test('spiegazioni e etichetta sopravvivono a toJson', () {
    final e = enigma('3', portata: 'it', spiegazioni: ['uno', 'due', 'tre', 'quattro', 'cinque']);
    final di = Enigma.daJson(e.toJson());
    expect(di.spiegazioni, e.spiegazioni);
    expect(di.portata, 'it');
  });

  test('il Daily salta gli enigmi di una lingua sola', () {
    final cat = Catalogo([enigma('a', portata: 'it'), enigma('b'), enigma('c', portata: 'es')], ordineDaily: ['a', 'b', 'c']);
    for (var g = 1; g <= 9; g++) {
      expect(cat.daily(DateTime(2026, 1, g)).id, 'b');
    }
  });

  test('gli enigmi di un\'altra lingua non entrano nel gioco italiano', () {
    final cat = Catalogo([enigma('base')]);
    final n = cat.aggiungiAehtra([enigma('x', portata: 'de'), enigma('y', portata: 'it'), enigma('z')]);
    expect(n, 2);
    expect(cat.aehtra.map((e) => e.id), ['y', 'z']);
  });
}
