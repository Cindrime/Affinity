import 'dart:convert';
import 'package:affinity/servizi/promemoria_ospite.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final ora = DateTime.utc(2026, 12, 14);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('Solo ospite, conteggio al server e pausa persistente di 72 ore',
      () async {
    final prefs = await SharedPreferences.getInstance();
    final richieste = <String>[];
    PromemoriaOspite servizio() => PromemoriaOspite(prefs, (via) async {
          richieste.add(via);
          return (
            stato: 200,
            dati: utf8.encode('{"promemoria":{"pt-BR":"ação","it":"x"}}')
          );
        });
    Future<String?> leggi(int minuti, {bool registrato = false}) =>
        servizio().leggi(
            registrato: registrato,
            partite: 5,
            lingua: 'pt',
            ora: ora.add(Duration(minutes: minuti)));
    expect(await leggi(0, registrato: true), isNull);
    expect(richieste, isEmpty);
    expect(await leggi(0), 'ação');
    expect(richieste, ['/api/promemoria-ospite?partite=5']);
    await servizio().chiudi(ora);
    expect(await leggi(4319), isNull);
    expect(richieste.length, 1);
    expect(await leggi(4320), 'ação');
  });
  test('Spento, lingua mancante, rete assente o risposta non valida', () async {
    final prefs = await SharedPreferences.getInstance();
    for (final (stato, corpo) in [
      (200, '{"promemoria":null}'),
      (200, '{"attivo":false,"promemoria":{"fr":"x"}}'),
      (200, '{"promemoria":{"it":"a"}}'),
      (200, '{'),
      (204, ''),
      (404, ''),
      (503, ''),
      (0, '')
    ]) {
      final s = PromemoriaOspite(prefs, (_) async {
        if (stato == 0) throw Exception();
        return (stato: stato, dati: utf8.encode(corpo));
      });
      expect(
          await s.leggi(registrato: false, partite: 5, lingua: 'fr', ora: ora),
          isNull);
    }
  });
}
