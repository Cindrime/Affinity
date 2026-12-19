import '../widget/movimento.dart' show movimentoRidotto;
import '../servizi/modalita_settimana.dart';
import '../widget/frase_giorno.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/categorie_nomi.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../servizi/grafica_nuova.dart';
import '../widget/portale_affinity.dart';
import 'archivio_daily.dart';
import 'avventura.dart';
import 'bacheca.dart';
import 'categorie.dart';
import 'detective.dart';
import 'diario.dart';
import 'filo.dart';
import 'mappa.dart';
import 'minigiochi.dart';
import 'infinito.dart';
import 'modalita.dart' show SchermataContrario, giocaAllenamento, giocaLampo;
import 'raccolta.dart';
import '../servizi/modi.dart';
import 'partita.dart';
import '../servizi/disponibilita_aethra.dart';
import '../servizi/lingua.dart';

/// Catalogo intero delle modalità: Daily, solitaria, minigiochi e collezione.
class SchermataModalita extends StatefulWidget {
  final Gioco gioco;
  final bool soloFocus;
  const SchermataModalita({super.key, required this.gioco, this.soloFocus = false});
  @override
  State<SchermataModalita> createState() => _SchermataModalitaState();
}

class _SchermataModalitaState extends State<SchermataModalita> {
  Gioco get g => widget.gioco;
  double get _w => ((MediaQuery.sizeOf(context).width - 48) / 2).clamp(95, 310).toDouble();

