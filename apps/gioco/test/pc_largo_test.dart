// Layout largo per il sito da PC (15/12/2026, Andrei: streamer). Sul PC con la finestra larga il gioco usa
// tutto lo schermo (un po' ingrandito sugli schermi alti); le schermate normali stanno in una colonna
// centrale. Il telefono e l'interruttore admin «funzioni.pc_largo» spento tengono la colonna da 640 punti.
import 'package:affinity/main.dart' show AreaGioco;
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/pc_largo.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class _Larga extends StatelessWidget implements PaginaLargaPc {
  const _Larga();
  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand(key: ValueKey('larga')));
}

void main() {
  tearDown(() {
    PcLargo.perProva = null;
    AspettoRemoto.imposta();
  });

  Future<void> apri(WidgetTester t, Size schermo, {TargetPlatform piattaforma = TargetPlatform.windows}) async {
    t.view.physicalSize = schermo;
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      theme: temaAffinity.copyWith(platform: piattaforma),
      builder: (c, child) => AreaGioco(child: child!),
      home: const Scaffold(body: SizedBox.expand(key: ValueKey('prima'))),
    ));
    await t.pump();
  }

  Size misura(WidgetTester t, String chiave) => t.getSize(find.byKey(ValueKey(chiave)));

  testWidgets('PC 1920x1080: prima schermata larga e ingrandita, le altre in colonna, le pagine larghe larghe', (t) async {
    PcLargo.perProva = true;
    await apri(t, const Size(1920, 1080));
    expect(misura(t, 'prima'), const Size(1600, 900), reason: 'zoom 1,2 sugli schermi da 1080');
    expect(find.byType(SfondoPc), findsOneWidget);

    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold(body: SizedBox.expand(key: ValueKey('altra')))));
    await t.pumpAndSettle();
    expect(misura(t, 'altra').width, PcLargo.colonna);
    expect(LayoutPc.di(t.element(find.byKey(const ValueKey('altra')))), isFalse,
        reason: 'dentro la colonna le schermate non provano la loro versione larga');

    nav.push(MaterialPageRoute<void>(builder: (_) => const _Larga()));
    await t.pumpAndSettle();
    expect(misura(t, 'larga').width, 1600);
    expect(LayoutPc.di(t.element(find.byKey(const ValueKey('larga')))), isTrue);
  });

  testWidgets('PC 1366x768: niente zoom', (t) async {
    PcLargo.perProva = true;
    await apri(t, const Size(1366, 768));
    expect(misura(t, 'prima'), const Size(1366, 768));
  });

  testWidgets('Finestra stretta, telefono o interruttore spento: colonna da 640 di sempre', (t) async {
    PcLargo.perProva = true;
    await apri(t, const Size(900, 900));
    expect(misura(t, 'prima').width, 640);

    PcLargo.perProva = false;
    await apri(t, const Size(1920, 1080), piattaforma: TargetPlatform.iOS);
    expect(misura(t, 'prima'), const Size(640, 1080));
    expect(find.byType(SfondoPc), findsNothing);

    PcLargo.perProva = true;
    AspettoRemoto.imposta(regole: {'funzioni.pc_largo': false});
    await apri(t, const Size(1920, 1080));
    expect(misura(t, 'prima'), const Size(640, 1080));
  });

  testWidgets('Telefono girato: larga solo la prima schermata, le altre nella colonna da 640', (t) async {
    PcLargo.perProva = false;
    await apri(t, const Size(844, 390), piattaforma: TargetPlatform.iOS);
    expect(misura(t, 'prima'), const Size(844, 390));
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    for (final Widget pagina in const [Scaffold(body: SizedBox.expand(key: ValueKey('larga'))), _Larga()]) {
      nav.push(MaterialPageRoute<void>(builder: (_) => pagina));
      await t.pumpAndSettle();
      expect(misura(t, 'larga').width, 640);
      nav.pop();
      await t.pumpAndSettle();
    }
    AspettoRemoto.imposta(regole: {'funzioni.celestial': false});
    await apri(t, const Size(844, 390), piattaforma: TargetPlatform.iOS);
    expect(misura(t, 'prima').width, 640);
  });

  testWidgets('Allargando la finestra la schermata aperta resta la stessa (niente partita persa)', (t) async {
    PcLargo.perProva = true;
    await apri(t, const Size(900, 900));
    final nav = t.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute<void>(builder: (_) => const _Contatore()));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('piu')));
    await t.pump();
    t.view.physicalSize = const Size(1920, 1080);
    await t.pumpAndSettle();
    expect(find.text('1'), findsOneWidget, reason: 'lo stato della schermata non si perde attraversando la soglia');
  });
}

class _Contatore extends StatefulWidget {
  const _Contatore();
  @override
  State<_Contatore> createState() => _ContatoreState();
}

class _ContatoreState extends State<_Contatore> {
  int n = 0;
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: TextButton(
      key: const ValueKey('piu'), onPressed: () => setState(() => n++), child: Text('$n'))));
}
