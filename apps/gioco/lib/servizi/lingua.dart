/// Lingue di Allusive (dicembre 2026): italiano, inglese, spagnolo, portoghese (Brasile),
/// francese, tedesco.
///
/// Come funziona: nel codice i testi restano scritti in italiano dentro `tr('...')`.
/// L'italiano è anche la chiave: `assets/lingue/en.json` (e le altre) dicono come si dice
/// quella frase nell'altra lingua. Se una frase manca nel file si vede l'italiano, così
/// niente si rompe mentre le traduzioni vengono completate.
///
/// I valori che cambiano si scrivono tra graffe: `tr('Alle {ora}:00', {'ora': 9})`.
/// La lingua si sceglie da sola dal telefono la prima volta (se il telefono è in una
/// lingua che non abbiamo si parte in inglese) e si cambia in Impostazioni → Lingua.
library;
import 'versione_catalogo.dart';
import 'singolari_6a.dart';
import 'aspetto_remoto.dart' show AspettoRemoto;

import 'dart:convert';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart' show Element, WidgetsBinding;
import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

class Lingua {
  Lingua._();

  /// Le lingue del gioco, nell'ordine in cui si vedono in Impostazioni.
  static const supportate = ['it', 'en', 'es', 'pt', 'fr', 'de'];

  /// Il nome di ogni lingua scritto in quella lingua (si riconosce anche senza capire le altre).
  static const nomi = {
    'it': 'Italiano',
    'en': 'English',
    'es': 'Español',
    'pt': 'Português (Brasil)',
    'fr': 'Français',
    'de': 'Deutsch',
  };

  /// Le lingue ancora in prova: si vedono con «beta» accanto al nome.
  static const beta = {'es', 'pt', 'fr', 'de'};

  static const _chiave = 'allusive-lingua';

  /// La lingua in uso. L'app si ricostruisce quando cambia.
  static final codice = ValueNotifier<String>('it');

  /// Vero se il giocatore l'ha scelta a mano (altrimenti segue il telefono).
  static bool sceltaAMano = false;

  static Map<String, String> _testi = const {};

  /// Una frase tra virgolette giuste per la lingua: «…» (it, es, pt, fr), “…” (en), „…“ (de).
  /// Le virgolette già dentro la frase diventano quelle interne: «“Colazione”: 3 su 3», mai ««Colazione»: 3 su 3».
  static String cita(String frase) => switch (codice.value) {
    'en' => '“${frase.replaceAll(RegExp('[“«„]'), '‘').replaceAll(RegExp('[”»]'), '’')}”',
    'de' => '„${frase.replaceAll(RegExp('[„«]'), '‚').replaceAll(RegExp('[“”»]'), '‘')}“',
    _ => '«${frase.replaceAll('«', '“').replaceAll('»', '”')}»',
  };
  static Locale get locale => codice.value == 'pt' ? const Locale('pt', 'BR') : Locale(codice.value);

  static List<Locale> get locali => [for (final c in supportate) c == 'pt' ? const Locale('pt', 'BR') : Locale(c)];

  /// Dalla lingua del telefono a una delle nostre: portoghese di Portogallo → pt (Brasile),
  /// qualsiasi altra lingua che non abbiamo → inglese.
  /// Andrei (7/12/2026): l'app parte nella lingua del telefono, inglese se non è tra le 6;
  /// la scelta a mano nelle Impostazioni vince sempre.
  static const seguiTelefono = true;

  static String daTelefono([List<Locale>? preferite]) {
    final elenco = preferite ?? PlatformDispatcher.instance.locales;
    for (final l in elenco) {
      final c = l.languageCode.toLowerCase();
      if (supportate.contains(c)) return c;
    }
    return 'en';
  }

  /// Da chiamare una volta all'avvio, prima di mostrare testi.
  static Future<void> carica([SharedPreferences? prefs]) async {
    final p = prefs ?? await SharedPreferences.getInstance();
    final salvata = p.getString(_chiave);
    sceltaAMano = salvata != null && supportate.contains(salvata);
    await _usa(sceltaAMano ? salvata! : (seguiTelefono ? daTelefono() : 'it'));
  }

