// Build 685 (13/12/2026): avvio che durava un attimo, prima partita guidata persa dopo la registrazione,
// forziere che non faceva nulla, mappa di Solo scambiata per un caricamento, tastiera dietro i tasti
// della fine partita, riquadro «Come è calcolato il premio» di troppo.
import 'dart:convert';
import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/intro.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/tema_festa.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/avvio_allusive.dart';
import 'package:affinity/widget/nascita_orbe.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'classica_indizi_test.dart' show preparaGioco;

var forziereRisponde = true;
final chiamate = <String>[];
MockClient _server() => MockClient((req) async {
      final r = req.url.path;
      chiamate.add('${req.method} $r');
      Map<String, dynamic> j = {'ok': true};
      var stato = 200;
      if (r.endsWith('/entra')) {
        j = {'token': 'tok-admin', 'profilo': {'nick': 'admin', 'codice': 'AFF-ADMIN', 'email': 'a@b.it', 'admin': true},
          'salvataggio': {'dati': {'nativa': {'partite': 40, 'punti': 9000, 'aggiornato': 5}}, 'quando': 'x'}};
      }
      if (r.endsWith('/registra')) {
        j = {'token': 'tok-nuovo', 'profilo': {'nick': 'nuovo_amico', 'codice': 'AFF-NUOVO', 'email': 'n@b.it'}};
      }
      if (r.endsWith('/io')) j = {'profilo': {'nick': 'admin', 'codice': 'AFF-ADMIN'}, 'economia': {'monete': 500, 'xp': 9000}};
      if (r.endsWith('/forziere-apri')) {
        if (forziereRisponde) {
          j = {'ok': true, 'indice': 1, 'premio': '80 monete', 'monete': 80, 'saldo': {'monete': 580}};
        } else {
          stato = 503;
          j = {'errore': 'Le operazioni con monete non sono ancora attive: le stiamo verificando.'};
        }
      }
      return http.Response(jsonEncode(j), stato, headers: {'content-type': 'application/json'});
    });

Future<void> _conServer(WidgetTester tester, Future<Object?> Function() f) async =>
    tester.runAsync(() => http.runWithClient(f, _server));

