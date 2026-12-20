import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Solo parole del catalogo tradotto. La soluzione, nomi scritti liberamente e
/// suggerimenti non giocati non devono finire nella richiesta delle statistiche.
List<String> pisteDaily(Partita p, Catalogo catalogo) {
  final ammesse = {
    for (final e in catalogo.base)
      if (e.disponibileIn(catalogo.lingua)) e.parola
  };
  final prove = p.risolta && p.tentativi.isNotEmpty
      ? p.tentativi.take(p.tentativi.length - 1)
      : p.tentativi;
  return {
    for (final t in prove)
      if (ammesse.contains(t.parola) &&
          t.parola != p.enigma.parola &&
          !p.enigma.forme.contains(t.parola))
        t.parola
  }.take(30).toList();
}

const _chiave = 'affinity-piste-daily';

Future<void> ricordaPiste(SharedPreferences prefs, String giorno, Partita p,
    Catalogo catalogo) async {
  try {
    // Conserva solo le due partite più recenti, anche se il Daily di oggi
    // è stato completato prima di consultare il riepilogo di ieri.
    final voci = prefs.getStringList(_chiave) ?? [];
    final chiave = '$giorno|${catalogo.lingua}|${p.enigma.id}|';
    if (voci.any((v) => v.startsWith(chiave))) return;
    await prefs.setStringList(_chiave, [
      chiave + pisteDaily(p, catalogo).join('|'),
      ...voci.take(1),
    ]);
  } catch (_) {
    // Un errore del confronto locale non blocca il salvataggio del Daily.
  }
}

Set<String> pisteSulTelefono(
    SharedPreferences prefs, String giorno, String lingua, String id) {
  final chiave = '$giorno|$lingua|$id|';
  final locale = prefs
      .getStringList(_chiave)
      ?.where((v) => v.startsWith(chiave))
      .firstOrNull;
  return locale == null
      ? {}
      : locale
          .substring(chiave.length)
          .split('|')
          .where((s) => s.isNotEmpty)
          .toSet();
}

typedef PistaIeri = ({String parola, int percentuale});

class RisultatoIeri {
  final int totale;
  final int? primoColpo;
  final List<PistaIeri> piste;
  const RisultatoIeri(this.totale, this.primoColpo, this.piste);

  /// L'archivio può provenire dalla cache offline o da un'altra edizione.
  /// Non mostrare mai una parola di un altro giorno o un campione troppo piccolo.
  static RisultatoIeri? leggi(
      Object? j, String giorno, String lingua, Enigma e) {
    if (j is! Map ||
        j['disponibile'] != true ||
        j['giorno'] != giorno ||
        j['lingua'] != lingua ||
        j['enigma'] != e.id ||
        j['parola'] != e.parola ||
        j['totale'] is! int ||
        j['totale'] < 20) return null;
    int? percentuale(Object? v) => v is int && v >= 0 && v <= 100 ? v : null;
    final primo = percentuale(j['primoColpo']);
    final piste = <PistaIeri>[];
    if (j['piste'] is List) {
      for (final voce in j['piste']) {
        if (voce is! Map) continue;
        final p = voce['parola'], v = percentuale(voce['percentuale']);
        if (p is String &&
            p.isNotEmpty &&
            p.length <= 48 &&
            p != e.parola &&
            v != null &&
            !piste.any((altra) => altra.parola == p))
          piste.add((parola: p, percentuale: v));
        if (piste.length == 3) break;
      }
    }
    if (primo == null && piste.isEmpty) return null;
    return RisultatoIeri(j['totale'], primo, piste);
  }
}
