import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../versione.dart';
import 'frase_giorno.dart';

Future<List<String>> leggiNovita(
    LetturaPubblica get, String? versione, String lingua) async {
  if (versione == null || versione.trim().isEmpty) return const [];
  try {
    final via =
        Uri(path: '/api/novita', queryParameters: {'versione': versione});
    final r = await get(via.toString());
    if (r.stato != 200) return const [];
    final j = jsonDecode(utf8.decode(r.dati));
    if (j is! Map ||
        j['attivo'] == false ||
        j['errore'] != null ||
        j['novita'] is! List) return const [];
    final elenco = <String>[];
    for (final n in j['novita']) {
      if (n is! Map || n['versione'] != versione || n['testi'] is! Map)
        continue;
      final testo = n['testi'][lingua == 'pt' ? 'pt-BR' : lingua];
      if (testo is String && testo.trim().isNotEmpty) elenco.add(testo.trim());
      if (elenco.length == 5) break;
    }
    return elenco;
  } catch (_) {
    return const [];
  }
}

class NovitaDelGiorno {
  final String versione;
  final String lingua;
  final List<String> voci;
  NovitaDelGiorno(this.versione, this.lingua, this.voci);

  String get _chiave => 'novita.viste.$lingua';
  String get _firma => jsonEncode([versione, voci]);

  bool daVedere(SharedPreferences prefs) =>
      voci.isNotEmpty && prefs.getString(_chiave) != _firma;

  Future<void> segnaViste(SharedPreferences prefs) async {
    if (!daVedere(prefs)) return;
    try {
      await prefs.setString(_chiave, _firma);
    } catch (_) {
      // La lettura resta disponibile anche se il dispositivo non salva.
    }
  }
}

/// Una sola richiesta per home e impostazioni, anche se ancora in corso.
class LettoreNovita {
  final LetturaPubblica get;
  final Future<String?> Function() versione;
  LettoreNovita(this.get, {Future<String?> Function()? installata})
      : versione = installata ??
            (() async => (await VersioneApp.installata)?.versione);

  (String, String)? _giorno;
  Future<NovitaDelGiorno?>? _lettura;

  Future<NovitaDelGiorno?> carica(String lingua, DateTime ora) {
    final giorno = (lingua, dataRoma(ora));
    if (giorno != _giorno || _lettura == null) {
      _giorno = giorno;
      _lettura = _leggi(lingua);
    }
    return _lettura!;
  }

  Future<NovitaDelGiorno?> _leggi(String lingua) async {
    final v = await versione();
    final voci = await leggiNovita(get, v, lingua);
    if (v == null || voci.isEmpty) return null;
    return NovitaDelGiorno(v, lingua, voci);
  }
}
