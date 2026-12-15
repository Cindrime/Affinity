// Solo debug. Con flutter test --no-pub --start-paused test/anteprima_feste_test.dart
// si può ispezionare ciascuna Home fermandosi nel ciclo dopo pump.
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/tema_festa.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart' show MaterialApp;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'classica_indizi_test.dart' show preparaGioco;

List<TemaFesta> calendario() {
  final js = File('../../eco/temi_feste.js').readAsStringSync();
  final blocchi = js.split('export const FESTE = [').last.split('];').first.split(RegExp(r'\bid:\s*"')).skip(1);
  return blocchi.map((blocco) {
    String campo(String chiave) => RegExp('$chiave:\\s*"([^"]+)"').firstMatch(blocco)!.group(1)!;
    Color colore(String chiave) => Color(0xff000000 | int.parse(campo(chiave).substring(1), radix: 16));
    return TemaFesta.diProva(id: blocco.split('"').first, nome: campo('nome'),
      effetto: campo('tipo'), luce: colore('luce'), accento: colore('accento'),
      colorePartic: colore('colore'));
  }).toList();
}

/// Il selettore sta fuori dalla Home per lasciare libera l'intera area del telefono.
class AnteprimaFeste extends StatefulWidget {
  final Gioco gioco;
  final List<TemaFesta> feste;
  const AnteprimaFeste(this.gioco, this.feste, {super.key});

  @override
  State<AnteprimaFeste> createState() => _AnteprimaFesteState();
}

class _AnteprimaFesteState extends State<AnteprimaFeste> {
  final precedente = TemaFesta.prova;
  int indice = 0;

  @override
  void initState() {
    super.initState();
    TemaFesta.prova = widget.feste.first;
  }

  @override
  void dispose() {
    TemaFesta.prova = precedente;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: kInchiostro,
    child: Column(children: [
      Expanded(child: MediaQuery(
        data: MediaQuery.of(context).copyWith(size: const Size(320, 568), textScaler: TextScaler.linear(1.3)),
        child: IgnorePointer(child: SchermataHome(key: ValueKey(indice), gioco: widget.gioco)),
      )),
      GestureDetector(
        key: const ValueKey('festa'),
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() {
          indice = (indice + 1) % widget.feste.length;
          TemaFesta.prova = widget.feste[indice];
        }),
        child: SizedBox(height: 60, width: double.infinity, child: Center(
          child: Text('${indice + 1}/${widget.feste.length}  ${widget.feste[indice].nome}  →',
            textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: kTesto)),
        )),
      ),
    ]),
  );
}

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
  testWidgets('Home 320 × 568 al 130% con tutte le feste', (t) async {
    t.view.physicalSize = const Size(320, 628);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t, server: MockClient((_) async => http.Response('{}', 200)));
    final feste = calendario();
    expect(feste.length, greaterThanOrEqualTo(7));
    final prima = TemaFesta.prova;
    await t.pumpWidget(MaterialApp(theme: temaAffinity, home: AnteprimaFeste(g, feste)));
    for (final festa in feste) {
      await t.pump();
      await t.pump(const Duration(milliseconds: 600));
      expect(TemaFesta.attivo, same(festa));
      expect(t.getSize(find.byType(SchermataHome)), const Size(320, 568));
      for (final posto in ['scena_osservatorio', 'medaglione_competizioni', 'medaglione_solo', 'medaglione_party']) {
        expect(File(festa.immagine(posto)!).existsSync(), isTrue, reason: '${festa.id} $posto');
      }
      expect(t.takeException(), isNull, reason: festa.nome);
      await t.tap(find.byKey(const ValueKey('festa')));
    }
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
    expect(TemaFesta.prova, same(prima));
  });
}
