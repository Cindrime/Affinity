import '../widget/scrigno_premio_3d.dart';
import '../widget/scultura_3d.dart';
import '../widget/mondi_vivi.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/figure_celesti.dart';
import '../widget/scena_musica.dart';
import '../widget/modalita/campo_parola.dart';
import '../widget/modalita/fregi_mini.dart';
import '../widget/stato_vuoto.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import '../servizi/segnalibro_storie.dart';
import '../servizi/listino.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/collezione_3d.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/ritmo_avventura.dart';
import '../servizi/rotazione_mini.dart';
import '../servizi/effetti.dart';
import '../servizi/modi.dart';
import '../servizi/svela_dati.dart';
import '../tema.dart';
import '../widget/tastiera.dart';
import 'negozio.dart' show Intestazione;
import 'minigiochi.dart' show EsitoMini, concludiMini;
import 'partita.dart';
import '../servizi/contenuti_lingua.dart';
import '../servizi/lingua.dart';

// ================================================================ idea 27: avventura a mondi

/// I temi del catalogo sono indicizzati per parola italiana anche se la
/// traduzione coincide con un'altra parola del dizionario italiano.
String? temaDelCatalogo(Gioco g, Enigma e) =>
    (e.tema?.isNotEmpty ?? false) ? e.tema : g.temi[e.parolaItaliana] ?? g.temaDi(e);

/// Le stelle appartengono alla tappa, anche se per un periodo il server
/// ritira il suo enigma. Non si aggiungono punti per la sola sostituzione.
class Mondo {
  final String tema;
  final List<Enigma> livelli;
  final List<String> tappe;
  const Mondo(this.tema, this.livelli, this.tappe);
}

List<Mondo> mondiAvventura(Gioco g) {
  final per = <String, Map<String, Enigma>>{};
  for (final e in g.catalogo.liberi) {
    if (g.catalogoFermi.contains(e.id)) continue;
    final t = temaDelCatalogo(g, e);
    // «Patata» e «pomme de terre» sono la stessa tappa. La tastiera
    // della partita, a differenza dei minigiochi, accetta gli spazi.
    if (t == null || t == 'Varie' || e.parolaItaliana.contains(' ')) continue;
    (per[t] ??= {})[e.id] = e;
  }
  final tracciati = Modi(g.progressi).tracciati;
  final temi = per.keys.where((t) => per[t]!.length >= 10).toList()
    ..sort((a, b) => per[b]!.length.compareTo(per[a]!.length));
  final ordine = {...tracciati.keys.where(temi.contains), ...temi};
  final stelle = g.progressi.avventura;
  final segnalibro = SegnalibroStorie.leggi(g, 'mondo');
  final mondi = <Mondo>[];
  for (final tema in ordine.take(8)) {
    final disponibili = per[tema]!;
    final candidati = disponibili.values.toList()..sort((a, b) {
      // Migrazione dei salvataggi per id, inclusi livelli che in una
      // lingua diversa avevano preso il posto di una risposta composta.
      final sa = stelle[a.id] ?? 0, sb = stelle[b.id] ?? 0;
      if ((sa > 0) != (sb > 0)) return sb.compareTo(sa);
      final d = Progressi.valoreDifficolta(g.difficoltaDi(a)).compareTo(Progressi.valoreDifficolta(g.difficoltaDi(b)));
      return d != 0 ? d : a.id.compareTo(b.id);
    });
    List<String> creaPercorso() {
      final proposte = tappeNuove(disponibili.values,
          (e) => Progressi.valoreDifficolta(g.difficoltaDi(e)));
      // Salvataggi anteriori ai tracciati. Non spostiamo un livello già
      // giocato dietro una tappa da sbloccare, né perdiamo il segnalibro.
      final vinte = candidati.where((e) => (stelle[e.id] ?? 0) > 0).length;
      final ripresa = segnalibro['tema'] == tema ? segnalibro['enigma'] : null;
      if (proposte.take(vinte).any((id) => (stelle[id] ?? 0) == 0) ||
          (ripresa is String && candidati.take(10).any((e) => e.id == ripresa) &&
              (proposte.indexOf(ripresa) < 0 || proposte.indexOf(ripresa) > vinte))) {
        return candidati.take(10).map((e) => e.id).toList();
      }
      return proposte;
    }
    final tappe = tracciati[tema] ?? creaPercorso();
    // Una riserva distinta per ciascuna tappa temporaneamente assente.
    // Nessun testo obsoleto o di un'altra lingua viene salvato o riproposto.
    final riserve = candidati.where((e) => !tappe.contains(e.id)).iterator;
    final livelli = <Enigma>[];
    for (final id in tappe) {
      final e = disponibili[id];
      if (e != null) {
        livelli.add(e);
      } else if (riserve.moveNext()) {
        livelli.add(riserve.current);
      }
    }
    mondi.add(Mondo(tema, livelli, tappe));
  }
  return mondi;
}

/// Stelle di un livello: 3 se trovata con al massimo 2 indizi, 2 con 3-4, 1 altrimenti.
/// Nel riepilogo del premio: le stelle dell'Avventura contano solo gli indizi (come sulla mappa).
String get regolaStelleAvventura => tr('Avventura: 3 stelle con 1-2 indizi, 2 con 3-4, 1 con 5.');

int stelleConIndizi(int n) => n <= 2 ? 3 : n <= 4 ? 2 : 1;
int stelleDa(Partita p) => p.risolta ? stelleConIndizi(p.indiziUsati) : 0;

/// Solo tappe già vinte e ancora raggiungibili. I forzieri si basano sul
/// record della tappa stabile, anche se il catalogo ha cambiato l'enigma.
List<({int indice, int guadagno})> recuperiStelle(Mondo m, Map<String,int> stelle) {
  final righe = <({int indice, int guadagno})>[];
  for (final (i,id) in m.tappe.indexed) {
    final vinte = stelle[id] ?? 0;
    if (vinte < 1 || vinte >= 3 || (i > 0 && (stelle[m.tappe[i-1]] ?? 0) < 1)) continue;
    righe.add((indice:i, guadagno:3-vinte));
  }
  return righe..sort((a,b) => a.guadagno == b.guadagno
      ? a.indice.compareTo(b.indice) : b.guadagno.compareTo(a.guadagno));
}

