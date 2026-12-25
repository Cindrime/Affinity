import 'package:flutter/material.dart';
import 'cosmetici.dart' show sceltaCosmetica;
import '../servizi/dati.dart';
import '../servizi/premi.dart';
import '../servizi/stagioni.dart';
import '../servizi/studio_remoto.dart';
import '../tema.dart';
import 'avatar.dart' show Titolo;
import 'premio_laterale.dart';
import 'sblocco_raro.dart';
import '../servizi/lingua.dart';
import '../servizi/grafica_nuova.dart';

/// Skin dell'orbe dell'affinità (si comprano nel negozio).
class SkinOrbe {
  final String id, _nome;
  final int prezzo;
  const SkinOrbe(this.id, this._nome, this.prezzo);
  String get nome => tr(_nome);

  /// Immagine intera (per il negozio) e trama rotonda (dentro l'orbe).
  String get immagine => id == 'classico' ? kImgSfondo : 'assets/grafica/skin/$id.webp';
  String get trama => id == 'classico' ? kImgSfondo : 'assets/grafica/skin/${id}_trama.webp';

  // no-tr: inizio (nomi tradotti dove si mostrano)
  static const tutte = [
    SkinOrbe('classico', 'Orizzonte', 0),
    SkinOrbe('orbe_nebulosa', 'Nebulosa', 250),
    SkinOrbe('orbe_aurora', 'Aurora', 300),
    SkinOrbe('orbe_galassia', 'Galassia', 400),
    SkinOrbe('orbe_ghiaccio', 'Cristallo', 450),
    SkinOrbe('orbe_buco_nero', 'Buco nero', 550),
    SkinOrbe('orbe_sole', 'Sole d\'oro', 650),
    // grafica nuova (dicembre 2026)
    SkinOrbe('orbe_lucciole', 'Lucciole', 350),
    SkinOrbe('orbe_oceano', 'Oceano', 400),
    SkinOrbe('orbe_cristallo_rosa', 'Cristallo rosa', 450),
    SkinOrbe('orbe_tempesta', 'Tempesta', 500),
    SkinOrbe('orbe_fenice', 'Fenice', 600),
    SkinOrbe('orbe_infinito', 'Infinito', 700),
  ];
  // no-tr: fine
  static SkinOrbe per(String id) => tutte.firstWhere((s) => s.id == id, orElse: () => tutte.first);
}

/// Sfondi del gioco (dietro a tutte le schermate).
class SfondoGioco {
  final String id, _nome;
  final int prezzo;
  const SfondoGioco(this.id, this._nome, this.prezzo);
  String get nome => tr(_nome);
  String? get immagine => id == 'classico' ? null : 'assets/grafica/sfondi/$id.jpg';
  // «Cosmo» (lo sfondo di base) si mostra col cielo dell'universo di Allusive: prima nello Shop aveva il tramonto
  // e sembrava scambiato con «Orizzonte» (giro da giocatore nuovo, 18/12/2026)
  String get anteprima => immagine ?? kImgArte('affinity_universo');

  // no-tr: inizio (nomi tradotti dove si mostrano)
  static const tutti = [
    SfondoGioco('classico', 'Cosmo', 0),
    SfondoGioco('sfondo_orizzonte', 'Orizzonte', 300),
    SfondoGioco('sfondo_aurora', 'Aurora', 400),
    SfondoGioco('sfondo_nebulosa', 'Nebulosa', 500),
  ];
  // no-tr: fine
  static SfondoGioco per(String id) => tutti.firstWhere((s) => s.id == id, orElse: () => tutti.first);
}

/// Applica la skin e lo sfondo scelti (orbe e Cosmo li leggono da [Aspetto]).
void applicaAspetto(Progressi pr) {
  Aspetto.orbe = SkinOrbe.per(pr.skin).trama;
  Aspetto.sfondo = SfondoGioco.per(pr.sfondo).immagine;
  Aspetto.tema = sceltaCosmetica(pr, 'temi')?.colore;
  Aspetto.sfera = sceltaCosmetica(pr, 'sfere')?.colore;
  StudioRemoto.applicaSkin(pr);
}

