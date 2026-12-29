/// Traduce una frase italiana del motore (commenti dei personaggi, aiuti extra) con i segnaposto {x}.
/// L'app ci mette il suo `tr` (6 lingue); di base riempie solo i segnaposto e resta in italiano.
String Function(String italiano, Map<String, Object?> valori) traduciMotore = riempiSegnaposto;

/// Mette i valori al posto dei segnaposto {x}.
String riempiSegnaposto(String testo, Map<String, Object?> valori) =>
    testo.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) => valori.containsKey(m.group(1)) ? '${valori[m.group(1)]}' : m.group(0)!);

/// Numero con decimali nel formato della lingua del giocatore (l'app ci mette il suo: 21.21 in inglese).
String Function(double valore, int cifre) decimaleMotore = (v, c) => v.toStringAsFixed(c).replaceAll('.', ',');

final _spazi = RegExp(r'[\s\-‐‑–]+');
final _separatori = RegExp(r"[\s'\-‐‑–]+");

/// Senza accenti, spazi, trattini e apostrofi: «buco nero» = «buconero», «città» = «citta».
String piana(String s) => senzaAccenti(normalizza(s)).replaceAll(_separatori, '');

/// Articoli e particelle davanti a una parola sola: «to whisper» vale «whisper», «il mare» vale «mare», «se laver»
/// vale «laver» (29/12/2026). Stesso elenco sul server: eco/particelle.js.
final _particelle = {
  'it': RegExp(r"^(?:(?:il|lo|la|i|gli|le|un|uno|una) |(?:l|un)' ?)"),
  'en': RegExp(r'^(?:to|the|a|an) '),
  'es': RegExp(r'^(?:el|la|los|las|un|una|se) '),
  'pt': RegExp(r'^(?:o|a|os|as|um|uma|se) '),
  'fr': RegExp(r"^(?:(?:le|la|les|un|une|des|se) |(?:l|s)' ?)"),
  'de': RegExp(r'^(?:der|die|das|ein|eine|zu|sich) '),
};

/// La parola senza la particella davanti; uguale se non c'è (o se non resterebbe una parola).
String senzaParticella(String s, String lingua) {
  final n = normalizza(s);
  var r = n.replaceFirst(_particelle[lingua] ?? _particelle['it']!, '');
  if (lingua == 'pt') r = r.replaceFirst(RegExp(r' se$'), ''); // «lavar-se» = «lavar»
  return r.length >= 2 ? r : n;
}

final _dietro = {
  'en': RegExp(r'^(\S{2,}) (?:up|off|out|down|on|in|away|back|over|along|around|after|through|for|into|together|apart|ahead|by|about|across|forward|aside|upon|at|with|to)$'),
  'it': RegExp(r'^(\S{2,}) (?:via|su|giù|giu|fuori|dentro|avanti|indietro|dietro|sopra|sotto|addosso|insieme)$'),
  'de': RegExp(r'^(\S{2,}) (?:auf|ab|an|aus|ein|mit|vor|zu|weg|zurück|zuruck|los|hin|her|nach|um|durch|fest|vorbei|zusammen)$'),
};

/// Verbo e particella dietro: «give up», «andare via», «steh auf» → il verbo; null se la forma non è questa.
/// Sono troppi per un elenco: valgono come il verbo. Stesso elenco sul server: eco/particelle.js.
String? verboConParticella(String s, String lingua) => _dietro[lingua]?.firstMatch(normalizza(s))?.group(1);

/// Le parole che formano un composto («luna di miele» → luna, miele), senza quelle di una o due lettere.
List<String> pezziComposto(String s) => [for (final p in normalizza(s).split(_separatori)) if (p.length >= 3) p];

/// Pulizia del testo scritto dal giocatore.
String normalizza(String s) => latina(s.toLowerCase())
    .replaceAll('’', "'")
    .replaceAll('`', "'")
    // il trattino vale uno spazio: «self-service» = «self service» (29/12/2026)
    .replaceAll(_spazi, ' ')
    .replaceAll(RegExp(r"[^a-zàèéìòùáíóúçâêîôûãõñäöüßëïœæ' ]"), '')
    .trim();

const _straniere = 'āăąåćčďđðēęěėğģıīįķłľļńňņøōőřśšşșťţțūůűųýÿźžżĺŕ';
const _latine = 'aaaaccdddeeeeggiiiklllnnnooorsssstttuuuuyyzzzlr';

/// Lettere che nessuna delle sei tastiere ha, nei nomi propri («Søren», «Čapek», «Ibrahimović»): valgono la lettera
/// semplice. I punti delle iniziali non contano («J.R.R. Tolkien»).
String latina(String s) {
  final b = StringBuffer();
  for (final c in s.replaceAll('.', '').split('')) {
    final i = _straniere.indexOf(c);
    b.write(i >= 0 ? _latine[i] : c == 'þ' ? 'th' : c);
  }
  return b.toString();
}

const _accentate = 'àèéìòùáíóúçâêîôûãõñäöüëïœæß';
const _semplici = 'aeeiouaiouc' 'aeiouaonaoueioas';

/// Toglie gli accenti (solo per confrontare: «perche» = «perché»).
String senzaAccenti(String s) {
  final b = StringBuffer();
  for (final c in s.split('')) {
    final i = _accentate.indexOf(c);
    // œ, æ e ß diventano due lettere (oe, ae, ss)
    b.write(c == 'œ' ? 'oe' : c == 'æ' ? 'ae' : c == 'ß' ? 'ss' : i >= 0 ? _semplici[i] : c);
  }
  return b.toString();
}