/// Livello boss di un mondo (dicembre 2026): l'enigma più difficile del tema fuori dai 10 livelli
/// (o il più difficile dei 10), da risolvere in 2 minuti. Si apre quando tutti i livelli hanno una stella.
Enigma bossDi(Gioco g, Mondo m) {
  final dentro = {for (final e in m.livelli) e.id};
  final fuori = g.catalogo.liberi.where((e) =>
      !g.catalogoFermi.contains(e.id) && temaDelCatalogo(g, e) == m.tema &&
      !dentro.contains(e.id) && !e.parolaItaliana.contains(' ')).toList();
  final pool = fuori.isNotEmpty ? fuori : m.livelli;
  return pool.reduce((a, b) {
    final d = Progressi.valoreDifficolta(g.difficoltaDi(a)).compareTo(Progressi.valoreDifficolta(g.difficoltaDi(b)));
    return d > 0 || (d == 0 && a.id.compareTo(b.id) > 0) ? a : b;
  });
}

int get premioForziere => Listino.premio('avventura-forziere', 100);
int get premioBoss => Listino.premio('avventura-boss', 50);
const stelleForziere = 30;

class SchermataAvventura extends StatefulWidget {
  final Gioco gioco;
  final bool riprendi;
  const SchermataAvventura({super.key, required this.gioco, this.riprendi = false});
  @override
  State<SchermataAvventura> createState() => _SchermataAvventuraState();
}

class _SchermataAvventuraState extends State<SchermataAvventura> with ScenaMusica<SchermataAvventura> {
  @override
  String get scenaMusica => 'avventura';

  late final List<Mondo> _mondi = mondiAvventura(widget.gioco);
  int _aperto = 0;
  final _tappaAttiva = GlobalKey(), _mondoAttivo = GlobalKey();

