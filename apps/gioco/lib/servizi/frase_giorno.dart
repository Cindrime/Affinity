import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as dati;
import 'package:timezone/timezone.dart' as tz;

typedef LetturaPubblica = Future<({int stato, List<int> dati})> Function(
  String,
);

Future<Map<String, dynamic>?> contenutoPubblico(
  LetturaPubblica get,
  String percorso,
  String lingua,
) async {
  try {
    final risposta = await get(
      Uri(path: percorso, queryParameters: {'lingua': lingua}).toString(),
    );
    if (risposta.stato != 200) return null;
    final j = jsonDecode(utf8.decode(risposta.dati));
    if (j is! Map<String, dynamic> ||
        j.containsKey('errore') ||
        (j.containsKey('attivo') && j['attivo'] != true))
      return null;
    if (j['lingua'] != null &&
        j['lingua'] != (lingua == 'pt' ? 'pt-BR' : lingua))
      return null;
    return j;
  } catch (_) {
    return null; // Contenuto facoltativo, anche in assenza di rete.
  }
}

tz.Location _roma() {
  if (!tz.timeZoneDatabase.isInitialized) dati.initializeTimeZones();
  return tz.getLocation('Europe/Rome');
}

DateTime oraRoma(DateTime ora) => tz.TZDateTime.from(ora, _roma());
DateTime prossimaMezzanotte(DateTime ora) {
  final d = oraRoma(ora);
  return tz.TZDateTime(_roma(), d.year, d.month, d.day + 1);
}

String dataRoma(DateTime ora) =>
    oraRoma(ora).toIso8601String().substring(0, 10);

class FraseGiorno {
  final SharedPreferences prefs;
  final LetturaPubblica get;
  FraseGiorno(this.prefs, this.get);

  static final _letture = <String, Future<String?>>{};

  Future<String?> leggi(String lingua, DateTime ora) {
    final giorno = dataRoma(ora);
    final chiave = 'frase-giorno-$lingua';
    final id = '$chiave-$giorno';
    return _letture.putIfAbsent(
      id,
      () => _carica(chiave, lingua, giorno).whenComplete(() {
        _letture.remove(id);
      }),
    );
  }

  Future<String?> _carica(String chiave, String lingua, String giorno) async {
    final cache = prefs.get(chiave);
    if (cache is List<String> && cache.length == 2 && cache.first == giorno) {
      return cache.last.isEmpty ? null : cache.last;
    }
    final j = await contenutoPubblico(get, '/api/frase-del-giorno', lingua);
    final testo = j?['frase'];
    if (j?['giorno'] != giorno || testo is! String || testo.trim().isEmpty)
      return null;
    final frase = testo.trim();
    try {
      await prefs.setStringList(chiave, [giorno, frase]);
    } catch (_) {
      // La frase è utilizzabile anche se il dispositivo non salva la cache.
    }
    return frase;
  }
}
