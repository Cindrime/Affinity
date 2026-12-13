// Conferma dell'email con premio (dicembre 2026): dopo la registrazione l'app chiede il codice di 6 cifre
// arrivato per email; chi conferma riceve il premio (una volta). Dalle Impostazioni › Account si può fare dopo.
// Il server è finto (MockClient): si provano le 6 lingue, il codice sbagliato, quello giusto e il pannello admin.
import 'dart:convert';
import 'dart:io';

import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/pannello_account.dart';
import 'package:affinity/widget/pannello_conferma_email.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String d;
  _Percorsi(this.d);
  @override
  Future<String?> getApplicationSupportPath() async => d;
  @override
  Future<String?> getApplicationDocumentsPath() async => d;
  @override
  Future<String?> getTemporaryPath() async => d;
}

const _lingue = ['it', 'en', 'es', 'pt', 'fr', 'de'];
final _chiamate = <String, Map<String, dynamic>>{};
var _confermata = false;

final _server = MockClient((r) async {
  final p = r.url.path;
  final corpo = r.body.isEmpty ? <String, dynamic>{} : jsonDecode(r.body) as Map<String, dynamic>;
  _chiamate[p] = corpo;
  J(Object o, [int s = 200]) => http.Response.bytes(utf8.encode(jsonEncode(o)), s, headers: {'content-type': 'application/json'});
  final profilo = {'id': 'abc', 'nick': 'nuova', 'codice': 'AFF-PROVA', 'email': 'nuova@esempio.it', 'provider': 'email', 'admin': false, 'emailConfermata': _confermata};
  switch (p) {
    case '/api/acc/nick':
      return J({'libero': true});
    case '/api/acc/registra':
      return J({'token': 'prova', 'profilo': profilo, 'salvataggio': null, 'confermaEmail': {'inviato': true, 'premio': 100}});
    case '/api/acc/email-stato':
      return J({'confermata': _confermata, 'daConfermare': !_confermata, 'premio': 100, 'premiValore': false});
    case '/api/acc/email-codice':
      return J({'ok': true, 'premio': 100});
    case '/api/acc/email-conferma':
      if (corpo['codice'] != '123456') return J({'errore': 'Codice sbagliato.', 'tentativi': 4}, 400);
      _confermata = true;
      return J({'ok': true, 'confermata': true, 'premio': 100, 'profilo': {...profilo, 'emailConfermata': true}, 'saldo': null});
  }
  return J({'ok': true});
});

Map<String, String> _testi(String lingua) => lingua == 'it'
    ? const {}
    : {
        for (final e in (jsonDecode(File('assets/lingue/$lingua.json').readAsStringSync()) as Map<String, dynamic>).entries)
          if (!e.key.startsWith('@') && e.value is String && (e.value as String).isNotEmpty) e.key: e.value as String
      };

Future<Gioco> _gioco(WidgetTester tester, {bool registrato = false}) async {
  PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('conferma-email').path);
  SharedPreferences.setMockInitialValues({
    if (registrato) 'affinity-account-v1': jsonEncode({'token': 'prova', 'nick': 'nuova', 'email': 'nuova@esempio.it', 'codice': 'AFF-PROVA'}),
  });
  late Gioco g;
  await tester.runAsync(() async => g = await Gioco.carica());
  return g;
}

Future<void> _aspetta(WidgetTester tester, [int giri = 6]) async {
  for (var i = 0; i < giri; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 30)));
    await tester.pump(const Duration(milliseconds: 120));
  }
}