  // Sul sentiero rovesciato la tappa successiva può essere fuori schermo.
  // Al rientro posizioniamo la visuale direttamente, senza un secondo volo.
  void _orienta() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      for (final punto in [_mondoAttivo, _tappaAttiva]) {
        final c = punto.currentContext;
        if (c == null) continue;
        final vista = Scrollable.of(c);
        final nodo = c.findRenderObject();
        if (nodo != null && nodo.attached && vista.position.hasContentDimensions) {
          vista.position.ensureVisible(nodo, alignment: .5);
        }
      }
    });
  }
  late final Modi _modi = Modi(widget.gioco.progressi);

  Map<String, int> get _stelle => widget.gioco.progressi.avventura;
  int _stelleMondo(Mondo m) => m.tappe.fold(0, (t, id) => t + (_stelle[id] ?? 0));
  bool _sbloccato(int i) => i == 0 || _modi.mondiAperti.contains(_mondi[i].tema) ||
      _stelleMondo(_mondi[i]) > 0 || _stelleMondo(_mondi[i - 1]) >= 15;

  bool _ricordaPercorso() {
    return _modi.ricordaMondi({for (final m in _mondi) m.tema: m.tappe},
      {for (final (i, m) in _mondi.indexed) if (_sbloccato(i)) m.tema});
  }

  @override
  void initState() {
    super.initState();
    _orienta();
    if (_stelle.isNotEmpty && _ricordaPercorso()) widget.gioco.progressi.salva();
    final b = SegnalibroStorie.leggi(widget.gioco, 'mondo');
    final i = _mondi.indexWhere((m) => m.tema == b['tema']);
    if (i < 0 || !_sbloccato(i)) return;
    _aperto = i;
    final m = _mondi[i], k = m.tappe.indexWhere((id) => id == b['enigma']);
    if (widget.riprendi && k >= 0 && (k == 0 || (_stelle[m.tappe[k-1]] ?? 0) > 0)) {
      WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted) _gioca(m, k); });
    }
  }
  void _segna(Mondo m, int k) {
    // Anche la prima sessione può interrompersi prima della prima stella.
    if (_ricordaPercorso()) widget.gioco.progressi.salva();
    SegnalibroStorie.tocca(widget.gioco, 'mondi');
    SegnalibroStorie.scrivi(widget.gioco, 'mondo', {'tema': m.tema, 'livello': k, 'totale': m.livelli.length, 'enigma': m.tappe[k]});
  }
  Future<void> _gioca(Mondo m, int k) async {
    if (ModalRoute.isCurrentOf(context) == false) return;
    final g = widget.gioco, e = m.livelli[k];
    final sessione = (g.account.token, g.account.codice);
    final giaRisolto = (_stelle[m.tappe[k]] ?? 0) > 0;
    final bossAperto = _bossAperto(m);
    _segna(m, k);
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: tr('{tema} · LIVELLO {n}', {'tema': nomeTema(m.tema).toUpperCase(), 'n': k + 1}),
        unoSolo: true,
        etichettaUscita: tr('Percorso'),
        stelleDi: stelleDa, stelleConIndizi: stelleConIndizi,
        regolaStelle: regolaStelleAvventura,
        // Letto dopo onFine dai migliori punteggi per tappa, anche in ripasso.
        mondo: () {
          final stelle = _stelleMondo(m);
          final completo = m.tappe.every((id) => (_stelle[id] ?? 0) > 0);
          return (
            completato: !giaRisolto && completo,
            stelle: stelle,
            mancanti: _modi.forzieriAperti.contains(m.tema) ? -1 : math.max(0, stelleForziere - stelle),
            apreBoss: !bossAperto && completo,
          );
        },
        onFine: (p) {
          if (!mounted || sessione != (g.account.token, g.account.codice)) return;
          final s = stelleDa(p);
          if (s > (_stelle[m.tappe[k]] ?? 0)) {
            final prima = _stelle[m.tappe[k]] ?? 0;
            _stelle[m.tappe[k]] = s;
            g.progressi.guadagna('avventura', (s - prima) * 5);
            _ricordaPercorso();
            g.progressi.salva();
          }
          if (s > 0) {
            final prossimo = m.tappe.indexWhere((id) => (_stelle[id] ?? 0) == 0);
            if (prossimo >= 0) { _segna(m, prossimo); }
            else {
              final indice = _mondi.indexOf(m) + 1;
              if (indice < _mondi.length && _sbloccato(indice)) { _segna(_mondi[indice], 0); }
              else { g.prefs.remove(SegnalibroStorie.chiave(g, 'mondo')); }
            }
          }
        },
      ),
    ));
    if (!mounted) return;
    setState(() {});
    if (!giaRisolto && (_stelle[m.tappe[k]] ?? 0) > 0) _orienta();
  }

  bool _bossAperto(Mondo m) => _modi.stelleBoss(m.tema) > 0 || m.tappe.every((id) => (_stelle[id] ?? 0) > 0);

  Future<void> _apriForziere(Mondo m) async {
    final g = widget.gioco;
    if (_modi.forzieriAperti.contains(m.tema) || _stelleMondo(m) < stelleForziere) return;
    final sessione = (g.account.token, g.account.codice);
    await _modi.apriForziere(m.tema);
    if (sessione != (g.account.token, g.account.codice)) return;
    final premio = await PremioModo.riscuoti(g, 'avventura-forziere', premioForziere, rif: m.tema);
    if (!mounted || sessione != (g.account.token, g.account.codice)) return;
    setState(() {});
    if (ModalRoute.of(context)?.isCurrent == false) return;
    Effetti.suono('trovata');
    Effetti.vibra(3);
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        scrollable: true,
        icon: const Center(child: ScrignoPremio3D(premio: Bottino.moneta, lato: 106)),
        title: Text(tr('Forziere di «{tema}»', {'tema': nomeTema(m.tema)}), style: serif(21), textAlign: TextAlign.center),
        content: Text(premio.avviso((n) => tr('Hai preso tutte le 30 stelle del mondo.\n+{premioForziere} monete', {'premioForziere': n})), textAlign: TextAlign.center, style: const TextStyle(color: kTesto, height: 1.4)),
        actions: [
          if (haModello3D(percorsoRicompensa(Bottino.scrigno)))
            PulsanteModello3D(percorso: percorsoRicompensa(Bottino.scrigno)),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Grazie!'))),
        ],
      ),
    );
  }

  Future<void> _giocaBoss(Mondo m) async {
    if (ModalRoute.isCurrentOf(context) == false) return;
    final g = widget.gioco, e = bossDi(g, m);
    final sessione = (g.account.token, g.account.codice);
    var stelle = 0;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '👑 ${tr('Boss').toUpperCase()} · ${nomeTema(m.tema).toUpperCase()}',
        limite: const Duration(minutes: 2),
        unoSolo: true,
        etichettaUscita: tr('Percorso'),
        stelleDi: stelleDa, stelleConIndizi: stelleConIndizi,
        regolaStelle: regolaStelleAvventura,
        onFine: (p) => stelle = stelleDa(p),
      ),
    ));
    if (stelle > 0 && sessione == (g.account.token, g.account.codice)) {
      final prima = _modi.stelleBoss(m.tema);
      await _modi.salvaBoss(m.tema, stelle);
      if (sessione != (g.account.token, g.account.codice)) return;
      if (prima == 0) {
        final premio = await PremioModo.riscuoti(g, 'avventura-boss', premioBoss, rif: m.tema);
        if (!mounted || sessione != (g.account.token, g.account.codice)) return;
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(premio.avviso((n) =>
            tr('Boss di «{tema}» battuto! +{premioBoss} monete', {'tema': nomeTema(m.tema), 'premioBoss': n})))));
      }
    }
    if (mounted) setState(() {});
  }

  /// Riquadro sopra il sentiero: forziere a 30 stelle e livello boss.
  // La famiglia tipografica del gioco non contiene il glifo della stella.
  // Le icone seguono la scala del testo e la lettura mantiene la traduzione.
  Widget _didascalia(String testo, {bool centrata = false}) {
    final dimensione = centrata ? 12.0 : 11.5;
    final lato = MediaQuery.textScalerOf(context).scale(dimensione);
    return Text.rich(
      TextSpan(children: [
        for (final (i, parte) in testo.split('★').indexed) ...[
          if (i > 0) WidgetSpan(alignment: PlaceholderAlignment.middle,
            child: Icon(Icons.star_rounded, color: kOro, size: lato)),
          if (parte.isNotEmpty) TextSpan(text: parte),
        ],
      ]),
      semanticsLabel: testo,
      textAlign: centrata ? TextAlign.center : TextAlign.start,
      maxLines: centrata ? null : 2,
      style: TextStyle(color: kSmorto, fontSize: dimensione),
    );
  }

  Future<void> _recupera(Mondo m) async {
    final righe = recuperiStelle(m, _stelle);
    if (righe.isEmpty) return;
    final scelta = await showModalBottomSheet<int>(
      context: context, backgroundColor: const Color(0xFF13152D), showDragHandle: true,
      useSafeArea: true, isScrollControlled: true,
      constraints: BoxConstraints(maxWidth: 520, maxHeight: MediaQuery.sizeOf(context).height * .74),
      builder: (ctx) => SafeArea(top:false, child: ListView(
        shrinkWrap:true, padding: const EdgeInsets.fromLTRB(18,0,18,16),
        children: [
          Text(tr('Verso il forziere'), style: serif(22), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(tr('Stelle mancanti · {n}', {'n': stelleForziere - _stelleMondo(m)}),
            style: const TextStyle(color:kOroChiaro), textAlign:TextAlign.center),
          const SizedBox(height: 8),
          Text(tr('Rigioca con uno o due indizi. Conservi sempre il tuo record.'),
            style: const TextStyle(color:kSmorto), textAlign:TextAlign.center),
          const SizedBox(height: 12),
          for (final r in righe)
            ListTile(
              key: ValueKey('recupera-${r.indice}'),
              onTap: () => Navigator.pop(ctx,r.indice),
              title: Text(tr('Livello {liv}', {'liv': r.indice + 1}),style: const TextStyle(color:kTesto)),
              subtitle: Row(children:[for(var i=0;i<3;i++)
                Icon(i<3-r.guadagno ? Icons.star_rounded : Icons.star_border_rounded,
                  color:i<3-r.guadagno ? kOro : kSmorto,size:18)]),
              trailing: Row(mainAxisSize: MainAxisSize.min,children:[
                Text('+${r.guadagno}',style: const TextStyle(color:kCiano,fontWeight:FontWeight.bold)),
                const Icon(Icons.star_rounded,color:kCiano,size:18),
                const Icon(Icons.chevron_right_rounded,color:kOro),
              ]),
            ),
        ],
      )),
    );
    if (!mounted || scelta == null || m != _mondi[_aperto]) return;
    await _gioca(m, scelta);
  }

  Widget _premiMondo(Mondo m) {
    final stelle = _stelleMondo(m), forziere = _modi.forzieriAperti.contains(m.tema);
    final boss = _bossAperto(m), stelleBoss = _modi.stelleBoss(m.tema);
    final recuperabili = !forziere && stelle < stelleForziere && recuperiStelle(m,_stelle).isNotEmpty;
    Widget riga(IconData icona, Color colore, String titolo, String testo, VoidCallback? onTap) => Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: onTap != null ? const Color(0xE237263B) : const Color(0xCC15122C),
                border: Border.all(color: onTap != null ? kOro : const Color(0xFF3F3578)),
              ),
              child: Row(children: [
                icona == Icons.inventory_2_rounded
                    ? IconaRicompensa(Bottino.scrigno, ripiego: icona, colore: colore, lato: 26)
                    : Icon(icona, color: colore, size: 26),
                const SizedBox(width: 8),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titolo, style: serif(14.5, spacing: .02)),
                  if (testo.contains('★')) _didascalia(testo)
                  else Text(testo, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSmorto, fontSize: 11.5, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                ])),
              ]),
            ),
          ),
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
      child: Row(children: [
        riga(Icons.inventory_2_rounded, forziere ? const Color(0xFF8EE6B0) : kOro, tr('Forziere'),
            forziere ? tr('Aperto') : stelle >= stelleForziere ? tr('Tocca per aprirlo!')
                : recuperabili ? tr('Recupera stelle') : tr('{stelle}/{stelleForziere} stelle', {'stelle': stelle, 'stelleForziere': stelleForziere}),
            !forziere && stelle >= stelleForziere ? () => _apriForziere(m) : recuperabili ? () => _recupera(m) : null),
        const SizedBox(width: 8),
        riga(Icons.workspace_premium_rounded, stelleBoss > 0 ? const Color(0xFF8EE6B0) : const Color(0xFFFFA86A), tr('Boss'),
            stelleBoss > 0 ? tr('{stelleBoss} · rigioca', {'stelleBoss': '★' * stelleBoss}) : boss ? tr('2 minuti · +{premioBoss} monete', {'premioBoss': premioBoss}) : tr('Una stella in ogni livello'),
            boss ? () => _giocaBoss(m) : null),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_mondi.isEmpty) {
      return Scaffold(body: Cosmo(scena: 'avventura', intensitaNebulosa: .43, accento: kCiano,
        child: SafeArea(child: ListView(children: [
          Intestazione(gioco: widget.gioco, titolo: tr('Avventura')),
          StatoVuoto.informativo(arte: 'avventura', frase: tr('Catalogo non disponibile.')),
        ]))));
    }
    final m = _mondi[_aperto];
    final apertoOk = _sbloccato(_aperto);
    final prossima = apertoOk ? m.tappe.indexWhere((id) => (_stelle[id] ?? 0) == 0) : -1;
    final scalaTesto = MediaQuery.textScalerOf(context);
    final larghezzaMondo = math.max(
      108.0,
      math.min(MediaQuery.sizeOf(context).width - 24, 188 * scalaTesto.scale(14) / 14),
    );
    return Scaffold(
      body: Cosmo(scena: 'avventura', intensitaNebulosa: .43, accento: kCiano,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: widget.gioco, titolo: tr('Avventura')),
            SizedBox(
              height: 30 + scalaTesto.scale(78),
              // Al massimo otto mondi. La scheda salvata deve esistere già
              // al primo frame, anche se si trova in fondo allo scaffale.
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children:
                  List.generate(_mondi.length, (i) {
                  final ok = _sbloccato(i);
                  final tema = nomeTema(_mondi[i].tema);
                  return Semantics(key: i == _aperto ? _mondoAttivo : null,
                    button: true, selected: i == _aperto, child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      if (_aperto != i) setState(() => _aperto = i);
                      _orienta();
                    },
                    child: Container(
                      constraints: BoxConstraints(minWidth: 108, maxWidth: larghezzaMondo),
                      margin: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                          colors: i == _aperto
                            ? const [Color(0xFF235065), Color(0xFF17273F), Color(0xFF141832)]
                            : const [Color(0xEF252B50), Color(0xEE10132A)]),
                        border: Border.all(color: i == _aperto ? kOro : const Color(0xFF3F3578)),
                      ),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Text(tr('Mondo {i}', {'i': i + 1}), style: TextStyle(
                            color: i == _aperto ? kCiano : kSmorto, fontSize: 11,
                            letterSpacing: .45, fontWeight: FontWeight.w600)),
                        Tooltip(
                          message: tema,
                          child: Text(tema, maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: serif(14, spacing: .02)),
                        ),
                        if (ok)
                          Row(mainAxisSize: MainAxisSize.min, children: [
                            const Icon(Icons.star_rounded, color: kOro, size: 16),
                            Text(' ${_stelleMondo(_mondi[i])}/30', style: const TextStyle(color: kOro, fontSize: 12.5, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                          ])
                        else
                          const Icon(Icons.lock_outline_rounded, color: kSmorto, size: 16),
                      ]),
                    ),
                  ));
                }))),
            ),
            if (apertoOk) _premiMondo(m),
            if (!apertoOk)
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(tr('Serve almeno 15 stelle nel mondo «{tema}» per entrare qui.', {'tema': nomeTema(_mondi[_aperto - 1].tema)}),
                    textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
              ),
            Expanded(
              child: LayoutBuilder(builder: (context, box) {
                const passo = 86.0;
                final w = box.maxWidth;
                return SingleChildScrollView(
                  reverse: true,
                  child: SizedBox(
                    height: passo * m.livelli.length + 40,
                    child: Stack(children: [
                      if (AspettoRemoto.funzione('mondi_vivi'))
                        Positioned.fill(child: MondiVivi(
                          tema: m.tema,
                          superati: apertoOk ? m.tappe.where((id) => (_stelle[id] ?? 0) > 0).length : 0,
                          boss: apertoOk && _modi.stelleBoss(m.tema) > 0,
                        )),
                      Positioned.fill(child: RepaintBoundary(child: CustomPaint(
                        painter: _Sentiero([for (final id in m.tappe) apertoOk && (_stelle[id] ?? 0) > 0], passo)))),
                      if (prossima > 0 && !movimentoRidotto(context))
                        Positioned.fill(child: IgnorePointer(child: RepaintBoundary(
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey((_aperto, prossima)),
                            duration: const Duration(milliseconds: 960),
                            tween: Tween(begin: 0, end: 1),
                            curve: Curves.easeInOutCubic,
                            builder: (_, fase, __) => CustomPaint(painter: _SciaTappa(
                              livello: prossima, quanti: m.livelli.length, passo: passo, fase: fase)),
                          ),
                        ))),
                      for (var k = 0; k < m.livelli.length; k++)
                        Positioned(
                          // il sentiero sale a zig-zag dal basso
                          left: w / 2 + math.sin(k * 1.1) * (w * .28) - 32,
                          top: passo * (m.livelli.length - 1 - k) + 10,
                          child: _Nodo(
                            key: k == (prossima >= 0 ? prossima : apertoOk ? m.livelli.length - 1 : 0)
                                ? _tappaAttiva : null,
                            suggerimento: apertoOk && k > 0 && (_stelle[m.tappe[k - 1]] ?? 0) == 0
                                ? tr('Completa prima il livello {liv}.', {'liv': k}) : null,
                            numero: k + 1,
                            stelle: _stelle[m.tappe[k]] ?? 0,
                            aperto: apertoOk && (k == 0 || (_stelle[m.tappe[k - 1]] ?? 0) > 0),
                            onTap: () => _gioca(m, k),
                          ),
                        ),
                    ]),
                  ),
                );
              }),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: _didascalia(tr('★★★ con 1-2 indizi · ★★ con 3-4 · ★ con 5. Ogni stella nuova vale 5 monete; 30 stelle aprono il forziere.'),
                  centrata: true),
            ),
          ]),
        ),
      ),
    );
  }
}

