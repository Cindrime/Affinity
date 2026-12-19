import 'dart:convert';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

// Legami letti dal server (19/12/2026): per gli enigmi mandati dal server valgono quelli, anche i deboli che il file non ha.
void main() {
  final file = jsonEncode({
    'formato': 1, 'versione': 'v1', 'lingua': 'it', 'scala': 0, 'tetto': 30,
    'soluzioni': {'e1': {'pino': 96, 'foglia': 40}, 'e2': {'mare': 80}},
  });

  test('senza server vale il file scaricato', () {
    final p = PunteggiMira.daJson(file)!;
    expect(p.applica('e1', 'pino', 10), 0.96);
    expect(p.giudicata('e1', 'radice'), isFalse);
    expect(p.applica('e1', 'radice', 50), 0); // scala 0
  });

  test('dal server: legami deboli in più, il resto uguale', () {
    final p = PunteggiMira.daJson(file)!;
    p.mettiDalServer('e1', '\npino\t9600\nfoglia\t4000\nradice\t1500');
    expect(p.dalServer('e1'), isTrue);
    expect(p.giudicata('e1', 'radice'), isTrue);
    expect(p.applica('e1', 'radice', 50), 15);
    expect(p.applica('e1', 'pino', null), 96);
    expect(p.applica('e2', 'mare', null), 0.8); // enigma non chiesto: file scaricato
  });

  test('server senza punteggi per un enigma che il file non ha: motore di base', () {
    final p = PunteggiMira.daJson(file)!;
    p.mettiDalServer('e9', null);
    expect(p.dalServer('e9'), isFalse);
    expect(p.applica('e9', 'x', 42), 42);
  });

  test('solo server (file non ancora scaricato) e file nuovo che eredita', () {
    final s = PunteggiMira.soloServer('v1', 'it', 0, 30);
    expect(s.applica('e1', 'pino', 20), 20); // nessun enigma: motore di base
    s.mettiDalServer('e1', '\nradice\t1500');
    expect(s.applica('e1', 'radice', null), 15);
    final p = PunteggiMira.daJson(file)!..ereditaDalServer(s);
    expect(p.applica('e1', 'radice', null), 15);
    expect(p.dalServer('e1'), isTrue);
  });
}
