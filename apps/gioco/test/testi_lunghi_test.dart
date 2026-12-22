import 'package:affinity/main.dart' show AreaGioco;
import 'package:affinity/servizi/tema_festa.dart';
import 'package:affinity/servizi/premi.dart' show cosmetici;
import 'package:affinity/widget/cosmetici.dart';
import 'package:affinity/widget/effetto_vittoria.dart';
import 'package:affinity/widget/particelle_festa.dart';
import 'package:affinity/widget/pc_largo.dart';
import 'package:affinity/widget/regia_esito.dart';
import 'package:affinity/widget/sfondo_animato.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    PackageInfo.setMockInitialValues(
        appName: 'Allusive',
        packageName: 'test.app',
        version: '1',
        buildNumber: '1',
        buildSignature: '');
    for (final (famiglia, file) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond')
    ]) {
      final font = FontLoader(famiglia)
        ..addFont(rootBundle.load('assets/caratteri/$file.ttf'));
      await font.load();
    }
  });
  for (final pagina in ['Home', 'Partita', 'Fine', 'Negozio', 'Profilo']) {
    testWidgets('$pagina in tedesco al 130% su telefono e tablet', (t) async {
      t.view.physicalSize = const Size(320, 568);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final g = await preparaGioco(t,
          server: MockClient((_) async => http.Response('{}', 200)));
      await t.runAsync(() => Lingua.scegli('de'));
      expect(Lingua.codice.value, 'de');
      final e = g.catalogo.base.first;
      final partita = Partita(e, g.sasd)..arrenditi();
      final Widget home = switch (pagina) {
        'Home' => SchermataHome(gioco: g),
        'Partita' => SchermataPartita(
            gioco: g, enigma: e, modo: Modo.classic, titolo: 'Test'),
        'Negozio' => SchermataNegozio(gioco: g),
        'Profilo' => SchermataProfilo(gioco: g),
        _ => Builder(
            builder: (c) => TextButton(
                onPressed: () =>
                    mostraFineGioco(c, partita, g, const Ricompensa()),
                child: const Text('Test'))),
      };
      await t.pumpWidget(MaterialApp(
          theme: temaAffinity,
          locale: const Locale('de'),
          supportedLocales: Lingua.locali,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          builder: (c, child) => MediaQuery(
              data:
                  MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(1.3)),
              child: AreaGioco(child: child!)),
          // nell'app solo la Home è la prima schermata: le altre si aprono sopra, nella loro colonna
          home: pagina == 'Home' || pagina == 'Fine' ? home : ColonnaPc(child: home)));
      await t.pump();
      if (pagina == 'Fine') {
        await t.tap(find.text('Test'));
        await t.pump();
      }
      await t.pump(const Duration(milliseconds: 600));
      final vista = pagina == 'Fine'
          ? find.byType(BottomSheet)
          : find.byType(home.runtimeType);
      expect(vista, findsOneWidget);
      await expectLater(t, meetsGuideline(labeledTapTargetGuideline));
      for (final pulsante in t.widgetList<IconButton>(
          find.descendant(of: vista, matching: find.byType(IconButton)))) {
        if (pulsante.onPressed != null) {
          expect(pulsante.tooltip?.trim(), isNot(isEmpty), reason: pagina);
          expect(pulsante.tooltip, isNotNull, reason: pagina);
        }
      }
      final contesto = t.element(vista);
      expect(Localizations.localeOf(contesto).languageCode, 'de');
      expect(MediaQuery.textScalerOf(contesto).scale(10), 13);
      expect(MediaQuery.sizeOf(contesto), const Size(320, 568));
      expect(t.takeException(), isNull);
      // Lo stesso albero resta montato al cambio di finestra.
      for (final formato in const [
        Size(375, 667), Size(360, 640),
        Size(639, 1024), Size(640, 1024), Size(641, 1024),
        Size(820, 1180), Size(1180, 820),
        Size(1024, 1366), Size(1366, 1024),
        Size(320, 568),
      ]) {
        t.view.physicalSize = formato;
        await t.pump();
        await t.pump(const Duration(milliseconds: 600));
        expect(vista, findsOneWidget);
        // girato in orizzontale la Home usa tutta la larghezza, le altre restano a 640
        final girato = PcLargo.giratoPer(formato);
        final larghezza = formato.width > 640 && !(pagina == 'Home' && girato) ? 640.0 : formato.width;
        if (pagina != 'Fine' || !girato) {
          expect(MediaQuery.sizeOf(t.element(vista)), Size(larghezza, formato.height));
        }
        // la scheda di fine partita: Material la centra e la ferma a 640 dentro il BottomSheet
        final r = t.getRect(pagina == 'Fine' ? find.byType(RegiaEsito) : vista);
        expect(r.width, lessThanOrEqualTo(larghezza));
        expect(r.center.dx, closeTo(formato.width / 2, .5));
        expect(r.top, greaterThanOrEqualTo(0));
        expect(r.bottom, lessThanOrEqualTo(formato.height + .5));
        expect(t.takeException(), isNull, reason: '$pagina su $formato');
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    });
  }

  for (final pagina in ['Home','Partita','Fine','Profilo']) {
    testWidgets('$pagina segue Riduci movimento anche a schermata aperta', (t) async {
      final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
      final prima = TemaFesta.prova;
      TemaFesta.prova = TemaFesta.diProva(id: 'natale');
      addTearDown(() => TemaFesta.prova = prima);
      final ridotto = ValueNotifier(false);
      addTearDown(ridotto.dispose);
      for (final cat in ['scie', 'ingressi', 'aure', 'vittorie']) {
        g.progressi.cosmetiche[cat] = cosmetici[cat]!.first.id;
      }
      final e = g.catalogo.base.first;
      final partita = Partita(e, g.sasd)..prova(e.parola);
      final Widget home = switch (pagina) {
        'Home' => SchermataHome(gioco: g),
        'Partita' => SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, titolo: 'Test'),
        'Profilo' => SchermataProfilo(gioco: g),
        _ => Builder(builder: (c) => TextButton(
          onPressed: () => mostraFineGioco(c, partita, g, const Ricompensa()),
          child: const Text('Test'))),
      };
      await t.pumpWidget(MaterialApp(theme: temaAffinity, home: home,
        builder: (context, child) => ValueListenableBuilder(
          valueListenable: ridotto, child: child,
          builder: (c, valore, figlio) => MediaQuery(
            data: MediaQuery.of(c).copyWith(disableAnimations: valore), child: figlio!),
        )));
      await t.pump();
      if (pagina == 'Fine') await t.tap(find.text('Test'));
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      for (final ferma in [false, true, false]) {
        ridotto.value = ferma;
        await t.pump();
        switch (pagina) {
          case 'Home':
            expect(find.byType(ParticelleFesta), ferma ? findsNothing : findsOneWidget);
          case 'Fine':
            expect(find.byType(EffettoVittoriaAnimato), ferma ? findsNothing : findsOneWidget);
          case 'Partita':
            expect(find.byType(IngressoCosmetico), ferma ? findsNothing : findsOneWidget);
            expect(t.widget<ScieDito>(find.byType(ScieDito)).scia == null, ferma);
          case 'Profilo':
            final aure = t.widgetList<AuraCosmetica>(find.byType(AuraCosmetica));
            expect(aure.any((w) => w.aura != null), !ferma);
            if (ferma) expect(find.byType(SfondoAnimato), findsNothing);
        }
        expect(t.takeException(), isNull);
      }
      await t.pumpWidget(const SizedBox.shrink());
      await t.pump(const Duration(seconds: 5));
    });
  }
}
