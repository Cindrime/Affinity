import 'dart:math' as math;
import 'aspetto_remoto.dart';
import 'dati.dart';
import 'premi.dart';
import 'lingua.dart';

/// Catalogo Studio (6/12/2026): premi, skin dei personaggi e bundle del negozio creati dal pannello
/// admin, senza una nuova build. Il server li manda nel manifesto di «Modifica aspetto»; le immagini
/// passano dal bundle degli asset con un percorso finto (vedi [AspettoRemoto.percorsoCatalogo]).
///
/// Un premio vinto resta tuo per sempre (anche se l'admin lo ritira o l'evento finisce): la data
/// dello sblocco sta in [Progressi.premiStudio], come per i premi Studio dentro l'app.
class StudioRemoto {
  /// Lingua dei testi (il gioco oggi è in italiano; le altre 5 sono già pronte sul server).
  static String lingua = 'it';

  static String testo(Object? x, [String riserva = '']) {
    if (x is String) return x;
    if (x is Map) return '${x[lingua] ?? x['it'] ?? riserva}';
    return riserva;
  }

  static List<PremioRemoto> get premi => [
        for (final e in AspettoRemoto.premi.entries)
          if (PremioRemoto.categoriaDi('${e.value['tipo']}') != null) PremioRemoto(e.key, e.value),
      ]..sort((a, b) => '${a.dati['pubblicato'] ?? ''}'.compareTo('${b.dati['pubblicato'] ?? ''}'));

  /// I progressi del giocatore (li imposta [applicaSkin] all'avvio e a ogni cambio d'aspetto).
  static Progressi? giocatore;

  /// Premi da mostrare in una scheda della bacheca (badge, medaglie, trofei) o le skin.
  static List<PremioRemoto> di(String categoria, Progressi? p) =>
      [for (final x in premi) if (x.categoria == categoria && x.visibile(p ?? giocatore)) x];

  static PremioRemoto? premio(String id) {
    final v = AspettoRemoto.premi[id];
    return v == null ? null : PremioRemoto(id, v);
  }

  static List<BundleRemoto> get bundle {
    final ora = DateTime.now();
    return [
      for (final e in AspettoRemoto.bundle.entries)
        if (BundleRemoto(e.key, e.value).inVendita(ora)) BundleRemoto(e.key, e.value),
    ];
  }

  /// Le skin indossate (personaggio → id) dai progressi, per [AspettoRemoto].
  static void applicaSkin(Progressi p) {
    giocatore = p;
    AspettoRemoto.scegliSkin({
      for (final e in p.cosmetiche.entries)
        if (e.key.startsWith('skin_')) e.key.substring(5): e.value,
    });
  }
}

/// Un premio del catalogo: si comporta come quelli Studio dentro l'app (bacheca, banner, sblocco raro).
class PremioRemoto extends PremioStudio {
  final Map<String, dynamic> dati;
  PremioRemoto(String id, this.dati)
      : super(id, categoriaDi('${dati['tipo']}') ?? 'badge', StudioRemoto.testo(dati['nome'], 'Premio'),
            rarita.contains(dati['rarita']) ? '${dati['rarita']}' : tr('Rara'), Misura.risolti, _soglia(dati));

  static int _soglia(Map<String, dynamic> d) {
    final r = d['regola'];
    final s = r is Map ? r['soglia'] : null;
    return s is num && s >= 1 ? s.toInt() : 1;
  }

  static String? categoriaDi(String tipo) => switch (tipo) {
        'emblema' => 'badge',
        'medaglia' => 'medaglie',
        'trofeo' || 'coppa' || 'traguardo' => 'trofei',
        'skin' => 'skin',
        // fase 2 (7/12/2026): sfondi del profilo (anche animati) e ritratti creati con l'IA
        'sfondo' => 'sfondi',
        'ritratto' => 'ritratti',
        _ => null,
      };

  String get tipo => '${dati['tipo']}';
  String get misuraRemota => '${(dati['regola'] as Map?)?['misura'] ?? 'manuale'}';
  int? get prezzo => dati['prezzo'] is num ? (dati['prezzo'] as num).toInt() : null;
  bool get ritirato => dati['stato'] == 'ritirato';
  DateTime? get dal => DateTime.tryParse('${dati['dal'] ?? ''}');
  DateTime? get al => DateTime.tryParse('${dati['al'] ?? ''}');
  String? get personaggio => dati['personaggio'] as String?;
  bool get evento => dati['evento'] == true;

  /// Impronta del video dello sfondo animato (LTX), se c'è.
  String? get video => dati['video'] is String ? dati['video'] as String : null;

  @override
  String get immagine => tipo == 'skin' ? AspettoRemoto.percorsoCatalogo(id, 'base') : AspettoRemoto.percorsoCatalogo(id);

  /// Nel periodo in cui si può vincere o comprare.
  bool inPeriodo([DateTime? ora]) {
    final t = ora ?? DateTime.now();
    return !ritirato && (dal == null || !t.isBefore(dal!)) && (al == null || t.isBefore(al!));
  }

  /// Si vede se è tuo, oppure se è ancora ottenibile (gli eventi futuri restano nascosti).
  bool visibile(Progressi? p) => (p != null && vinto(p)) || inPeriodo();

