import 'dart:async';
import 'dart:convert';

import 'package:affinity/schermate/partita.dart';
import 'package:affinity/schermate/stanze.dart';
import 'package:affinity/schermate/tempo_stanza.dart';
import 'package:affinity/widget/modalita/campo_parola.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:motore_gioco/motore_gioco.dart';

import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'varianti_stanza_test.dart' show stato, chiudi, scrivi;

http.Response _vista(Map s) =>
    http.Response(jsonEncode({'ok': true, 'stanza': s}), 200);

void main() {
  testWidgets(
      'Un solo conto per fase, sospeso in background e corretto dal server',
      (t) async {
    final transizione = t.binding.handleAppLifecycleStateChanged;
    transizione(AppLifecycleState.resumed);
    final tempo = TempoStanza();
    addTearDown(() {
      tempo.dispose();
      transizione(AppLifecycleState.resumed);
    });
    final s = stato('bluff')..['attesa'] = 3;
    tempo.allinea(s);
    await t.pump(const Duration(seconds: 2));
    expect(tempo.value, 1);
    s['attesa'] = 0;
    tempo.allinea(s);
    expect(tempo.value, 22);
    await t.pump(const Duration(seconds: 1));
    expect(tempo.value, 21);
    transizione(AppLifecycleState.inactive);
    await t.pump(const Duration(seconds: 20));
    expect(tempo.value, 21);
    transizione(AppLifecycleState.resumed);
    s['bluff']['secondi'] = 2;
    tempo.allinea(s);
    await t.pump(const Duration(seconds: 3));
    expect(tempo.value, 0);
    expect(s['bluff']['fase'], 'scelta');
    s['bluff']['fase'] = 'finale';
    tempo.allinea(s);
    expect(tempo.value, 112);
    s['finito'] = true;
    tempo.allinea(s);
    expect(tempo.value, 0);
  });

  for (final variante in ['intesa', 'bluff']) {
    testWidgets('$variante · invio lento, riconnessione e cambio di enigma',
        (t) async {
      final s = stato(variante);
      if (variante == 'bluff') {
        s['bluff'] = {'fase': 'finale', 'scelta': 'indizio', 'dichiarati': []};
      }
      final attesa = Completer<http.Response>();
      var invii = 0;
      var letture = 0;
      await apriVista(t, 'it', (g) {
        s['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-stato')) {
          letture++;
          if (letture == 1) return http.Response('{}', 503);
        }
        if (r.url.path.endsWith('/stanza-mossa')) {
          invii++;
          return attesa.future;
        }
        return _vista(s);
      }, registrato: true);
      String bozza() => t.widget<CampoParola>(find.byType(CampoParola)).parola;
      await scrivi(t, 'mare');
      expect(find.text('Invio in corso…'), findsOneWidget);
      expect(bozza(), 'mare');
      expect(invii, 1);
      await t.pump(const Duration(seconds: 1));
      expect(letture, 0);
      expect(find.text(' 110 s'), findsOneWidget);
      attesa.complete(http.Response('{}', 503));
      await t.pump();
      await t.pump();
      expect(find.text('Invio in corso…'), findsNothing);
      expect(bozza(), 'mare');
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(bozza(), 'mare');
      expect(invii, 1);
      t.widget<Tastiera>(find.byType(Tastiera)).onLettera('a');
      if (variante == 'intesa') s['intesa']['tentativi'] = ['mare'];
      s['resta'] = 87;
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(bozza(), 'marea');
      expect(invii, 1);
      expect(find.text(' 87 s'), findsOneWidget);
      s['round'] = 1;
      await t.pump(const Duration(seconds: 2));
      await t.pump();
      expect(bozza(), isEmpty);
      await chiudi(t);
    });
  }

  for (final modo in ['2v2', 'battaglia']) {
    testWidgets('$modo · orologio e traccia seguono lo stesso campione',
        (t) async {
      final s = stato('intesa')
        ..remove('intesa')
        ..remove('variante')
        ..['modo'] = modo
        ..['resta'] = 10;
      var letture = 0;
      var invii = 0;
      final lento = Completer<http.Response>();
      final attesa = Completer<http.Response>();
      final g = await apriVista(t, 'it', (g) {
        s['enigma'] = g.catalogo.liberi.first.id;
        return SchermataStanze(gioco: g, codiceIniziale: '12345');
      }, (r) async {
        if (r.url.path.endsWith('/stanza-stato')) letture++;
        if (r.url.path.endsWith('/stanza-mossa')) {
          invii++;
          return invii == 1 ? lento.future : attesa.future;
        }
        return _vista(s);
      }, registrato: true);
      t.view.physicalSize = const Size(430, 932);
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
      expect(find.text('0:09'), findsOneWidget);
      expect(
          find.bySemanticsLabel(RegExp('Tempo rimasto: 9 s')), findsOneWidget);
      expect(letture, 1);
      s['resta'] = 16;
      await t.pump(const Duration(seconds: 1));
      await t.pump();
      expect(find.text('0:16'), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Tempo rimasto:')), findsNothing);
      final pagina = t.widget<SchermataPartita>(find.byType(SchermataPartita));
      final parziale = Partita(pagina.enigma, g.sasd);
      pagina.onMossa!(parziale);
      await t.pump();
      expect(find.text('Invio in corso…'), findsOneWidget);
      final p = Partita(pagina.enigma, g.sasd)..prova(pagina.enigma.parola);
      pagina.onMossa!(p);
      pagina.onMossa!(p);
      await t.pump();
      expect(invii, 2);
      expect(find.text('Una mossa è in attesa di conferma.'), findsOneWidget);
      lento.complete(http.Response('{}', 503));
      await t.pump();
      expect(find.text('Una mossa è in attesa di conferma.'), findsOneWidget);
      attesa.complete(_vista(s));
      await t.pump();
      await t.pump();
      expect(find.text('Una mossa è in attesa di conferma.'), findsNothing);
      pagina.onMossa!(p);
      await t.pump();
      expect(invii, 2);
      await chiudi(t);
    });
  }

  testWidgets('2v2 · scadenza senza rete, nessuna resa o vittoria locale',
      (t) async {
    final s = stato('intesa')
      ..remove('intesa')
      ..remove('variante')
      ..['resta'] = 2;
    var letture = 0;
    var mosse = 0;
    await apriVista(t, 'it', (g) {
      s['enigma'] = g.catalogo.liberi.first.id;
      return SchermataStanze(gioco: g, codiceIniziale: '12345');
    }, (r) async {
      if (r.url.path.endsWith('/stanza-stato') && ++letture > 1)
        return http.Response('{}', 503);
      if (r.url.path.endsWith('/stanza-mossa')) mosse++;
      return _vista(s);
    }, registrato: true);
    t.view.physicalSize = const Size(430, 932);
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.text('0:01'), findsOneWidget);
    await t.pump(const Duration(seconds: 1));
    await t.pump();
    expect(find.text('In attesa…'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(SchermataPartita), findsNothing);
    expect(find.byType(SchermataStanze), findsOneWidget);
    expect(mosse, 0);
    await chiudi(t);
  });

  testWidgets(
      'Bluff a zero conserva la bozza finché il server corregge la scadenza',
      (t) async {
    final s = stato('bluff')..['resta'] = 2;
    s['bluff'] = {'fase': 'finale', 'scelta': 'indizio', 'dichiarati': []};
    var letture = 0;
    final mosse = <Map>[];
    await apriVista(t, 'it', (g) {
      s['enigma'] = g.catalogo.liberi.first.id;
      return SchermataStanze(gioco: g, codiceIniziale: '12345');
    }, (r) async {
      if (r.url.path.endsWith('/stanza-stato') && ++letture == 1)
        return http.Response('{}', 503);
      if (r.url.path.endsWith('/stanza-mossa')) {
        mosse.add(jsonDecode(r.body));
        s['bluff']['finito'] = true;
      }
      return _vista(s);
    }, registrato: true);
    await t.pump(const Duration(seconds: 1));
    await scrivi(t, 'mare');
    expect(mosse, isEmpty);
    expect(t.widget<CampoParola>(find.byType(CampoParola)).parola, 'mare');
    s['resta'] = 6;
    await t.pump(const Duration(seconds: 2));
    await t.pump();
    expect(find.text(' 6 s'), findsOneWidget);
    expect(t.widget<CampoParola>(find.byType(CampoParola)).parola, 'mare');
    t.widget<Tastiera>(find.byType(Tastiera)).onInvio();
    await t.pump();
    expect(mosse, hasLength(1));
    expect(mosse.single['parola'], 'mare');
    expect(mosse.single['azione'], 'finale');
    await chiudi(t);
  });
}