/// L'emblema del grado (dal più basso al più alto, come [Progressi.gradi]).
const _emblemi = [
  'recluta', 'apprendista', 'esploratore', 'cercatore', 'associatore',
  'stratega', 'maestro', 'gran_maestro', 'mente_cosmica', 'leggenda', 'infinity',
];
String kImgEmblema(int gradoIndice) => 'assets/grafica/emblemi/grado_${_emblemi[gradoIndice.clamp(0, _emblemi.length - 1)]}.webp';

/// Annuncia con un banner laterale i trofei appena vinti (uno dopo l'altro).
Future<void> annunciaTrofei(BuildContext context, Progressi p) async {
  final vinti = [for (final t in Trofeo.tutti) if (t.vinto(p)) t];
  if (p.trofeiVisti == null) {
    p.trofeiVisti = {for (final t in vinti) t.id};
    await p.salva();
    return;
  }
  final nuovi = [for (final t in vinti) if (!p.trofeiVisti!.contains(t.id)) t];
  final studio = await _premiStudioNuovi(p);
  final titoli = await _titoliNuovi(p);
  if (nuovi.isEmpty && studio.isEmpty && titoli.isEmpty) return;
  p.trofeiVisti!.addAll(nuovi.map((t) => t.id));
  await p.salva();
  // i titoli arrivano da soli (8/12/2026, non stanno nello Shop): avviso e, se non ne usi
  // nessuno, il nuovo si mette subito sotto il nome
  for (final t in titoli) {
    if (!context.mounted) return;
    PremioLaterale.mostra(context, titolo: tr('Nuovo titolo!'), testo: t.testo, icona: Icons.workspace_premium);
    await Future<void>.delayed(const Duration(milliseconds: 3900));
  }
  for (final t in nuovi) {
    if (!context.mounted) return;
    PremioLaterale.mostra(context, titolo: t.coppa ? tr('Nuova coppa!') : tr('Nuova medaglia!'), testo: t.nome, immagine: t.immagine);
    await Future<void>.delayed(const Duration(milliseconds: 3900));
  }
  // i rari (Epica e oltre) a schermo intero, al massimo 2; gli altri col banner, al massimo 3:
  // il resto si vede nella bacheca
  final rari = [for (final x in studio) if (rarita.indexOf(x.rarita) >= 3) x];
  for (final x in rari.take(2)) {
    if (!context.mounted) return;
    await mostraSbloccoRaro(context, x);
  }
  for (final x in studio.where((x) => !rari.contains(x)).take(3)) {
    if (!context.mounted) return;
    PremioLaterale.mostra(context, titolo: _titoloStudio(x), testo: '${x.nome} · ${x.raritaNome}', immagine: x.immagine);
    await Future<void>.delayed(const Duration(milliseconds: 3900));
  }
}

String _titoloStudio(PremioStudio x) => switch (x.categoria) {
      'badge' => tr('Nuovo badge!'),
      'medaglie' => tr('Nuova medaglia!'),
      'trofei' => x is PremioRemoto && x.tipo == 'coppa' ? tr('Nuova coppa!') : x is PremioRemoto && x.tipo == 'traguardo' ? tr('Nuovo traguardo!') : tr('Nuovo trofeo!'),
      'skin' => tr('Nuova skin!'),
      'cornici' => tr('Nuova cornice!'),
      _ => tr('Nuovo ritratto!'),
    };

