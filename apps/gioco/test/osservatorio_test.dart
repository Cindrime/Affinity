import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/osservatorio.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/premi.dart';
import 'package:affinity/servizi/lingua.dart' show tr;
import 'package:affinity/widget/collezione_3d.dart';
import 'package:affinity/widget/figure_celesti.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/volto_duello.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GraficaNuova.carica);
  tearDown(() => AspettoRemoto.imposta());

  test('Visita limitata ai dati pubblici di un amico', () {
    final profilo = <String, dynamic>{
      'nick': 'luna',
      'gradoIndice': 3,
      'serie': 8,
      'ritratto': 'avatar_gufo',
      'posseduti': ['coppa_campione'],
      'modi': {
        'raccolta': {
          'complete': [cielo]
        }
      }
    };
    expect(SalaPersonale.visita(profilo), isNull);
    profilo['amico'] = true;
    final sala = SalaPersonale.visita(profilo)!;
    expect(sala.temi, isEmpty);
    expect(sala.oggetti.map((o) => o.percorso.split('/').last),
        ['avatar_gufo.webp', 'grado_cercatore.webp', 'serie_007.png']);
    expect(SalaPersonale.visita({...profilo, 'io': true}), isNull);
    expect(SalaPersonale.visita({...profilo, 'simulato': true}), isNull);
    expect(bustoDuello('https://esempio.com'), isNull);
    expect(bustoDuello('avatar_gufo'), endsWith('avatar_gufo.webp'));
    AspettoRemoto.imposta(regole: {
      'funzioni.gesti_ritratto': false,
      'funzioni.osservatorio_personale': false
    });
    expect(bustoDuello('avatar_gufo'), isNull);
    expect(osservatorioAttivo, isFalse);
  });
  testWidgets('La visita con il grado iniziale non promette trofei privati',
      (t) async {
    final sala = SalaPersonale.visita(
        {'nick': 'vega', 'gradoIndice': 0, 'amico': true})!;
    await t.pumpWidget(MaterialApp(home: Osservatorio(sala: sala)));
    expect(find.text('@vega'), findsOneWidget);
    expect(find.textContaining('Qui appariranno'), findsNothing);
    expect(find.byType(Scultura3D), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
  for (final osservatorio in [true, false]) {
    for (final admin in [false, true]) {
      testWidgets(
          'Bacheca autenticata · admin $admin, osservatorio $osservatorio',
          (t) async {
        AspettoRemoto.imposta(regole: {
          'funzioni.osservatorio_personale': osservatorio,
          'funzioni.collezione_3d': true,
        });
        await apriVista(t, 'it', (g) {
          g.account.admin = admin;
          return SchermataBacheca(gioco: g);
        }, (_) async => http.Response('{}', 200), registrato: true);
        expect(find.byType(AccessoOsservatorio),
            osservatorio ? findsOneWidget : findsNothing);
        expect(find.byType(AccessoCollezione3D),
            admin ? findsOneWidget : findsNothing);
        expect(find.text('Galleria 3D'), admin ? findsOneWidget : findsNothing);
        if (admin) {
          await t.tap(find.text('Galleria 3D'));
          await t.pump();
          await t.pump(const Duration(seconds: 1));
          expect(find.byKey(const ValueKey('scultura-0102')), findsOneWidget);
          expect(find.text('160'), findsOneWidget);
        }
        expect(t.takeException(), isNull);
        await t.pumpWidget(const SizedBox());
        await t.pump(const Duration(seconds: 2));
      });
    }
  }
  for (final lang in ['it', 'de', 'en', 'fr', 'es', 'pt']) {
    testWidgets('Bacheca e osservatorio a 320, testo 130% · $lang', (t) async {
      final g = await apriVista(t, lang, (g) {
        final p = g.progressi;
        p.partite = 1;
        p.premiStudio = {premiTrofei.last.id: 100};
        p.posseduti.addAll(['orbe_tempesta', 'coppa_party_bronzo']);
        p.modi['raccolta'] = {
          'complete': [cielo, viaggi, cielo]
        };
        return SchermataBacheca(gioco: g);
      }, (_) async => http.Response('{}', 200));
      expect(find.text(tr('Galleria 3D')), findsNothing);
      expect(find.byType(AccessoCollezione3D), findsNothing);
      final sala = SalaPersonale.mia(g.progressi);
      expect(sala.temi, [cielo, viaggi]);
      expect(sala.oggetti.map((x) => x.percorso),
          isNot(contains(premiTrofei.last.immagine)));
      expect(sala.oggetti.map((x) => x.percorso),
          contains('assets/grafica/skin/orbe_tempesta.webp'));
      expect(sala.oggetti.map((x) => x.percorso),
          isNot(contains('assets/grafica/skin/orbe_sole.webp')));
      await t.tap(find.byType(AccessoOsservatorio));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(find.byType(Osservatorio), findsOneWidget);
      expect(t.takeException(), isNull);
      final scena = find.descendant(
          of: find.byType(Osservatorio), matching: find.byType(Scultura3D));
      expect(t.widget<Scultura3D>(scena).stile, Stile3D.teca);
      final avanti = find
          .descendant(
              of: find.byType(Osservatorio),
              matching: find.byIcon(Icons.chevron_right_rounded))
          .last;
      await t.ensureVisible(avanti);
      await t.pump();
      await t.tap(avanti);
      await t.pump();
      expect(t.widget<Scultura3D>(scena).percorso, sala.oggetti[1].percorso);
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 2));
    });
  }
}