Path _tratto(int k, int quanti, double passo, double larghezza) {
  Offset centro(int i) => Offset(larghezza / 2 + math.sin(i * 1.1) * (larghezza * .28),
      passo * (quanti - 1 - i) + 42);
  final a = centro(k - 1), b = centro(k);
  final y = (a.dy + b.dy) / 2;
  return Path()..moveTo(a.dx, a.dy)..cubicTo(a.dx, y, b.dx, y, b.dx, b.dy);
}

class _SciaTappa extends CustomPainter {
  final int livello, quanti;
  final double passo, fase;
  _SciaTappa({required this.livello, required this.quanti, required this.passo, required this.fase});

  @override
  void paint(Canvas canvas, Size size) {
    if (fase <= 0 || fase >= 1) return;
    final arco = _tratto(livello, quanti, passo, size.width).computeMetrics().first;
    final punta = fase * arco.length;
    final p = arco.getTangentForOffset(punta)?.position;
    if (p == null) return;
    final scia = Paint()..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    for (var i = 0; i < 6; i++) {
      final fine = punta - i * 5;
      if (fine <= 0) break;
      canvas.drawPath(arco.extractPath(math.max(0.0, fine - 5), fine),
          scia..strokeWidth = 3.2 - .4 * i..color = kCiano.withValues(alpha: .92 - i * .15));
    }
    canvas.drawCircle(p, 9, Paint()..color = kCiano.withValues(alpha: .28));
    canvas.drawCircle(p, 3.5, Paint()..color = kOroChiaro);
  }

