import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Inventario del bundle senza modificare gli asset', () {
    final sorgente = Directory('lib').listSync(recursive: true).whereType<File>()
        .where((f) => f.path.endsWith('.dart')).map((f) => f.readAsStringSync()).join('\n');
    final cartelle = RegExp(r'^    - (assets/[^ ]+/)$', multiLine: true)
        .allMatches(File('pubspec.yaml').readAsStringSync())
        .map((m) => m[1]!).toSet();
    final candidati = <String, int>{};
    var totale = 0;
    for (final cartella in cartelle) {
      final variabile = sorgente.split('\n').any((r) =>
          r.contains(cartella) && r.substring(r.indexOf(cartella)).contains(r'$'));
      for (final f in Directory(cartella).listSync().whereType<File>()) {
        if (!RegExp(r'\.(webp|jpg|png|mp3|wav)$').hasMatch(f.path)) continue;
        totale++;
        final nome = f.uri.pathSegments.last;
        // Le collezioni numerate, le varianti audio e i nomi interpolati
        // sono risolti a runtime. Lo script di importazione tiene la scheda.
        if (variabile || RegExp(r'^\d+\.').hasMatch(nome) ||
            cartella == 'assets/suoni/' || nome == 'scheda_risultato.jpg') continue;
        if ((cartella == 'assets/grafica/interfaccia/' || !sorgente.contains(nome.split('.').first)) &&
            !sorgente.contains(nome)) candidati[f.path] = f.lengthSync();
      }
    }
    expect(totale, greaterThan(0));
    expect(candidati, isNot(contains('assets/grafica/interfaccia/K12.png')));
    // ignore: avoid_print
    print('Controllati $totale. Candidati ${candidati.length}, byte ${candidati.values.fold<int>(0, (a, b) => a + b)}. ${candidati.keys.toList()..sort()}');
  });
}
