import 'diagnostica.dart' show Diagnostica;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// I dati del telefono che appartengono a UN account (Posta, riepilogo della settimana, regali ritirati,
/// code di invio senza rete, club, casi Detective letti, progressi). Quando sullo stesso telefono
/// si cambia account, quelli dell'account che esce vengono messi da parte sotto il suo codice e tornano
/// quando rientra: chi entra dopo non vede mai la Posta o le statistiche di un altro (bug build 682, 13/12/2026).
///
/// L'ospite che crea un account o entra la prima volta su questo telefono si porta dietro i suoi dati
/// (migrazione ospite → account, come prima).
class DatiAccount {
  /// Di chi sono i dati sul telefono adesso: codice dell'account, '' = ospite.
  static const kProprietario = 'affinity-dati-di';
  static const _prefisso = 'affinity-dati-account:';
  static const _maxConservati = 6;

  /// Le chiavi da separare per account. Le preferenze del telefono (lingua, suoni, notifiche,
  /// pubblicità, tutorial) restano di tutti; le chiavi che contengono già il codice dell'account
  /// (percorso Solo, storie, avventure, duello, tornei) non servono qui.
  static const chiavi = [
    'affinity-posta',
    'affinity-posta-cancellate',
    'affinity-riepilogo',
    'affinity-regali-ritirati',
    'affinity-coda-v1',
    'affinity-coda-economia-v1',
    'affinity-coda-economia-riserva-v1',
    'affinity-club',
    'affinity-prima-sfida',
    'affinity-piste-daily',
    'detective_casi_giocati',
    'detective_casi_conclusi',
  ];

  /// Liste che, quando un ospite entra in un account già usato qui, si uniscono invece di sostituirsi.
  static const _daUnire = {'affinity-posta-cancellate', 'affinity-regali-ritirati', 'detective_casi_giocati', 'detective_casi_conclusi'};

  static String proprietario(SharedPreferences p) => p.getString(kProprietario) ?? '';

  /// Prima apertura con questa versione: non si sa di chi siano i dati già sul telefono.
  /// Si assegnano all'account attuale e si tolgono i riepiloghi della settimana, che potevano
  /// essere di un altro account (si rifanno da soli con le partite di chi gioca ora).
  static Future<void> allinea(SharedPreferences p, String codiceAttuale) async {
    if (p.containsKey(kProprietario)) return;
    try {
      final l = jsonDecode(p.getString('affinity-posta') ?? '[]') as List;
      final restano = [for (final x in l) if (x is Map && x['tipo'] != 'settimana') x];
      if (restano.length != l.length) await p.setString('affinity-posta', jsonEncode(restano));
    } catch (_) { Diagnostica.recuperoLocale('Aggiornamento della posta locale non riuscito'); }
    await p.remove('affinity-riepilogo');
    await p.setString(kProprietario, codiceAttuale);
  }

  /// Il telefono passa all'account [nuovo] ('' = ospite).
  /// [progressi]: i progressi dell'account che esce, conservati con il resto (così Esci senza rete
  /// non li perde). Restituisce i progressi conservati per [nuovo], se ce ne sono.
  static Future<Map<String, dynamic>?> passaA(SharedPreferences p, String nuovo, {Map<String, dynamic>? progressi}) async {
    final vecchio = proprietario(p);
    if (vecchio == nuovo) {
      await p.setString(kProprietario, nuovo);
      return null;
    }
    if (vecchio.isNotEmpty) {
      final scatola = <String, dynamic>{'quando': DateTime.now().millisecondsSinceEpoch};
      for (final k in chiavi) {
        final v = p.get(k);
        if (v != null) scatola[k] = v is List ? [for (final x in v) '$x'] : v;
      }
      if (progressi != null) scatola['_progressi'] = progressi;
      // Mai cancellare la coda attiva prima di aver salvato l'archivio.
      if (!await p.setString('$_prefisso$vecchio', jsonEncode(scatola))) {
        throw StateError('Archivio del profilo non confermato');
      }
      for (final k in chiavi) {
        if (p.containsKey(k) && !await p.remove(k)) {
          throw StateError('Cambio profilo non completato');
        }
      }
    }
    Map<String, dynamic>? suoi;
    if (nuovo.isNotEmpty) {
      final raw = p.getString('$_prefisso$nuovo');
      if (raw != null) {
        try {
          final scatola = Map<String, dynamic>.from(jsonDecode(raw) as Map);
          for (final k in chiavi) {
            if (!scatola.containsKey(k)) continue;
            await _rimetti(p, k, scatola[k]);
          }
          if (scatola['_progressi'] is Map) suoi = Map<String, dynamic>.from(scatola['_progressi'] as Map);
          await p.remove('$_prefisso$nuovo');
        } catch (_) { Diagnostica.recuperoLocale('Ripristino dei dati locali incompleto'); }
      }
    }
    await p.setString(kProprietario, nuovo);
    // L'account che sta rientrando non deve essere quello potato.
    if (vecchio.isNotEmpty) await _pota(p);
    return suoi;
  }