  @override
  bool shouldRepaint(_SciaTappa old) => fase != old.fase || livello != old.livello ||
      quanti != old.quanti || passo != old.passo;
}

class _Sentiero extends CustomPainter {
  final List<bool> risolti;
  final double passo;
  _Sentiero(this.risolti, this.passo);

  @override
  void paint(Canvas canvas, Size size) {
    final pennello = Paint()..style = PaintingStyle.stroke;
    for (var k = 1; k < risolti.length; k++) {
      final tinta = risolti[k] ? kOroChiaro : risolti[k - 1] ? kCiano : const Color(0xFF9BAACF);
      final arco = _tratto(k, risolti.length, passo, size.width);
      final meta = arco.getBounds().center;
      final inVista = risolti[k - 1] || risolti[k];
      canvas.drawPath(arco, pennello..strokeWidth = inVista ? 6 : 3
        ..color = tinta.withValues(alpha: inVista ? .16 : .10));
      if (inVista) {
        canvas.drawPath(arco, pennello..strokeWidth = 1.6..color = tinta);
      } else {
        // I passi ancora da scoprire sono punteggiati anche senza colore.
        final metrica = arco.computeMetrics().first;
        final inchiostro = Paint()..color = tinta;
        for (double d = 0; d < metrica.length; d += 7) {
          final t = metrica.getTangentForOffset(d);
          if (t != null) canvas.drawCircle(t.position, 1.1, inchiostro);
        }
      }
      canvas.drawPath(Path()..moveTo(meta.dx, meta.dy - 6)
        ..relativeLineTo(3, 6)..relativeLineTo(-3, 6)..relativeLineTo(-3, -6)..close(),
        Paint()..color = tinta);
    }
  }

  @override
  bool shouldRepaint(_Sentiero old) => passo != old.passo || old.risolti.length != risolti.length ||
      risolti.asMap().entries.any((e) => old.risolti[e.key] != e.value);
}

/// Incisioni della bussola. Solo la prossima tappa ha le quattro punte.
class _RosaDeiVenti extends CustomPainter {
  final bool aperta, inedita;
  const _RosaDeiVenti(this.aperta, this.inedita);

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    final tinta = aperta ? const Color(0xFF6D3822) : const Color(0xAA8CA5D5);
    final segno = Paint()..style = PaintingStyle.stroke..strokeWidth = .85..color = tinta;
    canvas.drawCircle(Offset.zero, 22, segno..color = tinta.withValues(alpha: .48));
    segno.color = tinta;
    for (var i = 0; i < 32; i++) {
      if (i % 8 == 0 && aperta && inedita) {
        final punta = Path()..moveTo(0, -31)..lineTo(3.2, -24)
          ..lineTo(0, -18)..lineTo(-3.2, -24)..close();
        canvas.drawPath(punta, Paint()..color = kCiano);
        canvas.drawPath(punta, segno);
      } else {
        canvas.drawLine(Offset(0, i % 4 == 0 ? -23 : -26), const Offset(0, -29), segno);
      }
      canvas.rotate(math.pi / 16);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_RosaDeiVenti old) => old.aperta != aperta || old.inedita != inedita;
}

