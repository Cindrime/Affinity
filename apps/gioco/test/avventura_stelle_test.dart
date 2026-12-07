import 'dart:io';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/fine.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Percorsi extends Fake with MockPlatformInterfaceMixin implements PathProviderPlatform {
  final String path;
  _Percorsi(this.path);
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getTemporaryPath() async => path;
}

/// Dubbio del giro di prova: nel riepilogo del premio le stelle dell'Avventura erano quelle della
/// Classica (contano anche i tentativi), mentre la mappa conta solo gli indizi.
void main() {
  testWidgets('il riepilogo mostra le stelle dell\'Avventura, come la mappa', (tester) async {
    final dir = Directory.systemTemp.createTempSync('avventura-stelle');
    addTearDown(() => dir.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Percorsi(dir.path);
    SharedPreferences.setMockInitialValues({});
    final g = (await tester.runAsync(Gioco.carica))!;
    final e = g.catalogo.base.first;
    final p = Partita(e, g.sasd);
    for (final altra in g.catalogo.base.skip(1).map((x) => x.parola).where((w) => w != e.parola).take(6)) {
      p.prova(altra);
    }
    p.prova(e.parola);
    expect(p.risolta, isTrue);
    // con un solo indizio l'Avventura dà 3 stelle; la regola della partita ne dà meno (7 tentativi)
    expect(stelleDa(p), 3);
    expect(p.stelle, lessThan(3));

    await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: Builder(
      builder: (context) => TextButton(
        onPressed: () => mostraFineGioco(context, p, g, const Ricompensa(), stelle: stelleDa(p), regolaStelle: regolaStelleAvventura),
        child: const Text('Apri')),
    )));
    await tester.tap(find.text('Apri'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.byIcon(Icons.star_rounded), findsNWidgets(3));
    expect(find.byIcon(Icons.star_outline_rounded), findsNothing);
    await tester.ensureVisible(find.text('Come è calcolato il premio'));
    await tester.tap(find.text('Come è calcolato il premio'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.textContaining('3/3 stelle'), findsOneWidget);
    expect(find.text(regolaStelleAvventura), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(minutes: 2));
  });
}
