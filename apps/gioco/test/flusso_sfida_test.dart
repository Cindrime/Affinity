import 'dart:convert';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/filo.dart';
import 'package:affinity/schermate/partita.dart';
import 'package:affinity/widget/tastiera.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;
import 'ripasso_amici_a_test.dart' show amiciDiProva;

void main() {
  testWidgets('Invio Filo, sfida ricevuta, soluzione ed unica reazione', (t) async {
    final ricevuta = <String, dynamic>{
      'avversario': 'test', 'id': 'a', 'tipo': 'enigma',
      'suo': {'risolta': false},
    };
    final richieste = <Map>[];
    http.Response risposta(Map dati) => http.Response(jsonEncode(dati), 200);
    final g = await apriVista(t, 'it', (g) {
      ricevuta['enigma'] = g.catalogo.base.firstWhere((e) => e.parola == 'chiave').id;
      return SchermataAmici(gioco: g);
    }, (req) async {
      switch (req.url.pathSegments.last) {
        case 'amici':
          return amiciDiProva();
        case 'sfide':
          return risposta({'sfide': [ricevuta]});
        case 'sfida-crea':
          final dati = jsonDecode(req.body) as Map;
          richieste.add(dati);
          return risposta({'sfida': {...dati, 'avversario': 'test', 'id': 'b'}});
        case 'sfida-esito':
          final dati = jsonDecode(req.body) as Map;
          richieste.add(dati);
          ricevuta.addAll({'mio': dati, 'esito': 'vinta'});
          return risposta({'sfida': ricevuta});
        case 'sfida-reazioni':
          return risposta({'reazioni': {'r': {'it': 'XYZ'}}});
        case 'sfida-reagisci':
          richieste.add(jsonDecode(req.body) as Map);
          return risposta({'ok': true});
      }
      return risposta({});
    }, registrato: true);
    t.view.physicalSize = const Size(480, 980);
    for (final id in g.catalogo.solo) {
      final e = g.catalogo.perId(id)!;
      await g.risoltoInSolo(e, e.parola);
    }
    await t.pump();
    Future<void> avanza() async {
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      await t.pump(const Duration(seconds: 1));
    }

    Future<void> tocca(String nome) async {
      final comando = find.text(nome).first;
      await t.ensureVisible(comando);
      await t.pump();
      await t.tap(comando);
      await avanza();
    }

    await tocca('Sfida');
    await tocca('Filo condiviso');
    expect(find.byType(SchermataFilo), findsOneWidget);
    expect(richieste.single['nick'], 'test');
    expect(richieste.single['tipo'], 'filo');
    await t.binding.handlePopRoute();
    await avanza();
    await tocca('Sfide');
    await tocca('Gioca la sfida');
    final partita = t.widget<SchermataPartita>(find.byType(SchermataPartita));
    expect(partita.enigma.id, ricevuta['enigma']);
    Finder tasto(String testo) => find.descendant(
        of: find.byType(Tastiera), matching: find.text(testo));
    for (final lettera in partita.enigma.parola.split('')) {
      await t.tap(tasto(lettera));
      await t.pump();
    }
    await t.runAsync(() => t.tap(tasto('Invia')));
    await avanza();
    for (var i = 0; i < 40 && find.text('Continua').evaluate().isEmpty; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 250));
    }
    await avanza();
    await tocca('Continua');
    for (var i = 0; i < 20 && richieste.length < 2; i++) {
      await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
      await t.pump(const Duration(milliseconds: 250));
    }
    await avanza();
    expect(find.byType(SchermataPartita), findsNothing);
    expect(richieste.last['id'], 'a');
    expect(richieste.last['risolta'], isTrue);
    expect(richieste.last['parola'], partita.enigma.parola);
    expect(find.text('VINTA'), findsOneWidget);
    await tocca('XYZ');
    expect(richieste, hasLength(3));
    expect(richieste.last['id'], 'a');
    expect(richieste.last['reazione'], 'r');
    expect(find.text('XYZ'), findsNothing);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 2));
  });
}
