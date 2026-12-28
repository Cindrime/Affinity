import 'dart:convert';
import 'dart:math' as math;
import 'enigma.dart';
import 'varianti.dart';
import 'traduzioni_catalogo_5a.dart';

/// Tutti gli enigmi disponibili: quelli del catalogo (sempre sul telefono)
/// più quelli nuovi creati da Mira e scaricati dal server.
class Catalogo {
  final List<Enigma> base;
  final List<String> ordineDaily;
  /// Gli enigmi di Mira giocabili nella lingua attuale (vedi [tuttiAehtra]).
  final List<Enigma> aehtra = [];

  /// Tutti gli enigmi di Mira approvati, in qualunque lingua: da qui si ricava [aehtra]
  /// a ogni cambio di lingua (quelli senza traduzione non escono fuori dall'italiano).
  final List<Enigma> tuttiAehtra = [];
  final List<String> solo, classica, classificata, weekend;
  final List<Enigma> extra;
  final Set<String> aethraAssegnati;
  late final Set<String> _gratuiti = {...solo, ...classica};
  List<Enigma> get liberi => _gratuiti.isEmpty ? tutti :
      [...base.where((e) => _gratuiti.contains(e.id) && e.disponibileIn(lingua)), ...extra.where((e) => e.disponibileIn(lingua)), ...aehtra];
  final math.Random _rnd;

  /// La lingua del gioco (dicembre 2026: it, en, es, pt, fr, de). Gli enigmi «solo tedesco» e simili
  /// entrano solo in tedesco; gli altri si mostrano nella lingua del giocatore.
  String lingua = 'it';

  /// Passa tutti gli enigmi alla lingua [l] (stessa parola, indizi e risposte in quella lingua).
  void usaLingua(String l) {
    lingua = l;
    for (final lista in [base, extra, tuttiAehtra]) {
      for (var i = 0; i < lista.length; i++) {
        lista[i] = lista[i].inLingua(l);
      }
    }
    _filtraAehtra();
  }

  void _filtraAehtra() {
    // una parola può tornare con indizi diversi: si nascondono solo gli enigmi uguali o quasi
    final viste = <String, List<Enigma>>{};
    for (final e in [...base, ...extra]) {
      (viste[e.parola] ??= []).add(e);
    }
    aehtra.clear();
    for (final e in tuttiAehtra) {
      if (!e.disponibileIn(lingua)) continue;
      final altri = viste[e.parola] ??= [];
      if (altri.any((x) => quasiUguali(x, e))) continue;
      altri.add(e);
      aehtra.add(e);
    }
  }

  Catalogo(this.base, {this.ordineDaily = const [], this.solo = const [], this.classica = const [],
      this.classificata = const [], this.weekend = const [], this.extra = const [], this.aethraAssegnati = const {}, math.Random? rnd}) : _rnd = rnd ?? math.Random();

