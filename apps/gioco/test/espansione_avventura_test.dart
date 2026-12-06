import 'dart:io';
import 'package:affinity/schermate/espansioni.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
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

Map<String, dynamic> _pacchetto({bool possiede = false}) {
  final tappe = [for (var i = 1; i <= 5; i++) {'enigma': 'aehtra-90$i', 'titolo': 'Tappa $i', 'prima': 'Prima $i', 'dopo': 'Dopo $i'}];
  final parole = ['telescopio', 'stella', 'cupola', 'lente', 'cometa'];
  return {
    'racconto': {'prologo': 'Un osservatorio dimenticato…', 'scena': 'osservatorio', 'premio': 'Lente d’ottone',
      'capitoli': [{'titolo': 'Capitolo 1', 'tappe': 5}]},
    'demo': {'id': 'aehtra-901', 'parola': 'telescopio', 'indizi': ['a', 'b', 'c', 'd', 'e'], 'forme': [],
      'difficolta': 'normal', 'definizione': 'e', 'prima': 'Prima 1', 'dopo': 'Dopo 1'},
    'id': 'esp-9', 'taglia': 'piccolo', 'titolo': 'L’osservatorio perduto', 'tema': 'astronomia', 'descrizione': 'Prova',
    'prezzoMonete': 150, 'stato': 'pronto', 'numeroEnigmi': 5, 'versione': 1, 'categorie': {'astronomia': 5}, 'difficolta': {'normal': 5},
    'possiede': possiede,
    'enigmi': possiede ? [for (var i = 0; i < 5; i++) {'id': 'aehtra-90${i + 1}', 'parola': parole[i], 'indizi': ['a', 'b', 'c', 'd', 'e'], 'difficolta': 'normal'}] : [],
    if (possiede) 'avventura': {'versione': 1, 'scena': 'osservatorio', 'prologo': 'Un osservatorio dimenticato…', 'epilogo': 'Fine',
      'premio': 'Lente d’ottone', 'tappe': tappe,
      'capitoli': [{'titolo': 'Capitolo 1', 'introduzione': '', 'conclusione': '', 'tappe': [for (final t in tappe) t['enigma']]}]},
    if (possiede) 'progresso': {'esplorate': [], 'risolte': [], 'premio': false},
  };
}

/// Regressione build 615: con un «Ingresso in partita» scelto, la prima tappa gratuita
/// dell'Osservatorio perduto (e ogni partita) diventava una schermata bianca.
void main() {
  for (final possiede in [false, true]) {
    testWidgets('espansione a storia con ingresso cosmetico: si apre e si gioca (possiede=$possiede)', (tester) async {
      tester.view.physicalSize = const Size(1290, 2796);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      PathProviderPlatform.instance = _Percorsi(Directory.systemTemp.createTempSync('gioco').path);
      SharedPreferences.setMockInitialValues({});
      late Gioco g;
      await tester.runAsync(() async => g = await Gioco.carica());
      g.account.token = 'prova';
      g.progressi.cosmetiche['ingressi'] = 'entry1';
      await tester.runAsync(() => g.prefs.setInt('affinity-percorso-${g.account.codice}-solo', 99));
      final errori = <FlutterErrorDetails>[];
      final prima = FlutterError.onError;
      FlutterError.onError = (e) { if (!e.exceptionAsString().contains('overflowed')) errori.add(e); };
      await tester.pumpWidget(MaterialApp(home: Scaffold(body: SingleChildScrollView(
          child: EspansioniNegozio(gioco: g, catalogoProva: [_pacchetto(possiede: possiede)])))));
      await tester.pump();
      await tester.tap(find.text('L’osservatorio perduto'));
      for (var i = 0; i < 6; i++) { await tester.pump(const Duration(milliseconds: 300)); }
      if (!possiede) {
        await tester.tap(find.text('Gioca la prima tappa gratuita'));
      } else {
        await tester.tap(find.text('1. Tappa 1'));
        for (var i = 0; i < 4; i++) { await tester.pump(const Duration(milliseconds: 300)); }
        await tester.tap(find.text('Continua'));
      }
      for (var i = 0; i < 8; i++) { await tester.pump(const Duration(milliseconds: 300)); }
      Future<void> testi(String fase) async {
        for (var i = 0; i < 10; i++) { await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200))); await tester.pump(const Duration(milliseconds: 400)); }
      }
      for (final l in 'telescopio'.split('')) { await tester.tap(find.text(l).last); await tester.pump(); }
      await tester.tap(find.text('Invia').last);
      await testi('dopo invio');
      for (final b in ['Continua', 'Continua', 'Torna a Storie']) {
        if (find.text(b).evaluate().isEmpty) continue;
        await tester.tap(find.text(b).last);
        await testi('dopo $b');
      }
      FlutterError.onError = prima;
      for (final e in errori) { debugPrint('ERRORE: ${e.exceptionAsString()}\n${e.stack.toString().split('\n').take(12).join('\n')}'); }
      final eccezione = tester.takeException();
      expect(errori, isEmpty);
      expect(eccezione, isNull);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