/// Titoli di merito appena raggiunti (segnati in [Progressi.trofeiVisti] come «titolo:id»).
/// La prima volta li segna tutti senza annunciarli, così non piovono avvisi per titoli già avuti.
Future<List<Titolo>> _titoliNuovi(Progressi p) async {
  final visti = p.trofeiVisti!;
  final avuti = [for (final t in [...Titolo.tutti, ...Titolo.premi]) if (t.sbloccato(p)) t];
  if (!visti.contains('titoli:inizio')) {
    visti..add('titoli:inizio')..addAll(avuti.map((t) => 'titolo:${t.id}'));
    await p.salva();
    return const [];
  }
  final nuovi = [for (final t in avuti) if (!visti.contains('titolo:${t.id}')) t];
  if (nuovi.isEmpty) return const [];
  visti.addAll(nuovi.map((t) => 'titolo:${t.id}'));
  if (p.titolo.isEmpty) p.titolo = nuovi.last.testo;
  await p.salva();
  return nuovi;
}

/// Segna con la data i premi Studio appena vinti. La prima volta li segna tutti senza annunciarli.
Future<List<PremioStudio>> _premiStudioNuovi(Progressi p) async {
  final ora = DateTime.now().millisecondsSinceEpoch;
  final vinti = [for (final x in premiTutti) if (x.vinto(p)) x];
  if (p.premiStudio == null) {
    p.premiStudio = {for (final x in vinti) x.id: ora};
    await p.salva();
    return const [];
  }
  final nuovi = [for (final x in vinti) if (!p.premiStudio!.containsKey(x.id)) x];
  for (final x in nuovi) {
    p.premiStudio![x.id] = ora;
  }
  // i più rari per primi
  nuovi.sort((a, b) => rarita.indexOf(b.rarita).compareTo(rarita.indexOf(a.rarita)));
  return nuovi;
}

/// Coppe e medaglie della bacheca: si vincono giocando.
class Trofeo {
  final String id, nome, come;
  final bool coppa;
  final bool Function(Progressi) vinto;
  /// Grafica nuova: percorso dell'immagine quando non segue la regola di sempre.
  final String? percorso;
  const Trofeo(this.id, this.nome, this.come, this.vinto, {this.coppa = false, this.percorso});
  String get immagine => percorso ?? 'assets/grafica/${coppa ? 'coppe' : 'medaglie'}/$id.webp';

  /// Premi della grafica nuova che il gioco non assegna ancora da solo: li dà il server (o l'admin)
  /// mettendoli fra i posseduti, come le coppe della lega.
  static bool Function(Progressi) _dato(String id) => (p) => p.posseduti.contains(id);
  static const _livelli = ['bronzo', 'argento', 'oro', 'leggendario'];
  static String _nomeLivello(int i) => [tr('bronzo'), tr('argento'), tr('oro'), tr('leggendario')][i];

  /// Stagioni (passate o in corso) in cui il pass è arrivato almeno a [livelli].
  static int _stagioni(Progressi p, int livelli) {
    var n = p.archivioStagioni.where((s) => p.stagioneN != s['n'] && ((s['livello'] ?? 0) as num) >= livelli).length;
    if (Stagioni.livello(p.stagionePS) >= livelli) n++;
    return n;
  }

  static bool _stagione(Progressi p, int livelli) => _stagioni(p, livelli) > 0;

