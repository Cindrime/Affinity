import 'dart:convert';
import 'dart:math' as math;
import 'enigma.dart';

/// Tutti gli enigmi disponibili: quelli del catalogo (sempre sul telefono)
/// più quelli nuovi creati da Surrexi e scaricati dal server.
class Catalogo {
  final List<Enigma> base;
  final List<String> ordineDaily;
  final List<Enigma> aehtra = [];
  final List<String> solo, classica, classificata, weekend;
  final List<Enigma> extra;
  final Set<String> aethraAssegnati;
  late final Set<String> _gratuiti = {...solo, ...classica};
  List<Enigma> get liberi => _gratuiti.isEmpty ? tutti :
      [...base.where((e) => _gratuiti.contains(e.id)), ...extra, ...aehtra];
  final math.Random _rnd;

  /// La lingua del gioco (dicembre 2026: it, en, es, pt, fr, de). Gli enigmi «solo tedesco» e simili
  /// entrano solo in tedesco; gli altri si mostrano nella lingua del giocatore.
  String lingua = 'it';

  /// Passa tutti gli enigmi alla lingua [l] (stessa parola, indizi e risposte in quella lingua).
  void usaLingua(String l) {
    lingua = l;
    for (final lista in [base, extra, aehtra]) {
      for (var i = 0; i < lista.length; i++) {
        lista[i] = lista[i].inLingua(l);
      }
    }
  }

  Catalogo(this.base, {this.ordineDaily = const [], this.solo = const [], this.classica = const [],
      this.classificata = const [], this.weekend = const [], this.extra = const [], this.aethraAssegnati = const {}, math.Random? rnd}) : _rnd = rnd ?? math.Random();

  /// [lingue]: il file enigmi_lingue.json (per ogni id: portata e versioni nelle altre lingue).
  factory Catalogo.daJson(String testo, {String? lingue}) {
    final j = jsonDecode(testo) as Map<String, dynamic>;
    final percorsi = j['percorsi'] as Map? ?? {};
    final tr = lingue == null ? const <String, dynamic>{} : jsonDecode(lingue) as Map<String, dynamic>;
    Enigma leggi(Object? e) {
      final m = Map<String, dynamic>.from(e as Map);
      final t = tr[m['id']];
      return Enigma.daJson(t is Map ? {...m, ...Map<String, dynamic>.from(t)} : m);
    }
    List<String> ids(String nome) => List<String>.from(percorsi[nome] as List? ?? const []);
    return Catalogo(
      [for (final e in j['enigmi'] as List) leggi(e)],
      aethraAssegnati: ids('aethraAssegnati').toSet(),
      solo: ids('solo'), classica: ids('classica'), classificata: ids('classificata'), weekend: ids('weekend'),
      extra: [for (final e in j['classicaExtra'] as List? ?? const []) leggi(e)],
      ordineDaily: [for (final x in j['daily'] as List? ?? const []) x.toString()],
    );
  }

  List<Enigma> get tutti => [...base, ...extra, ...aehtra];
  int get totale => base.length + extra.length + aehtra.length;

  /// Sostituisce gli enigmi di Surrexi con quelli approvati dall'admin (anche con indizi corretti).
  /// Restituisce quanti sono nuovi rispetto a prima.
  int sostituisciAehtra(Iterable<Enigma> approvati) {
    final prima = {for (final e in aehtra) e.id};
    final paroleBase = {for (final e in [...base, ...extra]) e.parola};
    aehtra
      ..clear()
      ..addAll(approvati.where((e) => e.indizi.length >= 3 && e.giocabileIn(lingua) && !aethraAssegnati.contains(e.id) && !paroleBase.contains(e.parola)).map((e) => e.inLingua(lingua)));
    return aehtra.where((e) => !prima.contains(e.id)).length;
  }

  /// Toglie gli enigmi di Surrexi scartati dall'admin. Restituisce quanti ne ha tolti.
  int togliAehtra(Iterable<String> ids) {
    final via = ids.toSet();
    final prima = aehtra.length;
    aehtra.removeWhere((e) => via.contains(e.id));
    return prima - aehtra.length;
  }

  Enigma? perId(String id) {
    for (final e in tutti) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Aggiunge gli enigmi di Surrexi, scartando quelli con una parola già presente.
  int aggiungiAehtra(Iterable<Enigma> nuovi) {
    final parole = {for (final e in tutti) e.parola};
    var n = 0;
    for (final e in nuovi) {
      if (e.indizi.length < 3 || !e.giocabileIn(lingua) || aethraAssegnati.contains(e.id) || parole.contains(e.parola)) continue;
      aehtra.add(e.inLingua(lingua));
      parole.add(e.parola);
      n++;
    }
    return n;
  }

  /// L'enigma del giorno: uguale per tutti, cambia a mezzanotte.
  Enigma daily(DateTime giorno) {
    final lista = ordineDaily.isEmpty ? base.map((e) => e.id).toList() : ordineDaily;
    final n = DateTime.utc(giorno.year, giorno.month, giorno.day).difference(DateTime.utc(2026, 1, 1)).inDays;
    // il Daily è uguale in tutte le lingue: si saltano gli enigmi di una lingua sola
    for (var k = 0; k < lista.length; k++) {
      final e = perId(lista[(n + k) % lista.length]);
      if (e != null && e.internazionale) return e;
    }
    return base.first;
  }

  /// Un enigma Classic non ancora risolto, scelto a caso tra quelli adatti al livello.
  Enigma classic(Set<String> risolti, {int livello = 1}) {
    const ordine = ['easy', 'normal', 'hard', 'expert', 'legendary', 'mythic', 'impossible'];
    final massimo = (1 + livello ~/ 3).clamp(1, ordine.length);
    final disponibili = classica.isEmpty ? base : classica.map(perId).whereType<Enigma>().toList();
    var scelta = disponibili.where((e) => !risolti.contains(e.id) && ordine.indexOf(e.difficolta) < massimo).toList();
    if (scelta.isEmpty) scelta = disponibili.where((e) => !risolti.contains(e.id)).toList();
    if (scelta.isEmpty) scelta = disponibili;
    return scelta[_rnd.nextInt(scelta.length)];
  }

  /// Il prossimo enigma di Surrexi non ancora risolto (il più recente prima).
  Enigma? nuovoAehtra(Set<String> risolti) {
    for (final e in aehtra.reversed) {
      if (!risolti.contains(e.id)) return e;
    }
    return null;
  }
}
