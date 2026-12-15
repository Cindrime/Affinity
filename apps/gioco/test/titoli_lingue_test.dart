import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Titoli letterali di schermata. Escludiamo domande, frasi e titoli dinamici.
  final modello = RegExp(
      r"""(?:TitoloIllustrato|ParoleIntere|Text)\(tr\('([^'{}]+)'\),\s*(?:arte:|(?:style|stile): serif\(2\d\))""");
  final titoli = <String>{};
  for (final file in Directory('lib/schermate').listSync().whereType<File>()) {
    if (!file.path.endsWith('.dart') || file.path.contains('/admin')) continue;
    for (final m in modello.allMatches(file.readAsStringSync())) {
      final testo = m[1]!;
      if (!RegExp(r'[.!?…]$').hasMatch(testo) && testo.length < 40) titoli.add(testo);
    }
  }
  for (final lingua in ['it', 'en', 'es', 'fr', 'de', 'pt']) {
    test('Titoli brevi in $lingua', () {
      final catalogo = lingua == 'it' ? null :
          jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map;
      expect(titoli, containsAll(['Amici e sfide', 'Posta', 'Lega della settimana']));
      for (final chiave in titoli) {
        final titolo = catalogo == null ? chiave : catalogo[chiave] as String;
        expect(titolo, titolo.trim(), reason: chiave);
        expect(titolo[0], titolo[0].toUpperCase(), reason: titolo);
        expect(titolo, isNot(matches(RegExp(r'[.:;!?]$'))), reason: chiave);
      }
    });
  }
}
