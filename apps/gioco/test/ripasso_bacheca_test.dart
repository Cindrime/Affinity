import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  for (final pieno in [true, false]) {
    testWidgets('Bacheca, dettaglio e recupero ticket con dati $pieno', (t) async {
      var n = 0;
      await apriVista(t, pieno ? 'de' : 'fr', (g) => SchermataBacheca(gioco: g), (req) async {
        if (!req.url.path.endsWith('/collezione-mondiale')) return http.Response('{}', 200);
        if (++n == 1) return http.Response('{"errore":"503"}', 503);
        return http.Response(pieno
            ? '{"biglietti":[{"nome":"Test","podio":[{"nick":"Test","posizione":1,"punti":123456}]}]}'
            : '{"biglietti":[]}', 200);
      }, registrato: true);
      final premio = find.bySemanticsLabel(RegExp(RegExp.escape(tr('Non ancora vinto')))).first;
      await t.tap(premio);
      await t.pump(const Duration(seconds: 1));
      final chiudi = find.text(tr('Chiudi'));
      await t.ensureVisible(chiudi);
      await t.pump();
      await t.tap(chiudi);
      await t.pumpAndSettle();
      await t.tap(find.text(tr('Ticket')));
      await t.pumpAndSettle();
      await t.tap(find.text(tr('Riprova')));
      await t.pumpAndSettle();
      expect(n, 2);
      if (pieno) {
        await t.tap(find.text(tr('Ticket mondiale · {nome}', {'nome':'Test'})));
        await t.pumpAndSettle();
        expect(find.textContaining('1°'), findsOneWidget);
      } else {
        expect(find.text(tr('Vinci la finale del circuito per conquistare il tuo primo ticket mondiale.')), findsOneWidget);
      }
      t.view.physicalSize = const Size(820, 1180);
      await t.pump();
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