Future<void> _apriFine(WidgetTester tester, Gioco g, {bool percorsoSolo = false}) async {
  final e = g.catalogo.base.first;
  final partita = Partita(e, g.sasd)..prova(e.parola);
  await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Scaffold(body: Builder(
    builder: (context) => TextButton(
      onPressed: () => mostraFineGioco(context, partita, g, const Ricompensa(), percorsoSolo: percorsoSolo),
      child: const Text('Apri risultato')),
  ))));
  await tester.tap(find.text('Apri risultato'));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> _chiudi(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(minutes: 2));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    forziereRisponde = true;
    chiamate.clear();
  });

  group('Prima partita guidata', () {
    testWidgets('Admin esce, crea un account e riapre l\'app: la guida c\'è ancora finché non la gioca', (tester) async {
      final g = await preparaGioco(tester, server: _server());
      await g.prefs.setBool('affinity-intro', true);
      await _conServer(tester, () async {
        await g.account.entra(chi: 'admin', password: 'password1');
        await g.account.aggiorna();
        await g.account.esci();
        await g.account.registra(email: 'n@b.it', password: 'password1', nick: 'nuovo_amico');
      });
      expect(dopoAccesso(g), isA<SchermataIntro>());
      // l'app si chiude (es. per leggere il codice nella Mail) e si riapre: stessi dati sul telefono
      final riaperto = await tester.runAsync(() => http.runWithClient(Gioco.carica, _server));
      expect(riaperto!.account.registrato, isTrue);
      expect(SchermataIntro.perAccountNuovo(riaperto), isTrue);
      await tester.pumpWidget(AffinityApp(gioco: Future.value(riaperto)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.byType(SchermataIntro), findsOneWidget);
      // giocata (o saltata) la guida, non torna più
      await riaperto.account.guidaFatta();
      expect(SchermataIntro.perAccountNuovo(riaperto), isFalse);
      await _chiudi(tester);
    });

    testWidgets('Chi rientra in un account esistente non vede la guida', (tester) async {
      final g = await preparaGioco(tester, server: _server());
      await g.prefs.setBool('affinity-intro', true);
      await _conServer(tester, () => g.account.entra(chi: 'admin', password: 'password1'));
      expect(SchermataIntro.perAccountNuovo(g), isFalse);
    });
  });

  group('Forziere del giorno', () {
    testWidgets('Dopo «Esci» l\'economia del server si spegne e il forziere da ospite si apre', (tester) async {
      final g = await preparaGioco(tester, server: _server());
      await _conServer(tester, () async {
        await g.account.entra(chi: 'admin', password: 'password1');
        await g.account.aggiorna();
        expect(g.account.economiaAttiva, isTrue);
        await g.account.esci();
      });
      expect(g.account.economiaAttiva, isFalse);
      await _apriFine(tester, g);
      final tasto = find.text('Apri il forziere del giorno');
      await tester.ensureVisible(tasto);
      await tester.tap(tasto);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Forziere del giorno'), findsOneWidget);
      expect(chiamate.where((c) => c.contains('forziere')), isEmpty);
      await _chiudi(tester);
    });

    testWidgets('Con l\'economia del server: premio dal server; se il server dice no, lo si vede', (tester) async {
      final g = await preparaGioco(tester, server: _server());
      await _conServer(tester, () async {
        await g.account.entra(chi: 'admin', password: 'password1');
        await g.account.aggiorna();
      });
      forziereRisponde = false;
      await _apriFine(tester, g);
      final tasto = find.text('Apri il forziere del giorno');
      await tester.ensureVisible(tasto);
      await tester.runAsync(() async {
        await tester.tap(tasto);
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Le operazioni con monete non sono ancora attive'), findsWidgets);
      forziereRisponde = true;
      await tester.pump(const Duration(seconds: 5));
      await tester.runAsync(() async {
        await tester.tap(find.text('Apri il forziere del giorno'));
        await Future<void>.delayed(const Duration(milliseconds: 300));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('Forziere del giorno'), findsOneWidget);
      expect(g.progressi.monete, 580);
      await _chiudi(tester);
    });
  });

  group('Fine partita', () {
    testWidgets('Niente «Come è calcolato il premio», fondo pieno sotto i tasti, mappa di Solo spiegata', (tester) async {
      final g = await preparaGioco(tester);
      await _apriFine(tester, g, percorsoSolo: true);
      expect(find.text('Come è calcolato il premio'), findsNothing);
      final fondo = find.byWidgetPredicate((w) => w is DecoratedBox && w.decoration == const BoxDecoration(color: kFondoTastiFine));
      expect(fondo, findsOneWidget);
      expect(find.ancestor(of: find.text('Home'), matching: fondo), findsOneWidget);
      expect(find.byType(MappaSolo), findsOneWidget);
      expect(find.textContaining('Ogni enigma di Solo accende una costellazione'), findsOneWidget);
      await _chiudi(tester);
    });
  });

  group('Avvio', () {
    testWidgets('L\'avvio parte con lo stesso sfondo e la stessa «A» dell\'avvio di iOS', (tester) async {
      await tester.runAsync(GraficaNuova.carica);
      expect(GraficaNuova.c(AvvioAllusive.sfondo), isTrue);
      expect(GraficaNuova.c(AvvioAllusive.simbolo), isTrue);
      await tester.pumpWidget(const MaterialApp(home: Scaffold(body: AvvioAllusive())));
      await tester.pump();
      final immagini = tester.widgetList<Image>(find.byType(Image)).map((i) => (i.image as AssetImage).assetName).toList();
      expect(immagini, containsAll([AvvioAllusive.sfondo, AvvioAllusive.simbolo]));
      final a = tester.getSize(find.byWidgetPredicate((w) => w is Image && (w.image as AssetImage).assetName == AvvioAllusive.simbolo));
      expect(a.width, AvvioAllusive.lato);
      await tester.pump(const Duration(seconds: 3));
      expect(find.text('100% Allusive'), findsOneWidget);
    });
  });

  test('Temi delle feste sempre accesi: niente interruttore, un vecchio «spento» non vale più', () async {
    SharedPreferences.setMockInitialValues({TemaFesta.chiave: false});
    TemaFesta.carica(await SharedPreferences.getInstance());
    expect(TemaFesta.acceso.value, isTrue);
  });
}
