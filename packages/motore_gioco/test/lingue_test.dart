import 'dart:io';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

void main() {
  final cat = File('../../apps/gioco/assets/dati/enigmi.json').readAsStringSync();
  final lin = File('../../apps/gioco/assets/dati/enigmi_lingue.json').readAsStringSync();

  test('ogni enigma del catalogo ha indizi e risposte nelle 6 lingue', () {
    final c = Catalogo.daJson(cat, lingue: lin);
    for (final l in ['en', 'es', 'pt', 'fr', 'de']) {
      expect(c.tutti.where((e) => !e.haLingua(l)).map((e) => e.id), isEmpty, reason: l);
    }
  });

  test('stessa parola in tedesco e ritorno in italiano', () {
    final c = Catalogo.daJson(cat, lingue: lin);
    final it = c.tutti.firstWhere((e) => e.parola == 'montagna');
    c.usaLingua('de');
    final de = c.perId(it.id)!;
    expect(de.parola, 'berg');
    expect(de.indizi, isNot(it.indizi));
    expect(de.lingua, 'de');
    c.usaLingua('it');
    final ancora = c.perId(it.id)!;
    expect(ancora.parola, 'montagna');
    expect(ancora.indizi, it.indizi);
    expect(ancora.forme.toSet(), it.forme.toSet());
  });

  test('le lettere delle altre lingue restano nella risposta', () {
    expect(normalizza('Straße'), 'straße');
    expect(normalizza('Montaña'), 'montaña');
    expect(normalizza('Pavão'), 'pavão');
  });

  test('caldo/freddo in tedesco con il motore scaricato (stessa formula del server)', () {
    final s = Sasd.daDati(
        vocabolario: File('../../data/motore/de/vocabolario.txt').readAsStringSync(),
        vettori: File('../../data/motore/de/vettori.bin').readAsBytesSync());
    expect(s.dim, 150);
    final c = Catalogo.daJson(cat, lingue: lin)..usaLingua('de');
    final e = c.tutti.firstWhere((x) => x.parola == 'regenschirm');
    expect(s.valuta(e, 'Regenschirm').esatta, isTrue);
    final vicina = s.valuta(e, 'sonnenschirm').percentuale!, lontana = s.valuta(e, 'kartoffel').percentuale!;
    expect(vicina, greaterThan(90));
    expect(lontana, lessThan(vicina - 30));
    expect(Sasd.percentualeDaPosizione(0, 80000), 99.9);
  });

  test('errori di battitura della soluzione nelle 5 lingue straniere', () {
    final c = Catalogo.daJson(cat, lingue: lin);
    final it = c.tutti.firstWhere((e) => e.parola == 'montagna');
    for (final l in ['en', 'es', 'pt', 'fr', 'de']) {
      final s = Sasd.daDati(
          vocabolario: File('../../data/motore/$l/vocabolario.txt').readAsStringSync(),
          vettori: File('../../data/motore/$l/vettori.bin').readAsBytesSync());
      c.usaLingua(l);
      final e = c.perId(it.id)!;
      final p = e.parola;
      final invertite = p.substring(0, 2) + p[3] + p[2] + p.substring(4); // «monutain», «motnaña»…
      final a = s.valuta(e, invertite);
      expect(a.esatta, isTrue, reason: '$l $invertite');
      expect(a.correttaDa, invertite);
    }
    c.usaLingua('it');
  });
}
