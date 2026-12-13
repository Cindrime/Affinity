import 'package:flutter/material.dart';
import 'dati.dart';
import 'stagioni.dart';
import 'lingua.dart';
import 'studio_remoto.dart';
import 'grafica_nuova.dart';

// Collezione Allusive Studio: 30 badge, 30 medaglie, 30 trofei (si vincono giocando),
// 30 cornici e 30 ritratti (si sbloccano col livello, i meno rari anche in negozio),
// più titoli, sfondi ed effetti di vittoria del pacchetto Studio 4.
// Lo sblocco si calcola dai progressi veri (salvati sul server con l'account).

/// Le misure dei progressi che fanno vincere un premio.
enum Misura { risolti, serie, perfetti, pochiIndizi, partite, grado, stagioni, livello }

/// Rarità in ordine, con il colore.
const rarita = ['Comune', 'Non comune', 'Rara', 'Epica', 'Leggendaria', 'Mitica', 'Infinity'];
Color coloreDiRarita(String r) => switch (r) {
      'Non comune' => const Color(0xFF7BE0A4),
      'Rara' => const Color(0xFF71E1F4),
      'Epica' => const Color(0xFFB98BFF),
      'Leggendaria' => const Color(0xFFFFC857),
      'Mitica' => const Color(0xFFFF6FA8),
      'Infinity' => const Color(0xFFE9EDFF),
      _ => const Color(0xFFC0BBDA),
    };

class PremioStudio {
  final String id, categoria, _nome, rarita;
  final Misura misura;
  final int soglia;
  /// Grafica nuova: immagine fuori dalla cartella Studio.
  final String? percorso;
  /// Premi speciali (cornici delle feste e speciali, 13/12/2026): come si ottiene, al posto della misura,
  /// e quando è tuo (se null vale la misura).
  final String? comeFisso;
  final bool Function(Progressi)? vale;
  const PremioStudio(this.id, this.categoria, this._nome, this.rarita, this.misura, this.soglia, {this.percorso, this.comeFisso, this.vale});
  /// Nome e rarità nella lingua del giocatore (`rarita` resta in italiano: decide colori e prezzi).
  String get nome => tr(_nome);
  /// Il nome italiano, per i cataloghi che lo traducono da sé.
  String get nomeIt => _nome;
  String get raritaNome => tr(rarita);

  /// Grafica nuova: se nella build c'è il premio rifatto (assets/grafica/studio/...) usa quello,
  /// altrimenti l'immagine Studio di sempre.
  String get immagine {
    if (percorso != null) return percorso!;
    final n = id.split('_').last;
    return GraficaNuova.o('assets/grafica/studio/$categoria/$n.webp', 'assets/studio/$categoria/$n.webp');
  }
  Color get colore => coloreDiRarita(rarita);

  /// Quanto manca: il valore attuale della misura.
  int valore(Progressi p) => valoreMisura(p, misura);
  bool vinto(Progressi p) => vale != null ? p.posseduti.contains(id) || vale!(p) : valore(p) >= soglia;
  double avanzamento(Progressi p) => (valore(p) / soglia).clamp(0, 1).toDouble();

  String get come => comeFisso != null ? tr(comeFisso!) : switch (misura) {
        Misura.risolti => soglia == 1 ? tr('Risolvi il tuo primo enigma') : tr('Risolvi {n} enigmi', {'n': soglia}),
        Misura.serie => soglia == 1 ? tr('Risolvi il Daily') : tr('Daily risolto {n} giorni di fila', {'n': soglia}),
        Misura.perfetti => soglia == 1 ? tr('Un colpo perfetto (primo tentativo, primo indizio)') : tr('{n} colpi perfetti', {'n': soglia}),
        Misura.pochiIndizi => tr('Risolvi {n} enigmi con al massimo 2 indizi', {'n': soglia}),
        Misura.partite => tr('Gioca {n} partite', {'n': soglia}),
        Misura.grado => tr('Raggiungi il grado {grado}', {'grado': Progressi.gradi[soglia].$2}),
        Misura.stagioni => soglia == 1 ? tr('Completa il pass di una stagione') : tr('Completa il pass in {n} stagioni', {'n': soglia}),
        Misura.livello => tr('Raggiungi il livello {n}', {'n': soglia}),
      };
}

int valoreMisura(Progressi p, Misura m) => switch (m) {
      Misura.risolti => p.vittorie,
      Misura.serie => p.recordSerie,
      Misura.perfetti => p.perfetti,
      Misura.pochiIndizi => p.risoltiConPoco,
      Misura.partite => p.partite,
      Misura.grado => p.gradoIndice,
      Misura.stagioni => _stagioniComplete(p),
      Misura.livello => p.livello,
    };

int _stagioniComplete(Progressi p) {
  var n = p.archivioStagioni.where((s) => p.stagioneN != s['n'] && ((s['livello'] ?? 0) as num) >= 20).length;
  if (Stagioni.livello(p.stagionePS) >= 20) n++;
  return n;
}

const _nomi = ['Prima connessione', 'Cartografo', 'Sesto senso', 'Fulmine', 'Corona astrale', 'Signore del tempo', 'Cristallo', 'Viaggiatore', 'Luna segreta', 'Eternità', 'Archivista', 'Precisione', 'Fiamma', 'Guardiano', 'Scopritore', 'Orbitante', 'Empatia', 'Ascensione', 'Portale', 'Oracolo', 'Aurora', 'Marea', 'Vetta', 'Titano', 'Stratega', 'Maschera', 'Caos', 'Diamante', 'Faro', 'Fenice'];
const _nomiAvatar = ['SURREXI · Origine', 'NYX · Origine', 'ATLAS · Origine', 'NOVA · Origine', 'ECHO · Origine', 'LOKI · Origine', 'SURREXI · Astrale', 'NYX · Astrale', 'ATLAS · Astrale', 'NOVA · Astrale', 'ECHO · Astrale', 'LOKI · Astrale', 'SURREXI · Eclisse', 'NYX · Eclisse', 'ATLAS · Eclisse', 'NOVA · Eclisse', 'ECHO · Eclisse', 'LOKI · Eclisse', 'SURREXI · Nebulosa', 'NYX · Nebulosa', 'ATLAS · Nebulosa', 'NOVA · Nebulosa', 'ECHO · Nebulosa', 'LOKI · Nebulosa', 'SURREXI · Ascensione', 'NYX · Ascensione', 'ATLAS · Ascensione', 'NOVA · Ascensione', 'ECHO · Ascensione', 'LOKI · Ascensione'];
const _rarita = ['Comune', 'Comune', 'Comune', 'Comune', 'Comune', 'Non comune', 'Non comune', 'Non comune', 'Non comune', 'Non comune', 'Rara', 'Rara', 'Rara', 'Rara', 'Rara', 'Epica', 'Epica', 'Epica', 'Epica', 'Epica', 'Leggendaria', 'Leggendaria', 'Leggendaria', 'Leggendaria', 'Leggendaria', 'Mitica', 'Mitica', 'Infinity', 'Infinity', 'Infinity'];

