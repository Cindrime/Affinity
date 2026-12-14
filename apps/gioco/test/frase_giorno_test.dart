import 'package:affinity/widget/frase_giorno.dart';
import 'package:flutter/widgets.dart';

import 'dart:convert';

import 'package:affinity/servizi/frase_giorno.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 14, 12);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'Una lettura per data romana e lingua, anche tra due aperture',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final chiamate = <String>[];
      Future<({int stato, List<int> dati})> get(String via) async {
        chiamate.add(via);
        final codice = Uri.parse(via).queryParameters['lingua'];
        return (
          stato: 200,
          dati: utf8.encode(
            jsonEncode({
              'giorno': chiamate.length < 3 ? '2026-12-14' : '2026-12-15',
              'lingua': codice == 'pt' ? 'pt-BR' : codice,
              'frase': '  $codice à  ',
            }),
          ),
        );
      }

      final s = FraseGiorno(prefs, get);
      expect(await Future.wait([s.leggi('fr', ora), s.leggi('fr', ora)]), [
        'fr à',
        'fr à',
      ]);
      expect(await FraseGiorno(prefs, get).leggi('fr', ora), 'fr à');
      expect(chiamate, ['/api/frase-del-giorno?lingua=fr']);
      expect(await s.leggi('pt', ora), 'pt à');
      expect(await s.leggi('fr', DateTime.utc(2026, 12, 14, 23)), 'fr à');
      expect(chiamate.length, 3);
    },
  );

  test(
    'Spenta, assente, lingua o giorno errati, rete e JSON non validi',
    () async {
      final prefs = await SharedPreferences.getInstance();
      for (final (stato, corpo) in [
        (200, '{"attivo":false,"giorno":"2026-12-14","frase":"x"}'),
        (200, '{"lingua":"de","giorno":"2026-12-14","frase":"x"}'),
        (200, '{"giorno":"2026-12-13","frase":"x"}'),
        (200, '{'),
        (204, ''),
        (404, ''),
        (503, ''),
      ]) {
        final s = FraseGiorno(
          prefs,
          (_) async => (stato: stato, dati: utf8.encode(corpo)),
        );
        expect(await s.leggi('it', ora), isNull);
      }
      final s = FraseGiorno(prefs, (_) async => throw Exception());
      expect(await s.leggi('it', ora), isNull);
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test('La mezzanotte segue il cambio di ora di Roma', () {
    expect(
      prossimaMezzanotte(DateTime.utc(2026, 3, 29)).toUtc(),
      DateTime.utc(2026, 3, 29, 22),
    );
    expect(
      prossimaMezzanotte(DateTime.utc(2026, 10, 25)).toUtc(),
      DateTime.utc(2026, 10, 25, 23),
    );
  });

  testWidgets('Nessuno spazio a vuoto, una frase lunga va a capo', (
    tester,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    for (final stato in [404, 503, 200]) {
      final frase = 'É' * 90;
      final servizio = FraseGiorno(
        prefs,
        (_) async => (
          stato: stato,
          dati: utf8.encode(
            jsonEncode({'giorno': dataRoma(DateTime.now()), 'frase': frase}),
          ),
        ),
      );
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: SizedBox(
              width: 280,
              child: FraseInHome(servizio, key: ValueKey(stato)),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(frase), stato == 200 ? findsOneWidget : findsNothing);
      if (stato != 200)
        expect(tester.getSize(find.byType(FraseInHome)).height, 0);
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