  /// Account eliminato: i suoi dati spariscono dal telefono, anche quelli messi da parte.
  static Future<void> cancella(SharedPreferences p, String codice) async {
    for (final k in chiavi) {
      await p.remove(k);
    }
    if (codice.isNotEmpty) await p.remove('$_prefisso$codice');
    await p.setString(kProprietario, '');
  }

  static Future<void> _rimetti(SharedPreferences p, String k, Object? v) async {
    final ora = p.get(k);
    if (k == 'affinity-posta' && v is String && ora is String) {
      // lettere dell'ospite + quelle dell'account, senza doppioni
      try {
        final suoi = jsonDecode(v) as List, miei = jsonDecode(ora) as List;
        final ids = {for (final x in suoi) if (x is Map) '${x['id']}'};
        await p.setString(k, jsonEncode([...suoi, for (final x in miei) if (x is Map && !ids.contains('${x['id']}')) x]));
        return;
      } catch (_) { Diagnostica.recuperoLocale('Unione delle caselle locali non riuscita'); }
    }
    if (v is List) {
      final l = [for (final x in v) '$x'];
      if (_daUnire.contains(k) && ora is List) {
        await p.setStringList(k, {...l, ...ora.map((x) => '$x')}.toList());
      } else if (k == 'affinity-coda-v1' || k == 'affinity-coda-economia-v1' || k == 'affinity-coda-economia-riserva-v1') {
        await p.setStringList(k, [...l, if (ora is List) ...ora.map((x) => '$x')]);
      } else {
        await p.setStringList(k, l);
      }
    } else if (v is String) {
      await p.setString(k, v);
    } else if (v is bool) {
      await p.setBool(k, v);
    } else if (v is int) {
      await p.setInt(k, v);
    } else if (v is double) {
      await p.setDouble(k, v);
    }
  }

  /// Al massimo [_maxConservati] account messi da parte: si tolgono i più vecchi.
  static Future<void> _pota(SharedPreferences p) async {
    final tutte = [for (final k in p.getKeys()) if (k.startsWith(_prefisso)) k];
    if (tutte.length <= _maxConservati) return;
    int quando(String k) {
      try {
        return ((jsonDecode(p.getString(k) ?? '{}') as Map)['quando'] as num? ?? 0).toInt();
      } catch (_) {
        return 0;
      }
    }
    tutte.sort((a, b) => quando(a).compareTo(quando(b)));
    for (final k in tutte.take(tutte.length - _maxConservati)) {
      await p.remove(k);
    }
  }
}

/// Accetta solo i campi del contratto v1, anche dentro lo storico.
Future<String?> esportaDatiPersonali({
  required Future<(Map<String, dynamic>?, String?)> Function(String) leggi,
  required bool Function() stessaSessione,
}) async {
  if (!stessaSessione()) return null;
  try {
    final (j, errore) = await leggi('esporta-dati');
    if (!stessaSessione() || errore != null || j == null || j['version'] != 1 ||
        j['attivo'] == false || j['errore'] != null) return null;
    final profilo = j['profilo'], badge = j['badge'], partite = j['partite'];
    if (profilo is! Map || badge is! Map || partite is! Map ||
        partite['storico'] is! List || badge['posseduti'] is! List || badge['inviati'] is! List) return null;
    Map<String, dynamic> campi(Map dati, String nomi) => {
      for (final k in nomi.split(' '))
        if (dati[k] is String || dati[k] is num || dati[k] is bool) k: dati[k],
    };
    return const JsonEncoder.withIndent('  ').convert({
      'version': 1,
      'profilo': campi(profilo, 'id nick nome email creato lingua provider'),
      'badge': {
        for (final k in ['posseduti', 'inviati']) k: [
          for (final v in badge[k]) if (v is String && RegExp(r'^badge_[a-z0-9_]+$').hasMatch(v)) v,
        ],
      },
      'partite': {
        ...campi(partite, 'partite vittorie record punti'),
        'storico': [
          for (final r in partite['storico']) if (r is Map) campi(r, 'id p r i t s m q b'),
        ],
      },
    });
  } catch (_) {
    return null;
  }
}
