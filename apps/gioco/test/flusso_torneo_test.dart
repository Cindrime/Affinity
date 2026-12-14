import 'dart:convert';
import 'package:affinity/schermate/online.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Qualificazione, quota, ora locale e conferma della fascia', (t) async {
    const inizio = '2027-01-01T23:30:00-03:00';
    final locale = DateTime.parse(inizio).toLocal();
    String due(int n) => n.toString().padLeft(2, '0');
    final orario = '${due(locale.day)}/${due(locale.month)}/${locale.year} · '
        '${due(locale.hour)}:${due(locale.minute)}';
    final invii = <Map>[];
    await apriVista(t, 'it', (g) => SchermataTorneo(gioco: g), (req) async {
      if (req.url.path.endsWith('/qualificazione-iscriviti')) {
        invii.add(jsonDecode(req.body) as Map);
        return http.Response('{"ok":true}', 200);
      }
      if (req.url.path.endsWith('/torneo')) return http.Response('{}', 503);
      if (!req.url.path.endsWith('/tornei')) return http.Response('{}', 200);
      return http.Response(jsonEncode({
        'circuito_annuale': {
          'ticket_settimanali': 0,
          'qualifica': {
            'quota': 20,
            'fasce': [
              {'inizio': inizio, 'fascia': 'a', 'statoTesto': 'XYZ'},
            ],
            if (invii.isNotEmpty) 'scelta': 't',
          }
        },
        'tornei': [
          if (invii.isNotEmpty)
            {'id': 't', 'qualificazione': true, 'iscritto': true,
              'stato': 'iscrizioni', 'iscrizioniFino': inizio,
              'capienza': 8, 'posti': 1, 'formato': 'punteggio',
              'visibilita': 'pubblico', 'quota': 20, 'montepremi': 0},
        ]
      }), 200);
    }, registrato: true);
    t.view.physicalSize = const Size(540, 960);
    await t.pump();
    Future<void> scegli(String testo) async {
      final bottone = find.text(testo);
      await t.ensureVisible(bottone);
      await t.pump();
      await t.tap(bottone);
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
    }

    await scegli('Scegli quando giocare');
    expect(find.text('Ingresso · 20 monete'), findsOneWidget);
    expect(find.text('Ora locale del telefono (${locale.timeZoneName})'), findsOneWidget);
    expect(find.text(orario), findsOneWidget);
    await scegli('XYZ');
    expect(find.textContaining('Quota · 20 monete'), findsOneWidget);
    expect(invii, isEmpty);
    await scegli('Conferma');
    expect(invii.single['fascia'], 'a');
    expect(invii.single['quota'], 20);
    expect(find.text('Il tuo torneo · $orario'), findsOneWidget);
    expect(find.text('Cambia fascia'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
  });
}
