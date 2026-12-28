import 'lingua.dart';

/// Solo risultati documentati della stessa lingua. Non memorizziamo risposte,
/// nomi o registrazioni dell'utente. Il codice della frase segue lo storico.
enum BattutaMira {
  ritorno,
  indizio,
  tentativi,
  svolta,
  rileggi;

  String get testo => switch (this) {
        ritorno => tr("L’altra volta ti era sfuggita. Stavolta l’hai trovata!"),
        indizio => tr('Un solo indizio. Ti è bastato quello!'),
        tentativi => tr('Hai trovato la parola con meno tentativi.'),
        svolta => tr('Dopo due enigmi difficili, ecco la svolta!'),
        rileggi =>
          tr('Riparti dal primo indizio. Prova a leggerlo in un altro senso.'),
      };

  String get file => 'suoni/mira_$name.mp3';

  static BattutaMira? scegli(
      List<Map<String, dynamic>> storico, String lingua) {
    if (storico.isEmpty) return null;
    final ora = storico.first;
    bool valida(Map r) =>
        r['libera'] == true &&
        r['m'] == 'classic' &&
        r['l'] == lingua &&
        r['id'] is String &&
        r['r'] is bool &&
        r['t'] is int &&
        r['t'] > 0 &&
        r['i'] is int &&
        r['i'] > 0;
    if (!valida(ora)) return null;
    final prima = storico.skip(1).where(valida).take(30).toList();
    if (prima.isEmpty || prima.take(2).any((r) => r['mira'] != null))
      return null;
    final ripetute =
        prima.take(8).map((r) => r['mira']).whereType<String>().toSet();
    final precedente = prima.where((r) => r['id'] == ora['id']).firstOrNull;
    final ultima = prima.first;
    final opzioni = <BattutaMira>[];
    if (ora['r'] == true) {
      if (precedente?['r'] == false) opzioni.add(ritorno);
      if (prima.length >= 2 &&
          prima[0]['id'] != prima[1]['id'] &&
          prima.take(2).every((r) => r['r'] == false && r['t'] >= 3))
        opzioni.add(svolta);
      if (ora['i'] == 1 && ultima['i'] > 1 && ora['ripasso'] != true)
        opzioni.add(indizio);
      if (ultima['r'] == true &&
          ultima['t'] - ora['t'] >= 2 &&
          ora['i'] <= ultima['i'] &&
          ora['ripasso'] != true) opzioni.add(tentativi);
    } else if (ora['t'] >= 3 && ultima['r'] == false && ora['i'] >= 2) {
      opzioni.add(rileggi);
    }
    return opzioni.where((x) => !ripetute.contains(x.name)).firstOrNull;
  }
}
