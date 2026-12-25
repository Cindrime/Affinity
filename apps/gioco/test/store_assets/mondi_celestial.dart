import 'dart:convert';
import 'dart:io';

import 'package:affinity/schermate/altre_modalita.dart';
import 'package:affinity/schermate/avventura.dart';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/account.dart';
import 'package:affinity/servizi/copertine_casi.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/indirizzo_server.dart';
import 'package:affinity/widget/carta_daily.dart';
import 'package:affinity/widget/copertina_caso.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Solo la vetrina Detective usa questo client. Titoli, ordine degli episodi
/// e copertine provengono dal catalogo del Corvo. La scelta settimanale e gli
/// ID sono locali, senza leggere il caso effettivamente attivo sul server.
class _Biblioteca extends Fake implements Gioco {
  final Gioco gioco;
  final String lingua;
  _Biblioteca(this.gioco, this.lingua);

  @override
  Account get account => gioco.account;
  @override
  SharedPreferences get prefs => gioco.prefs;
  @override
  late final ServerGioco server = ServerGioco(
    base: 'https://store.invalid',
    client: MockClient(_risposta),
  );

  late final saga = jsonDecode(
    File('../../eco/saghe/eredita-del-corvo.json').readAsStringSync(),
  ) as Map<String, dynamic>;
  late final casi = [
    for (final ep in saga['episodi'] as List)
      {
        ...ep['lingue'][lingua] as Map<String, dynamic>,
        'lingua': lingua,
        'id': 'caso-${ep['episodio']}',
        'saga': {
          ...ep['lingue'][lingua]['saga'] as Map<String, dynamic>,
          'id': saga['id'],
          'episodio': ep['episodio'],
        },
      },
  ];

  Future<http.Response> _risposta(http.Request req) async {
    http.Response json(Map dati) =>
        http.Response.bytes(utf8.encode(jsonEncode(dati)), 200);
    final path = req.url.path;
    if (path == '/api/casi') return json({'casi': casi});
    if (path == '/api/caso-settimana') {
      return json({
        'caso': {
          'id': casi.first['id'],
          'titoli': {lingua == 'pt' ? 'pt-BR' : lingua: casi.first['titolo']},
        },
      });
    }
    final ep = RegExp(r'^/api/casi/img/caso-([1-5])/copertina$')
        .firstMatch(path)
        ?.group(1);
    if (ep != null) {
      final file =
          File('../../contenuti/grafica/detective/corvo_ep$ep/copertina.jpg');
      return http.Response.bytes(file.readAsBytesSync(), 200);
    }
    return http.Response('{}', 404);
  }
}

Future<void> mondiStore(
  WidgetTester tester,
  Gioco g,
  String lingua,
  Future<void> Function(Widget) mostra,
  Future<void> Function(String) foto,
) async {
  final biblioteca = _Biblioteca(g, lingua);
  await tester.runAsync(() async {
    final catalogo = await CopertineCasi.elenco(biblioteca, forza: true);
    expect(catalogo, hasLength(5));
    for (final caso in catalogo!) {
      final bytes = await CopertineCasi.carica(
          biblioteca, caso['id'] as String, 'copertina');
      expect(bytes, isNotNull);
    }
  });
  // Il lettore ha concluso i primi quattro episodi. Il quinto è appena
  // sbloccato e il primo si può riprendere come caso della settimana.
  final letti = [
    for (final caso in biblioteca.casi.take(4)) caso['id'] as String
  ];
  await g.prefs.setStringList('detective_casi_giocati', letti);
  await g.prefs.setStringList('detective_casi_conclusi', letti);
  await mostra(SchermataDetective(gioco: biblioteca));
  expect(find.byType(RiquadroCaso), findsOneWidget);
  expect(find.byType(LibroCaso), findsWidgets);
  await foto('06');
  await g.prefs.remove('detective_casi_giocati');
  await g.prefs.remove('detective_casi_conclusi');

  // Un mondo a metà del percorso, con le vere tappe del catalogo corrente.
  final mondo = mondiAvventura(g).first;
  const stelle = [3, 3, 2, 3, 2];
  final precedenti = Map<String, int>.of(g.progressi.avventura);
  for (var i = 0; i < stelle.length; i++) {
    g.progressi.avventura[mondo.tappe[i]] = stelle[i];
  }
  await mostra(SchermataAvventura(gioco: g));
  await foto('07');
  g.progressi.avventura = precedenti;

  // Mostra l'ingresso al Daily senza svelare né indizi né risposte.
  await mostra(SchermataAltreModalita(gioco: g));
  expect(find.byType(CartaDaily), findsOneWidget);
  await foto('09');
}
