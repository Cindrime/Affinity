import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:affinity/widget/collezione_3d.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

// Svela sceglie immagini a caso. Limitiamo il vocabolario della partita
// di prova a una sola immagine, senza dipendere da servizi o punteggi reali.
class _Vocabolario extends Fake implements Sasd {
  @override
  bool conosce(String parola) => parola == 'faro';
}

class _ProvaSvela extends Fake implements Gioco {
  _ProvaSvela(this.progressi);
  @override
  final Progressi progressi;
  @override
  Sasd sasd = _Vocabolario();
  @override
  Enigma perParola(String parola) =>
      Enigma(id: parola, parola: parola, indizi: const []);
  @override
  Future<Affinita> valutaEnigma(Enigma e, String t) async =>
      t == e.parola ? Affinita(100, t, esatta: true) : Affinita(2, t);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GraficaNuova.carica);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => AspettoRemoto.imposta());

  for (final attivo in [true, false]) {
    testWidgets(
        'Svela non suggerisce il modello durante i tentativi (3D $attivo)',
        (t) async {
      AspettoRemoto.imposta(regole: {'funzioni.collezione_3d': attivo});
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final g = _ProvaSvela(Progressi(await SharedPreferences.getInstance()));
      final saldo = g.progressi.monete;
      await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: SchermataSvela(gioco: g),
      ));
      final pulsante = find.byType(PulsanteModello3D);
      expect(pulsante, findsNothing);
      for (final parola in ['mare', 'faro']) {
        expect(pulsante, findsNothing);
        final tastiera = t.widget<Tastiera>(find.byType(Tastiera));
        parola.split('').forEach(tastiera.onLettera);
        tastiera.onInvio();
        await t.pump();
        await t.pump(const Duration(milliseconds: 400));
        final dissolvenza = find.descendant(
            of: find.byKey(const ValueKey('svela-dissolvenza')),
            matching: find.byType(Opacity));
        if (attivo && parola == 'faro') {
          expect(t.widget<Opacity>(dissolvenza).opacity,
              allOf(greaterThan(0), lessThan(1)));
          await t.pump(const Duration(milliseconds: 400));
        }
        expect(dissolvenza, findsNothing);
      }
      expect(find.text('Fine'), findsOneWidget);
      if (attivo) {
        expect(t.widget<PulsanteModello3D>(pulsante).percorso,
            immaginiSvela['faro']);
        expect(t.getSize(pulsante).shortestSide, greaterThanOrEqualTo(44));
      } else {
        expect(pulsante, findsNothing);
      }
      expect(g.progressi.monete, saldo);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }

  testWidgets('Bacheca propone il trofeo solo quando è vinto', (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final p = Progressi(await SharedPreferences.getInstance());
    final premio = premiTrofei.first;
    await t
        .pumpWidget(MaterialApp(theme: temaAffinity, home: const Scaffold()));
    for (final vinto in [false, true]) {
      p.partite = vinto ? premio.soglia : 0;
      expect(premio.vinto(p), vinto);
      mostraPremio(t.element(find.byType(Scaffold)), p, premio);
      await t.pumpAndSettle();
      final modello = find.byType(PulsanteModello3D);
      if (vinto) {
        expect(t.widget<PulsanteModello3D>(modello).percorso, premio.immagine);
      } else {
        expect(modello, findsNothing);
      }
      await t.tap(find.text('Chiudi'));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    }
  });

  testWidgets('Nella vetrina il 3D segue l’orbe senza acquistarlo', (t) async {
    final g = await apriVista(t, 'it', (g) => SchermataNegozio(gioco: g),
        (_) async => http.Response('{}', 200));
    final p = g.progressi;
    final iniziali = (p.monete, p.skin, Set<String>.of(p.posseduti));
    final orbi = SkinOrbe.tutte.where((o) => o.id != 'classico').toList();
    final modello = find.byType(PulsanteModello3D);
    expect(t.widget<PulsanteModello3D>(modello).percorso, orbi.first.immagine);
    await t.tap(find.byTooltip('Avanti').first);
    await t.pumpAndSettle();
    expect(t.widget<PulsanteModello3D>(modello).percorso, orbi[1].immagine);
    await t.tap(modello);
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataNegozio), findsNothing);
    await t.binding.handlePopRoute();
    await t.pump();
    await t.pump(const Duration(milliseconds: 600));
    expect(find.byType(SchermataNegozio), findsOneWidget);
    expect(p.monete, iniziali.$1);
    expect(p.skin, iniziali.$2);
    expect(p.posseduti, iniziali.$3);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
