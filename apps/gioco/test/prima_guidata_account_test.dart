// Build 682 (13/12/2026): un account nuovo creato con email sullo stesso telefono dell'admin non
// vedeva la prima partita guidata, perché la guida partiva solo alla prima apertura dell'app.
import 'dart:convert';
import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

/// Il server ricorda il client http della prima chiamata: un solo finto server, con «nuovo» che si cambia.
var _nuovo = true;
MockClient _server() => MockClient((req) async {
      final r = req.url.path;
      Map<String, dynamic> j = {};
      if (r.endsWith('/registra') || r.endsWith('/google') || r.endsWith('/apple') || r.endsWith('/entra')) {
        j = {
          'token': 'tok-prova',
          'profilo': {'nick': 'nuovo_amico', 'codice': 'AFF-PROV', 'email': 'nuovo@esempio.it'},
          if (r.endsWith('/google') || r.endsWith('/apple')) 'nuovo': _nuovo,
        };
      }
      return http.Response(jsonEncode(j), 200, headers: {'content-type': 'application/json'});
    });

Future<void> _conServer(WidgetTester tester, MockClient s, Future<Object?> Function() f) async =>
    tester.runAsync(() => http.runWithClient(f, () => s));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Gioco> telefonoGiaUsato(WidgetTester tester) async {
    final g = await preparaGioco(tester, server: _server());
    // il telefono ha già visto la prima partita (es. l'admin), poi «Esci dall'account»
    await g.prefs.setBool('affinity-intro', true);
    expect(SchermataIntro.daMostrare(g), isFalse);
    return g;
  }

  testWidgets('Account creato con email su un telefono già usato: parte la prima partita guidata', (tester) async {
    final g = await telefonoGiaUsato(tester);
    await _conServer(tester, _server(), () => g.account.registra(email: 'nuovo@esempio.it', password: 'password1', nick: 'nuovo_amico'));
    expect(g.account.registrato, isTrue);
    expect(SchermataIntro.perAccountNuovo(g), isTrue);
    final w = dopoAccesso(g);
    expect(w, isA<SchermataIntro>());
    expect((w as SchermataIntro).dopo, isA<SchermataHome>());
  });

  testWidgets('Account nuovo con Google/Apple: guidata; account già esistente: Home', (tester) async {
    final g = await telefonoGiaUsato(tester);
    addTearDown(() => _nuovo = true);
    await _conServer(tester, _server(), () => g.account.accediConTokenGoogle('id-token'));
    expect(dopoAccesso(g), isA<SchermataIntro>());
    _nuovo = false;
    await _conServer(tester, _server(), () => g.account.accediConTokenGoogle('id-token'));
    expect(dopoAccesso(g), isA<SchermataHome>());
  });

  testWidgets('Chi entra in un account esistente va alla Home', (tester) async {
    final g = await telefonoGiaUsato(tester);
    await _conServer(tester, _server(), () => g.account.entra(chi: 'admin', password: 'password1'));
    expect(SchermataIntro.perAccountNuovo(g), isFalse);
    expect(dopoAccesso(g), isA<SchermataHome>());
  });

  testWidgets('Ospite che ha già giocato e poi crea l\'account non rivede la guida', (tester) async {
    final g = await telefonoGiaUsato(tester);
    g.progressi.partite = 3;
    await _conServer(tester, _server(), () => g.account.registra(email: 'nuovo@esempio.it', password: 'password1', nick: 'nuovo_amico'));
    expect(dopoAccesso(g), isA<SchermataHome>());
  });

  testWidgets('Ospite senza account: nessuna guida forzata dalla Benvenuto', (tester) async {
    final g = await telefonoGiaUsato(tester);
    expect(dopoAccesso(g), isA<SchermataHome>());
  });

  testWidgets('La partita mostrata dopo la registrazione è quella guidata', (tester) async {
    final g = await telefonoGiaUsato(tester);
    await _conServer(tester, _server(), () => g.account.registra(email: 'nuovo@esempio.it', password: 'password1', nick: 'nuovo_amico'));
    final intro = dopoAccesso(g) as SchermataIntro;
    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataIntro(gioco: g, dopo: const Text('home'))));
    await tester.pump();
    expect(intro.gioco, same(g));
    final a = tester.widget<Allenamento>(find.byType(Allenamento));
    expect(a.guidata, isTrue);
    expect(a.enigma.id, SchermataIntro.scegliEnigma(g).id);
  });
}
