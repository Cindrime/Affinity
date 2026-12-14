import 'dart:convert';
import 'versione_catalogo.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../widget/avatar.dart';
import 'dati.dart';
import 'lingua.dart';

/// Idea 16, 31, 32, 61: stagioni di 4 settimane con una storia di Surrexi (un capitolo a settimana),
/// pass di stagione a 20 livelli con premi estetici e aiuti, medaglia a fine stagione e archivio.
class Capitolo {
  final String _titolo, _testo;
  /// Tema delle missioni della settimana (facoltativo, dicembre 2026).
  final String? tema;
  /// Lo stesso capitolo nelle altre lingue: codice → (titolo, testo).
  final Map<String, (String, String)> lingue;
  const Capitolo(this._titolo, this._testo, [this.tema, this.lingue = const {}]);

  /// Titolo e testo nella lingua del giocatore (italiano se manca la versione).
  String get titolo => lingue[Lingua.codice.value]?.$1 ?? _titolo;
  String get testo => lingue[Lingua.codice.value]?.$2 ?? _testo;
}

class Storia {
  final String _titolo, colore;
  final List<Capitolo> capitoli;
  final Map<String, String> titoli;
  const Storia(this._titolo, this.colore, this.capitoli, [this.titoli = const {}]);

  String get titolo => titoli[Lingua.codice.value] ?? _titolo;
}

typedef ClassificaMese = ({String mese, List<({int pos, String nick, int punti})> primi});

class Stagioni {
  static Future<(List<ClassificaMese>, int)> archivio(Gioco gioco, int pagina) async {
    final risposta = await gioco.server.get('/api/stagioni?pagina=$pagina&limite=3',
        attesa: const Duration(seconds: 15));
    if (risposta.statusCode != 200) throw const FormatException();
    final dati = jsonDecode(utf8.decode(risposta.bodyBytes)) as Map;
    final mesi = <ClassificaMese>[];
    for (final voce in dati['stagioni'] as List) {
      final mese = voce['mese'] as String;
      if (!RegExp(r'^\d{4}-(0[1-9]|1[0-2])$').hasMatch(mese)) throw const FormatException();
      mesi.add((mese: mese, primi: [
        for (final r in (voce['primi'] as List).take(10))
          (pos: r['pos'] as int, nick: r['nick'] as String, punti: r['punti'] as int),
      ]));
    }
    return (mesi, dati['totale'] as int);
  }

  static DateTime inizio = DateTime(2026, 11, 30);
  static int durata = 28;
  static List<Storia> storie = [];

  static const livelliPass = 20, puntiPerLivello = 100;

  static Future<void> carica() async {
    try {
      final j = jsonDecode(await rootBundle.loadString('assets/dati/stagioni.json')) as Map<String, dynamic>;
      if (!catalogoV1(j)) return;
      inizio = DateTime.tryParse(j['inizio'] as String? ?? '') ?? inizio;
      durata = (j['giorni'] as num? ?? 28).toInt();
      storie = [
        for (final s in j['stagioni'] as List) _storia(s as Map<String, dynamic>)
      ];
    } catch (_) { /* Resta disponibile la versione locale dei dati stagionali. */ }
  }

  /// Una stagione di stagioni.json, con le versioni nelle altre lingue (campo «lingue»).
  static Storia _storia(Map<String, dynamic> s) {
    final lingue = (s['lingue'] as Map? ?? const {}).cast<String, dynamic>();
    final capitoli = s['capitoli'] as List;
    return Storia(s['titolo'] as String, s['colore'] as String? ?? '#E9C88D', [
      for (var i = 0; i < capitoli.length; i++)
        Capitolo(capitoli[i]['titolo'] as String, capitoli[i]['testo'] as String, capitoli[i]['tema'] as String?, {
          for (final l in lingue.entries)
            if (l.value is Map && (l.value['capitoli'] as List?)?.length == capitoli.length)
              l.key: ((l.value['capitoli'] as List)[i]['titolo'] as String, (l.value['capitoli'] as List)[i]['testo'] as String),
        }),
    ], {
      for (final l in lingue.entries)
        if (l.value is Map && l.value['titolo'] is String) l.key: l.value['titolo'] as String,
    });
  }

  static int _giorni(DateTime d) => DateTime(d.year, d.month, d.day).difference(inizio).inDays;

