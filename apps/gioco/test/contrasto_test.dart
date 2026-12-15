import 'dart:io';
import 'dart:math' as math;
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';

double rapporto(Color testo, Color fondo) {
  final a = Color.alphaBlend(testo, fondo).computeLuminance();
  final b = fondo.computeLuminance();
  return (math.max(a, b) + .05) / (math.min(a, b) + .05);
}

void verifica(String nome, Color testo, Color fondo) {
  expect(fondo.a, 1, reason: 'Fondo non composto per $nome');
  expect(rapporto(testo, fondo), greaterThanOrEqualTo(4.5),
      reason: '$nome · $testo su $fondo');
}

void main() {
  final fondi = [temaAffinity.scaffoldBackgroundColor, temaAffinity.colorScheme.surface];

  test('Riferimenti WCAG e trasparenza', () {
    const nero = Color(0xFF000000);
    expect(rapporto(nero, const Color(0xFFFFFFFF)), closeTo(21, .001));
    expect(rapporto(const Color(0x00FFFFFF), nero), 1);
    expect(rapporto(const Color(0xFF777777), const Color(0xFFFFFFFF)), lessThan(4.5));
  });

  test('Testi, schede, dialoghi, campi e pulsanti', () {
    for (final fondo in [...fondi, temaAffinity.cardTheme.color!]) {
      for (final testo in [kTesto, kSmorto, kOro, kOroChiaro, kOroTitolo, kCiano, kViola, kArancio]) {
        verifica('Palette', testo, fondo);
      }
      final campo = temaAffinity.inputDecorationTheme;
      final riempimento = Color.alphaBlend(campo.fillColor!, fondo);
      verifica('Suggerimento', campo.hintStyle!.color!, riempimento);
      verifica('Etichetta', campo.labelStyle!.color!, riempimento);
    }
    final avviso = temaAffinity.snackBarTheme;
    verifica('Avviso', avviso.contentTextStyle!.color!, avviso.backgroundColor!);
    final finestra = temaAffinity.dialogTheme;
    verifica('Dialogo', finestra.contentTextStyle!.color!, finestra.backgroundColor!);
    final bottone = temaAffinity.filledButtonTheme.style!;
    verifica('Pulsante', bottone.foregroundColor!.resolve({})!, bottone.backgroundColor!.resolve({})!);
  });

  for (final categoria in ['temi', 'titoli', 'vittorie']) {
    test('Cosmetici · $categoria', () {
      final scelte = cosmetici[categoria]!;
      expect(scelte, isNotEmpty);
      for (final scelta in scelte) {
        for (final fondo in fondi) {
          verifica(scelta.id, scelta.colore, fondo);
          // TitoloVittoria usa un gradiente bianco → colore → bianco.
          if (categoria == 'vittorie') verifica(scelta.id, const Color(0xFFFFFFFF), fondo);
        }
      }
    });
  }

  test('Accenti di tutte le feste del calendario sui fondi opachi', () {
    final sorgente = File('../../eco/temi_feste.js').readAsStringSync();
    final feste = sorgente.split('export const FESTE = [').last.split('];').first;
    final blocchi = feste.split(RegExp(r'\bid:\s*"')).skip(1);
    expect(blocchi.length, greaterThanOrEqualTo(7));
    for (final blocco in blocchi) {
      final id = blocco.split('"').first;
      final hex = RegExp(r'accento:\s*"#([0-9a-fA-F]{6})"').firstMatch(blocco);
      expect(hex, isNotNull, reason: 'Accento assente per $id');
      final colore = Color(0xFF000000 | int.parse(hex!.group(1)!, radix: 16));
      for (final fondo in fondi) {
        verifica(id, colore, fondo);
      }
    }
  });
}
