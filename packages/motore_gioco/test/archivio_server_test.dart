import 'dart:io';
import 'dart:typed_data';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

const dati = '../../apps/gioco/assets/dati';

// L'archivio scaricato dal server (13/12/2026) si mette in uso senza ricostruire il motore.
void main() {
  final archivio = File('$dati/affinita.bin').readAsBytesSync();
  final motivi = File('$dati/motivi_affinita.gz').readAsBytesSync();
  Sasd nuovo() => Sasd.daDati(
        vocabolario: File('$dati/vocabolario.txt').readAsStringSync(),
        vettori: File('$dati/vettori.bin').readAsBytesSync(),
        archivioPercentuali: archivio,
        motiviAffinita: motivi,
      );

  test('intestazione con versione e CRC uguale a quello del server', () {
    final h = Percentuali.intestazione(archivio);
    expect(h['contenuto'], matches(RegExp(r'^[0-9a-f]{8}-\d+$')));
    expect(Percentuali.crc32([Uint8List(0)]), '00000000');
    expect(Percentuali.crc32([Uint8List.fromList('123456789'.codeUnits)]), 'cbf43926');
    final meta = (archivio.length / 2).ceil();
    expect(Percentuali.crc32([Uint8List.sublistView(archivio, 0, meta), Uint8List.sublistView(archivio, meta)]),
        Percentuali.crc32([archivio]));
  });

  test('cambiaPercentuali accetta solo archivi sani dello stesso vocabolario', () {
    final s = nuovo();
    final prima = s.percentuali!;
    expect(prima.sano, isTrue);
    expect(prima.contenuto, isNotNull);
    final copia = Uint8List.fromList(archivio);
    expect(s.cambiaPercentuali(copia, motivi), isTrue);
    expect(identical(s.percentuali, prima), isFalse);
    expect(s.percentuali!.leggi('candela', s.percentuali!.extra['stoppino'] ?? 0), isNotNull);
    // troncato: le righe escono dall'archivio
    expect(s.cambiaPercentuali(Uint8List.sublistView(archivio, 0, archivio.length - 1000), motivi), isFalse);
    // spazzatura
    expect(s.cambiaPercentuali(Uint8List.fromList(List.filled(100, 7))), isFalse);
    expect(s.percentuali!.contenuto, prima.contenuto);
  });
}
