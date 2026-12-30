import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:affinity/widget/scultura_3d.dart';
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

void verificaSenzaVisore() {
  expect(find.byIcon(Icons.view_in_ar_outlined), findsNothing);
  expect(find.byTooltip('Guarda in 3D'), findsNothing);
  expect(find.text('Guarda in 3D'), findsNothing);
  expect(find.text('Galleria 3D'), findsNothing);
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
      verificaSenzaVisore();
      for (final parola in ['mare', 'faro']) {
        verificaSenzaVisore();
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
      verificaSenzaVisore();
      expect(g.progressi.monete, saldo);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }

  testWidgets(
      'Bacheca mostra il premio senza accesso al visore, anche dopo la vittoria',
      (t) async {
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
      expect(find.text(premio.nome), findsOneWidget);
      verificaSenzaVisore();
      await t.tap(find.text('Chiudi'));
      await t.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
    }
  });

  for (final taglia in const [Size(320, 568), Size(430, 932)]) {
    testWidgets(
        'Shop e anteprima di Sole d’oro senza cubetto né acquisto involontario a $taglia',
        (t) async {
      final g = await apriVista(t, 'it', (g) => SchermataNegozio(gioco: g),
          (_) async => http.Response('{}', 200));
      t.view.physicalSize = taglia;
      await t.pumpAndSettle();
      final p = g.progressi;
      final iniziali = (p.monete, p.skin, Set<String>.of(p.posseduti));
      final orbi = SkinOrbe.tutte.where((o) => o.id != 'classico').toList();
      final scena = find.byType(Scultura3D);
      for (final orbe in orbi) {
        expect(t.widget<Scultura3D>(scena).percorso, orbe.immagine);
        verificaSenzaVisore();
        if (orbe.id == 'orbe_sole') break;
        await t.tap(find.byTooltip('Avanti').first);
        await t.pumpAndSettle();
      }
      expect(find.text("Sole d'oro"), findsOneWidget);
      final acquisto = find.text('Acquista · 650');
      await t.ensureVisible(acquisto);
      await t.pumpAndSettle();
      await t.tap(acquisto);
      await t.pumpAndSettle();
      expect(find.text("Orbe Sole d'oro"), findsOneWidget);
      verificaSenzaVisore();
      await t.tap(find.text('Chiudi anteprima'));
      await t.pumpAndSettle();
      expect(find.byType(SchermataNegozio), findsOneWidget);
      expect(p.monete, iniziali.$1);
      expect(p.skin, iniziali.$2);
      expect(p.posseduti, iniziali.$3);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