  /// Cambia lingua dalle Impostazioni e la ricorda.
  static Future<void> scegli(String c) async {
    if (!supportate.contains(c)) return;
    final p = await SharedPreferences.getInstance();
    await p.setString(_chiave, c);
    sceltaAMano = true;
    await _usa(c);
  }

  static Future<void> _usa(String c) async {
    _testi = c == 'it' ? const {} : await _leggi(c);
    codice.value = c;
    _ridisegnaTutto();
  }

  /// I testi sono scritti dentro i widget: dopo il cambio si ridisegna ogni schermata
  /// aperta, senza perdere la partita in corso o la pagina in cui si è.
  static void _ridisegnaTutto() {
    final radice = WidgetsBinding.instance.rootElement;
    if (radice == null) return;
    void segna(Element e) {
      e.markNeedsBuild();
      e.visitChildren(segna);
    }
    radice.visitChildren(segna);
  }

  static Future<Map<String, String>> _leggi(String c) async {
    try {
      final m = jsonDecode(await rootBundle.loadString('assets/lingue/$c.json')) as Map<String, dynamic>;
      return testiCatalogo(m, c);
    } catch (_) {
      return const {};
    }
  }

  /// Solo per le prove: imposta i testi senza leggere i file.
  @visibleForTesting
  static void perProve(String c, Map<String, String> testi) {
    _testi = testi;
    codice.value = c;
  }

