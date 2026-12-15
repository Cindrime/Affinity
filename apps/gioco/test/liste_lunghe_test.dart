import 'dart:convert';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/online.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/servizi/posta.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Liste lunghe con intestazione e ultima riga raggiungibile', (t) async {
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    await g.prefs.setString('affinity-posta', jsonEncode([
      for (var i = 0; i < 80; i++)
        Lettera(id: '$i', tipo: 'avviso', titolo: 'Lettera $i', testo: '$i').toJson(),
    ]));
    g.progressi.storico = [
      for (var i = 0; i < 80; i++)
        {'p': 'test$i', 'm': 'classic', 'r': true, 'i': 1, 't': 2, 's': 4},
    ];
    final classifica = SchermataClassifica(gioco: g, prova: {
      'totale': 80, 'mia': {'pos': 10, 'valore': 71},
      'classifica': [
        for (var i = 0; i < 80; i++)
          {'pos': i + 1, 'nick': 'test$i', 'valore': 80 - i},
      ],
    });
    for (final (pagina, fine) in [
      (SchermataPosta(gioco: g), 'Lettera 79'),
      (SchermataStorico(gioco: g), 'TEST79'),
      (classifica, '@test79'),
    ]) {
      await t.pumpWidget(MaterialApp(home: pagina));
      await t.pump();
      final lista = find.byWidgetPredicate((w) => w is ListView && w.scrollDirection == Axis.vertical);
      expect(t.widget<ListView>(lista).childrenDelegate, isA<SliverChildBuilderDelegate>());
      final ultima = find.textContaining(fine, findRichText: true);
      expect(ultima, findsNothing);
      await t.scrollUntilVisible(ultima, 450,
          scrollable: find.descendant(of: lista, matching: find.byType(Scrollable)).first);
      expect(ultima, findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    }
  });
}