  @override
  int valore(Progressi p) => switch (misuraRemota) {
        'manuale' => 0,
        'tema' => p.perTema['${(dati['regola'] as Map?)?['tema']}']?[1] ?? 0,
        'accessi' => p.accessoSerie,
        'stelleAvventura' => p.avventura.values.fold(0, (s, x) => s + x),
        'partiteEvento' => _nelPeriodo(p, soloVinte: false),
        'vittorieEvento' => _nelPeriodo(p, soloVinte: true),
        final m => Misura.values.where((x) => x.name == m).map((x) => valoreMisura(p, x)).firstOrNull ?? 0,
      };

  /// Partite (o vittorie) giocate durante l'evento, dallo storico delle ultime 150.
  int _nelPeriodo(Progressi p, {required bool soloVinte}) {
    final a = dal?.toLocal(), z = al?.toLocal();
    if (a == null || z == null) return 0;
    var n = 0;
    for (final s in p.storico) {
      final q = DateTime.tryParse('${s['q'] ?? ''}');
      if (q == null || q.isBefore(a) || !q.isBefore(z)) continue;
      if (!soloVinte || s['r'] == true) n++;
    }
    return n;
  }

  /// Tuo se già sbloccato (anche dopo la fine dell'evento), comprato o regalato, oppure se adesso
  /// hai raggiunto la regola durante il periodo.
  @override
  bool vinto(Progressi p) =>
      (p.premiStudio?.containsKey(id) ?? false) ||
      p.posseduti.contains(id) ||
      (misuraRemota != 'manuale' && inPeriodo() && valore(p) >= soglia);

  @override
  double avanzamento(Progressi p) => misuraRemota == 'manuale' ? 0 : math.min(1, valore(p) / soglia).toDouble();

  @override
  String get come {
    final t = StudioRemoto.testo(dati['come']);
    if (t.trim().isNotEmpty) return t;
    final s = soglia;
    return switch (misuraRemota) {
      'manuale' => tr('Premio speciale di Allusive'),
      'tema' => tr('Risolvi {s} enigmi del tema {tema}', {'s': s, 'tema': (dati['regola'] as Map?)?['tema']}),
      'accessi' => tr('Entra in Allusive {s} giorni di fila', {'s': s}),
      'stelleAvventura' => tr('Raccogli {s} stelle nell\'Avventura', {'s': s}),
      'partiteEvento' => tr('Gioca {s} partite durante l\'evento', {'s': s}),
      'vittorieEvento' => tr('Risolvi {s} enigmi durante l\'evento', {'s': s}),
      final m => PremioStudio(id, categoria, nome, this.rarita, Misura.values.firstWhere((x) => x.name == m, orElse: () => Misura.risolti), s).come,
    };
  }

  /// Fine dell'evento da mostrare («fino al 6/1»), se c'è.
  String? get scadenza {
    final z = al?.toLocal();
    if (z == null || ritirato) return null;
    final ultimo = z.subtract(const Duration(minutes: 1));
    return tr('fino al {day}/{month}', {'day': ultimo.day, 'month': ultimo.month});
  }
}

/// Un bundle del negozio creato dal pannello: si paga con le monete del gioco.
class BundleRemoto {
  final String id;
  final Map<String, dynamic> dati;
  const BundleRemoto(this.id, this.dati);

  String get nome => StudioRemoto.testo(dati['nome'], tr('Bundle'));
  String get descrizione => StudioRemoto.testo(dati['descrizione']);
  String get immagine => AspettoRemoto.percorsoCatalogo(id);
  int get prezzo => (dati['prezzo'] as num?)?.toInt() ?? 0;
  int? get valore => (dati['valore'] as num?)?.toInt();
  bool get unaVolta => dati['limite'] == 1;
  DateTime? get al => DateTime.tryParse('${dati['al'] ?? ''}');
  List<Map<String, dynamic>> get contenuto => [
        for (final c in (dati['contenuto'] as List? ?? const []))
          if (c is Map) Map<String, dynamic>.from(c),
      ];

  bool inVendita(DateTime ora) {
    final a = DateTime.tryParse('${dati['dal'] ?? ''}');
    return (a == null || !ora.isBefore(a)) && (al == null || ora.isBefore(al!));
  }

  /// Sconto in percentuale rispetto al valore pieno (null se non c'è).
  int? get sconto {
    final v = valore;
    if (v == null || v <= prezzo || v == 0) return null;
    return ((1 - prezzo / v) * 100).round();
  }

  String get chiaveAcquisto => 'bundle:$id';
  bool comprato(Progressi p) => p.posseduti.contains(chiaveAcquisto);

  /// Una riga leggibile per ogni cosa dentro.
  List<String> righe(String Function(String id) nomeOggetto) => [
        for (final c in contenuto)
          switch (c['tipo']) {
            'gettoni' => tr('{n} gettoni indizio', {'n': c['n']}),
            'scudi' => trN(c['n'] as num, '{n} scudo serie', '{n} scudi serie'),
            _ => nomeOggetto('${c['id']}'),
          },
      ];

  /// Consegna il contenuto dopo il pagamento.
  void consegna(Progressi p) {
    for (final c in contenuto) {
      switch (c['tipo']) {
        case 'gettoni':
          p.gettoni += (c['n'] as num).toInt();
        case 'scudi':
          p.scudi = math.min(Progressi.maxScudi, p.scudi + (c['n'] as num).toInt());
        case 'oggetto':
          p.posseduti.add('${c['id']}');
      }
    }
    if (unaVolta) p.posseduti.add(chiaveAcquisto);
  }
}