  // getter e non campo: i nomi seguono la lingua anche dopo un cambio in Impostazioni
  static List<Trofeo> get tutti => <Trofeo>[
    Trofeo('coppa_lega_oro', tr('Coppa d\'oro'), tr('1° posto nella lega della settimana'), (p) => p.posseduti.contains('coppa_lega_oro'), coppa: true),
    Trofeo('coppa_lega_argento', tr('Coppa d\'argento'), tr('2° posto nella lega della settimana'), (p) => p.posseduti.contains('coppa_lega_argento'),
        coppa: true),
    Trofeo('coppa_lega_bronzo', tr('Coppa di bronzo'), tr('3° posto nella lega della settimana'), (p) => p.posseduti.contains('coppa_lega_bronzo'),
        coppa: true),
    Trofeo('coppa_torneo', tr('Coppa del torneo'), tr('Sul podio del torneo del weekend'), (p) => p.posseduti.contains('coppa_torneo'), coppa: true),
    Trofeo('coppa_daily_7', tr('Luna dei 7 giorni'), tr('Daily risolto 7 giorni di fila'), (p) => p.recordSerie >= 7, coppa: true),
    Trofeo('coppa_stagione', tr('Coppa delle stagioni'), tr('Pass completato in 2 stagioni'), (p) => _stagioni(p, 20) >= 2, coppa: true),
    Trofeo('coppa_campione', tr('Coppa del campione'), tr('Diventa Leggenda di Allusive'), (p) => p.gradoIndice >= Progressi.gradi.length - 1,
        coppa: true),
    Trofeo('medaglia_prima_parola', tr('Prima parola'), tr('Risolvi il tuo primo enigma'), (p) => p.vittorie >= 1),
    Trofeo('medaglia_perfetto', tr('Colpo perfetto'), tr('Indovina al primo tentativo col primo indizio'), (p) => p.perfetti >= 1),
    Trofeo('medaglia_serie_30', tr('Fiamma dei 30'), tr('Daily risolto 30 giorni di fila'), (p) => p.recordSerie >= 30),
    Trofeo('medaglia_filo', tr('Filo d\'oro'), tr('Vinci 100 partite'), (p) => p.vittorie >= 100),
    Trofeo('medaglia_detective', tr('Detective'), tr('Risolvi 25 enigmi con al massimo 2 indizi'), (p) => p.risoltiConPoco >= 25),
    Trofeo('medaglia_amicizia', tr('Amicizia'), tr('Gioca una sfida con un amico'), (p) => p.posseduti.contains('medaglia_amicizia')),
    Trofeo('medaglia_stagione_bronzo', tr('Stagione · bronzo'), tr('Livello 5 del pass di una stagione'), (p) => _stagione(p, 5)),
    Trofeo('medaglia_stagione_argento', tr('Stagione · argento'), tr('Livello 12 del pass di una stagione'), (p) => _stagione(p, 12)),
    Trofeo('medaglia_stagione_oro', tr('Stagione · oro'), tr('Pass di una stagione completato'), (p) => _stagione(p, 20)),
    ..._nuovi,
  ];