class _Nodo extends StatelessWidget {
  final int numero, stelle;
  final bool aperto;
  final VoidCallback onTap;
  final String? suggerimento;
  const _Nodo({super.key, this.suggerimento, required this.numero, required this.stelle, required this.aperto, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: aperto,
        hint: aperto ? tr('Gioca') : suggerimento,
        label: tr('Livello {liv}', {'liv': numero}),
        value: tr('{stelle}/{stelleForziere} stelle', {'stelle': stelle, 'stelleForziere': 3}),
        excludeSemantics: true,
        onTap: aperto ? onTap : null,
        child: GestureDetector(
          onTap: aperto ? onTap : null,
          child: SizedBox(width: 64, child: Column(children: [
            CustomPaint(
              foregroundPainter: _RosaDeiVenti(aperto, stelle == 0),
              child: Container(
              width: 64,
              height: 64,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: aperto ? kOroChiaro : const Color(0xFF827FB7), width: 1.5),
                gradient: aperto
                    ? const RadialGradient(center: Alignment(-.13, -.15), radius: .61,
                        colors: [Color(0xFFFFF3C8), Color(0xFFE7AF64), Color(0xFF513143), Color(0xFFF9DA8F)],
                        stops: [0, .66, .79, 1])
                    : const RadialGradient(colors: [Color(0xFF3F3578), Color(0xFF141832)]),
                boxShadow: aperto ? const [BoxShadow(color: Color(0x66E9C88D), blurRadius: 14)] : null,
              ),
              child: aperto
                  ? Text('$numero', style: const TextStyle(color: Color(0xFF21132A), fontSize: 22, fontWeight: FontWeight.w800))
                  : const Icon(Icons.lock_outline_rounded, color: kSmorto, size: 19),
            )),
            if (aperto)
              Container(
                margin: const EdgeInsets.only(top: 2),
                decoration: BoxDecoration(color: const Color(0xEC13132C), borderRadius: BorderRadius.circular(9)),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < 3; i++)
                    Icon(i < stelle ? Icons.star_rounded : Icons.star_border_rounded,
                        color: i < stelle ? kOro : kSmorto, size: 17),
                ]),
              ),
          ])),
        ),
      );
}

// ================================================================ idea 28: costellazioni

/// Ogni tema è una costellazione: una stella per parola, accesa quando la trovi.
class SchermataCostellazioni extends StatelessWidget {
  final Gioco gioco;
  const SchermataCostellazioni({super.key, required this.gioco});
  @override
  Widget build(BuildContext context) {
    final per = tavoleAttive(gioco);
    final temi = per.keys.toList()..sort();
    final ris = gioco.progressi.risolti;
    final accese = temi.where((t) => per[t]!.every((e) => ris.contains(e.id))).length;
    return Scaffold(
      body: Cosmo(scena: 'avventura', intensitaNebulosa: .43, accento: kCiano, lettura: true,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: gioco, titolo: tr('Costellazioni')),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                itemCount: temi.length + 1,
                itemBuilder: (context, i) {
                  if (i == 0) {
                    return CopertinaCeleste(arte: 'orizzonte', margine: const EdgeInsets.only(bottom: 12),
                      sopra: tr('Nel tuo cielo'), titolo: tr('Una parola, una luce'),
                      testo: tr('{accese} costellazioni complete su {temi}. Ogni parola trovata accende una stella.', {'accese': accese, 'temi': temi.length}));
                  }
                  final t = temi[i - 1];
                  final lista = per[t]!;
                  final trovate = lista.where((e) => ris.contains(e.id)).length;
                  final figura = figureAstrali[t] ?? stellaPolare;
                  final pagine = pagineAstrali(t,lista,ris);
                  final aperta = pagine.where((p)=>!p.completa).firstOrNull ?? pagine.last;
                  return SuperficieCeleste(
                    margine: const EdgeInsets.only(bottom: 11),
                    scelta: trovate == lista.length,
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                    onTap: atlanteAttivo ? () => esploraFigura(context,gioco,t,lista) : () => showDialog<void>(
                      context: context,
                      builder: (c) => AlertDialog(
                        backgroundColor: const Color(0xFF141832),
                        title: Text(nomeTema(t), style: serif(22, color: kAvorio)),
                        content: Column(mainAxisSize: MainAxisSize.min, children: [
                          SizedBox(height: 220, width: 260, child: CustomPaint(painter: _Costellazione(t, lista, ris, grande: true))),
                          Text(tr('{id} stelle accese su {t}', {'id': trovate, 't': lista.length}),
                              style: const TextStyle(color: kOroChiaro)),
                        ]),
                      ),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: Text(nomeTema(t), style: serif(21, color: kAvorio).copyWith(height: 1.1))),
                        const SizedBox(width: 10),
                        Padding(padding: const EdgeInsets.only(top: 4), child: Text('$trovate/${lista.length}',
                          style: const TextStyle(color: kOroChiaro, fontSize: 13, fontWeight: FontWeight.w700))),
                      ]),
                      if (atlanteAttivo) ...[
                        const SizedBox(height: 8),
                        Stack(alignment: Alignment.bottomLeft, children:[
                          SizedBox(height: 145,width: double.infinity,child:QuadroAstrale(aperta)),
                          Padding(padding:const EdgeInsets.all(6),child:DecoratedBox(
                            decoration:BoxDecoration(color:const Color(0xDB0C1024),borderRadius:BorderRadius.circular(9)),
                            child:Padding(padding:const EdgeInsets.symmetric(horizontal:8,vertical:3),
                              child:Text(tr(figura.nome),style:serif(16,color:figura.colore))))),
                        ]),
                      ] else
                        SizedBox(height: 86, width: double.infinity, child: CustomPaint(painter: _Costellazione(t, lista, ris))),
                    ]),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Costellazione extends CustomPainter {
  final String tema;
  final List<Enigma> enigmi;
  final Set<String> risolti;
  final bool grande;
  _Costellazione(this.tema, this.enigmi, this.risolti, {this.grande = false});

  @override
  void paint(Canvas canvas, Size size) {
    // posizioni fisse per tema (seme dal nome), stelle ordinate da sinistra a destra
    final rnd = math.Random(tema.codeUnits.fold<int>(7, (a, c) => (a * 31 + c) & 0x7fffffff));
    final n = math.min(enigmi.length, grande ? 40 : 24);
    final pt = [
      for (var i = 0; i < n; i++) Offset(12 + rnd.nextDouble() * (size.width - 24), 12 + rnd.nextDouble() * (size.height - 24)),
    ]..sort((a, b) => a.dx.compareTo(b.dx));
    final accese = [for (var i = 0; i < n; i++) risolti.contains(enigmi[i].id)];
    final linea = Paint()
      ..color = const Color(0x99E9C88D)
      ..strokeWidth = 1;
    // la forma si intravede già, le stelle trovate la accendono
    canvas.drawPath(Path()..addPolygon(pt, false), Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .8
      ..color = const Color(0x4D7F95CF));
    Offset? prima;
    for (var i = 0; i < n; i++) {
      if (!accese[i]) continue;
      if (prima != null) canvas.drawLine(prima, pt[i], linea);
      prima = pt[i];
    }
    final contornoSpento = Paint()..color = const Color(0xBF9DB4EC);
    for (var i = 0; i < n; i++) {
      if (accese[i]) {
        canvas.drawCircle(pt[i], grande ? 7 : 5, Paint()..color = const Color(0x55FFE9B0));
        canvas.drawCircle(pt[i], grande ? 3 : 2.2, Paint()..color = const Color(0xFFFFF4D6));
      } else {
        canvas.drawCircle(pt[i], grande ? 2.8 : 2, contornoSpento);
      }
    }
  }

  @override
  bool shouldRepaint(_Costellazione old) => old.risolti.length != risolti.length;
}

// ================================================================ idea 25: l'immagine che si svela

/// Parole che hanno un'immagine nel gioco. Le immagini di assets/grafica/svela/ sono fatte con FLUX
/// (tool/svela); ogni parola qui deve avere l'indovinello in svela_dati.dart.
const immaginiSvela = {
  'arena': 'assets/grafica/arte/arena.webp',
  'castello': 'assets/grafica/arte/castello.webp',
  'carte': 'assets/grafica/arte/carte.webp',
  'passaporto': 'assets/grafica/arte/passaporto.webp',
  'orizzonte': 'assets/grafica/arte/orizzonte.webp',
  'alchimista': 'assets/grafica/avatar/avatar_alchimista.webp',
  'astronoma': 'assets/grafica/avatar/avatar_astronoma.webp',
  'bibliotecaria': 'assets/grafica/avatar/avatar_bibliotecaria.webp',
  'cartografo': 'assets/grafica/avatar/avatar_cartografo.webp',
  'drago': 'assets/grafica/avatar/avatar_drago.webp',
  'gufo': 'assets/grafica/avatar/avatar_gufo.webp',
  'monaco': 'assets/grafica/avatar/avatar_monaco.webp',
  'pilota': 'assets/grafica/avatar/avatar_pilota.webp',
  'robot': 'assets/grafica/avatar/avatar_robot.webp',
  'sirena': 'assets/grafica/avatar/avatar_sirena.webp',
  'volpe': 'assets/grafica/avatar/avatar_volpe.webp',
  'viaggiatrice': 'assets/grafica/avatar/avatar_viaggiatrice.webp',
  'aurora': 'assets/grafica/sfondi/sfondo_aurora.jpg',
  'nebulosa': 'assets/grafica/sfondi/sfondo_nebulosa.jpg',
  'galassia': 'assets/grafica/skin/orbe_galassia.webp',
  'ghiaccio': 'assets/grafica/skin/orbe_ghiaccio.webp',
  'sole': 'assets/grafica/skin/orbe_sole.webp',
  'coppa': 'assets/grafica/coppe/coppa_torneo.webp',
  'faro': 'assets/grafica/svela/faro.webp',
  'mongolfiera': 'assets/grafica/svela/mongolfiera.webp',
  'clessidra': 'assets/grafica/svela/clessidra.webp',
  'vulcano': 'assets/grafica/svela/vulcano.webp',
  'pinguino': 'assets/grafica/svela/pinguino.webp',
  'ombrello': 'assets/grafica/svela/ombrello.webp',
  'conchiglia': 'assets/grafica/svela/conchiglia.webp',
  'bussola': 'assets/grafica/svela/bussola.webp',
  'aquilone': 'assets/grafica/svela/aquilone.webp',
  'girasole': 'assets/grafica/svela/girasole.webp',
};

class SchermataSvela extends StatefulWidget {
  final Gioco gioco;
  const SchermataSvela({super.key, required this.gioco});
  @override
  State<SchermataSvela> createState() => _SchermataSvelaState();
}

class _SchermataSvelaState extends State<SchermataSvela> {
  static const _lato = 6, _maxTentativi = 12;
  final _rnd = math.Random();
  late List<String> _parole;
  int _indice = 0, _punti = 0, _tentativi = 0;
  late Set<int> _aperte;
  String _scritto = '';
  String? _msg;
  bool _risolta = false;
  final List<(String, double)> _provate = [];