void main() {
  for (final lingua in _lingue) {
    testWidgets('registrazione [$lingua]: avviso email vera, poi il codice con il premio', (tester) => http.runWithClient(() async {
          tester.view.physicalSize = const Size(390, 844);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          _confermata = false;
          _chiamate.clear();
          final g = await _gioco(tester);
          Lingua.perProve(lingua, _testi(lingua));
          await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: SchermataBenvenuto(gioco: g)));
          await tester.pump(const Duration(milliseconds: 300));
          await tester.tap(find.text(tr('Crea account')).first);
          await tester.pump(const Duration(milliseconds: 400));
          // avviso sotto il campo email
          expect(find.text(tr('Usa un\'email vera: senza, non potrai recuperare la password.')), findsOneWidget);
          final campi = find.byType(TextField);
          await tester.enterText(campi.at(0), 'nuova');
          await tester.enterText(campi.at(1), 'nuova@esempio.it');
          await tester.enterText(campi.at(2), 'password-lunga');
          await tester.pump();
          await tester.ensureVisible(find.text(tr('Crea account')).last);
          await tester.tap(find.text(tr('Crea account')).last);
          await _aspetta(tester);
          expect(_chiamate['/api/acc/registra']?['conferma'], isTrue);
          // la finestra di conferma, nella lingua del giocatore
          expect(find.text(tr('Conferma la tua email')), findsOneWidget);
          expect(find.text(tr('Ti abbiamo mandato un codice di 6 cifre a {email}.', {'email': 'nuova@esempio.it'})), findsOneWidget);
          expect(find.text(tr('Conferma e ricevi {n} monete in regalo.', {'n': Lingua.numero(100)})), findsOneWidget);
          expect(tr('Conferma la tua email') != 'Conferma la tua email' || lingua == 'it', isTrue, reason: 'manca la traduzione');
          // codice sbagliato: errore e la finestra resta
          await tester.enterText(find.byKey(const ValueKey('codice-conferma-email')), '111111');
          await tester.tap(find.text(tr('Conferma')).last);
          await _aspetta(tester);
          expect(find.text('Codice sbagliato.'), findsOneWidget);
          // codice giusto: email confermata
          await tester.enterText(find.byKey(const ValueKey('codice-conferma-email')), '123456');
          await tester.tap(find.text(tr('Conferma')).last);
          await _aspetta(tester, 3);
          expect(_chiamate['/api/acc/email-conferma']?['codice'], '123456');
          expect(g.account.emailConfermata, isTrue);
          expect(find.text(tr('Conferma la tua email')), findsNothing);
          await tester.pumpWidget(const SizedBox());
          await tester.pump(const Duration(seconds: 5));
        }, () => _server));
  }

  testWidgets('Impostazioni › Account: riquadro «Email da confermare», conferma con premio, poi sparisce', (tester) => http.runWithClient(() async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        _confermata = false;
        _chiamate.clear();
        Lingua.perProve('it', const {});
        final g = await _gioco(tester, registrato: true);
        await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(body: SingleChildScrollView(child: PannelloAccount(gioco: g)))));
        await _aspetta(tester);
        expect(find.text('Email da confermare'), findsOneWidget);
        await tester.tap(find.text('Conferma email · +100 monete'));
        await tester.pump(const Duration(milliseconds: 300));
        // il codice non è ancora partito: prima si chiede
        expect(find.text('Ti mandiamo un codice di 6 cifre a {email}.'.replaceAll('{email}', 'nuova@esempio.it')), findsOneWidget);
        await tester.tap(find.text('Mandami il codice'));
        await _aspetta(tester);
        expect(_chiamate.containsKey('/api/acc/email-codice'), isTrue);
        expect(find.text('Codice mandato: controlla la posta (anche lo spam).'), findsOneWidget);
        await tester.enterText(find.byKey(const ValueKey('codice-conferma-email')), '123456');
        await tester.tap(find.text('Conferma').last);
        await _aspetta(tester);
        expect(find.text('Email confermata! 100 monete ti aspettano nella Posta.'), findsOneWidget);
        expect(find.text('Email da confermare'), findsNothing);
        await tester.pumpWidget(const SizedBox());
        await tester.pump(const Duration(seconds: 5));
      }, () => _server));

  testWidgets('email già confermata: nessun riquadro e nessuna domanda al server', (tester) => http.runWithClient(() async {
        _chiamate.clear();
        Lingua.perProve('it', const {});
        final g = await _gioco(tester, registrato: true);
        g.account.emailConfermata = true;
        await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(body: SingleChildScrollView(child: PannelloAccount(gioco: g)))));
        await _aspetta(tester, 3);
        expect(find.text('Email da confermare'), findsNothing);
        expect(_chiamate.containsKey('/api/acc/email-stato'), isFalse);
        await tester.pumpWidget(const SizedBox());
      }, () => _server));

  testWidgets('pannello admin: premio e interruttore «premi di valore» (spento, con conferma per accenderlo)', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Lingua.perProve('it', const {});
    final g = await _gioco(tester);
    await tester.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: Scaffold(
            body: ListView(children: [
          PannelloConfermaEmail(gioco: g, prova: const {'premio': 100, 'premioMax': 500, 'premiValore': false, 'account': 12, 'confermati': 7}),
        ]))));
    await tester.pump();
    expect(find.textContaining('Confermate: 7 su 12'), findsOneWidget);
    expect(find.text('Spento: tutti giocano tutto come prima.'), findsOneWidget);
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Accendere l\'obbligo?'), findsOneWidget);
    await tester.tap(find.text('Annulla'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isFalse);
    await tester.tap(find.byType(Switch));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Accendi'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);
    await tester.enterText(find.byKey(const ValueKey('admin-premio-email')), '150');
    await tester.tap(find.text('Salva'));
    await tester.pump();
    expect(find.widgetWithText(TextField, '150'), findsOneWidget);
  });
}
