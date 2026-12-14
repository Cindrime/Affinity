import 'dart:convert';
import 'dart:io';
import 'package:affinity/schermate/detective.dart';
import 'package:affinity/servizi/copertine_casi.dart';
import 'package:affinity/servizi/creazioni.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  testWidgets('Detective libera lo sfondo e conserva la copertina condivisa', (t) async {
    const id = 'caso-987654';
    final casi = jsonDecode(File('../../contenuti/casi-lingue.json').readAsStringSync()) as List;
    final dati = casi.firstWhere((c) => c['lingua'] == 'en') as Map;
    dati['id'] = id;
    final caso = Caso.daJson(dati, (_) => false)!;
    final bytes = File('assets/studio/vivo/aehtra.webp').readAsBytesSync();
    await apriVista(t, 'en', (g) => SchermataDetective(gioco: g, casoProva: caso),
        (req) async => req.url.path.startsWith('/api/casi/img/')
            ? http.Response.bytes(bytes, 200) : http.Response('{}', 503));
    await t.pump();
    int peso() => CopertineCasi.subito(id, 'sfondo')?.length ?? 0;
    expect(peso(), bytes.length);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    expect(peso(), 0);
    expect(CopertineCasi.subito(id, 'copertina'), isNotNull);
    CopertineCasi.dimentica(id, 'copertina');
  });
}