// Badge: enigmi risolti, sempre di più.
const _sogliaBadge = [1, 3, 5, 10, 15, 25, 35, 50, 65, 80, 100, 125, 150, 175, 200, 250, 300, 350, 400, 500, 600, 750, 900, 1000, 1250, 1500, 2000, 2500, 3000, 4000];

// Medaglie: serie del Daily, colpi perfetti e enigmi con pochi indizi, sempre più difficili.
const _medaglie = <(Misura, int)>[
  (Misura.serie, 1), (Misura.perfetti, 1), (Misura.serie, 3), (Misura.pochiIndizi, 5), (Misura.perfetti, 3),
  (Misura.serie, 5), (Misura.perfetti, 5), (Misura.pochiIndizi, 15), (Misura.serie, 7), (Misura.perfetti, 10),
  (Misura.serie, 10), (Misura.pochiIndizi, 30), (Misura.perfetti, 15), (Misura.serie, 14), (Misura.pochiIndizi, 50),
  (Misura.perfetti, 25), (Misura.serie, 21), (Misura.pochiIndizi, 75), (Misura.perfetti, 35), (Misura.serie, 30),
  (Misura.pochiIndizi, 100), (Misura.perfetti, 50), (Misura.serie, 45), (Misura.pochiIndizi, 150), (Misura.perfetti, 75),
  (Misura.serie, 60), (Misura.pochiIndizi, 250),
  (Misura.perfetti, 150), (Misura.serie, 100), (Misura.pochiIndizi, 500),
];

// Trofei: partite giocate, gradi raggiunti e stagioni completate.
const _trofei = <(Misura, int)>[
  (Misura.partite, 5), (Misura.partite, 10), (Misura.grado, 1), (Misura.partite, 25), (Misura.partite, 50),
  (Misura.grado, 2), (Misura.partite, 75), (Misura.partite, 100), (Misura.grado, 3), (Misura.partite, 150),
  (Misura.stagioni, 1), (Misura.partite, 250), (Misura.grado, 4), (Misura.partite, 350), (Misura.grado, 5),
  (Misura.partite, 500), (Misura.stagioni, 2), (Misura.grado, 6), (Misura.partite, 750), (Misura.grado, 7),
  (Misura.partite, 1000), (Misura.stagioni, 3), (Misura.grado, 8), (Misura.partite, 1500), (Misura.grado, 9),
  (Misura.stagioni, 5), (Misura.partite, 2500),
  (Misura.grado, 10), (Misura.partite, 4000), (Misura.stagioni, 10),
];

/// Livello che sblocca la cornice o il ritratto Studio numero i (0..29).
const livelliStudio = [2, 3, 4, 5, 6, 8, 10, 12, 14, 16, 18, 20, 23, 26, 29, 32, 35, 38, 41, 44, 48, 52, 56, 60, 65, 70, 80, 90, 95, 99];

/// Prezzo in negozio per rarità (Leggendaria, Mitica e Infinity solo col livello: null).
/// Prezzo in monete di un premio Studio: le cornici delle feste e speciali non si comprano.
int? prezzoPremio(PremioStudio x) => x.comeFisso != null ? null : prezzoStudio(x.rarita);
/// Cosa serve per sbloccare un premio Studio che non si compra.
String requisitoPremio(PremioStudio x) => x.comeFisso != null ? x.come : tr('Si sblocca al livello {soglia}', {'soglia': x.soglia});
int? prezzoStudio(String r) => switch (r) { 'Comune' => 300, 'Non comune' => 450, 'Rara' => 600, 'Epica' => 900, _ => null };

String _n(int i) => (i + 1).toString().padLeft(2, '0');

/// Quelli dentro l'app più quelli creati dal pannello admin (catalogo Studio).
List<PremioStudio> get premiBadge => [..._premiBadgeApp, ...StudioRemoto.di('badge', null)];
final _premiBadgeApp = <PremioStudio>[
  for (var i = 0; i < 30; i++) PremioStudio('badge_${_n(i)}', 'badge', _nomi[i], _rarita[i], Misura.risolti, _sogliaBadge[i]),
  ..._studio6('badge', 'badge', _nomi6B, (_) => Misura.risolti, _rBadge),
];
/// Quelli dentro l'app più quelli creati dal pannello admin (catalogo Studio).
List<PremioStudio> get premiMedaglie => [..._premiMedaglieApp, ...StudioRemoto.di('medaglie', null)];
final _premiMedaglieApp = <PremioStudio>[
  for (var i = 0; i < 30; i++) PremioStudio('medaglia_${_n(i)}', 'medaglie', _nomi[i], _rarita[i], _medaglie[i].$1, _medaglie[i].$2),
  ..._studio6('medaglia', 'medaglie', _nomi6M, (i) => const [Misura.serie, Misura.perfetti, Misura.pochiIndizi][i % 3], _rMedaglie),
];
/// Quelli dentro l'app più quelli creati dal pannello admin (catalogo Studio).
List<PremioStudio> get premiTrofei => [..._premiTrofeiApp, ...StudioRemoto.di('trofei', null)];
final _premiTrofeiApp = <PremioStudio>[
  for (var i = 0; i < 30; i++) PremioStudio('trofeo_${_n(i)}', 'trofei', _nomi[i], _rarita[i], _trofei[i].$1, _trofei[i].$2),
  ..._studio6('trofeo', 'trofei', _nomi6T, (_) => Misura.partite, _rTrofei),
];
final premiCornici = [
  for (var i = 0; i < 30; i++) PremioStudio('cornice_studio_${_n(i)}', 'cornici', _nomi[i], _rarita[i], Misura.livello, livelliStudio[i]),
  ..._studio6('cornice_studio', 'cornici', _nomi6C, (_) => Misura.livello, _rCornici),
  ..._corniciNuove.where((x) => GraficaNuova.c(x.immagine)),
];

