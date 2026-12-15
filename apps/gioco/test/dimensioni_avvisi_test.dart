import 'dart:io';
import 'package:affinity/tema.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'contrasto_test.dart' show verifica;

void main() {
  test('Dimensioni esplicite da Scala.minima in su nelle schermate e nei widget', () {
    final piccoli = <String>[];
    for (final cartella in ['lib/schermate', 'lib/widget']) {
      for (final file in Directory(cartella).listSync(recursive: true).whereType<File>()) {
        if (!file.path.endsWith('.dart')) continue;
        final codice = file.readAsStringSync();
        final numeri = RegExp(r'\b(?:fontSize\s*:|serif\s*\()\s*(\d+(?:\.\d+)?)\s*[,)]');
        for (final d in numeri.allMatches(codice)) {
          if (double.parse(d.group(1)!) < Scala.minima) {
            piccoli.add('${file.path} riga ${codice.substring(0, d.start).split('\n').length}');
          }
        }
      }
    }
    expect(piccoli, isEmpty);
  });

  test('Avvisi di Partita, errore nickname, serie e variazione di livello', () {
    final partita = File('lib/schermate/partita.dart').readAsStringSync();
    final profilo = File('lib/schermate/profilo.dart').readAsStringSync();
    final fine = File('lib/schermate/fine.dart').readAsStringSync();
    Color coloreDopo(String codice, String riferimento) {
      final i = codice.indexOf(riferimento);
      expect(i, greaterThanOrEqualTo(0), reason: riferimento);
      final hex = RegExp(r'Color\(0x([A-Fa-f0-9]{8})\)').firstMatch(codice.substring(i));
      return Color(int.parse(hex!.group(1)!, radix: 16));
    }
    expect(partita, contains('color: avviso != null ? kArancio : mostraCorrezione ? kCiano'));
    final fondo = coloreDopo(partita.substring(0, partita.indexOf('border: Border.all(color: avviso')).split('BoxDecoration(').last, 'color:');
    verifica('Avviso', kArancio, fondo);
    verifica('Correzione', kCiano, fondo);
    verifica('Nickname', coloreDopo(profilo, 'Text(errore!'),
        coloreDopo(profilo, 'AlertDialog('));
    for (final bg in [kPannello, kInchiostro, const Color(0xFF293855)]) {
      verifica('Scudi', coloreDopo(fine, 'if (r.scudiUsati > 0)'), bg);
      verifica('Serie', coloreDopo(fine, 'if (r.seriePersa > 0)'), bg);
      final delta = fine.split('r.deltaElo > 0 ? const Color').last;
      verifica('Livello in calo', coloreDopo(delta, ': const Color'), bg);
    }
  });
}