  /// Numero della stagione in corso (dalla 1).
  static int numero([DateTime? d]) => (_giorni(d ?? DateTime.now()) ~/ durata).clamp(0, 9999) + 1;

  /// Settimana della stagione in corso (1-4): i capitoli fino a questa sono svelati.
  static int settimana([DateTime? d]) => ((_giorni(d ?? DateTime.now()) % durata) ~/ 7 + 1).clamp(1, 4);

  static int giorniRimasti([DateTime? d]) => durata - (_giorni(d ?? DateTime.now()) % durata);

  static int giorniAlCapitolo([DateTime? d]) => 7 - (_giorni(d ?? DateTime.now()) % 7);

  /// La storia della stagione n (le stagioni oltre quelle scritte ripartono dalla prima).
  static Storia? storia(int n) => storie.isEmpty ? null : storie[(n - 1) % storie.length];

  /// Se è cominciata una stagione nuova, quella vecchia va nell'archivio con la sua medaglia.
  static void assicura(Progressi pr) {
    final n = numero();
    if (pr.stagioneN == n) return;
    if (pr.stagioneN > 0 && pr.stagionePS > 0) {
      final liv = livello(pr.stagionePS);
      pr.archivioStagioni = [
        {'n': pr.stagioneN, 'livello': liv, 'punti': pr.stagionePS, 'medaglia': medaglia(liv)},
        ...pr.archivioStagioni.where((x) => x['n'] != pr.stagioneN),
      ];
    }
    pr.stagioneN = n;
    pr.stagionePS = 0;
    pr.stagioneRitirati = {};
  }

  static int livello(int ps) => (ps ~/ puntiPerLivello).clamp(0, livelliPass);

  /// Idea 31: bronzo dal livello 5, argento dal 12, oro al 20.
  static String? medaglia(int livello) => livello >= 20 ? 'oro' : livello >= 12 ? 'argento' : livello >= 5 ? 'bronzo' : null;

  /// Punti stagione di una partita.
  static int punti(Partita p) => !p.risolta ? 2 : 10 + (5 - p.indiziUsati).clamp(0, 4) * 3 + (p.modo == Modo.daily ? 10 : 0);

  static void partita(Progressi pr, Partita p) {
    assicura(pr);
    pr.stagionePS += punti(p);
  }

  /// Il premio di un livello del pass: (monete, gettoni, scudi, cornice rara?).
  static (int, int, int, bool) premio(int liv) => switch (liv) {
        5 => (0, 3, 0, false),
        10 => (0, 0, 0, true),
        15 => (0, 0, 1, false),
        20 => (300, 0, 0, false),
        _ => (20 + liv * 2, 0, 0, false),
      };

  static String descrizionePremio(int liv) {
    final (m, g, s, c) = premio(liv);
    if (c) return tr('Cornice rara');
    if (g > 0) return trN(g, '{n} gettone', '{n} gettoni');
    if (s > 0) return trN(s, '{n} scudo', '{n} scudi');
    return trN(m, '{n} moneta', '{n} monete');
  }

  /// Ritira il premio di un livello raggiunto. Restituisce la descrizione, o null.
  static Future<String?> ritira(Progressi pr, int liv) async {
    assicura(pr);
    if (liv > livello(pr.stagionePS) || pr.stagioneRitirati.contains(liv)) return null;
    final (m, g, s, c) = premio(liv);
    var testo = descrizionePremio(liv);
    var moneteStagione = m;
    pr.gettoni += g;
    pr.scudi = (pr.scudi + s).clamp(0, Progressi.maxScudi);
    if (c) {
      final rare = [for (final x in Cornice.tutte) if (x.prezzo > 0 && !pr.posseduti.contains(x.id)) x]..shuffle();
      if (rare.isNotEmpty) {
        pr.posseduti.add(rare.first.id);
        testo = tr('Cornice «{nome}»', {'nome': rare.first.nome});
      } else {
        moneteStagione += 200;
        testo = tr('200 monete');
      }
    }
    pr.stagioneRitirati = {...pr.stagioneRitirati, liv};
    await pr.salva();
    await pr.guadagna('stagione', moneteStagione, rif: '${pr.stagioneN}-$liv');
    return testo;
  }
}
