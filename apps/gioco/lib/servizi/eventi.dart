import 'frase_giorno.dart';

typedef EventoHome = ({String id, String titolo, DateTime fine});

DateTime? _giorno(Object? data) {
  if (data is! String || data.length != 10) return null;
  final d = DateTime.tryParse('${data}T00:00:00Z');
  return d != null && d.toIso8601String().startsWith(data) ? d : null;
}

Future<List<EventoHome>> eventiAttivi(
    LetturaPubblica get, String lingua, DateTime ora) async {
  final j = await contenutoPubblico(get, '/api/eventi', lingua);
  if (j == null || j['versione'] != 1 || j['eventi'] is! List) return const [];
  final giorno = _giorno(dataRoma(ora))!;
  final elenco = <EventoHome>[];
  for (final e in j['eventi']) {
    if (e is! Map || e['attivo'] != true || e['nome'] is! Map) continue;
    final id = e['id'];
    final titolo = e['nome'][lingua == 'pt' ? 'pt-BR' : lingua];
    final inizio = _giorno(e['dal']), fine = _giorno(e['al']);
    if (id is! String ||
        id.isEmpty ||
        titolo is! String ||
        titolo.trim().isEmpty ||
        inizio == null ||
        fine == null ||
        giorno.isBefore(inizio) ||
        giorno.isAfter(fine)) continue;
    elenco.add((id: id, titolo: titolo.trim(), fine: fine));
  }
  return elenco;
}
