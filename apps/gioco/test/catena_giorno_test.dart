import 'dart:convert';
import 'dart:io';

import 'package:affinity/schermate/minigiochi.dart';
import 'package:affinity/servizi/catena_giorno.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:affinity/servizi/modi.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'classica_indizi_test.dart' show preparaGioco;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  test('La data è quella di Roma in entrambi i fusi e ai cambi di ora', () {
    for (final (istante, giorno) in [
      ('2026-07-14T22:00:00Z', '2026-07-15'),
      ('2026-12-13T23:00:00Z', '2026-12-14'),
      ('2026-03-29T22:00:00Z', '2026-03-30'),
      ('2026-10-25T23:00:00Z', '2026-10-26'),
    ]) {
      final ora = DateTime.parse(istante);
      final sfida = CatenaGiorno.inizio(ora);
      expect(sfida.giorno, giorno);
      final prima =
          CatenaGiorno.inizio(ora.subtract(const Duration(milliseconds: 1)));
      expect(prima.partenza, isNot(sfida.partenza));
      expect(prima.giorno, isNot(giorno));
    }
    final ovest =
        CatenaGiorno.inizio(DateTime.parse('2026-12-13T17:15:00-06:00'));
    final est =
        CatenaGiorno.inizio(DateTime.parse('2026-12-14T08:15:00+09:00'));
    expect(ovest.toJson(), est.toJson());
  });

  testWidgets('Punti legati alla partenza anche dopo mezzanotte e ripristino',
      (t) async {
    final g = await preparaGioco(t);
    final m = Modi(g.progressi);
    final sfida = CatenaGiorno.inizio(DateTime.parse('2026-12-13T22:59:59Z'));
    final dopo = CatenaGiorno.inizio(DateTime.parse('2026-12-13T23:00:01Z'));
    g.progressi.modi['catena'] = {'giorno': sfida.giorno, 'punti': 150};
    expect(m.puntiCatena(sfida), 0);
    expect(await m.salvaCatena(sfida, 37), isTrue);
    expect(await m.salvaCatena(sfida, 11), isFalse);
    g.progressi.applica(g.progressi.toJson());
    expect(m.puntiCatena(sfida), 37);
    expect(m.puntiCatena(dopo), 0);
    expect(await m.salvaCatena(dopo, 12), isTrue);
    expect(m.puntiCatena(dopo), 12);
    expect(g.progressi.modi['catena']['punti'], 150);
  });

  testWidgets('La classifica richiede data e ID, una sola volta per partita',
      (t) async {
    final richieste = <Map<String, dynamic>>[];
    final g =
        await apriVista(t, 'it', (g) => SchermataCatena(gioco: g), (req) async {
      if (req.url.path != '/api/acc/catena-amici')
        return http.Response('{}', 503);
      final dati = jsonDecode(req.body) as Map<String, dynamic>;
      richieste.add(dati);
      return http.Response(
          jsonEncode({
            ...dati,
            'amici': [
              {'nick': 'lina', 'record': 31}
            ]
          }),
          200);
    }, registrato: true);
    final sfida = CatenaGiorno.inizio(DateTime.now());
    expect(find.text(sfida.parola(g.catalogo, g.sasd)!), findsOneWidget);
    await t.pump(const Duration(seconds: 60));
    await t.pump();
    await t.pump();
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    await t.pump();
    expect(sfida.corrisponde(richieste.single), isTrue);
    expect(find.text('@lina'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('I legami che scriverebbe una persona valgono in ogni verso',
      (t) async {
    final g = await preparaGioco(t);
    for (final (a, b) in [
      ('limone', 'giallo'), ('limone', 'frutta'), ('fiume', 'ponte'),
      ('candela', 'fuoco'), ('pioggia', 'ombrello'), ('mare', 'sale'),
      ('sale', 'pepe'), ('gatto', 'topo'), ('neve', 'inverno'),
      ('elefante', 'proboscide'),
    ]) {
      expect(legameLibero(g, a, b), greaterThanOrEqualTo(25), reason: '$a-$b');
      expect(legameLibero(g, b, a), legameLibero(g, a, b), reason: '$b-$a');
    }
    for (final (a, b) in [('chitarra', 'lattuga'), ('treno', 'yogurt')]) {
      expect(legameLibero(g, a, b) ?? 0, lessThan(25), reason: '$a-$b');
    }
    expect(legameLibero(g, 'limone', 'xqzw'), isNull);
    // Il plurale non è un anello nuovo.
    expect(g.sasd.valuta(g.perParola('limone'), 'limoni').esatta, isTrue);
  });

  testWidgets(
      'Rotazione giocabile offline in sei lingue, anche se il catalogo cambia',
      (t) async {
    final g = await preparaGioco(t, server: MockClient((req) async {
      final path = req.url.path;
      if (path.startsWith('/api/motore/')) {
        return http.Response.bytes(
            await File('../../data/${path.substring(5)}').readAsBytes(), 200);
      }
      return http.Response('{}', 404);
    }));
    final ids = CatenaGiorno.partenze;
    expect(ids.toSet(), hasLength(ids.length));
    for (final l in ['it', 'en', 'fr', 'es', 'pt', 'de']) {
      await t.runAsync(() async {
        await Lingua.scegli(l);
        await g.usaMotoreLingua(l);
      });
      expect(g.linguaMotore, l);
      expect(g.catalogo.lingua, l);
      final parole = {
        for (final e in g.catalogo.liberi)
          if (!e.parola.contains(' ') && g.sasd.conosce(e.parola)) e.parola
      };
      // L'ordine del catalogo cambia, la rotazione resta identica.
      g.catalogo.base.sort((a, b) => b.parola.compareTo(a.parola));
      for (final (i, id) in ids.indexed) {
        final sfida = CatenaGiorno.inizio(DateTime.utc(2026, 1, 1 + i));
        expect(sfida.partenza, id);
        final prima = sfida.parola(g.catalogo, g.sasd)!;
        expect(parole, contains(prima), reason: '$l · $id');
        final enigma = g.perParola(prima);
        expect(enigma.id, id);
        final vicine = parole
            .where((w) =>
                w != prima && (g.sasd.valuta(enigma, w).percentuale ?? 0) >= 25)
            .take(3);
        expect(vicine, hasLength(3), reason: '$l · $prima');
      }
    }
    await t.runAsync(() => Lingua.scegli('it'));
  }, timeout: const Timeout(Duration(minutes: 3)));
}