  Gioco get g => widget.gioco;
  /// La chiave dell'immagine (italiana) e la risposta nella lingua del giocatore.
  String get _immagine => _parole[_indice];
  String get _parola => rispostaSvela(_immagine, Lingua.codice.value);

  @override
  void initState() {
    super.initState();
    final lingua = Lingua.codice.value;
    final disponibili = immaginiSvela.keys
        .where((w) => g.sasd.conosce(rispostaSvela(w, lingua))).toList();
    _parole = disponibili.length < 2 ? disponibili :
        RotazioneMini.di(g, g.account.codice, lingua)
            .ordine(SerieMini.svela, disponibili, _rnd).take(5).toList();
    _nuova();
  }

  void _nuova() {
    if (_parole.length > 1) {
      RotazioneMini.di(g, g.account.codice, Lingua.codice.value).mostra(SerieMini.svela, _immagine);
    }
    _aperte = {};
    _apri(3);
    _tentativi = 0;
    _risolta = false;
    _provate.clear();
    _msg = null;
  }

  void _apri(int n) {
    final chiuse = [for (var i = 0; i < _lato * _lato; i++) if (!_aperte.contains(i)) i]..shuffle(_rnd);
    _aperte.addAll(chiuse.take(n));
  }

  bool _valutando = false;
  Future<void> _prova() async {
    final w = normalizza(_scritto.trim());
    if (w.isEmpty || _risolta || _valutando) return;
    _valutando = true;
    final a = await g.valutaEnigma(g.perParola(_parola), w);
    _valutando = false;
    if (!mounted || _risolta) return;
    if (a.datiMancanti) { setState(() => _msg = tr('Percentuali non disponibili. Riprova tra poco.')); return; }
    setState(() {
      _scritto = '';
      if (a.percentuale == null) {
        _msg = tr('Non conosco «{w}»', {'w': w});
        return;
      }
      _tentativi++;
      if (a.esatta) {
        _risolta = true;
        // indovinare presto vale punti in più
        final bonus = 20 + (_lato * _lato - _aperte.length) * 3 + bonusSvela(_tentativi);
        _punti += bonus;
        _aperte = {for (var i = 0; i < _lato * _lato; i++) i};
        _msg = tr('Era «{parola}»! +{bonus}', {'parola': _parola, 'bonus': bonus});
        Effetti.suono('trovata');
        return;
      }
      final pct = a.percentuale!;
      _provate.insert(0, (w, pct));
      // più sei vicino, più tessere si aprono
      _apri(1 + (pct / 15).floor());
      _msg = '${Lingua.cita(w)} ${formattaPct(pct)}';
      Effetti.tentativo(pct);
      if (_tentativi >= _maxTentativi) {
        _risolta = true;
        _aperte = {for (var i = 0; i < _lato * _lato; i++) i};
        _msg = tr('Era «{parola}»', {'parola': _parola});
      }
    });
  }