  static String traduci(String italiano, [Map<String, Object?>? valori]) {
    var s = AspettoRemoto.testo(codice.value, italiano) ?? testoBadge(codice.value, italiano, valori?['n']) ?? _testi[italiano] ?? italiano;
    if (valori != null && valori.isNotEmpty) {
      s = s.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
        final k = m.group(1)!;
        return valori.containsKey(k) ? '${valori[k]}' : m.group(0)!;
      });
      if (valori.values.any((v) => v == 1 || v == '1')) s = singolari(s, codice.value);
    }
    return s;
  }

  /// «1 tentativi» → «1 tentativo» (QA 7/12: «in 1 tentativi», «con 1 indizi», «serie di 1 giorni»…).
  /// Tocca solo un 1 isolato seguito da una delle parole note, nella lingua [lingua].
  static String singolari(String s, String lingua) {
    final m = _singolare[lingua];
    if (m == null || !s.contains('1')) return s;
    if (lingua == 'it') s = s.replaceAll(RegExp(r'\bMancano (1 )'), 'Manca 1 ');
    return s.replaceAllMapped(RegExp(r'(?<![\d.,])1 (\p{L}+)', unicode: true), (x) {
      final w = x.group(1)!, sing = m[w] ?? m[w.toLowerCase()];
      return sing == null ? x.group(0)! : '1 ${w[0] == w[0].toUpperCase() && w[0] != w[0].toLowerCase() ? sing[0].toUpperCase() + sing.substring(1) : sing}';
    });
  }

  static const _singolare = <String, Map<String, String>>{
    'it': {'tentativi': 'tentativo', 'indizi': 'indizio', 'giorni': 'giorno', 'stelle': 'stella', 'vittorie': 'vittoria',
      'partite': 'partita', 'parole': 'parola', 'monete': 'moneta', 'punti': 'punto', 'enigmi': 'enigma', 'anelli': 'anello',
      'secondi': 'secondo', 'minuti': 'minuto', 'giocatori': 'giocatore', 'amici': 'amico', 'volte': 'volta', 'gettoni': 'gettone',
      'sconfitte': 'sconfitta', 'duelli': 'duello', 'livelli': 'livello', 'ore': 'ora'},
    'en': {'tries': 'try', 'attempts': 'attempt', 'guesses': 'guess', 'clues': 'clue', 'hints': 'hint', 'days': 'day', 'stars': 'star',
      'wins': 'win', 'games': 'game', 'words': 'word', 'coins': 'coin', 'points': 'point', 'puzzles': 'puzzle', 'riddles': 'riddle',
      'seconds': 'second', 'minutes': 'minute', 'players': 'player', 'friends': 'friend', 'times': 'time', 'tokens': 'token',
      'losses': 'loss', 'duels': 'duel', 'levels': 'level', 'hours': 'hour', 'links': 'link'},
    'es': {'intentos': 'intento', 'pistas': 'pista', 'días': 'día', 'estrellas': 'estrella', 'victorias': 'victoria',
      'partidas': 'partida', 'palabras': 'palabra', 'monedas': 'moneda', 'puntos': 'punto', 'enigmas': 'enigma',
      'segundos': 'segundo', 'minutos': 'minuto', 'jugadores': 'jugador', 'amigos': 'amigo', 'veces': 'vez', 'horas': 'hora'},
    'pt': {'tentativas': 'tentativa', 'dicas': 'dica', 'pistas': 'pista', 'dias': 'dia', 'estrelas': 'estrela', 'vitórias': 'vitória',
      'partidas': 'partida', 'palavras': 'palavra', 'moedas': 'moeda', 'pontos': 'ponto', 'enigmas': 'enigma',
      'segundos': 'segundo', 'minutos': 'minuto', 'jogadores': 'jogador', 'amigos': 'amigo', 'vezes': 'vez', 'horas': 'hora'},
    'fr': {'essais': 'essai', 'tentatives': 'tentative', 'indices': 'indice', 'jours': 'jour', 'étoiles': 'étoile',
      'victoires': 'victoire', 'parties': 'partie', 'mots': 'mot', 'pièces': 'pièce', 'points': 'point', 'énigmes': 'énigme',
      'secondes': 'seconde', 'minutes': 'minute', 'joueurs': 'joueur', 'amis': 'ami', 'fois': 'fois', 'heures': 'heure'},
    'de': {'versuchen': 'Versuch', 'versuche': 'Versuch', 'hinweisen': 'Hinweis', 'hinweise': 'Hinweis', 'tage': 'Tag', 'tagen': 'Tag',
      'sterne': 'Stern', 'sternen': 'Stern', 'siege': 'Sieg', 'spiele': 'Spiel', 'spielen': 'Spiel', 'wörter': 'Wort', 'münzen': 'Münze',
      'punkte': 'Punkt', 'punkten': 'Punkt', 'rätsel': 'Rätsel', 'sekunden': 'Sekunde', 'minuten': 'Minute', 'freunde': 'Freund',
      'freunden': 'Freund', 'stunden': 'Stunde'},
  };

  /// Numero con decimali: punto in inglese (21.21), virgola nelle altre lingue (21,21).
  static String decimale(num n, int cifre) {
    final s = n.toStringAsFixed(cifre);
    return codice.value == 'en' ? s : s.replaceAll('.', ',');
  }

  /// Numero con il separatore delle migliaia giusto per la lingua (1.234 / 1,234 / 1 234).
  static String numero(num n) {
    final intero = n.round().abs().toString();
    final sep = switch (codice.value) { 'en' => ',', 'fr' => ' ', _ => '.' };
    final b = StringBuffer(n < 0 ? '-' : '');
    for (var i = 0; i < intero.length; i++) {
      if (i > 0 && (intero.length - i) % 3 == 0) b.write(sep);
      b.write(intero[i]);
    }
    return b.toString();
  }
}

/// Il testo nella lingua del giocatore. Si scrive sempre la frase italiana:
/// `tr('Impostazioni')`, `tr('Hai {n} monete', {'n': monete})`.
String tr(String italiano, [Map<String, Object?>? valori]) => Lingua.traduci(italiano, valori);

/// Singolare o plurale: `trN(n, 'Hai {n} moneta', 'Hai {n} monete')`.
/// Le frasi italiane fanno da chiave anche qui, quindi ogni lingua ha la sua forma.
String trN(num n, String uno, String molti, [Map<String, Object?>? altri]) =>
    Lingua.traduci(n == 1 || (n == 0 && Lingua.codice.value == 'fr') ? uno : molti, {'n': Lingua.numero(n), ...?altri});
