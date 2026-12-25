import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Tutti i badge assegnabili hanno immagine, nome e descrizione e cambiano il rapporto', (t) async {
    final dati = jsonDecode(File('../../eco/badge_6a.json').readAsStringSync()) as Map;
    final ids = <String>{
      for (final tema in (dati['temi'] as Map).keys)
        for (final livello in dati['livelli'] as List) 'badge_${tema}_$livello',
      ...(dati['speciali'] as Map).keys.cast<String>(),
      for (final o in (jsonDecode(File('../../eco/premi_daily.json').readAsStringSync()) as Map)['obiettivi'] as List) '${o['id']}',
    };
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    await t.runAsync(GraficaNuova.carica);
    final catalogo = trofeiBacheca();
    final prima = rapportoBacheca(g.progressi, catalogo).split('/');
    expect(ids, isNotEmpty);
    for (final id in ids) {
      final premio = catalogo.singleWhere((x) => x.id == id);
      expect(File(premio.immagine).lengthSync(), greaterThan(0));
      expect(premio.nome.trim(), isNotEmpty);
      expect(premio.come.trim(), isNotEmpty);
      expect(premio.vinto(g.progressi), isFalse);
      g.progressi.posseduti.add(id);
      expect(premio.vinto(g.progressi), isTrue);
    }
    expect(rapportoBacheca(g.progressi, catalogo), '${int.parse(prima.first) + ids.length}/${prima.last}');
  });
}