  /// Gioca un enigma della scheda Modalità. Con [prossimo] il tasto «Prossimo enigma» della fine partita
  /// apre davvero l'enigma dopo (Classica, Nuovi enigmi); senza, la partita è una sola e la fine partita
  /// mostra solo «Continua» (Daily, Enigma della settimana). Prima del 13/12 la Classica usciva sempre.
  Future<void> _partita(Enigma enigma, {Modo modo = Modo.classic, String? titolo, bool classica = false, Enigma? Function()? prossimo}) async {
    Enigma? e = enigma;
    while (e != null && mounted) {
      final corrente = e;
      final partitePrima = g.progressi.partite, giaRisolto = g.progressi.risolti.contains(corrente.id);
      final avanti = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: corrente, modo: modo, titolo: titolo, classica: classica, unoSolo: prossimo == null),
      ));
      if (!mounted) return;
      // serie della Classica (dicembre 2026): conta solo le partite finite, uscire a metà non la rompe
      if (classica && g.progressi.partite > partitePrima) {
        final trovata = !giaRisolto && g.progressi.risolti.contains(corrente.id);
        final (serie, bonus) = await Modi(g.progressi).registraClassica(trovata);
        if (mounted && trovata) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(bonus > 0
              ? tr('🔥 Serie di {serie} in Classica! +{bonus} monete', {'serie': serie, 'bonus': bonus})
              : tr('🔥 Serie Classica: {serie} · bonus a {ogniSerieClassica}', {'serie': serie, 'ogniSerieClassica': (serie ~/ Modi.ogniSerieClassica + 1) * Modi.ogniSerieClassica}))));
        }
      }
      if (mounted) setState(() {});
      e = avanti == true && modo != Modo.daily ? prossimo?.call() : null;
    }
  }

  bool _caricaDaily = false;
  Future<void> _daily() async {
    if (_caricaDaily) return;
    setState(() => _caricaDaily = true);
    final Enigma e;
    try {
      e = await g.dailyDiOggi();
    } on StateError {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(tr('Daily non disponibile in questo momento. Riprova tra poco.'))));
      return;
    } finally {
      if (mounted) setState(() => _caricaDaily = false);
    }
    if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
    if (g.progressi.dailyFatta(g.oggiDaily)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('La Daily di oggi è già completata.'))));
      return;
    }
    await _partita(e, modo: Modo.daily, titolo: g.titoloDaily);
  }

  Future<void> _settimana() async {
    final e = await g.enigmaSettimana();
    if (!mounted) return;
    if (e == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Questa settimana non ci sono ancora enigmi dei giocatori.'))));
      return;
    }
    await _partita(e, titolo: tr('ENIGMA DELLA SETTIMANA · @{autore}', {'autore': e.autore == 'aehtra' ? 'Surrexi' : e.autore}));
  }

  void _servizi() { if (mounted) setState(() {}); }
  @override
  void initState() {
    super.initState();
    serviziSurrexi.addListener(_servizi);
  }
  @override
  void dispose() {
    serviziSurrexi.removeListener(_servizi);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => EvidenzaSettimana(gioco: g, builder: _pagina);

  Widget _pagina(ModalitaSettimana? scelta) {
    final nuovo = g.catalogo.nuovoAehtra(g.progressi.risolti);
    final dailyFatta = g.progressi.dailyFatta(g.oggiDaily);
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'atlante', child: SafeArea(child: Column(children: [
        // margine ai lati come le carte sotto: la cornice dell'intestazione non tocca i bordi del telefono
        Padding(padding: const EdgeInsets.fromLTRB(12, 4, 12, 0), child: TestataScena(arte: 'atlante', child: Row(children: [
          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
          Expanded(flex: 2, child: Semantics(header: true, child: Text(widget.soloFocus ? tr('Solo Mode') : tr('Modalità'), style: serif(23, color: kOroTitolo)))),
          Flexible(child: Padding(padding: const EdgeInsets.only(right: 12), child: Text(trN(g.catalogo.totale, '{n} enigma', '{n} enigmi'),
            textAlign: TextAlign.end, style: const TextStyle(color: kCiano, fontSize: 12, fontWeight: FontWeight.w700)))),
        ]))),
        Expanded(child: ListView(padding: const EdgeInsets.only(bottom: 24), children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
            child: evidenziaCarta(scelta, 'daily', Semantics(button: true, enabled: !dailyFatta && !_caricaDaily, child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                borderRadius: BorderRadius.circular(21),
                onTap: dailyFatta || _caricaDaily ? null : _daily,
              child: Ink(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(21),
                  border: Border.all(color: dailyFatta ? const Color(0xFF7169A3) : kOroChiaro, width: 1),
                  image: const DecorationImage(image: AssetImage('assets/grafica/arte/orizzonte.webp'), fit: BoxFit.cover),
                  boxShadow: const [BoxShadow(color: Color(0x405946A8), blurRadius: 18, offset: Offset(0, 7))],
                ),
                child: Container(
                  constraints: const BoxConstraints(minHeight: 102),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(21),
                    gradient: const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
                      colors: [Color(0xE70D0B24), Color(0xC60D0B24), Color(0x740D0B24)])),
                  child: Row(children: [
                    if (_caricaDaily)
                      const SizedBox.square(dimension: 32, child: CircularProgressIndicator(strokeWidth: 2, color: kOroChiaro))
                    else
                      Icon(dailyFatta ? Icons.verified_rounded : Icons.wb_twilight_rounded,
                        color: dailyFatta ? const Color(0xFF8EE6B0) : kOroChiaro, size: 34),
                    const SizedBox(width: 13),
                    Expanded(child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('DAILY', style: serif(20, color: kOroChiaro, spacing: .075)),
                      Text(_caricaDaily ? tr('Caricamento…') : dailyFatta ? trN(g.progressi.serieDaily, 'Completata · serie di {serieDaily} giorno', 'Completata · serie di {serieDaily} giorni', {'serieDaily': g.progressi.serieDaily}) : tr('La stessa parola per tutta la community'),
                        style: const TextStyle(color: kTesto, fontSize: 12.5)),
                    ])),
                    if (!dailyFatta && !_caricaDaily) const Icon(Icons.play_circle_fill_rounded, color: kOroChiaro, size: 30),
                  ]),
                ),
              ),
            )))),
          ),
          // Archivio dei Daily (F3, 6/12/2026): recuperare i giorni saltati degli ultimi 30
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataArchivioDaily(gioco: g)));
                if (mounted) setState(() {});
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xCC15122C),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kBordoOro),
                ),
                child: Row(children: [
                  Icon(Icons.history_rounded, color: kOroChiaro, size: 22),
                  SizedBox(width: 10),
                  Expanded(child: Text(tr('Archivio Daily · Recupera i giorni saltati per continuare la serie'), style: TextStyle(color: kTesto, fontSize: 13.5, fontWeight: FontWeight.w600))),
                  Icon(Icons.chevron_right_rounded, color: kOroChiaro),
                ]),
              ),
            ),
          ),
          // Riordino (2/12/2026): poche modalità principali in evidenza; le varianti della
          // Classica e i minigiochi restano tutti, ma raccolti in sezioni da aprire.
          // tre modalità su due colonne: l'ultima prende tutta la riga, niente buco a destra
          SezionePortale(titolo: tr('Modalità principali'), ultimaLarga: true, figli: AspettoRemoto.ordina('principali', {
            'classica': CartaPortale(titolo: tr('Classica'), descrizione: tr('Indovina la parola'), icona: Icons.blur_circular_rounded, accento: kOroChiaro, larghezza: _w,
              immagine: kImgArte('carta_classica'), onTap: () => _partita(g.enigmaDuello(), classica: true, prossimo: g.enigmaDuello)),
            if (AspettoRemoto.funzione('detective')) 'detective': evidenziaCarta(scelta, 'detective', CartaPortale(titolo: tr('Detective'), descrizione: tr('Un giallo di Surrexi: trova il colpevole'), icona: Icons.manage_search_rounded, accento: const Color(0xFFFFA86A), larghezza: _w,
              // la luna dell'immagine è in alto a sinistra: il pallino dell'icona va a destra
              iconaADestra: true,
              immagine: kImgArte('carta_detective'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataDetective(gioco: g)))), larghezza: _w),
            if (AspettoRemoto.funzione('avventura')) 'avventura': CartaPortale(titolo: tr('Avventura'), descrizione: tr('Mondi e costellazioni'), icona: Icons.explore_rounded, accento: const Color(0xFF8FE5BE), larghezza: _w,
              immagine: 'assets/grafica/arte/avventura.webp',
              immagineLarga: 'assets/grafica/sfondi/scena_avventura.webp', allineamentoLarga: const Alignment(0, -.62), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataAvventura(gioco: g)))),
            if (creazioniDisponibili) 'infinito': CartaPortale(titolo: tr('Infinito'), descrizione: tr('Scegli un tema e continua'), icona: Icons.all_inclusive_rounded, accento: const Color(0xFFBBA6FF), larghezza: _w,
              immagine: kImgArte('carta_infinito'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataInfinito(gioco: g)))),
          })),
          _SezioneApribile(titolo: tr('Altri modi di giocare'), descrizione: tr('Categorie, Lampo, Allenamento e altro'), figli: AspettoRemoto.ordina('altri', {
            if (AspettoRemoto.funzione('categorie')) 'categorie': CartaPortale(titolo: tr('Categorie'), descrizione: trN(g.categorie.tassonomia.length, '{n} argomento', '{n} argomenti'), icona: Icons.category_rounded, accento: kCiano, larghezza: _w,
              immagine: kImgArte('carte'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataCategorie(gioco: g)))),
            if (nuovo != null)
              'nuovi_enigmi': CartaPortale(titolo: tr('Nuovi enigmi'), descrizione: tr('Appena creati da Surrexi'), icona: Icons.auto_awesome, accento: const Color(0xFFC9AEFF), larghezza: _w,
                immagine: kImgArte('osservatorio'), onTap: () => _partita(nuovo, modo: Modo.aehtra, titolo: 'SURREXI',
                  prossimo: () => g.catalogo.nuovoAehtra(g.progressi.risolti))),
            if (AspettoRemoto.funzione('lampo')) 'lampo': CartaPortale(titolo: tr('Lampo'), descrizione: tr('90 secondi · serie e bonus'), icona: Icons.bolt_rounded, accento: const Color(0xFFFFD978), larghezza: _w,
              immagine: kImgArte('arena'), onTap: () => giocaLampo(context, g)),
            if (AspettoRemoto.funzione('allenamento'))
              'allenamento': CartaPortale(
                titolo: tr('Allenamento'),
                descrizione: switch (g.temaDebole) {
                  final String tema => nomeCategoria(tema),
                  null => tr('Rinforza i tuoi punti deboli'),
                },
                icona: Icons.fitness_center_rounded,
                accento: const Color(0xFF8FE5BE),
                larghezza: _w,
                immagine: kImgArte('neurale'), onTap: () => giocaAllenamento(context, g),
              ),
            if (AspettoRemoto.funzione('enigma_settimana')) 'enigma_settimana': CartaPortale(titolo: tr('Enigma della settimana'), descrizione: tr('Creato da un giocatore'), icona: Icons.star_rounded, accento: const Color(0xFFFFC2E8), larghezza: _w,
              immagine: kImgArte('trofei'), onTap: _settimana),
            if (AspettoRemoto.funzione('al_contrario')) 'al_contrario': CartaPortale(titolo: tr('Al contrario'), descrizione: tr('Dai gli indizi: Surrexi indovina'), icona: Icons.swap_horiz_rounded, accento: const Color(0xFFC7AEFF), larghezza: _w,
              immagine: kImgArte('carta_contrario'), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataContrario(gioco: g)))),
          })),
          _SezioneApribile(titolo: tr('Minigiochi'), descrizione: tr('Oggi monete ×2 a {nomeOggi} · Filo, Catena, Intruso, Ponte, Ordina, Svela', {'nomeOggi': MinigiocoDelGiorno.nomeOggi}), figli: AspettoRemoto.ordina('minigiochi', {
            if (AspettoRemoto.funzione('filo')) 'filo': CartaPortale(titolo: tr('Filo'), descrizione: tr('Scopri il tema nascosto'), icona: Icons.linear_scale_rounded, accento: kCiano, larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_filo')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataFilo(gioco: g)))),
            if (AspettoRemoto.funzione('catena')) 'catena': CartaPortale(titolo: tr('Catena'), descrizione: tr('60 secondi'), icona: Icons.link_rounded, accento: kCiano, larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_catena')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataCatena(gioco: g)))),
            if (AspettoRemoto.funzione('intruso')) 'intruso': CartaPortale(titolo: tr('Intruso'), descrizione: tr('Trova chi non c’entra'), icona: Icons.person_search_rounded, accento: const Color(0xFFFFA86A), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_intruso')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataIntruso(gioco: g)))),
            if (AspettoRemoto.funzione('ponte')) 'ponte': CartaPortale(titolo: tr('Ponte'), descrizione: tr('Collega due parole'), icona: Icons.alt_route_rounded, accento: const Color(0xFFBBA6FF), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_ponte')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataPonte(gioco: g)))),
            if (AspettoRemoto.funzione('ordina')) 'ordina': CartaPortale(titolo: tr('Ordina'), descrizione: tr('Metti in ordine le affinità'), icona: Icons.format_list_numbered_rounded, accento: const Color(0xFFFFD978), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_ordina')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataOrdina(gioco: g)))),
            if (AspettoRemoto.funzione('svela')) 'svela': CartaPortale(titolo: tr('Svela'), descrizione: tr('Scopri l’immagine nascosta'), icona: Icons.grid_view_rounded, accento: const Color(0xFF8FE5BE), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_svela')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataSvela(gioco: g)))),
          })),
          SezionePortale(titolo: tr('Esplora e collezione'), figli: AspettoRemoto.ordina('esplora', {
            if (AspettoRemoto.funzione('mappa')) 'mappa': CartaPortale(titolo: tr('Mappa'), descrizione: tr('Esplora le parole della community'), icona: Icons.public_rounded, accento: const Color(0xFF8FE5BE), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_mappa')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataMappa(gioco: g)))),
            if (AspettoRemoto.funzione('raccolta')) 'raccolta': CartaPortale(titolo: tr('Raccolta'), descrizione: tr('Le tue stelle, i temi e le parole'), icona: Icons.auto_awesome, accento: const Color(0xFF8DDCF2), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_raccolta')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataRaccolta(gioco: g)))),
            if (AspettoRemoto.funzione('bacheca')) 'bacheca': CartaPortale(titolo: tr('Bacheca'), descrizione: tr('Premi e traguardi'), icona: Icons.workspace_premium_rounded, accento: kOroChiaro, larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_bacheca')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataBacheca(gioco: g)))),
            if (AspettoRemoto.funzione('diario')) 'diario': CartaPortale(titolo: tr('Diario di Surrexi'), descrizione: tr('Ricordi di gioco'), icona: Icons.menu_book_rounded, accento: const Color(0xFFFFC2E8), larghezza: _w,
              immagine: GraficaNuova.se(kImgArte('carta_diario')), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataDiario(gioco: g)))),
          })),
        ])),
      ]))),
    );
  }
}

