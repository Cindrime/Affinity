import 'package:affinity/schermate/tornei_online.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/catalogo_3d.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/grafica_nuova.dart';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/collezione.dart';
import 'package:affinity/widget/icona_ricompensa.dart';
import 'package:affinity/widget/scrigno_premio_3d.dart';
import 'package:affinity/widget/scultura_3d.dart';
import 'package:affinity/widget/traguardi_3d.dart';
import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(GraficaNuova.carica);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AspettoRemoto.imposta();
    GraficaVfx.simula();
    GraficaVfx.qualita.value = QualitaVfx.standard;
  });
  tearDown(() {
    AspettoRemoto.imposta();
    GraficaVfx.simula();
  });
  final scena = find.byType(Scultura3D);

  String id(WidgetTester t, Finder f) =>
      modelloPerImmagine(t.widget<Scultura3D>(f).percorso)!.id;

  Widget pagina(Widget contenuto, {bool ridotto = true}) => MaterialApp(
        theme: temaAffinity,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: ridotto),
          child: child!,
        ),
        home: Scaffold(body: Center(child: contenuto)),
      );

  testWidgets(
      'Archivio Daily · usa i dieci modelli in base al record, senza mostrare soglie future',
      (t) async {
    t.view.physicalSize = const Size(320, 568);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final attesi = modelli3D.where((m) => m.famiglia == 'Serie').toList();
    expect(attesi, hasLength(10));
    for (final m in attesi) {
      final giorni = int.parse(m.nome);
      await t.pumpWidget(
          pagina(SerieArchivio(serie: 1, record: giorni + 1, compatto: true)));
      expect(id(t, scena), m.id);
      expect(find.textContaining('${giorni + 1} giorni'), findsOneWidget);
    }
    await t.pumpWidget(
        pagina(const SerieArchivio(serie: 1, record: 13, compatto: true)));
    await t.tap(find.byType(SerieArchivio));
    await t.pumpAndSettle();
    final dettaglio = find.descendant(of: find.byType(Dialog), matching: scena);
    expect(id(t, dettaglio), '0266');
    expect(
        t
            .widget<IconButton>(
                find.widgetWithIcon(IconButton, Icons.chevron_right_rounded))
            .onPressed,
        isNull);
    await t.tap(find.byTooltip('Indietro'));
    await t.pumpAndSettle();
    expect(id(t, dettaglio), '0265');
    expect(find.byType(Visore3D), findsNothing);
    await t.tap(find.text('Chiudi'));
    await t.pumpAndSettle();
    expect(id(t, scena), '0266');
  });

  testWidgets(
      'Sotto tre giorni o con collezione spenta resta il testo della serie',
      (t) async {
    await t.pumpWidget(
        pagina(const SerieArchivio(serie: 2, record: 2, compatto: false)));
    expect(scena, findsNothing);
    AspettoRemoto.imposta(regole: {'funzioni.collezione_3d': false});
    await t.pumpWidget(
        pagina(const SerieArchivio(serie: 2, record: 30, compatto: false)));
    expect(scena, findsNothing);
    expect(find.textContaining('2 giorni'), findsOneWidget);
  });

  testWidgets(
      'Il profilo apre Recluta prima della prima prova e anche dopo la promozione',
      (t) async {
    final p = Progressi(await SharedPreferences.getInstance());
    for (final grado in [0, 1]) {
      p.gradoIndice = grado;
      await t.pumpWidget(pagina(GradoProfilo(progressi: p)));
      expect(t.getSize(find.byType(GradoProfilo)).height,
          greaterThanOrEqualTo(48));
      await t.tap(find.byType(GradoProfilo));
      await t.pumpAndSettle();
      expect(t.widget<Scultura3D>(scena).percorso, kImgEmblema(grado));
      if (grado > 0) {
        await t.tap(find.byTooltip('Indietro'));
        await t.pumpAndSettle();
      }
      expect(id(t, scena), '0166');
      expect(p.gradoIndice, grado);
      await t.tap(find.text('Chiudi'));
      await t.pumpAndSettle();
    }
  });

  for (final (premio, atteso) in [
    (Bottino.gettone, '0252'),
    (Bottino.moneta, '0254'),
    (Bottino.scudo, '0262')
  ]) {
    testWidgets('Forziere · al volo segue il solo premio $atteso', (t) async {
      await t
          .pumpWidget(pagina(ScrignoPremio3D(premio: premio), ridotto: false));
      expect(id(t, scena), '0261');
      // Segnale di apertura reale dalla WebView, qui simulato senza GPU.
      t.widget<Scultura3D>(scena).onPronto!(true);
      await t.pump();
      await t.pump(const Duration(milliseconds: 740));
      expect(id(t, scena), '0261');
      await t.pump(const Duration(milliseconds: 500));
      await t.pump();
      expect(id(t, scena), atteso);
      expect(t.getSize(scena).shortestSide, greaterThan(80));
      GraficaVfx.simula(batteriaBassa: true);
      await t.pump();
      expect(scena, findsNothing);
    });
  }

  for (final ticket in [null, 0, 2]) {
    testWidgets('Ticket · solo l’ultimo confermato è in 3D ($ticket)',
        (t) async {
      await apriVista(
          t,
          'it',
          (g) => Scaffold(
              body: SingleChildScrollView(
                  child: TorneiOnline(gioco: g, esplora: () {}))),
          (req) async => http.Response(
              req.url.path.endsWith('/tornei')
                  ? '{"tornei":[],"circuito_annuale":{"ticket_settimanali":$ticket}}'
                  : '{}',
              200),
          registrato: true);
      final biglietto = find.byWidgetPredicate((w) =>
          w is Scultura3D && w.percorso == percorsoRicompensa(Bottino.ticket));
      if (ticket == 2) {
        expect(id(t, biglietto), '0264');
        expect(t.getSize(biglietto).shortestSide, greaterThanOrEqualTo(28));
      } else {
        expect(biglietto, findsNothing);
      }
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 15));
    });
  }
}
