import 'dart:convert';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  testWidgets('Registrazione, uscita, accesso e recupero via email', (t) async {
    t.view.physicalSize = const Size(480, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    const email = 'test@example.invalid';
    const nick = 'profilo_test';
    const password = 'solo-per-test';
    final passi = <String>[];
    final g = await preparaGioco(t, server: MockClient((req) async {
      final azione = req.url.pathSegments.last;
      final dati = <String, dynamic>{};
      if (azione == 'nick') dati['libero'] = true;
      if (['registra', 'entra', 'recupera', 'reimposta', 'esci'].contains(azione)) {
        passi.add(azione);
        final corpo = jsonDecode(req.body) as Map;
        if (azione == 'registra' || azione == 'recupera' || azione == 'reimposta') {
          expect(corpo['email'], email);
        }
        if (azione == 'reimposta') {
          expect(corpo['codice'], '123456');
          expect(corpo['password'], 'nuova-$password');
        }
        if (['registra', 'entra', 'reimposta'].contains(azione)) {
          dati['token'] = 'sessione-$azione';
          dati['profilo'] = {'nick': nick, 'email': email, 'codice': 'AFF-TEST'};
        }
      }
      return http.Response(jsonEncode(dati), 200);
    }));

    Future<void> avanza() async {
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> tocca(Finder f) async {
      await t.ensureVisible(f);
      await t.pump();
      await t.tap(f);
      await avanza();
    }

    Future<void> scrivi(int i, String testo) async {
      final campi = find.byType(EditableText);
      final campo = campi.at(i < 0 ? campi.evaluate().length + i : i);
      await t.ensureVisible(campo);
      await t.enterText(campo, testo);
      await t.pump();
    }

    Future<void> esci() async {
      expect(find.byType(SchermataHome), findsOneWidget);
      await tocca(find.byKey(const ValueKey('menu-home')));
      await tocca(find.text('Impostazioni'));
      await tocca(find.text('Esci'));
      await tocca(find.text('Esci').last);
      expect(g.account.registrato, isFalse);
      await tocca(find.text('Ho già un account'));
    }

    await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await avanza();
    await tocca(find.text('Crea account').last);
    await scrivi(0, nick);
    await scrivi(1, email);
    await scrivi(2, password);
    await tocca(find.text('Crea account').last);
    expect(g.account.token, 'sessione-registra');
    expect(find.byType(SchermataIntro), findsOneWidget);
    await tocca(find.text('Salta').first);
    await esci();
    await scrivi(0, email);
    await scrivi(1, password);
    await tocca(find.text('Entra').last);
    expect(g.account.token, 'sessione-entra');
    await esci();
    await tocca(find.text('Password dimenticata?'));
    // Il dialogo lascia montati i campi della pagina di accesso.
    await scrivi(-1, email);
    await tocca(find.text('Mandami il codice'));
    await scrivi(-2, '123456');
    await scrivi(-1, 'nuova-$password');
    await tocca(find.text('Cambia password'));
    expect(g.account.token, 'sessione-reimposta');
    expect(find.byType(SchermataHome), findsOneWidget);
    expect(passi, ['registra', 'esci', 'entra', 'esci', 'recupera', 'reimposta']);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  });
}
