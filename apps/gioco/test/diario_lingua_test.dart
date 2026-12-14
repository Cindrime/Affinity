import 'dart:convert';
import 'package:affinity/schermate/diario.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final origine in ['parametro', 'it']) {
    testWidgets('Diario con pagine miste e linguaDa $origine', (t) async {
      final g = await preparaGioco(t, server: MockClient((req) async =>
        http.Response(jsonEncode({
          'lingua': 'de', 'linguaDa': origine,
          'pagine': [
            {'lingua': 'de', 'testo': 'A'},
            {if (origine == 'parametro') 'lingua': 'it', 'testo': 'B'},
            {'testo': 'C', 'lingua': 'de'},
          ],
        }), 200)));
      await t.pumpWidget(MaterialApp(home: SchermataDiario(gioco: g)));
      await t.pump();
      expect(find.text("${tr('Lingua')} · Italiano"), findsOneWidget);
      expect(find.textContaining('parametro'), findsNothing);
      expect(find.textContaining('Deutsch'), findsNothing);
      expect(t.takeException(), isNull);
    });
  }
}
