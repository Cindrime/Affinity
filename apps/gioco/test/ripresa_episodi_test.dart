import 'package:affinity/schermate/avventura_espansione.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/segnalibro_storie.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  for (final riprendi in [false, true]) {
    testWidgets(
        'Indietro interrompe la navigazione e Continua apre la tappa corretta (ripresa: $riprendi)',
        (t) async {
      final g = await preparaGioco(t,
          server: MockClient((_) async => http.Response('{}', 503)));
      final enigmi = g.catalogo.liberi.take(2).toList();
      final visita = 'avventura:${g.account.codice}:storia:visita';
      final prima =
          DateTime.now().subtract(const Duration(days: 3)).toIso8601String();
      await g.prefs.setString(visita, prima);
      SegnalibroStorie.tocca(g, 'mondi');
      Future<void> apri() async {
        await t.pumpWidget(MaterialApp(
            theme: temaAffinity,
            home: SchermataAvventuraEspansione(
              gioco: g,
              enigmi: enigmi,
              riprendi: riprendi,
              pacchetto: {
                'id': 'storia',
                'titolo': 'Storia',
                'progresso': {
                  'esplorate': [if (riprendi) enigmi.first.id]
                },
                'avventura': {
                  'scena': 'osservatorio',
                  'prologo': 'Inizio',
                  'premio': 'Stella',
                  'tappe': [
                    for (final (i, e) in enigmi.indexed)
                      {
                        'enigma': e.id,
                        'titolo': 'Tappa $i',
                        'prima': 'Inizia $i',
                        'dopo': 'Finisce $i'
                      }
                  ],
                  'capitoli': [
                    {
                      'titolo': 'Capitolo',
                      'tappe': [for (final e in enigmi) e.id]
                    }
                  ],
                },
              },
            )));
        await t.pumpAndSettle();
        if (!riprendi) {
          final tappa = find.text('1. Tappa 0');
          await t.ensureVisible(tappa);
          await t.tap(tappa);
          await t.pumpAndSettle();
        }
        expect(find.byType(AlertDialog), findsOneWidget);
      }

      await apri();
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.byType(SchermataPartita), findsNothing);
      expect(SegnalibroStorie.ultima(g), 'mondi');
      if (riprendi) {
        expect(g.prefs.getString(visita), prima);
        await t.pumpWidget(const SizedBox());
      }
      await apri();
      await t.tap(find.text(tr('Continua')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      expect(partita.enigma.id, enigmi[riprendi ? 1 : 0].id);
      expect(SegnalibroStorie.ultima(g), 'storia');
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