  /// [lingue]: il file enigmi_lingue.json (per ogni id: portata e versioni nelle altre lingue).
  factory Catalogo.daJson(String testo, {String? lingue}) {
    final j = jsonDecode(testo) as Map<String, dynamic>;
    // Le edizioni precedenti dichiarano il formato solo nell'indice degli asset.
    if (['version', 'versione'].any((k) =>
        j.containsKey(k) && (j[k] is! int || j[k] != 1))) {
      throw const FormatException('Versione degli enigmi non supportata');
    }
    final percorsi = j['percorsi'] as Map? ?? {};
    final tr = lingue == null ? null : leggiTraduzioni(lingue);
    Enigma leggi(Object? e) {
      final m = Map<String, dynamic>.from(e as Map);
      if (tr == null) return Enigma.daJson(m);
      final t = tr[m['id']];
      return Enigma.daJson(t is Map<String, dynamic>
          ? {...m, ...t}
          : {...m, 'portata': 'it'});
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

  /// Gli enigmi giocabili nella lingua attuale (in italiano tutti tranne quelli «solo tedesco» e simili).
  List<Enigma> get tutti => [...base, ...extra, ...aehtra].where((e) => e.disponibileIn(lingua)).toList();
  int get totale => tutti.length;

  /// Sostituisce gli enigmi di Mira con quelli approvati dall'admin (anche con indizi corretti).
  /// Restituisce quanti sono nuovi rispetto a prima.
  int sostituisciAehtra(Iterable<Enigma> approvati) {
    final prima = {for (final e in aehtra) e.id};
    tuttiAehtra
      ..clear()
      ..addAll(approvati.where((e) => e.indizi.length >= 3 && !aethraAssegnati.contains(e.id)).map((e) => e.inLingua(lingua)));
    _filtraAehtra();
    return aehtra.where((e) => !prima.contains(e.id)).length;
  }

  /// Toglie gli enigmi di Mira scartati dall'admin. Restituisce quanti ne ha tolti.
  int togliAehtra(Iterable<String> ids) {
    final via = ids.toSet();
    final prima = aehtra.length;
    tuttiAehtra.removeWhere((e) => via.contains(e.id));
    aehtra.removeWhere((e) => via.contains(e.id));
    return prima - aehtra.length;
  }

  /// Cerca anche tra quelli non giocabili in questa lingua (duelli e partite riprese per id).
  Enigma? perId(String id) {
    for (final e in [...base, ...extra, ...tuttiAehtra]) {
      if (e.id == id) return e;
    }
    return null;
  }

  /// Aggiunge gli enigmi di Mira, scartando quelli con una parola già presente.
  int aggiungiAehtra(Iterable<Enigma> nuovi) {
    final ids = {for (final e in tuttiAehtra) e.id};
    final prima = aehtra.length;
    for (final e in nuovi) {
      if (e.indizi.length < 3 || aethraAssegnati.contains(e.id) || !ids.add(e.id)) continue;
      tuttiAehtra.add(e.inLingua(lingua));
    }
    _filtraAehtra();
    return aehtra.length - prima;
  }

  /// L'enigma del giorno: uguale per tutti, cambia a mezzanotte.
  Enigma daily(DateTime giorno) {
    // senza gli enigmi del percorso Solo: un giocatore nuovo li ha appena risolti (QA 7/12: Daily «chiave»,
    // archivio «orologio» e «ombrello» erano gli enigmi 8, 4 e 2 del Solo)
    final soloSet = solo.toSet();
    final tutti = ordineDaily.isEmpty ? base.map((e) => e.id).toList() : ordineDaily;
    final senzaSolo = tutti.where((id) => !soloSet.contains(id)).toList();
    final lista = senzaSolo.isEmpty ? tutti : senzaSolo;
    final n = DateTime.utc(giorno.year, giorno.month, giorno.day).difference(DateTime.utc(2026, 1, 1)).inDays;
    // il Daily è uguale in tutte le lingue: si saltano gli enigmi di una lingua sola
    // prima quelli che esistono in tutte e 6 le lingue (stessa parola per tutti, ovunque);
    // un catalogo senza traduzioni (prove, versioni vecchie) usa gli internazionali
    for (final serve in [(Enigma e) => e.inTutteLeLingue, (Enigma e) => e.internazionale && e.disponibileIn(lingua)]) {
      for (var k = 0; k < lista.length; k++) {
        final e = perId(lista[(n + k) % lista.length]);
        if (e != null && serve(e)) return e.inLingua(lingua);
      }
    }
    return base.firstWhere((e) => e.disponibileIn(lingua), orElse: () => base.first);
  }

  /// Un enigma Classic non ancora risolto, scelto a caso tra quelli adatti al livello.
  Enigma classic(Set<String> risolti, {int livello = 1}) {
    const ordine = ['easy', 'normal', 'hard', 'expert', 'legendary', 'mythic', 'impossible'];
    final massimo = (1 + livello ~/ 3).clamp(1, ordine.length);
    final disponibili = (classica.isEmpty ? base : classica.map(perId).whereType<Enigma>())
        .where((e) => e.disponibileIn(lingua)).toList();
    var scelta = disponibili.where((e) => !risolti.contains(e.id) && ordine.indexOf(e.difficolta) < massimo).toList();
    if (scelta.isEmpty) scelta = disponibili.where((e) => !risolti.contains(e.id)).toList();
    if (scelta.isEmpty) scelta = disponibili;
    return scelta[_rnd.nextInt(scelta.length)];
  }

  /// Il prossimo enigma di Mira non ancora risolto (il più recente prima).
  Enigma? nuovoAehtra(Set<String> risolti) {
    for (final e in aehtra.reversed) {
      if (!risolti.contains(e.id)) return e;
    }
    return null;
  }
}
