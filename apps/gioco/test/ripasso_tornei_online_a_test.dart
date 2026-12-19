import 'package:flutter/widgets.dart' show SizedBox;
import 'dart:async';
import 'dart:convert';
import 'dart:ui' show SemanticsAction;
import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

http.Response torneoDiProva() => http.Response(jsonEncode({'torneo': {
  'id':'test', 'stato':'in_corso', 'formato':'punteggio', 'visibilita':'pubblico',
  'capienza':4, 'posti':4, 'quota':0, 'montepremi':0, 'iscritto':false,
  'creatore':'test', 'classifica':[],
}}), 200);

void main() {
  for (final lingua in ['de', 'fr']) {
    testWidgets('Torneo $lingua, recupero e schede accessibili', (t) async {
      final esito = Completer<http.Response>();
      var n = 0;
      await apriVista(t, lingua, (g) => SchermataTorneoOnline(gioco:g, id:'test'), (req) async {
        if (!req.url.path.endsWith('/torneo-stato')) return http.Response('{}', 200);
        if (++n == 1) return lingua == 'fr'
            ? http.Response('{"errore":"503"}', 503) : http.Response('{}', 200);
        return esito.future;
      }, registrato:true);
      await t.tap(find.text(tr('Riprova')));
      await t.pump();
      expect(find.text(tr('Caricamento…')), findsOneWidget);
      esito.complete(torneoDiProva());
      await t.pump();
      await t.pump();
      final regole = find.bySemanticsLabel(tr('Regole'));
      expect(t.getSemantics(regole).getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
      expect(t.getSize(regole).height, greaterThanOrEqualTo(44));
      await t.ensureVisible(regole);
      await t.pumpAndSettle();
      await t.tap(regole.hitTestable());
      await t.pump();
      expect(n, 2);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