  /// Grafica nuova (dicembre 2026): badge di traguardo a livelli, coppe a livelli, medaglie, trofei,
  /// badge speciali. Entrano in bacheca solo se l'immagine c'è nella build.
  static List<Trofeo> get _nuovi {
    String badge(String tema, int i) => 'assets/grafica/badge/badge_${tema}_${_livelli[i]}.png';
    final temi = <(String, String, String Function(int), List<int>, int Function(Progressi)?)>[
      ('parole', tr('Parole'), (n) => tr('Risolvi {n} enigmi', {'n': n}), [50, 250, 1000, 5000], (p) => p.vittorie),
      ('daily', tr('Daily'), (n) => tr('Gioca il Daily in {n} giorni diversi', {'n': n}), [10, 50, 150, 365], (p) => p.giorniDaily.length),
      ('detective', tr('Detective'), (n) => tr('Risolvi {n} casi Detective', {'n': n}), [1, 5, 15, 40], null),
      ('party', tr('Party'), (n) => tr('Vinci {n} partite Party', {'n': n}), [5, 25, 100, 300], null),
      ('amici', tr('Amici'), (n) => tr('Gioca {n} sfide con gli amici', {'n': n}), [3, 15, 50, 150], null),
      ('tornei', tr('Tornei'), (n) => tr('Gioca {n} tornei', {'n': n}), [1, 10, 30, 100], null),
      ('poliglotta', tr('Poliglotta'), (n) => tr('Risolvi enigmi in {n} lingue', {'n': n}), [2, 3, 4, 6], null),
    ];
    final coppe = <(String, String, String, bool Function(Progressi))>[
      ('coppa_lega_leggendaria', tr('Coppa leggendaria'), tr('1° posto nella lega più alta'), _dato('coppa_lega_leggendaria')),
      ('coppa_torneo_bronzo', tr('Coppa del torneo · bronzo'), tr('3° posto in un torneo'), _dato('coppa_torneo_bronzo')),
      ('coppa_torneo_argento', tr('Coppa del torneo · argento'), tr('2° posto in un torneo'), _dato('coppa_torneo_argento')),
      ('coppa_torneo_leggendario', tr('Coppa del torneo · leggendaria'), tr('Vinci un torneo mondiale'), _dato('coppa_torneo_leggendario')),
      ('coppa_stagione_bronzo', tr('Coppa delle stagioni · bronzo'), tr('Livello 10 del pass di una stagione'), (p) => _stagione(p, 10)),
      ('coppa_stagione_argento', tr('Coppa delle stagioni · argento'), tr('Pass di una stagione completato'), (p) => _stagione(p, 20)),
      ('coppa_stagione_leggendaria', tr('Coppa delle stagioni · leggendaria'), tr('Pass completato in 5 stagioni'), (p) => _stagioni(p, 20) >= 5),
      ('coppa_party_bronzo', tr('Coppa Party · bronzo'), tr('3° posto in un torneo Party'), _dato('coppa_party_bronzo')),
      ('coppa_party_argento', tr('Coppa Party · argento'), tr('2° posto in un torneo Party'), _dato('coppa_party_argento')),
      ('coppa_party_oro', tr('Coppa Party · oro'), tr('Vinci un torneo Party'), _dato('coppa_party_oro')),
    ];
    final medaglie = <(String, String, String, bool Function(Progressi))>[
      ('medaglia_prima_vittoria', tr('Prima vittoria'), tr('Vinci la tua prima partita'), (p) => p.vittorie >= 1),
      ('medaglia_serie_7', tr('Sette giorni'), tr('Daily risolto 7 giorni di fila'), (p) => p.recordSerie >= 7),
      ('medaglia_cento_vittorie', tr('Cento vittorie'), tr('Vinci 100 partite'), (p) => p.vittorie >= 100),
      ('medaglia_stella_anno', tr('Stella dell\'anno'), tr('Daily risolto 365 giorni di fila'), (p) => p.recordSerie >= 365),
      ('medaglia_stagione_leggendaria', tr('Stagione leggendaria'), tr('Pass completato in 3 stagioni'), (p) => _stagioni(p, 20) >= 3),
      ('medaglia_detective_esperto', tr('Detective esperto'), tr('Risolvi tutti i casi di una saga Detective'), _dato('medaglia_detective_esperto')),
      ('medaglia_sinonimi', tr('Maestro dei sinonimi'), tr('Trova 50 parole vicinissime alla soluzione'), _dato('medaglia_sinonimi')),
      ('medaglia_esploratore_notturno', tr('Esploratore notturno'), tr('Gioca dopo mezzanotte per 7 notti'), _dato('medaglia_esploratore_notturno')),
      ('medaglia_campione_party', tr('Campione Party'), tr('Vinci 50 partite Party'), _dato('medaglia_campione_party')),
      ('medaglia_pioniere', tr('Pioniere'), tr('Gioca ad Allusive dal primo mese'), _dato('medaglia_pioniere')),
    ];
    final trofei = <(String, String, String, bool Function(Progressi))>[
      ('trofeo_mille_parole', tr('Mille parole'), tr('Risolvi 1000 enigmi'), (p) => p.vittorie >= 1000),
      ('trofeo_infinity', tr('Trofeo Infinity'), tr('Raggiungi il grado più alto'), (p) => p.gradoIndice >= Progressi.gradi.length - 1),
      ('trofeo_torneo', tr('Trofeo del torneo'), tr('Vinci un torneo del weekend'), _dato('trofeo_torneo')),
      ('trofeo_mese', tr('Trofeo del mese'), tr('Primo nella classifica del mese'), _dato('trofeo_mese')),
      ('trofeo_costellazione', tr('Trofeo della costellazione'), tr('Completa una costellazione'), _dato('trofeo_costellazione')),
      ('trofeo_corvo', tr('Trofeo del Corvo'), tr('Risolvi tutta la saga del Corvo'), _dato('trofeo_corvo')),
      ('trofeo_feste', tr('Trofeo delle feste'), tr('Gioca in tutte le feste dell\'anno'), _dato('trofeo_feste')),
      ('trofeo_poliglotta', tr('Trofeo poliglotta'), tr('Gioca in tutte e 6 le lingue'), _dato('trofeo_poliglotta')),
      ('trofeo_primo_mondiale', tr('Primo al mondo'), tr('Primo nella classifica mondiale'), _dato('trofeo_primo_mondiale')),
      ('trofeo_anniversario', tr('Anniversario'), tr('Un anno con Allusive'), _dato('trofeo_anniversario')),
    ];
    final speciali = <(String, String, String)>[
      ('badge_veterano', tr('Veterano'), tr('Gioca da più di un anno')),
      ('badge_notturno', tr('Nottambulo'), tr('Risolvi un enigma dopo mezzanotte')),
      ('badge_velocista', tr('Velocista'), tr('Risolvi un enigma in meno di 20 secondi')),
      ('badge_cercatore', tr('Cercatore'), tr('Trova una parola segreta nascosta')),
      ('badge_narratore', tr('Narratore'), tr('Completa una storia')),
      ('badge_costellazioni', tr('Costellazioni'), tr('Completa 5 costellazioni')),
      ('badge_creatore', tr('Creatore'), tr('Un tuo enigma è stato approvato')),
      ('badge_collezionista', tr('Collezionista'), tr('Raccogli 50 premi in bacheca')),
      ('badge_gentile', tr('Anima gentile'), tr('Manda 10 regali agli amici')),
      ('badge_fondatore_club', tr('Fondatore'), tr('Fonda un club')),
    ];
    final l = <Trofeo>[
      for (final (tema, nome, come, soglie, misura) in temi)
        for (var i = 0; i < 4; i++)
          Trofeo('badge_${tema}_${_livelli[i]}', '$nome · ${_nomeLivello(i)}', come(soglie[i]),
              misura == null ? _dato('badge_${tema}_${_livelli[i]}') : (p) => misura(p) >= soglie[i], percorso: badge(tema, i)),
      for (final (id, nome, come, vinto) in coppe) Trofeo(id, nome, come, vinto, coppa: true),
      for (final (id, nome, come, vinto) in medaglie) Trofeo(id, nome, come, vinto, percorso: 'assets/grafica/medaglie/$id.png'),
      for (final (id, nome, come, vinto) in trofei) Trofeo(id, nome, come, vinto, coppa: true, percorso: 'assets/grafica/trofei/$id.png'),
      for (final n in const [4, 12, 24])
        Trofeo('daily-mese-$n', tr('Daily del mese · {n}', {'n': n}), tr('Risolvi il Daily in {n} giorni dello stesso mese', {'n': n}),
            _dato('daily-mese-$n'), percorso: 'assets/grafica/badge/daily-mese-$n.png'),
      for (final (id, nome, come) in speciali) Trofeo(id, nome, come, _dato(id), percorso: 'assets/grafica/badge/$id.png'),
    ];
    return [for (final t in l) if (GraficaNuova.c(t.immagine)) t];
  }
}

/// Grafica nuova: emblema della serie Daily raggiunta (3 → 1000 giorni); null se non c'è ancora.
const sogliaSerie = [3, 7, 14, 30, 50, 100, 200, 365, 500, 1000];
String? emblemaSerie(int giorni) {
  String? e;
  for (final s in sogliaSerie) {
    if (giorni >= s) e = 'assets/grafica/serie/serie_${s.toString().padLeft(3, '0')}.png';
  }
  return e == null ? null : GraficaNuova.se(e);
}
