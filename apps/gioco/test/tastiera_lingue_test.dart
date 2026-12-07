import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('la riga degli accenti cambia con la lingua', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final scritte = <String>[];
    Future<void> mostra(String l) async {
      await tester.runAsync(() => Lingua.scegli(l));
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: Align(alignment: Alignment.bottomCenter,
          child: Tastiera(onLettera: scritte.add, onCancella: () {}, onInvio: () {})))));
      await tester.pump();
    }

    await mostra('es');
    expect(find.text('ñ'), findsOneWidget);
    expect(find.text('ì'), findsNothing);
    await tester.tap(find.text('ñ'));
    await tester.pump(const Duration(milliseconds: 50));
    expect(scritte.last, 'ñ');

    await mostra('de');
    expect(find.text('ß'), findsOneWidget);
    expect(find.text('ä'), findsOneWidget);

    await mostra('en');
    expect(find.text('à'), findsNothing);
    expect(find.text('space'), findsOneWidget);

    await mostra('it');
    expect(find.text('ì'), findsOneWidget);
    expect(find.text('spazio'), findsOneWidget);
  });
}
