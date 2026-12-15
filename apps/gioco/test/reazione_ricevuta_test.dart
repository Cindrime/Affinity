import 'package:affinity/schermate/amici.dart';
import 'package:affinity/servizi/account.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Reazione ricevuta localizzata, spenta, errore e invio proprio',
      (t) async {
    final r = ReazioniSfide();
    Future<void> mostra({bool mia = false}) async {
      await t.pumpWidget(MaterialApp(
          home: Scaffold(
              body: ReazioneRicevuta({
        'avversario': 'x',
        'esito': 'pari',
        'reazione': {'id': 'a', 'mia': mia}
      }, r.testi))));
    }

    final catalogo = {
      'reazioni': {
        'a': {'it': 'Y', 'en': 'Z'}
      }
    };
    await r.carica((_, __) async => (catalogo, null), 'en');
    await mostra();
    expect(find.textContaining('@x'), findsOneWidget);
    expect(find.textContaining('Z'), findsOneWidget);
    await mostra(mia: true);
    expect(find.byType(Text), findsNothing);
    await r.carica(
        (_, __) async => ({...catalogo, 'attivo': false}, null), 'en');
    await mostra();
    expect(find.byType(Text), findsNothing);
    await r.carica((_, __) async => (null, 'errore'), 'en');
    await mostra();
    expect(find.byType(Text), findsNothing);
  });
}
