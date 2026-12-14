import 'dart:convert';
import 'package:app_links/app_links.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'dati.dart';

bool _origineValida(Uri u) =>
    u.userInfo.isEmpty && !u.hasPort && u.toString().length <= 2048 &&
    (u.scheme == 'affinity' || (u.scheme == 'https' && u.host == 'cindrime.eu'));

String? codiceAmicoDaLink(Uri u) {
  if (!_origineValida(u)) return null;
  final p = u.pathSegments;
  final web = u.scheme == 'https' && p.length == 2 && p.first == 'a';
  final app = u.scheme == 'affinity' && u.host == 'amico' && p.length == 1;
  if (!(web || app) || !RegExp(r'^[a-zA-Z0-9-]{1,20}$').hasMatch(p.last)) return null;
  return p.last.toUpperCase();
}

bool schedaDailyValida(Uri u) {
  if (!_origineValida(u) || u.scheme != 'https') return false;
  final p = u.pathSegments;
  return p.length == 6 && p[0] == 'daily' && p[1] == 'scheda' &&
      const {'it', 'en', 'es', 'fr', 'de', 'pt-BR'}.contains(p[2]) &&
      RegExp(r'^[\w-][\w.-]{0,79}$').hasMatch(p[3]) &&
      (p[4] == '0' || p[4] == '1') && RegExp(r'^[1-5]$').hasMatch(p[5]);
}

Uri? richiestaSfida(Uri u) {
  if (!_origineValida(u)) return null;
  final p = u.pathSegments;
  String? id;
  if (u.scheme == 'affinity' && u.host == 'enigma' && p.length == 1) {
    id = p.first;
  } else if (u.scheme == 'https' && u.host == 'cindrime.eu') {
    if (p.length == 2 && p.first == 'e') id = p.last;
    if (u.path == '/gioco/') id = u.queryParameters['e'];
  }
  if (id == null || !RegExp(r'^[\w.-]{1,80}$').hasMatch(id)) return null;
  if (u.queryParametersAll.values.any((v) => v.length != 1)) return null;
  return Uri.https('cindrime.eu', '/e/$id', {
    'formato':'json', 'avvio':'1', 'ospite':'1',
    if (u.queryParameters.containsKey('scade')) 'scade':u.queryParameters['scade']!,
  });
}

enum EsitoLinkSfida { valido, scaduto, mancante }

/// Come /e/: i link storici non scadono. Non serve rete per un enigma locale.
EsitoLinkSfida controllaSfida(Uri link, DateTime ora, {required bool presente}) {
  final scadenze = link.queryParametersAll['scade'];
  if (scadenze != null && (scadenze.length != 1 ||
      !RegExp(r'^[0-9]{13}$').hasMatch(scadenze.single) ||
      int.parse(scadenze.single) <= ora.millisecondsSinceEpoch)) {
    return EsitoLinkSfida.scaduto;
  }
  return presente ? EsitoLinkSfida.valido : EsitoLinkSfida.mancante;
}

Future<String?> sfidaIniziale(Gioco g) async {
  if (g.account.registrato || g.progressi.partite > 0) return null;
  try {
    final link = kIsWeb ? Uri.base : await AppLinks().getInitialLink();
    if (link == null) return null;
    final url = richiestaSfida(link);
    if (url == null || controllaSfida(link, DateTime.now(), presente: true) != EsitoLinkSfida.valido) return null;
    final id = url.pathSegments.last;
    if (g.progressi.recenti.contains(id) || g.progressi.risolti.contains(id) ||
        !g.catalogo.liberi.any((x) => x.id == id)) return null;
    final r = await http.get(url);
    if (r.statusCode != 200) return null;
    final dati = jsonDecode(r.body);
    if (dati['version'] == 1 && dati['saltaIntroduzione'] == true) return id;
  } catch (_) {
    // Server precedente, link non disponibile o rete assente.
  }
  return null;
}
