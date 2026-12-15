import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'frase_giorno.dart';

class PromemoriaOspite {
  static const _chiave = 'promemoria-ospite-fino';
  final SharedPreferences prefs;
  final LetturaPubblica get;
  PromemoriaOspite(this.prefs, this.get);

  Future<bool> chiudi(DateTime ora) => prefs.setInt(
      _chiave, ora.add(const Duration(days: 3)).millisecondsSinceEpoch);

  Future<String?> leggi(
      {required bool registrato,
      required int partite,
      required String lingua,
      required DateTime ora}) async {
    if (registrato || partite < 0) return null;
    try {
      if (ora.millisecondsSinceEpoch < (prefs.getInt(_chiave) ?? 0))
        return null;
      final r = await get('/api/promemoria-ospite?partite=$partite');
      if (r.stato != 200) return null;
      final j = jsonDecode(utf8.decode(r.dati));
      if (j is! Map ||
          j['attivo'] == false ||
          j['errore'] != null ||
          j['promemoria'] is! Map) return null;
      final testo = j['promemoria'][lingua == 'pt' ? 'pt-BR' : lingua];
      return testo is String && testo.trim().isNotEmpty ? testo.trim() : null;
    } catch (_) {
      return null;
    }
  }
}
