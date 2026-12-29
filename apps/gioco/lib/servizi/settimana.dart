/// Settimane civili locali, anche quando il cambio dell'ora rende una
/// domenica lunga 23 o 25 ore.
DateTime lunediLocale(DateTime oggi) =>
    DateTime(oggi.year, oggi.month, oggi.day - oggi.weekday + 1);

/// Le vecchie partite possono non avere un tempo o il numero di indizi.
/// Contano comunque come partite, senza inventare un record da zero secondi.
({
  int partite,
  int vinte,
  int giorni,
  double? indizi,
  ({String parola, num secondi})? veloce,
}) settimanaPrecedente(
    Iterable<Map<String, dynamic>> storico, DateTime lunedi) {
  final inizio = DateTime(lunedi.year, lunedi.month, lunedi.day - 7);
  final giorni = <(int, int, int)>{};
  var partite = 0, vinte = 0, campioni = 0;
  var somma = 0.0;
  ({String parola, num secondi})? veloce;
  for (final x in storico) {
    final data = DateTime.tryParse('${x['q']}')?.toLocal();
    if (data == null || data.isBefore(inizio) || !data.isBefore(lunedi))
      continue;
    giorni.add((data.year, data.month, data.day));
    partite++;
    if (x['r'] != true) continue;
    vinte++;
    final indizi = x['i'];
    if (indizi is num && indizi.isFinite && indizi >= 0) {
      somma += indizi;
      campioni++;
    }
    final tempo = x['s'], parola = x['p'];
    if (tempo is num &&
        tempo.isFinite &&
        tempo >= 0 &&
        parola is String &&
        parola.trim().isNotEmpty &&
        (veloce == null || tempo < veloce.secondi)) {
      veloce = (parola: parola, secondi: tempo);
    }
  }
  return (
    partite: partite,
    vinte: vinte,
    giorni: giorni.length,
    indizi: campioni == 0 ? null : somma / campioni,
    veloce: veloce,
  );
}