/// Grafica nuova (dicembre 2026): cornici a livelli (bronzo → leggendaria, solo col livello per oro e
/// leggendaria) e sei cornici da negozio. Quelle delle feste e speciali le pubblica il pannello Studio.
const _corniciNuove = [
  PremioStudio('cornice_bronzo', 'cornici', 'Bronzo stellare', 'Rara', Misura.livello, 10, percorso: 'assets/grafica/cornici/cornice_bronzo.png'),
  PremioStudio('cornice_argento', 'cornici', 'Argento lunare', 'Epica', Misura.livello, 25, percorso: 'assets/grafica/cornici/cornice_argento.png'),
  PremioStudio('cornice_oro', 'cornici', 'Oro champagne', 'Leggendaria', Misura.livello, 50, percorso: 'assets/grafica/cornici/cornice_oro.png'),
  PremioStudio('cornice_leggendaria', 'cornici', 'Cornice leggendaria', 'Mitica', Misura.livello, 80, percorso: 'assets/grafica/cornici/cornice_leggendaria.png'),
  PremioStudio('cornice_celeste', 'cornici', 'Celeste', 'Non comune', Misura.livello, 15, percorso: 'assets/grafica/cornici/cornice_celeste.png'),
  PremioStudio('cornice_fiorita', 'cornici', 'Fiorita', 'Non comune', Misura.livello, 20, percorso: 'assets/grafica/cornici/cornice_fiorita.png'),
  PremioStudio('cornice_costellazione', 'cornici', 'Costellazione', 'Rara', Misura.livello, 30, percorso: 'assets/grafica/cornici/cornice_costellazione.png'),
  PremioStudio('cornice_alata', 'cornici', 'Alata', 'Rara', Misura.livello, 35, percorso: 'assets/grafica/cornici/cornice_alata.png'),
  PremioStudio('cornice_luna', 'cornici', 'Falce di luna', 'Epica', Misura.livello, 40, percorso: 'assets/grafica/cornici/cornice_luna.png'),
  PremioStudio('cornice_cristallo', 'cornici', 'Cristallo', 'Epica', Misura.livello, 60, percorso: 'assets/grafica/cornici/cornice_cristallo.png'),
  // Cornici delle feste e speciali (lotto 14, collegate il 13/12/2026): non si comprano. Quelle delle feste
  // diventano tue giocando una partita mentre la festa è in corso (CorniciSpeciali.dopoPartita).
  ...corniciFeste,
  PremioStudio('cornice_detective', 'cornici', 'Detective', 'Epica', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_detective.png', comeFisso: 'Concludi 3 casi Detective', vale: _corniceDetective),
  PremioStudio('cornice_pioniere', 'cornici', 'Pioniere', 'Leggendaria', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_pioniere.png', comeFisso: 'Gioca ad Allusive dal primo mese', vale: _cornicePioniere),
  PremioStudio('cornice_campione_mondiale', 'cornici', 'Campione mondiale', 'Infinity', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_campione_mondiale.png', comeFisso: 'Primo nella classifica mondiale', vale: _corniceCampione),
];

/// Le feste del calendario dei temi (eco/temi_feste.js) che hanno una cornice: id della festa → cornice.
const corniciFesta = {
  'natale': 'cornice_natale', 'capodanno': 'cornice_capodanno', 'sanvalentino': 'cornice_san_valentino',
  'carnevale': 'cornice_carnevale', 'pasqua': 'cornice_pasqua', 'ferragosto': 'cornice_ferragosto', 'halloween': 'cornice_halloween',
};
const corniciFeste = [
  PremioStudio('cornice_natale', 'cornici', 'Natale', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_natale.png', comeFisso: 'Gioca una partita durante le feste di Natale', vale: _cornicePosseduta),
  PremioStudio('cornice_capodanno', 'cornici', 'Capodanno', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_capodanno.png', comeFisso: 'Gioca una partita a Capodanno', vale: _cornicePosseduta),
  PremioStudio('cornice_san_valentino', 'cornici', 'San Valentino', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_san_valentino.png', comeFisso: 'Gioca una partita a San Valentino', vale: _cornicePosseduta),
  PremioStudio('cornice_carnevale', 'cornici', 'Carnevale', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_carnevale.png', comeFisso: 'Gioca una partita a Carnevale', vale: _cornicePosseduta),
  PremioStudio('cornice_pasqua', 'cornici', 'Pasqua', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_pasqua.png', comeFisso: 'Gioca una partita a Pasqua', vale: _cornicePosseduta),
  PremioStudio('cornice_ferragosto', 'cornici', 'Ferragosto', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_ferragosto.png', comeFisso: 'Gioca una partita a Ferragosto', vale: _cornicePosseduta),
  PremioStudio('cornice_halloween', 'cornici', 'Halloween', 'Rara', Misura.livello, 0,
      percorso: 'assets/grafica/cornici/cornice_halloween.png', comeFisso: 'Gioca una partita ad Halloween', vale: _cornicePosseduta),
];

// Le cornici speciali sono tue quando sono tra i posseduti (le dà il gioco, il server o un regalo dell'admin)
// oppure quando hai già il premio della Bacheca che racconta la stessa impresa.
bool _cornicePosseduta(Progressi p) => false;
bool _corniceDetective(Progressi p) => p.posseduti.contains('cornice_detective') || p.posseduti.contains('medaglia_detective_esperto');
bool _cornicePioniere(Progressi p) => p.posseduti.contains('cornice_pioniere') || p.posseduti.contains('medaglia_pioniere');
bool _corniceCampione(Progressi p) => p.posseduti.contains('cornice_campione_mondiale') || p.posseduti.contains('trofeo_primo_mondiale');
final premiRitratti = [
  for (var i = 0; i < 30; i++) PremioStudio('ritratto_studio_${_n(i)}', 'avatar', _nomiAvatar[i], _rarita[i], Misura.livello, livelliStudio[i]),
  ..._studio6('ritratto_studio', 'avatar', _nomi6A, (_) => Misura.livello, _rRitratti),
];

/// Tutti i premi che si vincono giocando (bacheca) e quelli col livello (cornici, ritratti).
List<PremioStudio> get premiBacheca => [...premiBadge, ...premiMedaglie, ...premiTrofei];
List<PremioStudio> get premiTutti => [...premiBacheca, ...premiCornici, ...premiRitratti, ...StudioRemoto.di('skin', null)];

/// Un premio Studio di cornici o ritratti è tuo se l'hai comprato o se hai il livello.
bool premioPosseduto(Progressi p, PremioStudio x) => p.posseduti.contains(x.id) || x.vinto(p);

// ── Pacchetto Studio 4: titoli, sfondi del profilo, effetti di vittoria (col livello) ──

class SfondoProfilo {
  final String id, _nome;
  final int livello;
  final Color colore;
  const SfondoProfilo(this.id, this._nome, this.livello, this.colore);
  String get nome => tr(_nome);
  String get immagine => GraficaNuova.o('assets/grafica/studio/profilo/$id.jpg', 'assets/studio/profilo/$id.webp');
}

const sfondiProfilo = [
  SfondoProfilo('sp01', 'Aurora', 1, Color(0xFF8B5CF6)), SfondoProfilo('sp02', 'Eclissi', 6, Color(0xFFD45B93)),
  SfondoProfilo('sp03', 'Supernova', 12, Color(0xFFFFAC54)), SfondoProfilo('sp04', 'Abisso', 18, Color(0xFF3763D4)),
  SfondoProfilo('sp05', 'Zenit', 24, Color(0xFFE8C77B)), SfondoProfilo('sp06', 'Nebulosa', 30, Color(0xFFD78AFF)),
  SfondoProfilo('sp07', 'Quasar', 36, Color(0xFF7EE9FF)), SfondoProfilo('sp08', 'Orione', 42, Color(0xFFEF8CBD)),
  SfondoProfilo('sp09', 'Alba', 48, Color(0xFFFFD38D)), SfondoProfilo('sp10', 'Singolarità', 54, Color(0xFFA4A1FF)),
  SfondoProfilo('sp11', 'Prisma', 60, Color(0xFF72F0DA)), SfondoProfilo('sp12', 'Infinity', 66, Color(0xFFE9EDFF)),
  // pacchetto Studio 6
  SfondoProfilo('sp13', 'Cometa', 3, Color(0xFFFFE67F)),
  SfondoProfilo('sp14', 'Pulsar', 8, Color(0xFFFF99C8)),
  SfondoProfilo('sp15', 'Vortice', 15, Color(0xFF7FFFFF)),
  SfondoProfilo('sp16', 'Solstizio', 21, Color(0xFFA8B9FF)),
  SfondoProfilo('sp17', 'Equinozio', 27, Color(0xFFFFFFC6)),
  SfondoProfilo('sp18', 'Aurora boreale', 33, Color(0xFFFFFFFF)),
  SfondoProfilo('sp19', 'Meteora', 39, Color(0xFFDA9AFF)),
  SfondoProfilo('sp20', 'Andromeda', 44, Color(0xFFFF9E72)),
  SfondoProfilo('sp21', 'Cassiopea', 50, Color(0xFF9BF9FF)),
  SfondoProfilo('sp22', 'Lira', 56, Color(0xFFE8B2FF)),
  SfondoProfilo('sp23', 'Vega', 62, Color(0xFFFFE67F)),
  SfondoProfilo('sp24', 'Sirio', 68, Color(0xFFFF99C8)),
  SfondoProfilo('sp25', 'Polaris', 72, Color(0xFF7FFFFF)),
  SfondoProfilo('sp26', 'Antares', 78, Color(0xFFA8B9FF)),
  SfondoProfilo('sp27', 'Altair', 84, Color(0xFFFFFFC5)),
  SfondoProfilo('sp28', 'Deneb', 90, Color(0xFFFFFFFF)),
  SfondoProfilo('sp29', 'Betelgeuse', 95, Color(0xFFD99AFF)),
  SfondoProfilo('sp30', 'Costellazione', 99, Color(0xFFFF9E72)),
];

/// Un'opzione di personalizzazione: si sblocca col livello; colore, motivo (0-4) e velocità
/// decidono come si anima.
class Cosmetico {
  final String id, _nome;
  final int livello;
  final Color colore;
  final int motivo;
  final double velocita;
  const Cosmetico(this.id, this._nome, this.livello, this.colore, this.motivo, this.velocita);
  String get nome => tr(_nome);
}

/// L'opzione scelta di una categoria (o la prima, sempre libera).
Cosmetico cosmetico(String categoria, String? id) {
  final l = cosmetici[categoria]!;
  return l.firstWhere((x) => x.id == id, orElse: () => l.first);
}

/// Il colore del titolo, se è uno dei titoli del cammino.
Color? coloreTitolo(String testo) {
  for (final x in cosmetici['titoli']!) {
    if (x.nome == testo) return x.colore;
  }
  return null;
}

/// Personalizzazioni del pacchetto Studio 6 (titoli, effetti, aure, vittorie, ingressi, scie, sfere, temi).
const cosmetici = <String, List<Cosmetico>>{
  'titoli': [
    Cosmetico('t1', 'Esploratore', 1, Color(0xFF80CFFF), 0, 0.7),
    Cosmetico('t2', 'Cartografo astrale', 4, Color(0xFFC194FF), 1, 0.88),
    Cosmetico('t3', 'Custode delle parole', 6, Color(0xFFFFBF68), 2, 1.06),
    Cosmetico('t4', 'Mente acuta', 9, Color(0xFFF47FA5), 3, 1.24),
    Cosmetico('t5', 'Tessitore di nessi', 11, Color(0xFF69F4E3), 4, 1.42),
    Cosmetico('t6', 'Viandante cosmico', 14, Color(0xFF8C9AFF), 0, 1.6),
    Cosmetico('t7', 'Visionario', 16, Color(0xFFE9D9A3), 1, 0.7),
    Cosmetico('t8', 'Voce dell\'oracolo', 19, Color(0xFFEAEDFF), 2, 0.88),
    Cosmetico('t9', 'Maestro delle affinità', 21, Color(0xFFB580FF), 3, 1.06),
    Cosmetico('t10', 'Sentinella delle stelle', 24, Color(0xFFFF835C), 4, 1.24),
    Cosmetico('t11', 'Architetto mentale', 27, Color(0xFF80CFFF), 0, 1.42),
    Cosmetico('t12', 'Custode del vuoto', 29, Color(0xFFC194FF), 1, 1.6),
    Cosmetico('t13', 'Anima di cristallo', 32, Color(0xFFFFBF68), 2, 0.7),
    Cosmetico('t14', 'Leggenda astrale', 34, Color(0xFFF47FA5), 3, 0.88),
    Cosmetico('t15', 'Erede delle nebulose', 37, Color(0xFF69F4E3), 4, 1.06),
    Cosmetico('t16', 'Sovrano dei nodi', 39, Color(0xFF8C9AFF), 0, 1.24),
    Cosmetico('t17', 'Cosmo vivente', 42, Color(0xFFE9D9A3), 1, 1.42),
    Cosmetico('t18', 'Infinity', 44, Color(0xFFEAEDFF), 2, 1.6),
    Cosmetico('t19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('t20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('t21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('t22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('t23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('t24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('t25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
    Cosmetico('t26', 'Astra', 65, Color(0xFF8C9AFF), 0, 1.06),
    Cosmetico('t27', 'Nadir', 67, Color(0xFFE9D9A3), 1, 1.24),
    Cosmetico('t28', 'Cosmo', 70, Color(0xFFEAEDFF), 2, 1.42),
    Cosmetico('t29', 'Miraggio', 72, Color(0xFFB580FF), 3, 1.6),
    Cosmetico('t30', 'Oltre', 75, Color(0xFFFF835C), 4, 0.7),
  ],
  'effetti': [
    Cosmetico('e1', 'Aurora', 1, Color(0xFF8B5CF6), 0, 0.7),
    Cosmetico('e2', 'Eclissi', 6, Color(0xFFD45B93), 1, 0.88),
    Cosmetico('e3', 'Supernova', 11, Color(0xFFFFAC54), 2, 1.06),
    Cosmetico('e4', 'Abisso', 16, Color(0xFF3763D4), 3, 1.24),
    Cosmetico('e5', 'Zenit', 21, Color(0xFFE8C77B), 4, 1.42),
    Cosmetico('e6', 'Nebulosa', 27, Color(0xFFD78AFF), 0, 1.6),
    Cosmetico('e7', 'Quasar', 32, Color(0xFF7EE9FF), 1, 0.7),
    Cosmetico('e8', 'Orione', 37, Color(0xFFEF8CBD), 2, 0.88),
    Cosmetico('e9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('e10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('e11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('e12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('e13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('e14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('e15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('e16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('e17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('e18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('e19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('e20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('e21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('e22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('e23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('e24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('e25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
    Cosmetico('e26', 'Astra', 65, Color(0xFF8C9AFF), 0, 1.06),
    Cosmetico('e27', 'Nadir', 67, Color(0xFFE9D9A3), 1, 1.24),
    Cosmetico('e28', 'Cosmo', 70, Color(0xFFEAEDFF), 2, 1.42),
    Cosmetico('e29', 'Miraggio', 72, Color(0xFFB580FF), 3, 1.6),
    Cosmetico('e30', 'Oltre', 75, Color(0xFFFF835C), 4, 0.7),
  ],
  'aure': [
    Cosmetico('aura1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('aura2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('aura3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('aura4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('aura5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('aura6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('aura7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('aura8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('aura9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('aura10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('aura11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('aura12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('aura13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('aura14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('aura15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('aura16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('aura17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('aura18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('aura19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('aura20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('aura21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('aura22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('aura23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('aura24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('aura25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
    Cosmetico('aura26', 'Astra', 65, Color(0xFF8C9AFF), 0, 1.06),
    Cosmetico('aura27', 'Nadir', 67, Color(0xFFE9D9A3), 1, 1.24),
    Cosmetico('aura28', 'Cosmo', 70, Color(0xFFEAEDFF), 2, 1.42),
    Cosmetico('aura29', 'Miraggio', 72, Color(0xFFB580FF), 3, 1.6),
    Cosmetico('aura30', 'Oltre', 75, Color(0xFFFF835C), 4, 0.7),
  ],
  'vittorie': [
    Cosmetico('win1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('win2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('win3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('win4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('win5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('win6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('win7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('win8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('win9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('win10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('win11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('win12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('win13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('win14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('win15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('win16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('win17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('win18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('win19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('win20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('win21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('win22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('win23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('win24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('win25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
    Cosmetico('win26', 'Astra', 65, Color(0xFF8C9AFF), 0, 1.06),
    Cosmetico('win27', 'Nadir', 67, Color(0xFFE9D9A3), 1, 1.24),
    Cosmetico('win28', 'Cosmo', 70, Color(0xFFEAEDFF), 2, 1.42),
    Cosmetico('win29', 'Miraggio', 72, Color(0xFFB580FF), 3, 1.6),
    Cosmetico('win30', 'Oltre', 75, Color(0xFFFF835C), 4, 0.7),
  ],
  'ingressi': [
    Cosmetico('entry1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('entry2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('entry3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('entry4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('entry5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('entry6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('entry7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('entry8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('entry9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('entry10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('entry11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('entry12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('entry13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('entry14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('entry15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('entry16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('entry17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('entry18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('entry19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('entry20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('entry21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('entry22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('entry23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('entry24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('entry25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
  ],
  'scie': [
    Cosmetico('trail1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('trail2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('trail3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('trail4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('trail5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('trail6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('trail7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('trail8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('trail9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('trail10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('trail11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('trail12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('trail13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('trail14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('trail15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('trail16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('trail17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('trail18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('trail19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('trail20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('trail21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('trail22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('trail23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('trail24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('trail25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
  ],
  'sfere': [
    Cosmetico('orb1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('orb2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('orb3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('orb4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('orb5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('orb6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('orb7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('orb8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('orb9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('orb10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('orb11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('orb12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('orb13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('orb14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('orb15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('orb16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('orb17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('orb18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('orb19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('orb20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
    Cosmetico('orb21', 'Vega', 52, Color(0xFF80CFFF), 0, 1.24),
    Cosmetico('orb22', 'Lyra', 55, Color(0xFFC194FF), 1, 1.42),
    Cosmetico('orb23', 'Pegaso', 57, Color(0xFFFFBF68), 2, 1.6),
    Cosmetico('orb24', 'Drago', 60, Color(0xFFF47FA5), 3, 0.7),
    Cosmetico('orb25', 'Fenice', 62, Color(0xFF69F4E3), 4, 0.88),
    Cosmetico('orb26', 'Astra', 65, Color(0xFF8C9AFF), 0, 1.06),
    Cosmetico('orb27', 'Nadir', 67, Color(0xFFE9D9A3), 1, 1.24),
    Cosmetico('orb28', 'Cosmo', 70, Color(0xFFEAEDFF), 2, 1.42),
    Cosmetico('orb29', 'Miraggio', 72, Color(0xFFB580FF), 3, 1.6),
    Cosmetico('orb30', 'Oltre', 75, Color(0xFFFF835C), 4, 0.7),
    Cosmetico('orb31', 'Nexus', 77, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('orb32', 'Ombra', 80, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('orb33', 'Luce', 83, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('orb34', 'Iride', 85, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('orb35', 'Corona', 88, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('orb36', 'Cristallo', 90, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('orb37', 'Marea', 93, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('orb38', 'Tempesta', 95, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('orb39', 'Nova', 98, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('orb40', 'Horizonte', 99, Color(0xFFFF835C), 4, 1.42),
  ],
  'temi': [
    Cosmetico('theme1', 'Aurora', 1, Color(0xFF80CFFF), 0, 0.88),
    Cosmetico('theme2', 'Eclissi', 4, Color(0xFFC194FF), 1, 1.06),
    Cosmetico('theme3', 'Supernova', 6, Color(0xFFFFBF68), 2, 1.24),
    Cosmetico('theme4', 'Abisso', 9, Color(0xFFF47FA5), 3, 1.42),
    Cosmetico('theme5', 'Zenit', 11, Color(0xFF69F4E3), 4, 1.6),
    Cosmetico('theme6', 'Nebulosa', 14, Color(0xFF8C9AFF), 0, 0.7),
    Cosmetico('theme7', 'Quasar', 16, Color(0xFFE9D9A3), 1, 0.88),
    Cosmetico('theme8', 'Orione', 19, Color(0xFFEAEDFF), 2, 1.06),
    Cosmetico('theme9', 'Alba', 21, Color(0xFFB580FF), 3, 1.24),
    Cosmetico('theme10', 'Singolarità', 24, Color(0xFFFF835C), 4, 1.42),
    Cosmetico('theme11', 'Prisma', 27, Color(0xFF80CFFF), 0, 1.6),
    Cosmetico('theme12', 'Infinity', 29, Color(0xFFC194FF), 1, 0.7),
    Cosmetico('theme13', 'Pulsar', 32, Color(0xFFFFBF68), 2, 0.88),
    Cosmetico('theme14', 'Vortice', 34, Color(0xFFF47FA5), 3, 1.06),
    Cosmetico('theme15', 'Cometa', 37, Color(0xFF69F4E3), 4, 1.24),
    Cosmetico('theme16', 'Solstizio', 39, Color(0xFF8C9AFF), 0, 1.42),
    Cosmetico('theme17', 'Equinozio', 42, Color(0xFFE9D9A3), 1, 1.6),
    Cosmetico('theme18', 'Andromeda', 44, Color(0xFFEAEDFF), 2, 0.7),
    Cosmetico('theme19', 'Antares', 47, Color(0xFFB580FF), 3, 0.88),
    Cosmetico('theme20', 'Sirius', 49, Color(0xFFFF835C), 4, 1.06),
  ],
};
const _nomi6B = <(String, String)>[('Stella · Eclissi', 'Rara'), ('Connessione · Supernova', 'Rara'), ('Occhio · Zenit', 'Rara'), ('Fulmine · Nebulosa', 'Rara'), ('Corona · Quasar', 'Rara'), ('Clessidra · Alba', 'Rara'), ('Cristallo · Singolarità', 'Rara'), ('Cometa · Prisma', 'Rara'), ('Luna · Pulsar', 'Rara'), ('Infinito · Vortice', 'Rara'), ('Libro · Cometa', 'Rara'), ('Bersaglio · Equinozio', 'Rara'), ('Fiamma · Andromeda', 'Rara'), ('Scudo · Antares', 'Epica'), ('Chiave · Vega', 'Epica'), ('Pianeta · Lyra', 'Epica'), ('Cuore · Pegaso', 'Epica'), ('Ali · Fenice', 'Epica'), ('Portale · Astra', 'Epica'), ('Oracolo · Nadir', 'Epica'), ('Sole · Miraggio', 'Epica'), ('Onda · Oltre', 'Epica'), ('Montagna · Nexus', 'Epica'), ('Clava · Luce', 'Epica'), ('Labirinto · Iride', 'Epica'), ('Maschera · Corona', 'Epica'), ('Spirale · Marea', 'Epica'), ('Diamante · Tempesta', 'Epica'), ('Faro · Nova', 'Leggendaria'), ('Fenice · Aurora', 'Leggendaria'), ('Stella · Eclissi', 'Leggendaria'), ('Connessione · Supernova', 'Leggendaria'), ('Occhio · Zenit', 'Leggendaria'), ('Fulmine · Nebulosa', 'Leggendaria'), ('Corona · Quasar', 'Leggendaria'), ('Clessidra · Alba', 'Leggendaria'), ('Cristallo · Singolarità', 'Leggendaria'), ('Cometa · Prisma', 'Leggendaria'), ('Luna · Pulsar', 'Leggendaria'), ('Infinito · Vortice', 'Leggendaria'), ('Libro · Cometa', 'Leggendaria'), ('Bersaglio · Equinozio', 'Leggendaria'), ('Fiamma · Andromeda', 'Mitica'), ('Scudo · Antares', 'Mitica'), ('Chiave · Vega', 'Mitica'), ('Pianeta · Lyra', 'Mitica'), ('Cuore · Pegaso', 'Mitica'), ('Ali · Fenice', 'Mitica'), ('Portale · Astra', 'Mitica'), ('Oracolo · Nadir', 'Mitica'), ('Sole · Miraggio', 'Mitica'), ('Onda · Oltre', 'Mitica'), ('Montagna · Nexus', 'Mitica'), ('Clava · Luce', 'Mitica'), ('Labirinto · Iride', 'Mitica'), ('Maschera · Corona', 'Mitica'), ('Spirale · Marea', 'Infinity'), ('Diamante · Tempesta', 'Infinity'), ('Faro · Nova', 'Infinity'), ('Fenice · Aurora', 'Infinity'), ('Stella · Eclissi', 'Infinity'), ('Connessione · Supernova', 'Infinity'), ('Occhio · Zenit', 'Infinity'), ('Fulmine · Nebulosa', 'Infinity'), ('Corona · Quasar', 'Infinity'), ('Clessidra · Alba', 'Infinity'), ('Cristallo · Singolarità', 'Infinity'), ('Cometa · Prisma', 'Infinity'), ('Luna · Pulsar', 'Infinity'), ('Infinito · Vortice', 'Infinity')];
const _nomi6M = <(String, String)>[('Stella · Eclissi', 'Rara'), ('Connessione · Supernova', 'Rara'), ('Occhio · Zenit', 'Rara'), ('Fulmine · Nebulosa', 'Rara'), ('Corona · Quasar', 'Rara'), ('Clessidra · Alba', 'Rara'), ('Cristallo · Singolarità', 'Rara'), ('Cometa · Prisma', 'Rara'), ('Luna · Pulsar', 'Rara'), ('Infinito · Vortice', 'Rara'), ('Libro · Cometa', 'Rara'), ('Bersaglio · Equinozio', 'Rara'), ('Fiamma · Andromeda', 'Rara'), ('Scudo · Antares', 'Epica'), ('Chiave · Vega', 'Epica'), ('Pianeta · Lyra', 'Epica'), ('Cuore · Pegaso', 'Epica'), ('Ali · Fenice', 'Epica'), ('Portale · Astra', 'Epica'), ('Oracolo · Nadir', 'Epica'), ('Sole · Miraggio', 'Epica'), ('Onda · Oltre', 'Epica'), ('Montagna · Nexus', 'Epica'), ('Clava · Luce', 'Epica'), ('Labirinto · Iride', 'Epica'), ('Maschera · Corona', 'Epica'), ('Spirale · Marea', 'Epica'), ('Diamante · Tempesta', 'Epica'), ('Faro · Nova', 'Leggendaria'), ('Fenice · Aurora', 'Leggendaria'), ('Stella · Eclissi', 'Leggendaria'), ('Connessione · Supernova', 'Leggendaria'), ('Occhio · Zenit', 'Leggendaria'), ('Fulmine · Nebulosa', 'Leggendaria'), ('Corona · Quasar', 'Leggendaria'), ('Clessidra · Alba', 'Leggendaria'), ('Cristallo · Singolarità', 'Leggendaria'), ('Cometa · Prisma', 'Leggendaria'), ('Luna · Pulsar', 'Leggendaria'), ('Infinito · Vortice', 'Leggendaria'), ('Libro · Cometa', 'Leggendaria'), ('Bersaglio · Equinozio', 'Leggendaria'), ('Fiamma · Andromeda', 'Mitica'), ('Scudo · Antares', 'Mitica'), ('Chiave · Vega', 'Mitica'), ('Pianeta · Lyra', 'Mitica'), ('Cuore · Pegaso', 'Mitica'), ('Ali · Fenice', 'Mitica'), ('Portale · Astra', 'Mitica'), ('Oracolo · Nadir', 'Mitica'), ('Sole · Miraggio', 'Mitica'), ('Onda · Oltre', 'Mitica'), ('Montagna · Nexus', 'Mitica'), ('Clava · Luce', 'Mitica'), ('Labirinto · Iride', 'Mitica'), ('Maschera · Corona', 'Mitica'), ('Spirale · Marea', 'Infinity'), ('Diamante · Tempesta', 'Infinity'), ('Faro · Nova', 'Infinity'), ('Fenice · Aurora', 'Infinity'), ('Stella · Eclissi', 'Infinity'), ('Connessione · Supernova', 'Infinity'), ('Occhio · Zenit', 'Infinity'), ('Fulmine · Nebulosa', 'Infinity'), ('Corona · Quasar', 'Infinity'), ('Clessidra · Alba', 'Infinity'), ('Cristallo · Singolarità', 'Infinity'), ('Cometa · Prisma', 'Infinity'), ('Luna · Pulsar', 'Infinity'), ('Infinito · Vortice', 'Infinity')];
const _nomi6T = <(String, String)>[('Stella · Eclissi', 'Epica'), ('Connessione · Supernova', 'Epica'), ('Occhio · Zenit', 'Epica'), ('Fulmine · Nebulosa', 'Epica'), ('Corona · Quasar', 'Epica'), ('Clessidra · Alba', 'Leggendaria'), ('Cristallo · Singolarità', 'Leggendaria'), ('Cometa · Prisma', 'Leggendaria'), ('Luna · Pulsar', 'Leggendaria'), ('Infinito · Vortice', 'Leggendaria'), ('Libro · Cometa', 'Leggendaria'), ('Bersaglio · Equinozio', 'Leggendaria'), ('Fiamma · Andromeda', 'Leggendaria'), ('Scudo · Antares', 'Mitica'), ('Chiave · Vega', 'Mitica'), ('Pianeta · Lyra', 'Mitica'), ('Cuore · Pegaso', 'Mitica'), ('Ali · Fenice', 'Mitica'), ('Portale · Astra', 'Mitica'), ('Oracolo · Nadir', 'Mitica'), ('Sole · Miraggio', 'Mitica'), ('Onda · Oltre', 'Mitica'), ('Montagna · Nexus', 'Infinity'), ('Clava · Luce', 'Infinity'), ('Labirinto · Iride', 'Infinity'), ('Maschera · Corona', 'Infinity'), ('Spirale · Marea', 'Infinity'), ('Diamante · Tempesta', 'Infinity'), ('Faro · Nova', 'Infinity'), ('Fenice · Aurora', 'Infinity')];
const _nomi6C = <(String, String)>[('Stella · Eclissi', 'Epica'), ('Connessione · Supernova', 'Epica'), ('Occhio · Zenit', 'Epica'), ('Fulmine · Nebulosa', 'Epica'), ('Corona · Quasar', 'Epica'), ('Clessidra · Alba', 'Leggendaria'), ('Cristallo · Singolarità', 'Leggendaria'), ('Cometa · Prisma', 'Leggendaria'), ('Luna · Pulsar', 'Leggendaria'), ('Infinito · Vortice', 'Leggendaria'), ('Libro · Cometa', 'Leggendaria'), ('Bersaglio · Equinozio', 'Leggendaria'), ('Fiamma · Andromeda', 'Leggendaria'), ('Scudo · Antares', 'Mitica'), ('Chiave · Vega', 'Mitica'), ('Pianeta · Lyra', 'Mitica'), ('Cuore · Pegaso', 'Mitica'), ('Ali · Fenice', 'Mitica'), ('Portale · Astra', 'Mitica'), ('Oracolo · Nadir', 'Mitica'), ('Sole · Miraggio', 'Mitica'), ('Onda · Oltre', 'Mitica'), ('Montagna · Nexus', 'Infinity'), ('Clava · Luce', 'Infinity'), ('Labirinto · Iride', 'Infinity'), ('Maschera · Corona', 'Infinity'), ('Spirale · Marea', 'Infinity'), ('Diamante · Tempesta', 'Infinity'), ('Faro · Nova', 'Infinity'), ('Fenice · Aurora', 'Infinity')];
const _nomi6A = <(String, String)>[('SURREXI · Nebulosa', 'Rara'), ('NYX · Nebulosa', 'Rara'), ('ATLAS · Nebulosa', 'Rara'), ('NOVA · Nebulosa', 'Rara'), ('ECHO · Nebulosa', 'Rara'), ('LOKI · Quasar', 'Rara'), ('SURREXI · Quasar', 'Rara'), ('NYX · Quasar', 'Rara'), ('ATLAS · Quasar', 'Rara'), ('NOVA · Quasar', 'Rara'), ('ECHO · Quasar', 'Rara'), ('LOKI · Orione', 'Rara'), ('SURREXI · Orione', 'Rara'), ('NYX · Orione', 'Epica'), ('ATLAS · Orione', 'Epica'), ('NOVA · Orione', 'Epica'), ('ECHO · Orione', 'Epica'), ('LOKI · Alba', 'Epica'), ('SURREXI · Alba', 'Epica'), ('NYX · Alba', 'Epica'), ('ATLAS · Alba', 'Epica'), ('NOVA · Alba', 'Epica'), ('ECHO · Alba', 'Epica'), ('LOKI · Singolarità', 'Epica'), ('SURREXI · Singolarità', 'Epica'), ('NYX · Singolarità', 'Epica'), ('ATLAS · Singolarità', 'Epica'), ('NOVA · Singolarità', 'Epica'), ('ECHO · Singolarità', 'Leggendaria'), ('LOKI · Prisma', 'Leggendaria'), ('SURREXI · Prisma', 'Leggendaria'), ('NYX · Prisma', 'Leggendaria'), ('ATLAS · Prisma', 'Leggendaria'), ('NOVA · Prisma', 'Leggendaria'), ('ECHO · Prisma', 'Leggendaria'), ('LOKI · Infinity', 'Leggendaria'), ('SURREXI · Infinity', 'Leggendaria'), ('NYX · Infinity', 'Leggendaria'), ('ATLAS · Infinity', 'Leggendaria'), ('NOVA · Infinity', 'Leggendaria'), ('ECHO · Infinity', 'Leggendaria'), ('LOKI · Pulsar', 'Leggendaria'), ('SURREXI · Pulsar', 'Mitica'), ('NYX · Pulsar', 'Mitica'), ('ATLAS · Pulsar', 'Mitica'), ('NOVA · Pulsar', 'Mitica'), ('ECHO · Pulsar', 'Mitica'), ('LOKI · Vortice', 'Mitica'), ('SURREXI · Vortice', 'Mitica'), ('NYX · Vortice', 'Mitica'), ('ATLAS · Vortice', 'Mitica'), ('NOVA · Vortice', 'Mitica'), ('ECHO · Vortice', 'Mitica'), ('LOKI · Cometa', 'Mitica'), ('SURREXI · Cometa', 'Mitica'), ('NYX · Cometa', 'Mitica'), ('ATLAS · Cometa', 'Infinity'), ('NOVA · Cometa', 'Infinity'), ('ECHO · Cometa', 'Infinity'), ('LOKI · Solstizio', 'Infinity'), ('SURREXI · Solstizio', 'Infinity'), ('NYX · Solstizio', 'Infinity'), ('ATLAS · Solstizio', 'Infinity'), ('NOVA · Solstizio', 'Infinity'), ('ECHO · Solstizio', 'Infinity'), ('LOKI · Equinozio', 'Infinity'), ('SURREXI · Equinozio', 'Infinity'), ('NYX · Equinozio', 'Infinity'), ('ATLAS · Equinozio', 'Infinity'), ('NOVA · Equinozio', 'Infinity')];

// ── Pacchetto Studio 6: altri 270 premi, con traguardi lunghi per chi gioca tanto ──
// Ogni rarità ha un intervallo di soglie; i premi della stessa rarità lo coprono in ordine.

typedef _Intervalli = Map<String, (int, int)>;
const _Intervalli _rBadge = {'Rara': (60, 190), 'Epica': (220, 480), 'Leggendaria': (550, 1400), 'Mitica': (1600, 4500), 'Infinity': (5000, 10000)};
const _Intervalli _rTrofei = {'Epica': (600, 900), 'Leggendaria': (1100, 2200), 'Mitica': (2600, 5000), 'Infinity': (5500, 10000)};
const _Intervalli _rCornici = {'Epica': (42, 50), 'Leggendaria': (52, 66), 'Mitica': (68, 84), 'Infinity': (86, 99)};
const _Intervalli _rRitratti = {'Rara': (10, 30), 'Epica': (32, 50), 'Leggendaria': (52, 68), 'Mitica': (70, 86), 'Infinity': (88, 99)};
// medaglie: la soglia dipende anche dalla misura (serie, colpi perfetti, pochi indizi)
const _rMedaglieMisura = <Misura, _Intervalli>{
  Misura.serie: {'Rara': (8, 25), 'Epica': (28, 55), 'Leggendaria': (60, 120), 'Mitica': (130, 250), 'Infinity': (270, 365)},
  Misura.perfetti: {'Rara': (8, 30), 'Epica': (32, 70), 'Leggendaria': (80, 160), 'Mitica': (180, 350), 'Infinity': (400, 800)},
  Misura.pochiIndizi: {'Rara': (20, 90), 'Epica': (110, 240), 'Leggendaria': (260, 600), 'Mitica': (650, 1500), 'Infinity': (1600, 3000)},
};
const _Intervalli _rMedaglie = {};

int _tonda(double v) {
  final passo = v >= 1000 ? 50 : v >= 100 ? 10 : v >= 20 ? 5 : 1;
  return ((v / passo).round() * passo).clamp(1, 1 << 30);
}

List<PremioStudio> _studio6(String prefisso, String cartella, List<(String, String)> voci, Misura Function(int) misura, _Intervalli intervalli) {
  final out = <PremioStudio>[];
  for (var i = 0; i < voci.length; i++) {
    final (nome, rar) = voci[i];
    final m = misura(i);
    final tabella = intervalli.isEmpty ? _rMedaglieMisura[m]! : intervalli;
    final (lo, hi) = tabella[rar] ?? (1, 1);
    // posizione del premio tra quelli della stessa rarità (e, per le medaglie, della stessa misura)
    final stessi = [for (var j = 0; j < voci.length; j++) if (voci[j].$2 == rar && misura(j) == m) j];
    final k = stessi.indexOf(i), n = stessi.length;
    final v = n <= 1 ? lo.toDouble() : lo + (hi - lo) * k / (n - 1);
    out.add(PremioStudio('${prefisso}_${(31 + i).toString().padLeft(3, '0')}', cartella, nome, rar, m, _tonda(v)));
  }
  return out;
}