  // L'illustrazione resta sopra al modello durante il sollevamento
  // delle tessere. Nessuna scultura è caricata prima dell'esito.
  Widget _soggetto(BuildContext context) {
    final percorso = immaginiSvela[_immagine]!;
    final immagine = Image.asset(percorso, fit: BoxFit.cover);
    if (!_risolta || !haModello3D(percorso) || !AspettoRemoto.funzione('sculture_3d')) {
      return immagine;
    }
    final premio = Scultura3D(percorso: percorso, stile: Stile3D.premio, alternativa: immagine);
    if (movimentoRidotto(context)) return premio;
    return Stack(fit: StackFit.expand, children: [
      premio,
      TweenAnimationBuilder<double>(
        key: const ValueKey('svela-dissolvenza'),
        duration: const Duration(milliseconds: 660),
        curve: const Interval(.42, 1, curve: Curves.easeInOut),
        tween: Tween(begin: 1.0, end: 0.0),
        child: immagine,
        builder: (_, valore, child) => valore <= 0
            ? const SizedBox.shrink()
            : Opacity(opacity: valore, child: child),
      ),
    ]);
  }

  bool _chiusura = false;
  Future<EsitoMini>? _premio;
  Future<EsitoMini> _incassa() => _premio ??= concludiMini(g, 'svela', _punti);

  Future<void> _avanti() async {
    if (!_risolta || _chiusura) return;
    if (_indice + 1 >= _parole.length) {
      _chiusura = true;
      final esito = await _incassa();
      if (!mounted) return;
      if (ModalRoute.isCurrentOf(context) == false) {
        // Se nel frattempo è stato aperto il modello 3D, si potrà
        // rivedere il risultato al ritorno senza incassare di nuovo.
        _chiusura = false;
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(trN(_punti, '{n} punto', '{n} punti'), style: serif(24, color: kOro)),
          content: Text(esito.premio.testo(suffisso: esito.doppio ? tr(' (×2 oggi)') : ''), style: const TextStyle(color: kTesto)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Chiudi'), style: TextStyle(color: kOroChiaro)))],
        ),
      );
      if (mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
      return;
    }
    setState(() {
      _indice++;
      _nuova();
    });
  }

  @override
  Widget build(BuildContext context) => _parole.isEmpty
      ? Scaffold(body: Cosmo(scena: 'avventura', child: SafeArea(child: ListView(children: [
          Intestazione(gioco: g, titolo: tr('Svela')),
          StatoVuoto.informativo(arte: 'carta_svela', frase: tr('Catalogo non disponibile.')),
        ]))))
      : PopScope(
        // Anche la freccia Indietro conclude una serie già completata.
        onPopInvokedWithResult: (uscito, _) {
          if (uscito && !_chiusura && _risolta && _indice + 1 == _parole.length) _incassa();
        },
        child: Scaffold(
        body: Cosmo(scena: 'avventura', intensitaNebulosa: .43, accento: kCiano,
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: tr('Svela')),
              Expanded(child: ListView(key: ValueKey(_indice), children: [
              Text(tr('Immagine {indice} di {parole} · {punti} punti · tentativi {tentativi}/{maxTentativi}', {'indice': _indice + 1, 'parole': _parole.length, 'punti': _punti, 'tentativi': _tentativi, 'maxTentativi': _maxTentativi}),
                  textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                // su schermi bassi l'immagine si rimpicciolisce e lascia spazio all'indovinello
                // VoiceOver non svela l'immagine: dice solo quanti riquadri sono già scoperti
                child: Semantics(label: _risolta ? tr('Immagine scoperta: {parola}', {'parola': _parola})
                    : tr('Immagine nascosta: {aperte} riquadri scoperti su {totali}', {'aperte': _aperte.length, 'totali': _lato * _lato}),
                  excludeSemantics: true, child: Center(child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .25),
                  child: AspectRatio(
                  aspectRatio: 1.35,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(fit: StackFit.expand, children: [
                      _soggetto(context),
                      GridView.count(
                        primary: false,
                        crossAxisCount: _lato,
                        childAspectRatio: 1.35,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          for (var i = 0; i < _lato * _lato; i++)
                            AnimatedOpacity(
                              duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 320),
                              opacity: _aperte.contains(i) ? 0 : 1,
                              child: CustomPaint(painter: IncisioneMini(FregioMini.vetro, indice: i + i ~/ _lato)),
                            ),
                        ],
                      ),
                    ]),
                  ),
                ),
              )))),
              const SizedBox(height: 6),
              if (_msg != null) Center(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 6),
                child: TestoAnnunciato(_msg!, textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700, fontSize: 16)),
              )),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(children: [
                  if (indovinelloSvela(_immagine, Lingua.codice.value) case final versi?) _Indovinello(versi: versi),
                  for (final (w, p) in _provate.take(4))
                    Text('$w · ${p.toStringAsFixed(0)}%', textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
                ]),
              ),
              ])),
              // Niente anteprima (neppure per VoiceOver) prima della soluzione.
              if (_risolta)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    if (haModello3D(immaginiSvela[_immagine]!)) ...[
                      PulsanteModello3D(percorso: immaginiSvela[_immagine]!),
                      const SizedBox(width: 8),
                    ],
                    Expanded(child: PulsanteOro(_indice + 1 >= _parole.length ? tr('Fine') : tr('Prossima immagine'), onTap: _avanti)),
                  ]),
                )
              else ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: CampoParola(parola: _scritto, invito: tr('Cosa c\'è nell\'immagine?')),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                  child: Tastiera(
                    onLettera: (l) => setState(() => _scritto += l),
                    onCancella: () => setState(() {
                      if (_scritto.isNotEmpty) _scritto = _scritto.substring(0, _scritto.length - 1);
                    }),
                    onInvio: _prova,
                  ),
                ),
              ],
            ]),
          ),
        ),
      ));
}

/// L'indovinello sotto l'immagine di Svela: tutti i versi si vedono subito.
class _Indovinello extends StatelessWidget {
  final List<String> versi;
  const _Indovinello({required this.versi});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(
          color: const Color(0xCC15122C),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kBordoOro),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('INDOVINELLO'), style: const TextStyle(color: kOro, letterSpacing: 2, fontSize: Scala.minima, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          for (final v in versi)
            Text(v, style: const TextStyle(color: kTesto, fontSize: 14.5, fontStyle: FontStyle.italic, height: 1.35)),
        ]),
      );
}
