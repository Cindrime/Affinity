import 'frase_giorno.dart';

typedef EventoHome = ({
  String id,
  String titolo,
  DateTime fine,
  String? descrizione,
  String? modo,
  int? premio
});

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
    final testi = e['descrizione'];
    final descrizione =
        testi is Map ? testi[lingua == 'pt' ? 'pt-BR' : lingua] : null;
    final modo = e['modalita'];
    final premio = e['premio'];
    elenco.add((
      id: id,
      titolo: titolo.trim(),
      fine: fine,
      descrizione: descrizione is String && descrizione.trim().isNotEmpty
          ? descrizione.trim()
          : null,
      modo: modo is String &&
              const ['Daily', 'Party', 'Solo', 'Detective'].contains(modo)
          ? modo
          : null,
      premio: premio is int && premio > 0 ? premio : null,
    ));
  }
  return elenco;
}