/// Distanza tra due parole (quante lettere vanno cambiate, aggiunte o tolte).
int distanza(String a, String b, {int limite = 3}) {
  if ((a.length - b.length).abs() > limite) return limite + 1;
  var prec = List<int>.generate(b.length + 1, (i) => i);
  for (var i = 1; i <= a.length; i++) {
    final cur = List<int>.filled(b.length + 1, 0)..[0] = i;
    var minimo = cur[0];
    for (var j = 1; j <= b.length; j++) {
      final costo = a[i - 1] == b[j - 1] ? 0 : 1;
      cur[j] = [prec[j] + 1, cur[j - 1] + 1, prec[j - 1] + costo].reduce((x, y) => x < y ? x : y);
      if (cur[j] < minimo) minimo = cur[j];
    }
    if (minimo > limite) return limite + 1;
    prec = cur;
  }
  return prec[b.length];
}

/// Plurali regolari di una parola al singolare (solo in avanti, dal singolare:
/// così «case» non diventa mai il plurale di «caso»).
Set<String> formeRegolari(String p) {
  final f = <String>{p};
  void sost(String fine, List<String> nuove) {
    if (p.length > fine.length + 1 && p.endsWith(fine)) {
      final r = p.substring(0, p.length - fine.length);
      for (final n in nuove) {
        f.add(r + n);
      }
    }
  }

  sost('ca', ['che']);
  sost('ga', ['ghe']);
  sost('co', ['chi', 'ci']);
  sost('go', ['ghi', 'gi']);
  sost('cia', ['ce', 'cie']);
  sost('gia', ['ge', 'gie']);
  sost('io', ['i']);
  sost('o', ['i']);
  sost('a', ['e']);
  sost('e', ['i']);
  return f;
}

/// Tasti vicini sulla tastiera italiana (QWERTY): sbagliare di un tasto costa meno di un errore qualsiasi.
const _righeTastiera = ['qwertyuiop', 'asdfghjkl', 'zxcvbnm'];
final Map<String, Set<String>> _vicini = () {
  final m = <String, Set<String>>{};
  for (var r = 0; r < _righeTastiera.length; r++) {
    final riga = _righeTastiera[r];
    for (var i = 0; i < riga.length; i++) {
      final s = m.putIfAbsent(riga[i], () => <String>{});
      if (i > 0) s.add(riga[i - 1]);
      if (i < riga.length - 1) s.add(riga[i + 1]);
      // riga sopra e sotto (sfalsate di mezzo tasto)
      for (final dr in [-1, 1]) {
        final r2 = r + dr;
        if (r2 < 0 || r2 >= _righeTastiera.length) continue;
        final altra = _righeTastiera[r2];
        for (final j in dr < 0 ? [i, i + 1] : [i - 1, i]) {
          if (j >= 0 && j < altra.length) s.add(altra[j]);
        }
      }
    }
  }
  return m;
}();

bool tastiVicini(String a, String b) => _vicini[a]?.contains(b) ?? false;

/// Distanza fra due parole pesata sugli errori tipici del telefono (idea refusi 3, dicembre 2026):
///  - tasto vicino al posto di quello giusto: 0,5
///  - due lettere vicine invertite («pizaz» → «pizza»): 0,5
///  - doppia mancante o di troppo («piza», «pallla»): 0,5
///  - ogni altro errore (lettera sbagliata, in più o in meno): 1
/// Oltre [limite] si ferma subito e restituisce un valore più grande del limite.
double distanzaTastiera(String a, String b, {double limite = 2}) {
  if ((a.length - b.length).abs() > limite * 2) return limite + 1;
  final n = a.length, m = b.length;
  var p2 = List<double>.filled(m + 1, 0); // riga i-2
  var p1 = List<double>.generate(m + 1, (j) => j.toDouble()); // riga i-1
  // inserire o togliere una lettera uguale a quella accanto è una doppia
  double costoIns(String s, int k) => (k > 0 && s[k] == s[k - 1]) || (k + 1 < s.length && s[k] == s[k + 1]) ? .5 : 1;
  for (var j = 1; j <= m; j++) {
    p1[j] = p1[j - 1] + costoIns(b, j - 1);
  }
  for (var i = 1; i <= n; i++) {
    final cur = List<double>.filled(m + 1, 0);
    cur[0] = p1[0] + costoIns(a, i - 1);
    var minimo = cur[0];
    for (var j = 1; j <= m; j++) {
      final x = a[i - 1], y = b[j - 1];
      final sost = x == y ? 0.0 : (tastiVicini(x, y) ? .5 : 1.0);
      var v = p1[j - 1] + sost;
      final canc = p1[j] + costoIns(a, i - 1);
      if (canc < v) v = canc;
      final ins = cur[j - 1] + costoIns(b, j - 1);
      if (ins < v) v = ins;
      if (i > 1 && j > 1 && x == b[j - 2] && a[i - 2] == y && x != y) {
        final tr = p2[j - 2] + .5;
        if (tr < v) v = tr;
      }
      cur[j] = v;
      if (v < minimo) minimo = v;
    }
    if (minimo > limite) return limite + 1;
    p2 = p1;
    p1 = cur;
  }
  return p1[m];
}