/// Sezione del catalogo chiusa di base: il titolo con il conteggio, e le carte solo se la apri.
class _SezioneApribile extends StatefulWidget {
  final String titolo, descrizione;
  final List<Widget> figli;
  const _SezioneApribile({required this.titolo, required this.descrizione, required this.figli});
  @override
  State<_SezioneApribile> createState() => _SezioneApribileState();
}

class _SezioneApribileState extends State<_SezioneApribile> {
  bool _aperta = false;
  @override
  Widget build(BuildContext context) => widget.figli.isEmpty ? const SizedBox.shrink() : Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(button: true, expanded: _aperta, child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => setState(() => _aperta = !_aperta),
        child: AnimatedContainer(
          duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: _aperta
                ? const [Color(0xFF173650), Color(0xFF171D3C)]
                : const [Color(0xE5221C3C), Color(0xED101632)]),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _aperta ? kCiano.withValues(alpha: .6) : kBordoOro),
          ),
          child: Row(children: [
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text('${widget.titolo} · ${widget.figli.length}', style: serif(18, spacing: .025, color: _aperta ? kCiano : kOroTitolo))),
              const SizedBox(height: 2),
              Text(widget.descrizione, style: const TextStyle(color: kSmorto, fontSize: 13, height: 1.35)),
            ])),
            const SizedBox(width: 8),
            ConstrainedBox(constraints: const BoxConstraints(maxWidth: 94), child: Text(_aperta ? tr('Chiudi') : tr('Apri'),
              style: TextStyle(color: _aperta ? kCiano : kOroChiaro, fontWeight: FontWeight.w700, fontSize: 13))),
            AnimatedRotation(turns: _aperta ? .5 : 0, duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 200),
              child: const Icon(Icons.expand_more_rounded, color: kOroChiaro)),
          ]),
        ),
      )),
      if (_aperta) ...[
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: widget.figli),
      ],
    ]),
  );
}


class EvidenzaSettimana extends StatelessWidget {
  final Gioco gioco;
  final Widget Function(ModalitaSettimana?) builder;
  const EvidenzaSettimana({super.key, required this.gioco, required this.builder});

  @override
  Widget build(BuildContext context) => ContenutoDelGiorno<ModalitaSettimana>(
    carica: (lingua, _) => modalitaSettimana((via) async {
      final r = await gioco.server.get(via, attesa: const Duration(seconds: 6));
      return (stato: r.statusCode, dati: r.bodyBytes);
    }, lingua),
    builder: builder,
  );
}

Widget evidenziaCarta(ModalitaSettimana? scelta, String id, Widget carta, {double? larghezza}) {
  if (scelta == null || scelta.id != id) return carta;
  return SizedBox(width: larghezza, child: DecoratedBox(
    position: DecorationPosition.foreground,
    decoration: BoxDecoration(border: Border.all(color: kOroChiaro, width: 2),
      borderRadius: BorderRadius.circular(20)),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      carta,
      Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Text(scelta.testo, textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15, color: kOroChiaro))),
    ]),
  ));
}
