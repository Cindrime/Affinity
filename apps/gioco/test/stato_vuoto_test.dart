import 'dart:convert';
import 'package:affinity/widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const casi = {
    'avatar': ['Ancora nessun amico: scambiatevi i codici!', 'Aggiorna'],
    'carta_bacheca': ['Nessun messaggio per ora.', 'Indietro'],
    'castello': ['Nessun indovinello: creane uno con una parola e 3 indizi.', 'Crea'],
    'carta_diario': ['Nessun Daily in archivio.', 'Riprova'],
    'carta_detective': ['Nessun caso disponibile.', 'Riprova'],
  };
  for (final lingua in ['de', 'fr', 'en', 'es', 'pt']) {
    testWidgets('Illustrazioni e azioni a 260 px in $lingua', (tester) async {
      final catalogo = jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync());
      for (final voce in casi.entries) {
        final frase = catalogo[voce.value.first] as String;
        final azione = catalogo[voce.value.last] as String;
        expect(File('assets/grafica/arte/${voce.key}.webp').lengthSync(), greaterThan(0));
        var tocchi = 0;
        await tester.pumpWidget(MaterialApp(home: Scaffold(body: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: SizedBox(width: 260, child: ListView(children: [
            StatoVuoto(arte: voce.key, frase: frase, azione: azione, onTap: () => tocchi++),
          ])),
        ))));
        expect(find.text(frase), findsOneWidget);
        expect(find.byType(Image), findsOneWidget);
        await tester.tap(find.text(azione));
        expect(tocchi, 1);
        expect(tester.takeException(), isNull);
      }
    });
  }
}
