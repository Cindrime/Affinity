// Prova fissa di accessibilità (nono giro, dicembre 2026): nelle schermate principali ogni tasto è
// alto e largo almeno 44 punti (misura minima Apple) e ha un nome che VoiceOver può leggere.
// Le schermate con la tastiera del gioco non ci sono: le lettere sono larghe come quelle dell'iPhone.
import 'dart:io';

import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/bacheca.dart';
import 'package:affinity/schermate/categorie.dart';
import 'package:affinity/schermate/competizioni_hub.dart';
import 'package:affinity/schermate/home.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/schermate/lega.dart';
import 'package:affinity/schermate/mappa.dart';
import 'package:affinity/schermate/modalita.dart';
import 'package:affinity/schermate/modalita_hub.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/schermate/party.dart';
import 'package:affinity/schermate/party_hub.dart';
import 'package:affinity/schermate/posta.dart';
import 'package:affinity/schermate/profilo.dart';
import 'package:affinity/schermate/ruota.dart';
import 'package:affinity/schermate/stagione.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

void main() {
  setUpAll(() async {
    for (final (famiglia, file) in [('AffinitySans', 'DMSans'), ('AffinitySerif', 'CormorantGaramond')]) {
      await (FontLoader(famiglia)..addFont(rootBundle.load('assets/caratteri/$file.ttf'))).load();
    }
  });
  final schermate = <String, Widget Function(Gioco)>{
    'Home': (g) => SchermataHome(gioco: g),
    'Modalità': (g) => SchermataModalita(gioco: g),
    'Altre modalità': (g) => SchermataAltreModalita(gioco: g),
    'Impostazioni': (g) => SchermataImpostazioni(gioco: g),
    'Profilo': (g) => SchermataProfilo(gioco: g),
    'Negozio': (g) => SchermataNegozio(gioco: g),
    'Vetrina': (g) => SchermataBacheca(gioco: g),
    'Party': (g) => SchermataParty(gioco: g),
    'Party hub': (g) => SchermataPartyHub(gioco: g),
    'Storico': (g) => SchermataStorico(gioco: g),
    'Categorie': (g) => SchermataCategorie(gioco: g),
    'Stagione': (g) => SchermataStagione(gioco: g),
    'Posta': (g) => SchermataPosta(gioco: g),
    'Mappa': (g) => SchermataMappa(gioco: g),
    'Ruota': (g) => SchermataRuota(gioco: g),
    'Lega': (g) => SchermataLega(gioco: g),
    'Competizioni': (g) => SchermataCompetizioni(gioco: g),
    'Amici': (g) => SchermataAmici(gioco: g),
  };
  for (final voce in schermate.entries) {
    testWidgets('${voce.key}: tasti da 44 punti con un nome', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final dati = Directory.systemTemp.createTempSync('accessibilita');
      addTearDown(() => dati.deleteSync(recursive: true));
      PathProviderPlatform.instance = _Percorsi(dati.path);
      SharedPreferences.setMockInitialValues({'affinity-percorso-ospite-solo': 10, 'affinity-percorso-ospite-vittorie': 10});
      final g = (await tester.runAsync(Gioco.carica))!;
      final semantica = tester.ensureSemantics();
      await tester.pumpWidget(MaterialApp(theme: temaAffinity, home: voce.value(g)));
      await tester.pump(const Duration(milliseconds: 600));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump(const Duration(seconds: 1));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      semantica.dispose();
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 5));
    });
  }
}
