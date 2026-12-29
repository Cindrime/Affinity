import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:affinity/schermate/impostazioni.dart';
import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/mira_personale.dart';
import 'package:affinity/servizi/sessione_audio.dart';
import 'package:affinity/widget/mira_fine.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'ripasso_modalita_hub_test.dart' show apriVista;

class _Lettore extends Fake implements AudioPlayer {
  final preparazione = Completer<void>();
  final fine = StreamController<void>.broadcast();
  int avvii = 0, chiusure = 0;

  @override
  Stream<void> get onPlayerComplete => fine.stream;
  @override
  Future<void> setVolume(double volume) async {}
  @override
  Future<void> setSource(Source source) => preparazione.future;
  @override
  Future<void> resume() async {
    avvii++;
  }

  @override
  Future<void> dispose() async {
    chiusure++;
    await fine.close();
  }
}

Future<void> evento(WidgetTester t, String nome, [bool? valore]) async {
  const canale = SessioneAudio.canale;
  await t.binding.defaultBinaryMessenger.handlePlatformMessage(canale.name,
      canale.codec.encodeMethodCall(MethodCall(nome, valore)), null);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
      'Interruzione e blocco, iOS concede il rientro solo in primo piano',
      (t) async {
    final s = SessioneAudio()..osservaIOS();
    addTearDown(s.dispose);
    expect(s.disponibile, isTrue);
    await evento(t, 'iniziata');
    expect(s.disponibile, isFalse);
    s.primoPiano(false);
    await evento(t, 'terminata', true);
    expect(s.disponibile, isFalse);
    s.primoPiano(true);
    expect(s.disponibile, isTrue);
    // Ordine inverso. Flutter vede il ritorno prima del via libera iOS.
    await evento(t, 'iniziata');
    s.primoPiano(false);
    s.primoPiano(true);
    expect(s.disponibile, isFalse);
    await evento(t, 'terminata', true);
    expect(s.disponibile, isTrue);
    await evento(t, 'iniziata');
    await evento(t, 'terminata', false);
    expect(s.disponibile, isFalse);
    expect(s.ripresaManuale, isTrue);
    s.riprendi();
    expect(s.disponibile, isTrue);
    s.primoPiano(false);
    expect(s.disponibile, isFalse);
    s.primoPiano(true);
    expect(s.disponibile, isTrue);
  });

  testWidgets(
      'Niente audio sull’altoparlante se le cuffie si scollegano durante la chiamata',
      (t) async {
    final s = SessioneAudio()..osservaIOS();
    addTearDown(s.dispose);
    await evento(t, 'iniziata');
    s.primoPiano(false);
    await evento(t, 'scollegata');
    await evento(t, 'terminata', true);
    s.riprendi();
    s.primoPiano(true);
    expect(s.disponibile, isFalse);
    expect(s.ripresaManuale, isTrue);
    s.riprendi();
    expect(s.disponibile, isTrue);
    // Nessun evento di fine da iOS. Serve un'azione esplicita al ritorno.
    await evento(t, 'iniziata');
    s.primoPiano(false);
    s.primoPiano(true);
    expect(s.ripresaManuale, isTrue);
  });

  testWidgets(
      'Un rientro vecchio non copre la battuta nuova. Sospensione senza timer',
      (t) async {
    var chiamate = 0;
    final d = DissolvenzaVoce(() => chiamate++);
    final prima = Object(), seconda = Object();
    d.inizia(prima, sfuma: true);
    await t.pump(const Duration(milliseconds: 75));
    expect(d.livello, inExclusiveRange(.24, 1));
    await t.pump(const Duration(milliseconds: 50));
    expect(d.livello, .24);
    d.termina(prima, sfuma: true);
    await t.pump(const Duration(milliseconds: 175));
    expect(d.livello, closeTo(.62, .001));
    d.inizia(seconda, sfuma: true);
    d.termina(prima, sfuma: true);
    await t.pump(const Duration(milliseconds: 500));
    expect(d.livello, .24);
    d.termina(seconda, sfuma: true);
    await t.pump(const Duration(milliseconds: 350));
    expect(d.livello, 1);
    d.inizia(prima, sfuma: true);
    d.annulla();
    final alBlocco = chiamate;
    await t.pump(const Duration(seconds: 8));
    expect(chiamate, alBlocco);
    expect(d.livello, 1);
  });

  testWidgets(
      'Aggiornamento in silenzioso e voce indipendente anche al riavvio',
      (t) async {
    SharedPreferences.setMockInitialValues({'affinity-suoni': false});
    final p = await SharedPreferences.getInstance();
    Effetti.carica(p);
    expect(Effetti.voceMira, isFalse);
    await Effetti.imposta(voceMira: true);
    Effetti.carica(p);
    expect(Effetti.voceMira, isTrue);
    expect(Effetti.suoni, isFalse);
    Lingua.codice.value = 'it';
    await t.pumpWidget(const MaterialApp(
        home: Material(child: MiraFine(BattutaMira.indizio))));
    expect(find.byTooltip('Ascolta Mira'), findsOneWidget);
    await Effetti.imposta(voceMira: false);
    await Effetti.imposta(suoni: true);
    Effetti.carica(p);
    expect(Effetti.voceMira, isFalse);
    expect(Effetti.suoni, isTrue);
    await t.pumpWidget(
        MaterialApp(home: Material(child: MiraFine(BattutaMira.ritorno))));
    expect(find.byTooltip('Ascolta Mira'), findsNothing);
    expect(find.textContaining('Mira · '), findsOneWidget);
  });

  testWidgets(
      'Un audio tardivo non riparte dopo il blocco, la disconnessione o l’uscita',
      (t) async {
    SharedPreferences.setMockInitialValues({});
    Effetti.carica(await SharedPreferences.getInstance());
    Effetti.sessione.osservaIOS();
    Lingua.codice.value = 'it';
    final lettori = <_Lettore>[];
    _Lettore crea() {
      final lettore = _Lettore();
      lettori.add(lettore);
      return lettore;
    }

    await t.pumpWidget(MaterialApp(
        home:
            Material(child: MiraFine(BattutaMira.indizio, creaLettore: crea))));
    final ascolta = find.byTooltip('Ascolta Mira');
    await t.tap(ascolta);
    await t.pump();
    expect(find.byTooltip('Ferma la voce'), findsOneWidget);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    lettori.first.preparazione.complete();
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(lettori.first.chiusure, 1);
    expect(lettori.first.avvii, 0);
    await t.tap(ascolta);
    await t.pump();
    lettori.last.preparazione.complete();
    await t.pump();
    expect(lettori.last.avvii, 1);
    await evento(t, 'scollegata');
    await t.pump();
    expect(lettori.last.chiusure, 1);
    expect(ascolta, findsOneWidget);
    Effetti.sessione.riprendi();
    await t.tap(ascolta);
    await t.pump();
    await t.pumpWidget(const SizedBox());
    lettori.last.preparazione.complete();
    await t.pump();
    expect(lettori.last.chiusure, 1);
    expect(lettori.last.avvii, 0);
    expect(t.takeException(), isNull);
  });

  testWidgets(
      'Voce nel pannello e ripresa volontaria dopo la perdita delle cuffie',
      (t) async {
    await apriVista(t, 'it', (g) {
      Effetti.carica(g.prefs);
      return SchermataImpostazioni(gioco: g);
    }, (req) async => http.Response('{}', 200));
    final p = await SharedPreferences.getInstance();
    Effetti.sessione.osservaIOS();
    await evento(t, 'scollegata');
    await t.pumpAndSettle();
    final lista = find
        .descendant(
            of: find.byType(ListView).first, matching: find.byType(Scrollable))
        .first;
    final azione = find.text('Riattiva audio');
    await t.scrollUntilVisible(azione, 160, scrollable: lista);
    await t.pumpAndSettle();
    expect(Effetti.sessione.disponibile, isFalse);
    await t.tap(azione);
    await t.pumpAndSettle();
    expect(Effetti.sessione.disponibile, isTrue);
    expect(azione, findsNothing);
    final voce = find.text('Voce di Mira');
    await t.scrollUntilVisible(voce, 120, scrollable: lista);
    await t.pumpAndSettle();
    final prima = Effetti.voceMira;
    await t.tap(voce);
    await t.pumpAndSettle();
    expect(Effetti.voceMira, !prima);
    expect(p.getBool('affinity-voce-mira'), !prima);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
