import '../widget/fascia_studio.dart';
import '../servizi/lingua.dart' show tr;
import 'progetto_avventura.dart';
import 'admin_aspetto.dart';
import 'admin_copertine.dart';
import 'admin_eta.dart';
import 'admin_importa.dart';
import 'admin_ricerca.dart';
import 'admin_diagnostica.dart';
import 'revisione_cieca.dart';
import 'rivali.dart';
import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../widget/pannello_cervello.dart';
import '../widget/pannello_servizi_surrexi.dart';
import '../widget/pannello_pubblicita.dart';
import '../widget/pannello_conferma_email.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/studio_remoto.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/scheletro.dart';

part 'admin_revisione.dart';
part 'admin_interruttori.dart';
part 'admin_registro.dart';

/// Pannello admin (solo account con il ruolo admin):
/// revisione degli enigmi creati da Surrexi e regali ai giocatori.
class SchermataAdmin extends StatefulWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? enigmiProva;
  final List<Map<String, dynamic>>? utentiProva;
  final List<Map<String, dynamic>>? segnalazioniProva;
  /// Prove: il campo «enigmi» di /api/gestione/segnalazioni.
  final Map<String, dynamic>? segnalazioniEnigmiProva;
  final Map<String, dynamic>? numeriProva;
  final Map<String, dynamic>? pagellaProva;
  final Map<String, Map<String, dynamic>>? catalogoProva;
  /// Numerini della home (prove): come la risposta di /api/gestione/numerini.
  final Map<String, dynamic>? numeriniProva;
  final List<Map<String, dynamic>>? registroProva;
  final List<Map<String, dynamic>>? backupProva;
  /// Prove: come la risposta di /api/gestione/pareri.
  final Map<String, dynamic>? pareriProva;
  /// Prove: come la risposta di /api/gestione/interruttori.
  final Map<String, dynamic>? interruttoriProva;
  final int schedaIniziale;
  final bool dettaglio;
  const SchermataAdmin({
    super.key,
    required this.gioco,
    this.enigmiProva,
    this.utentiProva,
    this.segnalazioniProva,
    this.segnalazioniEnigmiProva,
    this.numeriProva,
    this.pagellaProva,
    this.catalogoProva,
    this.numeriniProva,
    this.registroProva,
    this.backupProva,
    this.pareriProva,
    this.interruttoriProva,
    this.schedaIniziale = 0,
    this.dettaglio = false,
  });
  @override
  State<SchermataAdmin> createState() => _SchermataAdminState();
}

class _SchermataAdminState extends State<SchermataAdmin> {
  static const _nomi = ['Enigmi', 'Catalogo', 'Segnalati', 'Categorie', 'Pagella', 'Numeri', 'Diagnostica', 'Giocatori e regali', 'Espansioni', 'Parole', 'Surrexi', 'Casi Detective', 'Rivali di Allusive', 'Aspetto, premi e negozio', 'Registro azioni', 'Backup', 'Guadagni e pubblicità', 'Pareri dei giocatori', 'Interruttori'];

  List<Widget> get _pagine => [
    _Enigmi(gioco: widget.gioco, prova: widget.enigmiProva),
    _Catalogo(gioco: widget.gioco, prova: widget.catalogoProva),
    _Segnalati(gioco: widget.gioco, prova: widget.segnalazioniProva, provaEnigmi: widget.segnalazioniEnigmiProva),
    _ProposteCategorie(gioco: widget.gioco),
    _Pagella(gioco: widget.gioco, prova: widget.pagellaProva),
    _Numeri(gioco: widget.gioco, prova: widget.numeriProva),
    _Diagnostica(gioco: widget.gioco),
    _Regali(gioco: widget.gioco, prova: widget.utentiProva),
    _EspansioniAdmin(gioco: widget.gioco),
    _ParoleSconosciute(gioco: widget.gioco),
    _RegaloAethra(gioco: widget.gioco),
    _CasiAdmin(gioco: widget.gioco),
    RivaliClassica(gioco: widget.gioco, admin: true),
    AspettoAdmin(gioco: widget.gioco),
    _RegistroAzioni(gioco: widget.gioco, prova: widget.registroProva),
    _BackupPagina(gioco: widget.gioco, prova: widget.backupProva),
    ListView(padding: const EdgeInsets.all(16), children: [PannelloPubblicita(gioco: widget.gioco)]),
    _Pareri(gioco: widget.gioco, prova: widget.pareriProva),
    AdminInterruttori(gioco: widget.gioco, prova: widget.interruttoriProva,
        apriPannello: (nome) { final i = _nomi.indexOf(nome); if (i >= 0) _apri(i); }),
  ];

  // ---- numerini (dicembre 2026): quante cose aspettano l'admin in ogni sezione, come i pallini rossi delle app
  static const _visteErrori = 'admin_errori_visti';
  Map<String, dynamic>? _num;
  bool _erroreNumeri = false;

  @override
  void initState() {
    super.initState();
    if (!widget.dettaglio) _caricaNumerini();
  }

  Future<void> _caricaNumerini() async {
    if (widget.numeriniProva != null || widget.enigmiProva != null) {
      setState(() => _num = widget.numeriniProva);
      return;
    }
    final dal = widget.gioco.prefs.getString(_visteErrori);
    final (j, _) = await widget.gioco.account.gestione('numerini${dal == null ? '' : '?errori_dal=${Uri.encodeQueryComponent(dal)}'}');
    if (mounted) setState(() {
      _erroreNumeri = j == null;
      if (j != null) _num = j;
    });
  }

  int _n(String k) => (_num?[k] as num?)?.toInt() ?? 0;

  /// Numerino di una sezione della home (0 = niente da guardare).
  int _numerino(int indice) => switch (indice) {
        0 => _n('enigmi'),
        2 => _n('segnalati'),
        3 => _n('categorie'),
        6 => _n('problemi') + _n('errori'),
        9 => _n('parole'),
        11 => _n('casi'),
        17 => _n('pareri'),
        _ => 0,
      };

  /// Il backup più recente ha più di 2 giorni (o non c'è): la voce Backup mostra «!».
  bool get _backupVecchio {
    if (_num == null) return false;
    final q = DateTime.tryParse('${(_num!['backup'] as Map?)?['quando'] ?? ''}');
    return q == null || DateTime.now().difference(q).inHours > 48;
  }

  String? get _notaBackup {
    if (_num == null) return null;
    final b = _num!['backup'] as Map?;
    final q = DateTime.tryParse('${b?['quando'] ?? ''}');
    if (q == null) return 'Nessun backup trovato: toccami e fanne uno';
    return 'Ultimo ${quandoAdmin(q)} · ${b?['quanti'] ?? 7} copie salvate';
  }

  String? get _notaRegistro {
    final a = _num?['ultimaAzione'] as Map?;
    if (a == null) return null;
    final q = DateTime.fromMillisecondsSinceEpoch((a['quando'] as num? ?? 0).toInt());
    final chi = '${a['chi'] ?? ''}';
    return 'Ultima: ${a['azione']}${chi.isEmpty ? '' : ' · @$chi'} · ${quandoAdmin(q)}';
  }

  /// Apre una sezione del pannello (anche dagli Interruttori: «Altre impostazioni in …»).
  Future<void> _apri(int indice) async {
    // Aprendo la Diagnostica gli errori di adesso diventano «visti»: il numerino riparte da zero.
    if (indice == 6 && widget.numeriniProva == null) {
      await widget.gioco.prefs.setString(_visteErrori, DateTime.now().toUtc().toIso8601String());
    }
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataAdmin(gioco: widget.gioco,
        enigmiProva: widget.enigmiProva,
        utentiProva: widget.utentiProva,
        segnalazioniProva: widget.segnalazioniProva,
        segnalazioniEnigmiProva: widget.segnalazioniEnigmiProva,
        numeriProva: widget.numeriProva,
        pagellaProva: widget.pagellaProva,
        catalogoProva: widget.catalogoProva,
        numeriniProva: widget.numeriniProva,
        registroProva: widget.registroProva,
        backupProva: widget.backupProva,
        pareriProva: widget.pareriProva,
        interruttoriProva: widget.interruttoriProva,
        schedaIniziale: indice,
        dettaglio: true),
    ));
    if (mounted && !widget.dettaglio) _caricaNumerini();
  }

  Widget _voce(int indice, String descrizione, IconData icona, Color accento, {String? nota, bool allarme = false}) {
    final n = _numerino(indice);
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Material(
        color: const Color(0xF0171B38),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: kFiletto)),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 3),
          leading: MedaglioneCeleste(icona: icona, colore: accento),
          title: Text(_nomi[indice], style: const TextStyle(color: kTesto, fontWeight: FontWeight.w800)),
          subtitle: Text(nota ?? descrizione, style: TextStyle(color: allarme ? kArancio : kSmorto, fontSize: 12)),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (n > 0 || allarme) Numerino(allarme && n == 0 ? '!' : (n > 99 ? '99+' : '$n')),
            const Icon(Icons.chevron_right_rounded, color: kOroChiaro),
          ]),
          onTap: () => _apri(indice),
        ),
      ),
    );
  }

  // Home del pannello in sezioni (13/12/2026, «pannello più professionale»): prima gli Interruttori,
  // poi le sezioni per argomento. Ogni voce: (indice in _nomi, descrizione, icona, colore).
  final _cercaHome = TextEditingController();

  @override
  void dispose() {
    _cercaHome.dispose();
    super.dispose();
  }

  static const _rosa = Color(0xFFFFC2E8), _verde = Color(0xFF8FE5BE), _lilla = Color(0xFFBBA6FF), _pesca = Color(0xFFFFA86A);
  // Home del pannello (15/12/2026, Andrei: «è tutto un casino, 2000 riquadri sparsi»): in cima tre riquadri grandi
  // (Oggi, Nuovi giocatori, Problemi), sotto quattro sezioni chiuse che si aprono col dito.
  static const _sezioniHome = <(String, String, IconData, Color, List<(int, String, IconData, Color)>)>[
    ('Contenuti', 'Enigmi, gialli, catalogo e segnalazioni', Icons.auto_awesome_rounded, kCiano, [
      (0, 'Approva, revisiona o scarta le proposte', Icons.extension_rounded, kOroChiaro),
      (11, 'Approva o rimanda i gialli del Detective', Icons.manage_search_rounded, _pesca),
      (2, 'Leggi e risolvi le segnalazioni', Icons.flag_rounded, Color(0xFFFF8FA8)),
      (1, 'Gestisci il catalogo pubblicato', Icons.menu_book_rounded, kCiano),
      (3, 'Valuta le nuove categorie proposte', Icons.category_rounded, _lilla),
      (9, 'Decidi le parole sconosciute', Icons.spellcheck_rounded, _verde),
      (8, 'Crea, rivedi e pubblica espansioni', Icons.inventory_2_rounded, kOroChiaro),
      (4, 'Leggi la pagella dei contenuti', Icons.rate_review_rounded, _pesca),
    ]),
    ('Giocatori', 'Supporto, pareri, numeri e problemi', Icons.groups_rounded, _rosa, [
      (7, 'Cerca giocatori, invia regali, elimina account', Icons.card_giftcard_rounded, _rosa),
      (17, 'Stelle, commenti e foto da «Invia un parere»', Icons.reviews_rounded, kArancio),
      (5, 'Statistiche e uso dell’app', Icons.bar_chart_rounded, kCiano),
      (6, 'Nuovi giocatori, notifiche, segnalazioni ed errori', Icons.science_rounded, _lilla),
      (12, 'Rivali dei tornei: personalità e risultati', Icons.tune_rounded, kCiano),
    ]),
    ('Aspetto e negozio', 'Home, avvisi, immagini, premi, Shop e guadagni', Icons.palette_rounded, _lilla, [
      (13, 'Avvisi e pagine della Home, premi, skin, immagini, scritte e regole', Icons.brush_rounded, _lilla),
      (16, 'Interruttore Guadagni, video con premio, annunci, «Togli pubblicità»', Icons.campaign_rounded, _rosa),
      (10, 'Stato e accessi Surrexi', Icons.support_agent_rounded, _verde),
    ]),
    ('Impostazioni', 'Interruttori, copie dei dati e chi ha fatto cosa', Icons.toggle_on_rounded, _verde, [
      (18, 'Tutto ciò che si accende e si spegne, in un posto solo', Icons.toggle_on_rounded, _verde),
      (15, 'Copie di giocatori ed enigmi, ogni notte', Icons.backup_rounded, _verde),
      (14, 'Chi ha fatto cosa nel pannello, e quando', Icons.history_rounded, kOroChiaro),
    ]),
  ];
  final Set<String> _aperte = {};

  Widget _voceHome((int, String, IconData, Color) v) {
    final (i, descrizione, icona, colore) = v;
    if (i == 15) return _voce(i, descrizione, icona, colore, nota: _notaBackup, allarme: _backupVecchio);
    if (i == 14) return _voce(i, descrizione, icona, colore, nota: _notaRegistro);
    return _voce(i, descrizione, icona, colore);
  }

  List<Widget> _gruppiHome() {
    final q = _cercaHome.text.trim().toLowerCase();
    if (q.isEmpty) {
      return [for (final (titolo, nota, icona, colore, voci) in _sezioniHome) _gruppo(titolo, nota, icona, voci, colore)];
    }
    final trovate = [
      for (final (titolo, _, _, _, voci) in _sezioniHome)
        for (final v in voci) if ('${_nomi[v.$1]} ${v.$2} $titolo'.toLowerCase().contains(q)) v,
    ];
    return [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (trovate.isEmpty) const Padding(padding: EdgeInsets.all(20),
              child: Text('Nessuna sezione con questo nome. Gli interruttori si cercano dentro «Interruttori».', textAlign: TextAlign.center, style: TextStyle(color: kSmorto))),
          for (final v in trovate) _voceHome(v),
        ]),
      ),
    ];
  }

  /// Una sezione chiusa: titolo, riga di spiegazione e numerino con quante cose aspettano dentro.
  Widget _gruppo(String titolo, String nota, IconData icona, List<(int, String, IconData, Color)> voci, Color accento) {
    final aperta = _aperte.contains(titolo);
    final n = voci.fold<int>(0, (t, v) => t + _numerino(v.$1));
    final allarme = voci.any((v) => v.$1 == 15) && _backupVecchio;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
      child: Material(
        color: const Color(0xF0141832),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: aperta ? kOroVivo : kFiletto)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Semantics(button: true, expanded: aperta, child: InkWell(
            key: ValueKey('sezione-$titolo'),
            onTap: () => setState(() => aperta ? _aperte.remove(titolo) : _aperte.add(titolo)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
              child: Row(children: [
                MedaglioneCeleste(icona: icona, colore: accento),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(titolo, style: serif(19, spacing: .025)),
                  Text(nota, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ])),
                if (n > 0 || allarme) Numerino(allarme && n == 0 ? '!' : (n > 99 ? '99+' : '$n')),
                Icon(aperta ? Icons.expand_less_rounded : Icons.expand_more_rounded, color: kOroChiaro),
              ]),
            ),
          )),
          if (aperta)
            Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 4), child: Column(children: [for (final v in voci) _voceHome(v)])),
        ]),
      ),
    );
  }

  // ---- riquadri in cima (numeri da /api/gestione/numerini, anche «imbuto»)
  Widget _riquadro({required Key key, required String titolo, required IconData icona, required Color accento,
          required List<Widget> figli, VoidCallback? onTap, String? tasto}) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        child: Material(
          key: key,
          color: const Color(0xF0171B38),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20), side: const BorderSide(color: kFiletto)),
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Icon(icona, color: accento, size: 20),
                  const SizedBox(width: 10),
                  Expanded(child: Text(titolo, style: serif(19, spacing: .025))),
                  if (tasto != null) Text(tasto, textAlign: TextAlign.end,
                    style: TextStyle(color: accento, fontWeight: FontWeight.w700, fontSize: 13)),
                  if (onTap != null) Icon(Icons.chevron_right_rounded, color: accento),
                ]),
                const SizedBox(height: 6),
                ...figli,
              ]),
            ),
          ),
        ),
      );

  /// Cose che aspettano l'admin: (sezione, quante, nome).
  List<(int, int, String)> get _daFare => [
        (0, _n('enigmi'), 'enigmi da decidere'),
        (11, _n('casi'), 'gialli da rivedere'),
        (2, _n('segnalati'), 'segnalazioni'),
        (17, _n('pareri'), 'pareri nuovi'),
        (9, _n('parole'), 'parole sconosciute'),
        (3, _n('categorie'), 'categorie proposte'),
      ].where((x) => x.$2 > 0).toList();

  List<Widget> _riquadriCima() {
    const testo = TextStyle(color: kTesto, fontSize: 15, height: 1.35);
    const piccolo = TextStyle(color: kSmorto, fontSize: 12.5);
    final daFare = _daFare;
    final imb = _num?['imbuto'] is Map ? Map<String, dynamic>.from(_num!['imbuto'] as Map) : null;
    int i(Object? x) => (x as num?)?.toInt() ?? 0;
    final oggi = imb?['oggi'] is Map ? Map<String, dynamic>.from(imb!['oggi'] as Map) : const <String, dynamic>{};
    final problemi = _n('problemi'), errori = _n('errori');
    Widget passo(String nome, int quanti, int su, Color colore) {
      final q = su == 0 ? 0.0 : (quanti / su).clamp(0.0, 1.0);
      return Padding(
        padding: const EdgeInsets.only(bottom: 7),
        child: Row(children: [
          SizedBox(width: 118, child: Text(nome, style: const TextStyle(color: kTesto, fontSize: 13.5))),
          Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(6), child: LinearProgressIndicator(
            value: q, minHeight: 12, color: colore, backgroundColor: const Color(0xFF26304B)))),
          SizedBox(width: 74, child: Text(su == 0 ? '$quanti' : '$quanti · ${(q * 100).round()}%', textAlign: TextAlign.right,
              style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 13, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
        ]),
      );
    }

    return [
      _riquadro(
        key: const ValueKey('riquadro-oggi'),
        titolo: 'Oggi',
        icona: Icons.wb_sunny_rounded,
        accento: kOroChiaro,
        onTap: daFare.isEmpty ? null : () => _apri(daFare.first.$1),
        tasto: daFare.isEmpty ? null : 'Inizia',
        figli: [
          if (_num == null)
            Text(_erroreNumeri ? 'Numeri non arrivati.' : 'Carico i numeri…', style: piccolo)
          else if (daFare.isEmpty)
            const Text('Tutto in ordine: niente da guardare adesso.', style: testo)
          else
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final (sezione, quanti, nome) in daFare)
                ActionChip(
                  backgroundColor: const Color(0xFF26304B),
                  side: const BorderSide(color: Color(0x80E9C88D)),
                  label: Text('$quanti $nome', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                  onPressed: () => _apri(sezione),
                ),
            ]),
          if (imb != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Nuovi oggi: ${i(oggi['inst'])} installazioni · ${i(oggi['gioc'])} hanno giocato · ${i(oggi['trov'])} hanno trovato una parola', style: piccolo),
          ),
        ],
      ),
      _riquadro(
        key: const ValueKey('riquadro-imbuto'),
        titolo: 'Nuovi giocatori',
        icona: Icons.person_add_alt_1_rounded,
        accento: kCiano,
        onTap: () => _apri(6),
        tasto: 'Dettagli',
        figli: imb == null
            ? [Text(_erroreNumeri ? 'Numeri non arrivati.' : _num == null ? 'Carico i numeri…' : 'Ancora nessun dato.', style: piccolo)]
            : [
                Text('Ultimi ${i(imb['giorni'])} giorni: dove si fermano i nuovi', style: piccolo),
                const SizedBox(height: 8),
                passo('Installati', i(imb['inst']), 0, kCiano),
                passo('Prima partita', i(imb['gioc']), i(imb['inst']), kCiano),
                passo('Prima parola', i(imb['trov']), i(imb['inst']), _verde),
                passo('Giorno dopo', i(imb['g2']), i(imb['g2Su']), kOroChiaro),
                if (i(imb['g2Su']) == 0) const Text('«Giorno dopo» si vede da domani (conta solo i giorni finiti).', style: piccolo),
              ],
      ),
      _riquadro(
        key: const ValueKey('riquadro-problemi'),
        titolo: 'Problemi',
        icona: Icons.health_and_safety_rounded,
        accento: problemi + errori > 0 || _backupVecchio ? kArancio : _verde,
        onTap: () => _apri(_backupVecchio && problemi + errori == 0 ? 15 : 6),
        tasto: 'Apri',
        figli: [
          if (_num == null)
            Text(_erroreNumeri ? 'Numeri non arrivati.' : 'Carico i numeri…', style: piccolo)
          else ...[
            Text(problemi + errori == 0 ? 'Nessun problema o errore nuovo.' : '${problemi == 1 ? '1 problema segnalato' : '$problemi problemi segnalati'} · ${errori == 1 ? '1 errore nuovo' : '$errori errori nuovi'} dell’app',
                style: testo),
            const SizedBox(height: 4),
            Text(_backupVecchio ? 'Backup vecchio o mancante: fanne uno.' : (_notaBackup ?? ''),
                style: TextStyle(color: _backupVecchio ? kArancio : kSmorto, fontSize: 12.5)),
          ],
        ],
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final indice = widget.schedaIniziale.clamp(0, _nomi.length - 1);
    final (arte, simbolo) = switch (widget.dettaglio ? indice : -1) {
      0 || 1 || 3 || 9 => ('atlante', Icons.auto_stories_outlined),
      2 || 17 => ('lanterne', Icons.forum_outlined),
      4 || 5 || 16 => ('osservatorio', Icons.insights_rounded),
      7 => ('passaporto', Icons.people_alt_outlined),
      8 => ('avventura', Icons.explore_outlined),
      11 => ('carta_detective', Icons.manage_search_rounded),
      12 => ('arena', Icons.shield_outlined),
      13 => ('emporio', Icons.palette_outlined),
      14 => ('carte', Icons.history_rounded),
      15 => ('cittadella', Icons.backup_outlined),
      18 => ('osservatorio', Icons.tune_rounded),
      _ => ('osservatorio', Icons.admin_panel_settings_rounded),
    };
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'osservatorio', child: SafeArea(child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 3, 16, 6),
          child: TestataScena(arte: arte, child: Row(children: [
            IconButton(tooltip: 'Indietro', onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
            if (MediaQuery.sizeOf(context).width > MediaQuery.textScalerOf(context).scale(345)) Icon(simbolo, color: kOro, size: 19),
            const SizedBox(width: 8),
            Expanded(child: Semantics(header: true, child: Text(widget.dettaglio ? _nomi[indice] : 'Laboratorio', style: serif(24, color: kAvorio)))),
            if (!widget.dettaglio && MediaQuery.sizeOf(context).width >= MediaQuery.textScalerOf(context).scale(360))
              const Padding(padding: EdgeInsets.only(right: 4), child: Text('ADMIN', style: TextStyle(color: kCiano, letterSpacing: 1.5, fontSize: Scala.minima, fontWeight: FontWeight.w900))),
          ])),
        ),
        if (widget.dettaglio)
          Expanded(child: ScrollConfiguration(behavior: ScrollConfiguration.of(context).copyWith(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag), child: _pagine[indice]))
        else
          Expanded(child: ListView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 24), children: [
            const CopertinaCeleste(arte: 'osservatorio', altezza: 168, margine: EdgeInsets.fromLTRB(16, 4, 16, 12),
              sopra: 'Solo per te', titolo: 'Sala di regia', testo: 'Enigmi, giocatori, aspetto e interruttori di Allusive.'),
            if (_erroreNumeri)
              Padding(padding: const EdgeInsets.fromLTRB(16, 0, 16, 6), child: Row(children: [
                const Expanded(child: Text('Numeri non aggiornati. Puoi comunque aprire le sezioni.', style: TextStyle(color: kSmorto))),
                TextButton(onPressed: _caricaNumerini, child: const Text('Riprova')),
              ])),
            ..._riquadriCima(),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
              child: TextField(
                controller: _cercaHome,
                textInputAction: TextInputAction.search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: kTesto),
                decoration: InputDecoration(
                  labelText: 'Cerca una sezione',
                  hintText: 'Es. backup',
                  prefixIcon: const Icon(Icons.search_rounded, color: kSmorto),
                  suffixIcon: _cercaHome.text.isEmpty ? null : IconButton(tooltip: 'Cancella la ricerca',
                      onPressed: () => setState(_cercaHome.clear), icon: const Icon(Icons.close_rounded, color: kSmorto)),
                  filled: true,
                  fillColor: const Color(0xCC110E26),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
            ),
            ..._gruppiHome(),
          ])),
      ]))),
    );
  }
}

// ---------------------------------------------------------------- enigmi

/// Generazione manuale disponibile solo quando il Worker espone un pool approvato.
class _EspansioniAdmin extends StatefulWidget {
  final Gioco gioco;
  const _EspansioniAdmin({required this.gioco});
  @override
  State<_EspansioniAdmin> createState() => _EspansioniAdminState();
}

class _EspansioniAdminState extends State<_EspansioniAdmin> {
  Map<String, dynamic>? _dati;
  bool _occupato = false;
  String? _erroreLettura;
  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    final (j, errore) = await widget.gioco.account.gestione('espansioni');
    if (mounted) setState(() { _dati = j; _erroreLettura = errore; });
  }

  /// «Crea enigmi ora»: il server avvisa il pod, che controlla ogni 10 minuti e fa partire il lotto.
  Future<void> _creaOra() async {
    final (stato, _) = await widget.gioco.account.gestione('crea-ora-stato');
    final att = (stato?['richiesta'] as Map?);
    if (att != null && att['stato'] != 'fatta') {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
          att['stato'] == 'in_attesa' ? 'Richiesta già inviata: il pod la prende entro 10 minuti.' : 'Mira sta già creando il lotto (${att['quanti']} enigmi).')));
      return;
    }
    final bozze = [for (final x in _dati?['pacchetti'] as List? ?? const []) if ((x as Map)['stato'] == 'bozza') x];
    final quanti = TextEditingController(text: '10'), cat = TextEditingController(), sub = TextEditingController();
    var dest = 'auto';
    String? esp = bozze.isNotEmpty ? bozze.first['id'].toString() : null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (c, set) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Crea enigmi ora', style: serif(20)),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextField(controller: quanti, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Quanti enigmi (1–60)')),
          TextField(controller: cat, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Categoria (facoltativa)')),
          TextField(controller: sub, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Sottocategoria (facoltativa)')),
          const SizedBox(height: 10),
          for (final (v, t) in [('auto', 'Come decide Mira'), ('gratis', 'Per il gioco gratuito'), if (bozze.isNotEmpty) ('espansione', 'Per un\'espansione che ho creato')])
            RadioListTile<String>(value: v, groupValue: dest, onChanged: (x) => set(() => dest = x ?? 'auto'), dense: true,
                activeColor: kOroChiaro, title: Text(t, style: const TextStyle(color: kTesto, fontSize: 14))),
          if (dest == 'espansione')
            DropdownButton<String>(value: esp, isExpanded: true, dropdownColor: const Color(0xFF141832),
                items: [for (final b in bozze) DropdownMenuItem(value: b['id'].toString(), child: Text(b['titolo'].toString(), style: const TextStyle(color: kTesto)))],
                onChanged: (x) => set(() => esp = x)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Chiedi a Mira', style: TextStyle(color: kOroChiaro))),
        ],
      )),
    );
    if (ok != true || !mounted) return;
    setState(() => _occupato = true);
    final (_, err) = await widget.gioco.account.gestione('crea-ora-chiedi', {
      'quanti': int.tryParse(quanti.text.trim()) ?? 0,
      if (cat.text.trim().isNotEmpty) 'categoria': cat.text.trim(),
      if (sub.text.trim().isNotEmpty) 'sottocategoria': sub.text.trim(),
      'destinazione': dest,
      if (dest == 'espansione' && esp != null) 'espansione': esp,
    });
    if (!mounted) return;
    setState(() => _occupato = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Richiesta inviata. Il pod la prende entro 10 minuti (deve essere acceso).')));
  }

  Future<void> _genera(String taglia) async {
    if (_occupato || _dati == null) return;
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Generare espansione $taglia?', style: serif(20)),
        content: const Text('Surrexi userà solo enigmi già approvati e non assegnati. Il pacchetto resterà in revisione prima della pubblicazione.',
            style: TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Genera', style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    setState(() => _occupato = true);
    final (_, err) = await widget.gioco.account.gestione('espansioni-genera', {'taglia': taglia});
    if (!mounted) return;
    setState(() => _occupato = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Pacchetto creato. Controllalo prima di pubblicarlo.')));
    _carica();
  }

  Future<void> _azione(String rotta, Map<String, dynamic> corpo, String ok) async {
    setState(() => _occupato = true);
    final (_, err) = await widget.gioco.account.gestione(rotta, corpo);
    if (!mounted) return;
    setState(() => _occupato = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? ok)));
    await _carica();
  }

  /// Revisione di un pacchetto: titolo, descrizione e prezzo (solo per le bozze), poi pubblica o ritira.
  Future<void> _apri(Map<String, dynamic> p) async {
    final titolo = TextEditingController(text: p['titolo']?.toString() ?? '');
    final descrizione = TextEditingController(text: p['descrizione']?.toString() ?? '');
    final prezzo = TextEditingController(text: '${p['prezzoMonete'] ?? ''}');
    final bozza = p['stato'] == 'bozza';
    final scelta = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141832),
      builder: (c) => SingleChildScrollView(child: Padding(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + MediaQuery.of(c).viewInsets.bottom),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('Pacchetto ${p['taglia']} · ${p['stato']}', style: serif(20)),
          const SizedBox(height: 10),
          TextField(controller: titolo, enabled: bozza, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Titolo')),
          TextField(controller: descrizione, enabled: bozza, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Descrizione')),
          TextField(controller: prezzo, enabled: bozza, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Prezzo in monete (10–5000)')),
          const SizedBox(height: 8),
          Text('Enigmi: ${(p['enigmi'] as List? ?? const []).join(', ')}', style: const TextStyle(color: kSmorto, fontSize: 11.5)),
          const SizedBox(height: 14),
          if (p['avventura'] is Map) OutlinedButton(onPressed: () => Navigator.pop(c, 'revisione'), child: const Text('Anteprima e revisione del racconto')),
          if (bozza) ...[
            if (p['richiesta'] is Map) Text('Surrexi sta preparando ancora ${(p['richiesta'] as Map)['quanti']} enigmi per questa espansione.',
                style: const TextStyle(color: kCiano, fontSize: 12.5)),
            if (p['avventura'] is! Map) OutlinedButton(onPressed: () => Navigator.pop(c, 'aethra'), child: const Text('Chiedi a Surrexi enigmi su questo tema')),
            const SizedBox(height: 6),
            FilledButton(onPressed: () => Navigator.pop(c, 'salva'), child: const Text('Salva le modifiche')),
            const SizedBox(height: 6),
            FilledButton(onPressed: () => Navigator.pop(c, 'pubblica'), child: const Text('Salva e pubblica nello Shop')),
            TextButton(onPressed: () => Navigator.pop(c, 'ritira'), child: const Text('Scarta la bozza (gli enigmi tornano liberi)')),
          ] else if (p['stato'] == 'pronto')
            TextButton(onPressed: () => Navigator.pop(c, 'ritira'), child: const Text('Ritira dallo Shop (chi l\'ha comprato lo tiene)')),
        ]),
      )),
    );
    if (scelta == null || !mounted) return;
    final id = p['id'];
    if (scelta == 'revisione') {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => RevisioneAvventura(gioco: widget.gioco, id: id.toString())));
      await _carica();
      return;
    }
    if (scelta == 'aethra') {
      final quanti = await showDialog<int>(
        context: context,
        builder: (c) => SimpleDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text('Quanti enigmi chiedi a Surrexi?', style: serif(19)),
          children: [for (final n in const [5, 10, 20]) SimpleDialogOption(onPressed: () => Navigator.pop(c, n), child: Text('$n enigmi', style: const TextStyle(color: kTesto)))],
        ),
      );
      if (quanti == null || !mounted) return;
      await _azione('espansione-chiedi-aethra', {'id': id, 'quanti': quanti},
          'Chiesto a Surrexi: crea $quanti enigmi sul tema e li trovi in Enigmi, già destinati a questa espansione.');
      return;
    }
    if (scelta == 'salva' || scelta == 'pubblica') {
      setState(() => _occupato = true);
      final (_, err) = await widget.gioco.account.gestione('espansione-modifica', {
        'id': id, 'titolo': titolo.text, 'descrizione': descrizione.text, 'prezzoMonete': int.tryParse(prezzo.text.trim()) ?? p['prezzoMonete'],
      });
      if (!mounted) return;
      setState(() => _occupato = false);
      if (err != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
        return;
      }
      if (scelta == 'salva') {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Modifiche salvate.')));
        await _carica();
        return;
      }
      await _azione('espansione-pubblica', {'id': id}, 'Pubblicato: ora è nello Shop.');
    } else if (scelta == 'ritira') {
      await _azione('espansione-ritira', {'id': id, 'motivo': 'deciso dall\'admin'}, bozza ? 'Bozza scartata.' : 'Ritirato dallo Shop.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final disponibili = _dati?['disponibili'] as Map? ?? const {};
    final pacchetti = _dati?['pacchetti'] as List? ?? const [];
    return ListView(padding: const EdgeInsets.all(16), children: [
      Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Fucina delle costellazioni', style: serif(22)),
        const SizedBox(height: 8),
        const Text('Crea pacchetti con enigmi approvati. Nessun pacchetto va nello shop finché non è completo e pubblicato.',
            style: TextStyle(color: kTesto, height: 1.4)),
      ])),
      if (_erroreLettura != null) ErroreCaricamento(_erroreLettura!, riprova: _carica)
      else if (_dati == null) const LinearProgressIndicator(semanticsLabel: 'Caricamento del catalogo'),
      const SizedBox(height: 12),
      if (_dati != null) ...[
        PulsanteOro('Nuova avventura narrativa', onTap: _occupato ? null : () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataProgettoAvventura(gioco: widget.gioco)));
          await _carica();
        }),
        const SizedBox(height: 12),
        PulsanteOro('Crea enigmi ora', onTap: _occupato ? null : _creaOra),
        const SizedBox(height: 12),
      ],
      for (final (taglia, quanti, colore) in const [
        ('piccolo', 5, kCiano),
        ('medio', 10, Color(0xFFC391FF)),
        ('grande', 20, Color(0xFFFFC782)),
      ])
        Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            image: immagineNebulosa(tinta: const Color(0xBB221541)),
            border: Border.all(color: colore),
          ),
          child: Row(children: [
            Icon(Icons.auto_awesome, color: colore, size: 33),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(taglia.toUpperCase(), style: TextStyle(color: colore, fontWeight: FontWeight.w900, letterSpacing: 1.5)),
              Text('$quanti enigmi · disponibili: ${disponibili[taglia] ?? '—'}', style: const TextStyle(color: kTesto, fontSize: 12)),
            ])),
            TextButton(onPressed: _dati != null && !_occupato && (disponibili[taglia] as num? ?? 0) >= quanti
                ? () => _genera(taglia) : null, child: const Text('Genera', style: TextStyle(color: kOroChiaro))),
          ]),
        ),
      if (_dati != null) ...[
        if (_dati?['catalogoRevisionato'] != true) TextButton.icon(icon: const Icon(Icons.library_books), label: const Text('Applica la revisione dei 39 enigmi e prepara le espansioni'),
          onPressed: _occupato ? null : () => _azione('catalogo-ripartisci', {}, 'Catalogo revisionato. Le espansioni sono nelle bozze.')),
        PulsanteOro('Nuova espansione', onTap: _occupato
            ? null
            : () async {
                final id = await nuovaEspansione(context, widget.gioco);
                if (id != null) await _carica();
              }),
        const SizedBox(height: 8),
      ],
      if (_dati != null)
        SwitchListTile(
          value: _dati?['auto'] == true,
          title: const Text('Bozze automatiche', style: TextStyle(color: kTesto)),
          subtitle: const Text('Quando ci sono abbastanza enigmi riservati, il server prepara una bozza. Non pubblica mai da solo.',
              style: TextStyle(color: kSmorto, fontSize: 12)),
          onChanged: _occupato ? null : (v) => _azione('espansioni-auto', {'auto': v}, v ? 'Bozze automatiche attive.' : 'Bozze automatiche spente.'),
        ),
      if (_dati != null)
        SwitchListTile(
          value: _dati?['pubblicaDaSola'] != false,
          title: const Text('Pubblica da sola quando è completa', style: TextStyle(color: kTesto)),
          subtitle: const Text('Gli album completi possono andare nello Shop da soli. Le avventure narrative richiedono sempre la pubblicazione dell’admin.',
              style: TextStyle(color: kSmorto, fontSize: 12)),
          onChanged: _occupato ? null : (v) => _azione('espansioni-pubblica-da-sola', {'si': v}, v ? 'Le espansioni complete vanno nello Shop da sole.' : 'Le pubblichi tu.'),
        ),
      const SizedBox(height: 10),
      if (pacchetti.isNotEmpty) ...[
        Text('Pacchetti creati', style: serif(19)),
        for (final x in pacchetti)
          Card(
            color: const Color(0xFF141832),
            child: ListTile(
              title: Text((x as Map)['titolo']?.toString() ?? 'Senza titolo', style: const TextStyle(color: kTesto)),
              subtitle: Text(
                  '${x['taglia']} · ${(x['enigmi'] as List? ?? const []).length} enigmi · ${x['prezzoMonete']} monete · '
                  '${const {'bozza': 'bozza da rivedere', 'pronto': 'nello Shop', 'ritirato': 'ritirato', 'scartato': 'scartato'}[x['stato']] ?? x['stato']}',
                  style: const TextStyle(color: kSmorto)),
              trailing: const Icon(Icons.chevron_right, color: kOroChiaro),
              onTap: () => _apri(Map<String, dynamic>.from(x)),
            ),
          ),
      ],
    ]);
  }
}

class _Enigmi extends StatefulWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? prova;
  const _Enigmi({required this.gioco, this.prova});
  @override
  State<_Enigmi> createState() => _EnigmiState();
}

class _EnigmiState extends State<_Enigmi> with AutomaticKeepAliveClientMixin {
  static const _filtri = [
    ('giocatori', 'Proposte giocatori', 'giocatore'),
    ('nuovi', 'Da approvare', 'nuovo'),
    ('revisione', 'Da Surrexi', 'revisione'),
    ('tornati', 'Tornati da Surrexi', 'tornati'),
    ('bocciati', 'Non piacciono ai giocatori', 'bocciati'),
    ('rimandati', 'Rimandati in revisione', 'rimandati'),
    ('tenuti', 'Approvati', 'ok'),
    ('scartati', 'Scartati', 'no'),
    ('tutti', 'Tutti', ''),
  ];
  String _filtro = 'nuovi';
  List<Map<String, dynamic>> _enigmi = [];

  /// Idea 8: enigmi in serie — si scelgono più carte e si decide per tutte insieme.
  bool _serie = false, _cieca = true;
  final _letteAllaCieca = <String>{};
  final Set<String> _scelti = {};
  Map<String, dynamic> _conta = {};
  String? _errore;
  bool _carica = true;

  bool _pausa = false;
  bool _pausaOccupato = false;
  Map? _macchinaEnigmi;

  /// Ordine della coda: 'qualita' (prima i verdi più sicuri) o 'recenti'.
  String _ordine = 'qualita';

  /// Decisioni già fatte sullo schermo ma non ancora mandate: «Annulla» le ferma (vedi _programma).
  final List<_Sospeso> _sospesi = [];

  /// Vero mentre è aperta «Una alla volta»: lì «Annulla» è un tasto sempre visibile, non l'avviso in basso.
  bool _silenzioso = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    if (widget.prova == null) {
      _caricaNomiEsp();
      _caricaPausa();
    }
    _aggiorna();
  }

  @override
  void dispose() {
    // uscendo dalla schermata le decisioni in attesa partono subito
    for (final s in [..._sospesi]) {
      s.timer.cancel();
      s.invia();
    }
    _sospesi.clear();
    super.dispose();
  }

  /// Mostra subito la decisione e la manda al server dopo qualche secondo: fino ad allora c'è «Annulla».
  void _programma(Map<String, dynamic> e, String testo, Future<String?> Function() invia, {bool avviso = true, String? prima}) {
    final s = _Sospeso(e, invia, prima);
    s.timer = Timer(const Duration(seconds: 7), () async {
      if (!_sospesi.remove(s)) return;
      final err = await s.invia();
      if (err != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err), backgroundColor: const Color(0xFF5A1F2A)));
        _aggiorna();
      }
    });
    _sospesi.add(s);
    if (!avviso || _silenzioso || !mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(testo),
      duration: const Duration(seconds: 6),
      backgroundColor: const Color(0xFF141832),
      action: SnackBarAction(label: 'Annulla', textColor: kOroChiaro, onPressed: () {
        if (_annullaUltimo(s)) _aggiorna();
      }),
    ));
  }

  /// Ferma una decisione non ancora mandata (l'ultima se non si dice quale). False se è già partita.
  bool _annullaUltimo([_Sospeso? quale]) {
    final s = quale ?? (_sospesi.isEmpty ? null : _sospesi.last);
    if (s == null || !_sospesi.remove(s)) return false;
    s.timer.cancel();
    if (s.prima != null) s.e['stato'] = s.prima;
    return true;
  }

  Future<String?> _invio(String rotta, Map<String, dynamic> dati) async =>
      widget.prova != null ? null : (await widget.gioco.account.gestione(rotta, dati)).$2;

  Future<void> _caricaPausa() async {
    final (j, _) = await widget.gioco.account.gestione('pausa-enigmi-stato');
    if (!mounted || j == null) return;
    setState(() {
      _pausa = j['pausa'] == true;
      _macchinaEnigmi = j['macchina'] is Map ? j['macchina'] as Map : null;
    });
  }

  Future<void> _cambiaPausa(bool pausa) async {
    if (widget.prova != null) return;
    setState(() => _pausaOccupato = true);
    final (j, err) = await widget.gioco.account.gestione('pausa-enigmi', {'pausa': pausa});
    if (!mounted) return;
    setState(() {
      _pausaOccupato = false;
      if (err == null && j != null) _pausa = pausa;
    });
    if (err == null) Future.delayed(const Duration(seconds: 40), () { if (mounted) _caricaPausa(); });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? (pausa ? 'Pausa: Mira finisce la parola in corso e poi si ferma (entro un minuto lo vedi qui).' : 'Ripresa: Mira riparte con le parole successive.')),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (widget.prova != null) {
      _enigmi = [for (final e in widget.prova!)
        if (_filtro == 'giocatori' ? e['origine'] == 'giocatore' && _stato(e) == 'nuovo' : _filtro == 'tutti' || _stato(e) == _filtri.firstWhere((f) => f.$1 == _filtro).$3) e];
      _conta = {for (final k in ['nuovo', 'ok', 'no', 'revisione']) k: widget.prova!.where((e) => _stato(e) == k).length};
      setState(() => _carica = false);
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('enigmi?filtro=${_filtro == 'giocatori' ? 'tutti' : _filtro}&ordine=$_ordine');
    if (!mounted) return;
    final inAttesa = {for (final s in _sospesi) s.e['id'].toString()};
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) {
        _enigmi = [for (final x in j['enigmi'] as List? ?? const [])
          if ((_filtro != 'giocatori' || ((x as Map)['origine'] == 'giocatore' && x['stato'] == 'nuovo')) && !inAttesa.contains((x as Map)['id'].toString()))
            Map<String, dynamic>.from(x)];
        _conta = Map<String, dynamic>.from(j['conta'] as Map? ?? const {});
      }
    });
  }

  static String _stato(Map<String, dynamic> e) => (e['stato'] ?? 'nuovo').toString();

  /// Esporta in un file JSON gli enigmi ancora da decidere (da approvare, proposte dei giocatori,
  /// in revisione da Surrexi) e lo apre nella condivisione di iOS. Solo lettura: non cambia nulla.
  Future<void> _esportaInAttesa() async {
    final visti = <String>{}, uscita = <Map<String, dynamic>>[];
    for (final filtro in ['nuovi', 'revisione']) {
      final (j, e) = await widget.gioco.account.gestione('enigmi?filtro=$filtro');
      if (!mounted) return;
      if (e != null || j == null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? 'Esportazione non riuscita')));
        return;
      }
      for (final x in j['enigmi'] as List? ?? const []) {
        final m = Map<String, dynamic>.from(x as Map);
        if (!visti.add(m['id'].toString())) continue;
        uscita.add({
          for (final k in ['id', 'parola', 'indizi', 'forme', 'difficolta', 'stato', 'statoProposta', 'origine', 'categoria', 'autore', 'creato', 'perEspansione'])
            if (m[k] != null) k: m[k],
        });
      }
    }
    if (uscita.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Nessun enigma in attesa da esportare.')));
      return;
    }
    final nome = 'allusive-enigmi-in-attesa-${Progressi.giorno(DateTime.now())}.json';
    final testo = const JsonEncoder.withIndent(' ').convert({'esportati': DateTime.now().toIso8601String(), 'enigmi': uscita});
    final file = XFile.fromData(Uint8List.fromList(utf8.encode(testo)), mimeType: 'application/json', name: nome);
    final box = context.findRenderObject() as RenderBox?;
    await Share.shareXFiles([file], fileNameOverrides: [nome],
        subject: '${uscita.length} enigmi in attesa', sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size);
  }

  /// Sceglie in quale espansione (in bozza) mettere l'enigma; si può anche crearne una nuova al volo.
  Future<String?> _scegliEspansione(Map<String, dynamic> e) async {
    final (j, err) = await widget.gioco.account.gestione('espansioni');
    if (!mounted) return null;
    if (j == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? 'Espansioni non disponibili.')));
      return null;
    }
    final aperte = [
      for (final x in j['pacchetti'] as List? ?? const [])
        if ((x as Map)['stato'] == 'bozza') Map<String, dynamic>.from(x)
    ];
    final taglie = Map<String, dynamic>.from(j['taglie'] as Map? ?? const {});
    final scelta = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF141832),
      builder: (c) => SafeArea(
        child: ListView(shrinkWrap: true, padding: const EdgeInsets.all(14), children: [
          Text('In quale espansione va «${e['parola']}»?', style: serif(19)),
          const SizedBox(height: 8),
          for (final p in aperte)
            ListTile(
              leading: Icon(p['id'] == e['perEspansione'] ? Icons.star_rounded : Icons.auto_awesome, color: kOro),
              title: Text(p['titolo'].toString(), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
              subtitle: Text('${(p['enigmi'] as List? ?? const []).length}/${taglie[p['taglia']] ?? '?'} enigmi · ${p['taglia']}'
                  '${p['id'] == e['perEspansione'] ? ' · creato da Surrexi per questa' : ''}', style: const TextStyle(color: kSmorto)),
              onTap: () => Navigator.pop(c, p['id'].toString()),
            ),
          ListTile(
            leading: const MedaglioneCeleste(icona: Icons.add_circle_outline),
            title: const Text('Nuova espansione…', style: TextStyle(color: kCiano)),
            onTap: () => Navigator.pop(c, '+'),
          ),
        ]),
      ),
    );
    if (scelta != '+' || !mounted) return scelta;
    return nuovaEspansione(context, widget.gioco);
  }

  /// Nomi delle espansioni (per mostrare dove Surrexi vuole mettere ogni enigma).
  Map<String, String> _nomiEsp = {};
  Future<void> _caricaNomiEsp() async {
    final (j, _) = await widget.gioco.account.gestione('espansioni');
    if (!mounted || j == null) return;
    setState(() => _nomiEsp = {for (final x in j['pacchetti'] as List? ?? const []) (x as Map)['id'].toString(): x['titolo'].toString()});
  }

  /// Approva (o rimette) un enigma. Torna false se si annulla la scelta dell'espansione.
  Future<bool> _decidi(Map<String, dynamic> e, String stato, {bool espansioni = false, bool tornei = false, bool gratis = false}) async {
    String? espansione;
    if (espansioni) {
      espansione = await _scegliEspansione(e);
      if (espansione == null) return false;
    }
    final prima = _stato(e);
    setState(() {
      e['stato'] = stato;
      if (_filtro != 'tutti' && _filtro != 'rimandati') _enigmi.remove(e);
      _conta[prima] = ((_conta[prima] as num?) ?? 1) - 1;
      _conta[stato] = ((_conta[stato] as num?) ?? 0) + 1;
    });
    final testo = tornei
        ? 'Riservato ai tornei: non andrà mai sui telefoni.'
        : espansioni
            ? 'Messo nell\'espansione: non andrà gratis nel gioco.'
            : gratis
                ? 'Reso gratis: entra nel gioco normale.'
                : stato == 'ok' && e['perEspansione'] != null
                    ? 'Approvato in «${_nomiEsp[e['perEspansione']] ?? e['perEspansione']}».'
                    : stato == 'ok' ? '«${e['parola']}» approvato.' : 'Fatto.';
    _programma(e, testo, prima: prima, () async {
      final err = await _invio('enigma', {
        'id': e['id'], 'stato': stato, if (espansioni) 'destinazione': 'espansioni', if (espansione != null) 'espansione': espansione, if (tornei) 'destinazione': 'tornei',
        if (gratis) 'gratis': true,
      });
      if (err == null && mounted && widget.prova == null && e['perEspansione'] != null) _caricaNomiEsp();
      return err;
    });
    return true;
  }

  /// Rifai: tutto l'enigma torna a Surrexi; quando l'ha riscritto ricompare in «Tornati da Surrexi».
  Future<bool> _rifai(Map<String, dynamic> e, [String? segnalazione]) async {
    // solo gli enigmi di Mira (aehtra-…) si correggono indizio per indizio; le proposte dei giocatori si rifanno intere
    if (segnalazione == null && '${e['id']}'.startsWith('aehtra-')) {
      final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
      final scelta = await _scegliIndiziDaRifare(context, parola: '${e['parola']}', indizi: indizi);
      if (scelta == null || !mounted) return false;
      if (!scelta.tutto) return _rifaiSolo(e, scelta);
    }
    final motivo = segnalazione ?? await _chiediPerche(context,
        titolo: 'Rifare «${e['parola']}»?',
        spiega: 'Surrexi riscrive tutti gli indizi. Quando ha finito lo ritrovi in «Tornati da Surrexi».',
        pulsante: 'Manda a Surrexi',
        iniziale: _motiviSemaforo(e));
    if (motivo == null || !mounted) return false;
    final prima = _stato(e);
    setState(() {
      e['stato'] = 'revisione';
      if (_filtro != 'tutti' && _filtro != 'revisione' && _filtro != 'rimandati') _enigmi.remove(e);
      _conta[prima] = ((_conta[prima] as num?) ?? 1) - 1;
      _conta['revisione'] = ((_conta['revisione'] as num?) ?? 0) + 1;
    });
    _programma(e, 'Mandato a Surrexi da rifare: lo ritrovi in «Tornati da Surrexi».', prima: prima, () => _invio('rifai', {'id': e['id'], 'motivo': motivo}));
    return true;
  }

  /// Rifai solo gli indizi scelti: Mira riscrive quelli, il resto dell'enigma non cambia.
  Future<bool> _rifaiSolo(Map<String, dynamic> e, _SceltaRifai scelta) async {
    final prima = _stato(e);
    final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
    setState(() {
      e['stato'] = 'revisione';
      e['segnalati'] = [for (final x in scelta.indizi) {...x, 'indizio': indizi[x['indice'] as int]}];
      if (_filtro != 'tutti' && _filtro != 'revisione' && _filtro != 'rimandati') _enigmi.remove(e);
      _conta[prima] = ((_conta[prima] as num?) ?? 1) - 1;
      _conta['revisione'] = ((_conta['revisione'] as num?) ?? 0) + 1;
    });
    _programma(e, 'Mira rifà solo ${scelta.descrizione}: lo ritrovi in «Tornati da Surrexi».', prima: prima,
        () => _invio('segnala', {'id': e['id'], 'indizi': scelta.indizi}));
    return true;
  }

  /// Elimina: via per sempre dalla bacheca; Surrexi riceve il perché e impara a non ripetere quella struttura.
  Future<bool> _elimina(Map<String, dynamic> e) async {
    final motivo = await _chiediPerche(context,
        titolo: 'Eliminare «${e['parola']}» per sempre?',
        spiega: 'Sparisce dalla bacheca e dal gioco. Surrexi riceve l\'enigma con le sue revisioni e impara che quella struttura non va. '
            'Hai qualche secondo per annullare.',
        pulsante: 'Elimina');
    if (motivo == null || !mounted) return false;
    final prima = _stato(e);
    setState(() {
      _enigmi.remove(e);
      _conta[prima] = ((_conta[prima] as num?) ?? 1) - 1;
    });
    _programma(e, 'Eliminato. Surrexi ne terrà conto.', () => _invio('elimina', {'id': e['id'], 'motivo': motivo}));
    return true;
  }

  Future<void> _inSerie(String azione) async {
    final lista = [for (final e in _enigmi) if (_scelti.contains(e['id'].toString())) e];
    if (lista.isEmpty) return;
    String motivo = '';
    if (azione != 'ok') {
      final m = await _chiediPerche(context,
          titolo: azione == 'elimina' ? 'Eliminare ${lista.length} enigmi per sempre?' : 'Rifare ${lista.length} enigmi?',
          spiega: azione == 'elimina'
              ? 'Spariscono dalla bacheca e dal gioco. Surrexi riceve il perché e impara a non ripetere quelle strutture.'
              : 'Surrexi riscrive tutti gli indizi di ciascuno; li ritrovi in «Tornati da Surrexi».',
          pulsante: azione == 'elimina' ? 'Elimina tutti' : 'Manda a Surrexi');
      if (m == null || !mounted) return;
      motivo = m;
    }
    setState(() {
      for (final e in lista) {
        _enigmi.remove(e);
      }
      _scelti.clear();
    });
    if (widget.prova != null) return;
    for (final e in lista) {
      _programma(e, '', () => switch (azione) {
            'ok' => _invio('enigma', {'id': e['id'], 'stato': 'ok'}),
            'elimina' => _invio('elimina', {'id': e['id'], 'motivo': motivo}),
            _ => _invio('rifai', {'id': e['id'], 'motivo': motivo}),
          }, avviso: false);
    }
    final miei = [..._sospesi.sublist(_sospesi.length - lista.length)];
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('${lista.length} enigmi ${azione == 'ok' ? 'approvati' : azione == 'elimina' ? 'eliminati' : 'mandati a Surrexi'}.'),
      duration: const Duration(seconds: 6),
      backgroundColor: const Color(0xFF141832),
      action: SnackBarAction(label: 'Annulla', textColor: kOroChiaro, onPressed: () {
        var fermati = 0;
        for (final s in miei) {
          if (_annullaUltimo(s)) fermati++;
        }
        if (fermati > 0) _aggiorna();
      }),
    ));
  }

  /// Gli enigmi verdi della coda che si possono approvare in blocco.
  List<Map<String, dynamic>> get _verdi => [for (final e in _enigmi) if (_verdeApprovabile(e)) e];

  /// Approva tutti i verdi con un tasto: il server ricontrolla il semaforo prima di approvare.
  Future<void> _approvaVerdi() async {
    final verdi = _verdi;
    if (verdi.isEmpty) return;
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Approvare ${verdi.length} enigmi verdi?', style: serif(20)),
        content: const Text('Hanno superato tutti i controlli automatici. Il server li ricontrolla e salta quelli che nel frattempo sono cambiati. '
            'Hai qualche secondo per annullare.', style: TextStyle(color: kTesto, height: 1.35)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Approva tutti', style: TextStyle(color: _kVerde))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    HapticFeedback.mediumImpact();
    setState(() {
      for (final e in verdi) {
        _enigmi.remove(e);
      }
      _conta['nuovo'] = ((_conta['nuovo'] as num?) ?? verdi.length) - verdi.length;
      _conta['ok'] = ((_conta['ok'] as num?) ?? 0) + verdi.length;
    });
    if (widget.prova != null) return;
    final ids = [for (final e in verdi) e['id'].toString()];
    _programma({'id': 'verdi-${ids.length}-${DateTime.now().millisecondsSinceEpoch}', 'ids': ids}, '${verdi.length} enigmi verdi approvati.', () async {
      final (j, err) = await widget.gioco.account.gestione('enigmi-approva-verdi', {'ids': ids});
      if (err != null) return err;
      final saltati = (j?['saltati'] as List? ?? const []).length;
      if (saltati > 0) return '$saltati non approvati: nel frattempo non erano più verdi. Li ritrovi nella coda.';
      return null;
    });
  }

  /// Apre la revisione una carta alla volta, con la coda così com'è ordinata adesso.
  Future<void> _unaAllaVolta() async {
    final coda = [for (final e in _enigmi) if (_stato(e) == 'nuovo') e];
    if (coda.isEmpty) return;
    _silenzioso = true;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => _UnaAllaVolta(
          enigmi: coda,
          nomiEsp: _nomiEsp,
          approva: (e) => _decidi(e, 'ok'),
          rimanda: (e) => _rifai(e),
          elimina: _elimina,
          annulla: () => _annullaUltimo(),
          correggi: _correggi,
        )));
    _silenzioso = false;
    if (mounted) _aggiorna();
  }

  /// Tocco sulla bandierina di un indizio: versioni pronte (enigmi di Surrexi da approvare) oppure Surrexi.
  Future<void> _correggi(Map<String, dynamic> e, int indice) async {
    final pronte = widget.prova == null && _stato(e) == 'nuovo' && e['id'].toString().startsWith('aehtra-');
    if (!pronte) return _segnala(e, indice);
    final r = await _correggiIndizio(context, widget.gioco, e, indice);
    if (!mounted || r == null) return;
    if (r == 'surrexi') return _segnala(e, indice);
    if (r is Map<String, dynamic>) {
      setState(() => e.addAll(r));
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Indizio sostituito.')));
    }
  }

  /// Segnala un indizio sbagliato: l'enigma torna a Surrexi, che lo riscrive e impara dall'errore.
  Future<void> _segnala(Map<String, dynamic> e, int indice) async {
    final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
    final motivo = await _chiediMotivo(context, indizi[indice], indice, iniziale: _motiviSemaforoIndizio(e, indice));
    if (motivo == null || !mounted) return;
    final prima = _stato(e);
    setState(() {
      e['stato'] = 'revisione';
      e['segnalati'] = [
        ...[for (final x in e['segnalati'] as List? ?? const []) x].where((x) => x is Map && x['indice'] != indice),
        {'indice': indice, 'indizio': indizi[indice], 'motivo': motivo},
      ];
      if (_filtro != 'tutti' && _filtro != 'revisione' && prima != 'revisione') {
        _enigmi.remove(e);
        _conta[prima] = ((_conta[prima] as num?) ?? 1) - 1;
        _conta['revisione'] = ((_conta['revisione'] as num?) ?? 0) + 1;
      }
    });
    if (widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione('segnala', {'id': e['id'], 'indice': indice, 'motivo': motivo});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? 'Mandato a Surrexi: lo riscrive appena il pod è acceso, poi torna qui da approvare.'),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
    if (err != null) _aggiorna();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      if (widget.prova == null)
        Container(
          margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFF141832),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: _pausa ? const Color(0xFFFFC46B) : const Color(0xFF4E4392)),
          ),
          child: Row(children: [
            Icon(_pausa ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded,
                color: _pausa ? const Color(0xFFFFC46B) : const Color(0xFF66E9AE), size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(
                  _pausa ? 'Produzione di enigmi in pausa' : 'Produzione di enigmi attiva',
                  style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
                ),
                Text(rigaMacchina(_macchinaEnigmi), style: const TextStyle(color: kSmorto, fontSize: 12)),
              ]),
            ),
            if (_pausaOccupato)
              const SizedBox(width: 18, height: 18, child: AttesaCeleste(lato: 18, colore: kOroChiaro))
            else
              OutlinedButton(
                onPressed: () => _cambiaPausa(!_pausa),
                style: OutlinedButton.styleFrom(
                  foregroundColor: _pausa ? const Color(0xFF66E9AE) : const Color(0xFFFFC46B),
                  side: BorderSide(color: _pausa ? const Color(0xFF66E9AE) : const Color(0xFFFFC46B)),
                ),
                child: Text(_pausa ? 'Riprendi' : 'Pausa'),
              ),
          ]),
        ),
      SizedBox(
        height: 54,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(14, 10, 14, 4), children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              selected: _serie,
              onSelected: (v) => setState(() {
                _serie = v;
                _scelti.clear();
              }),
              avatar: Icon(Icons.checklist_rounded, size: 18, color: _serie ? const Color(0xFF21132A) : kOroChiaro),
              label: const Text('In serie'),
              labelStyle: TextStyle(color: _serie ? const Color(0xFF21132A) : kTesto, fontWeight: FontWeight.w600),
              selectedColor: kOro,
              backgroundColor: const Color(0xFF141832),
              side: const BorderSide(color: Color(0xFF8A7049)),
              showCheckmark: false,
            ),
          ),
          if (widget.prova == null) TastoImportaJson(gioco: widget.gioco, tipo: 'enigmi', onFatto: _aggiorna),
          if (widget.prova == null) TastoCreaConRicerca(gioco: widget.gioco, onFatto: _aggiorna),
          if (widget.prova == null)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                onPressed: _esportaInAttesa,
                avatar: const Icon(Icons.ios_share_rounded, size: 18, color: kOroChiaro),
                label: const Text('Esporta'),
                labelStyle: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
                backgroundColor: const Color(0xFF141832),
                side: const BorderSide(color: Color(0xFF8A7049)),
              ),
            ),
          if (_filtro == 'nuovi' || _filtro == 'tornati' || _filtro == 'giocatori') ...[
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                onPressed: _enigmi.isEmpty ? null : _unaAllaVolta,
                avatar: const Icon(Icons.swipe_rounded, size: 18, color: kOroChiaro),
                label: const Text('Una alla volta'),
                labelStyle: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
                backgroundColor: const Color(0xFF141832),
                side: const BorderSide(color: Color(0xFF8A7049)),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                onPressed: () {
                  _ordine = _ordine == 'qualita' ? 'recenti' : 'qualita';
                  _aggiorna();
                },
                avatar: Icon(_ordine == 'qualita' ? Icons.workspace_premium_rounded : Icons.schedule_rounded, size: 18, color: kCiano),
                label: Text(_ordine == 'qualita' ? 'Prima i migliori' : 'Prima i più recenti'),
                labelStyle: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
                backgroundColor: const Color(0xFF141832),
                side: const BorderSide(color: Color(0xFF3A6E86)),
              ),
            ),
          ],
          for (final f in _filtri)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: _filtro == f.$1,
                onSelected: (_) {
                  _filtro = f.$1;
                  _scelti.clear();
                  _aggiorna();
                },
                label: Text(f.$1 == 'giocatori' || f.$3.isEmpty ? f.$2 : '${f.$2} · ${_conta[f.$3] ?? 0}'),
                labelStyle: TextStyle(color: _filtro == f.$1 ? const Color(0xFF21132A) : kTesto, fontWeight: FontWeight.w600),
                selectedColor: kOro,
                backgroundColor: const Color(0xFF141832),
                side: const BorderSide(color: Color(0x59E1C287)),
                showCheckmark: false,
              ),
            ),
        ]),
      ),
      if (!_serie && _filtro == 'nuovi' && _verdi.isNotEmpty)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 4, 14, 4),
          child: _Bottone(
              testo: _verdi.length == 1 ? 'Approva l\'enigma verde' : 'Approva i ${_verdi.length} verdi',
              icona: Icons.done_all_rounded,
              colore: _kVerde,
              attivo: true,
              onTap: _approvaVerdi),
        ),
      if (_serie)
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 4),
          child: Row(children: [
            TextButton(
              onPressed: () => setState(() {
                if (_scelti.length == _enigmi.length) {
                  _scelti.clear();
                } else {
                  _scelti.addAll(_enigmi.map((e) => e['id'].toString()));
                }
              }),
              child: Text(_scelti.length == _enigmi.length && _enigmi.isNotEmpty ? 'Nessuno' : 'Tutti', style: const TextStyle(color: kOroChiaro)),
            ),
            Text('${_scelti.length} scelti', style: const TextStyle(color: kSmorto)),
            const Spacer(),
            IconButton(
                tooltip: 'Elimina',
                onPressed: _scelti.isEmpty ? null : () => _inSerie('elimina'),
                icon: const Icon(Icons.delete_outline_rounded, color: Color(0xFFFF5C7A))),
            IconButton(
                tooltip: 'Rifai',
                onPressed: _scelti.isEmpty ? null : () => _inSerie('rifai'),
                icon: const Icon(Icons.autorenew_rounded, color: Color(0xFFFFC46B))),
            IconButton(
                tooltip: 'Approva',
                onPressed: _scelti.isEmpty ? null : () => _inSerie('ok'),
                icon: const Icon(Icons.check_circle_outline_rounded, color: Color(0xFF66E9AE))),
          ]),
        )
      else if ((_filtro == 'nuovi' || _filtro == 'giocatori') && _enigmi.isNotEmpty)
        SwitchListTile(dense: true, title: const Text('Revisione alla cieca'), value: _cieca,
          onChanged: (v) => setState(() => _cieca = v)),
      if (_filtro == 'giocatori')
        const Padding(
          padding: EdgeInsets.fromLTRB(14, 4, 14, 8),
          child: Text('Proposte inviate dai giocatori: leggi parola e indizi, poi scegli se pubblicare, mandare a Surrexi o eliminare con una motivazione.',
              style: TextStyle(color: kCiano, fontSize: 12.5, height: 1.3)),
        ),
      Expanded(
        child: _carica
            ? const Scheletro()
            : _errore != null
                ? _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna)
                : _enigmi.isEmpty
                    ? _Messaggio(
                        icona: Icons.task_alt,
                        testo: switch (_filtro) {
                          'nuovi' => 'Nessun enigma da approvare.\nSurrexi ne crea altri quando accendi il pod.',
                          'revisione' => 'Nessun enigma in revisione.\nQui vedi quelli che hai rimandato a Surrexi.',
                          'tornati' => 'Nessun enigma tornato da Surrexi.\nQui arrivano quelli che hai fatto rifare, appena Surrexi li riscrive.',
                          'bocciati' => 'Nessun enigma bocciato dai giocatori.\nCon troppi 👎 un enigma torna da solo a Surrexi.',
                          'rimandati' => 'Non hai ancora rimandato nessun enigma a Surrexi.\nQui restano tutti, anche dopo la correzione.',
                          _ => 'Nessun enigma qui.',
                        },
                        onRiprova: _aggiorna)
                    : RefreshIndicator(
                        color: kOro,
                        onRefresh: _aggiorna,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                          itemCount: _enigmi.length,
                          itemBuilder: (_, i) {
                            final e = _enigmi[i];
                            if (_cieca && !_serie && !_letteAllaCieca.contains(e['id'].toString()) && (_filtro == 'nuovi' || _filtro == 'giocatori')) {
                              return Card(child: ListTile(title: Text('Enigma ${i+1}'), subtitle: Text('${(e['indizi'] as List? ?? []).length} indizi'),
                                leading: _colore(e).isEmpty ? null : _Pallino(_colore(e), lato: 14),
                                trailing: const Icon(Icons.chevron_right), onTap: () async {
                                  final motivo = await Navigator.push<String>(context, MaterialPageRoute(builder: (_) => RevisioneCieca(enigma: e, gioco: widget.gioco)));
                                  if (!mounted) return;
                                  if (motivo == null) return;
                                  if (motivo.isNotEmpty) { await _rifai(e,motivo); } else { setState(() => _letteAllaCieca.add(e['id'].toString())); }
                                }));
                            }
                            final carta = _CartaEnigma(
                              e: e,
                              onTieni: () => _decidi(e, 'ok'),
                              onEspansione: e['proposta'] == true || e['perEspansione'] != null ? null : () => _decidi(e, 'ok', espansioni: true),
                              onGratis: e['perEspansione'] == null ? null : () => _decidi(e, 'ok', gratis: true),
                              nomeEspansione: _nomiEsp[e['perEspansione']],
                              onTornei: e['proposta'] == true ? null : () => _decidi(e, 'ok', tornei: true),
                              onScarta: () => _rifai(e),
                              onElimina: () => _elimina(e),
                              onSegnala: (k) => _correggi(e, k),
                              onPortata: () => cambiaPortata(context, widget.gioco, e, () => setState(() {})),
                            );
                            if (_serie) {
                              final id = e['id'].toString(), si = _scelti.contains(id);
                              return GestureDetector(
                                onTap: () => setState(() => si ? _scelti.remove(id) : _scelti.add(id)),
                                child: Stack(children: [
                                  AbsorbPointer(child: Opacity(opacity: si ? 1 : .7, child: carta)),
                                  Positioned(
                                    top: 10,
                                    right: 10,
                                    child: Icon(si ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                                        color: si ? kOro : kSmorto, size: 30),
                                  ),
                                ]),
                              );
                            }
                            if (_filtro != 'nuovi') return carta;
                            // Idea 83: scorri a destra per approvare, a sinistra per scartare.
                            return Dismissible(
                              key: ValueKey('enigma-${e['id']}'),
                              background: const _Sfondo(destra: false),
                              secondaryBackground: const _Sfondo(destra: true),
                              confirmDismiss: (d) async {
                                if (d == DismissDirection.startToEnd) return true;
                                await _rifai(e);
                                return false;
                              },
                              onDismissed: (_) => _decidi(e, 'ok'),
                              child: carta,
                            );
                          },
                        ),
                      ),
      ),
    ]);
  }
}

// ---------------------------------------------------------------- catalogo (gli enigmi dell'app, non di Surrexi)

class _Catalogo extends StatefulWidget {
  final Gioco gioco;
  final Map<String, Map<String, dynamic>>? prova;
  const _Catalogo({required this.gioco, this.prova});
  @override
  State<_Catalogo> createState() => _CatalogoState();
}

class _CatalogoState extends State<_Catalogo> with AutomaticKeepAliveClientMixin {
  static const _filtri = [
    ('tutti', 'Tutti'),
    ('base', 'Mai controllati'),
    ('bocciati', 'Non piacciono'),
    ('nuovo', 'Da approvare'),
    ('revisione', 'Da Surrexi'),
    ('ok', 'Corretti'),
    ('no', 'Tolti'),
  ];
  String _filtro = 'tutti';
  String _cerca = '';
  Map<String, Map<String, dynamic>> _server = {};
  Map<String, dynamic> _voti = {};
  Map<String, dynamic> _stat = {};
  String? _errore;
  bool _carica = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (widget.prova != null) {
      _server = widget.prova!;
      setState(() => _carica = false);
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('catalogo');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) {
        _server = {
          for (final x in j['enigmi'] as List? ?? const [])
            (x as Map)['id'].toString(): Map<String, dynamic>.from(x),
        };
        _voti = Map<String, dynamic>.from(j['voti'] as Map? ?? const {});
        _stat = Map<String, dynamic>.from(j['stat'] as Map? ?? const {});
      }
    });
  }

  /// L'enigma come lo vede l'admin: la scheda del server se esiste, altrimenti quello del telefono.
  Map<String, dynamic> _scheda(Enigma e) {
    final g = widget.gioco;
    final srv = _server[e.id];
    final info = [g.temaDi(e), Enigma.nomiDifficolta[g.difficoltaDi(e)] ?? g.difficoltaDi(e)].whereType<String>().join(' · ');
    final portata = {'portata': e.portata, 'motivoPortata': e.motivoPortata};
    if (srv != null) return {...portata, ...srv, 'tema': info, 'stato': (srv['stato'] ?? 'nuovo').toString(), 'stat': _stat[e.parola]};
    return {
      ...portata,
      'id': e.id,
      'parola': e.parola,
      'indizi': e.indizi,
      'tema': info,
      'stato': 'base',
      'difficolta': e.difficolta,
      'voti': _voti[e.id],
      'stat': _stat[e.parola]
    };
  }

  static int _giu(Map<String, dynamic> x) => x['voti'] is Map ? ((x['voti'] as Map)['giu'] as num? ?? 0).toInt() : 0;

  Map<String, dynamic> _corpo(Map<String, dynamic> e) =>
      {'id': e['id'], 'parola': e['parola'], 'indizi': e['indizi'], 'difficolta': e['difficolta'] ?? 'normal'};

  Future<void> _rifai(Map<String, dynamic> e, [String? segnalazione]) async {
    if (segnalazione == null) {
      final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
      final scelta = await _scegliIndiziDaRifare(context, parola: '${e['parola']}', indizi: indizi);
      if (scelta == null || !mounted) return;
      if (!scelta.tutto) {
        setState(() => _server[e['id'].toString()] = {
              ...e,
              'stato': 'revisione',
              'segnalati': [for (final x in scelta.indizi) {...x, 'indizio': indizi[x['indice'] as int]}],
            });
        if (widget.prova != null) return;
        final (_, err) = await widget.gioco.account.gestione('catalogo-segnala', {'enigma': _corpo(e), 'indizi': scelta.indizi});
        _avviso(err, 'Mira rifà solo ${scelta.descrizione}; finché non lo approvi non esce nelle partite.');
        if (err != null) _aggiorna();
        return;
      }
    }
    final motivo = segnalazione ?? await _chiediPerche(context,
        titolo: 'Rifare «${e['parola']}»?',
        spiega: 'Surrexi riscrive tutti gli indizi; intanto l\'enigma non esce nelle partite. Quando torna lo trovi in «Da approvare».',
        pulsante: 'Manda a Surrexi');
    if (motivo == null || !mounted) return;
    setState(() => _server[e['id'].toString()] = {...e, 'stato': 'revisione'});
    if (widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione('rifai', {'id': e['id'], 'motivo': motivo, 'enigma': _corpo(e)});
    _avviso(err, 'Mandato a Surrexi da rifare.');
    if (err != null) _aggiorna();
  }

  Future<void> _elimina(Map<String, dynamic> e) async {
    final motivo = await _chiediPerche(context,
        titolo: 'Eliminare «${e['parola']}» per sempre?',
        spiega: 'Non uscirà più nelle partite. Surrexi riceve l\'enigma e impara che quella struttura non va.',
        pulsante: 'Elimina');
    if (motivo == null || !mounted) return;
    setState(() => _server[e['id'].toString()] = {...e, 'stato': 'no', 'eliminato': true});
    if (widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione('elimina', {'id': e['id'], 'motivo': motivo, 'enigma': _corpo(e)});
    _avviso(err, 'Eliminato: non uscirà più. Surrexi ne terrà conto.');
    if (err != null) _aggiorna();
  }

  void _avviso(String? err, String ok) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? ok),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
  }

  Future<void> _segnala(Map<String, dynamic> e, int indice) async {
    final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
    final motivo = await _chiediMotivo(context, indizi[indice], indice);
    if (motivo == null || !mounted) return;
    setState(() {
      _server[e['id'].toString()] = {
        ...e,
        'stato': 'revisione',
        'segnalati': [
          ...[for (final x in e['segnalati'] as List? ?? const []) x].where((x) => x is Map && x['indice'] != indice),
          {'indice': indice, 'indizio': indizi[indice], 'motivo': motivo},
        ],
      };
    });
    if (widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione('catalogo-segnala', {
      'enigma': {'id': e['id'], 'parola': e['parola'], 'indizi': indizi, 'difficolta': e['difficolta'] ?? 'normal'},
      'indice': indice,
      'motivo': motivo,
    });
    _avviso(err, 'Mandato a Surrexi: finché non lo approvi non esce nelle partite.');
    if (err != null) _aggiorna();
  }

  Future<void> _decidi(Map<String, dynamic> e, String stato) async {
    final id = e['id'].toString();
    final esiste = _server.containsKey(id);
    setState(() => _server[id] = {...e, 'stato': stato});
    if (widget.prova != null) return;
    final (_, err) = esiste
        ? await widget.gioco.account.gestione('enigma', {'id': id, 'stato': stato})
        // mai toccato prima: per toglierlo lo si registra direttamente come «tolto»
        : await widget.gioco.account.gestione('catalogo-segnala', {
            'enigma': {'id': id, 'parola': e['parola'], 'indizi': e['indizi'], 'difficolta': e['difficolta'] ?? 'normal'},
            'tutto': true,
            'motivo': 'tolto dall\'admin',
          });
    _avviso(err, stato == 'no' ? 'Tolto: non uscirà più nelle partite.' : 'Fatto: nelle partite esce questa versione.');
    if (err != null) _aggiorna();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final tutte = [for (final e in widget.gioco.catalogo.base) _scheda(e)];
    final conta = <String, int>{};
    for (final x in tutte) {
      conta[x['stato'] as String] = (conta[x['stato'] as String] ?? 0) + 1;
      if (_giu(x) > 0) conta['bocciati'] = (conta['bocciati'] ?? 0) + 1;
    }
    if (_filtro == 'bocciati') tutte.sort((a, b) => _giu(b).compareTo(_giu(a)));
    final q = _cerca.trim().toLowerCase();
    final lista = [
      for (final x in tutte)
        if ((_filtro == 'tutti' || x['stato'] == _filtro || (_filtro == 'bocciati' && _giu(x) > 0)) && (q.isEmpty || x['parola'].toString().contains(q))) x
    ];
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
        child: TextField(
          onChanged: (t) => setState(() => _cerca = t),
          style: const TextStyle(color: kTesto),
          decoration: InputDecoration(
            isDense: true,
            prefixIcon: const Icon(Icons.search, color: kSmorto),
            hintText: 'Cerca una parola (${tutte.length} enigmi del gioco)',
            hintStyle: const TextStyle(color: kSmorto),
            filled: true,
            fillColor: const Color(0xCC110E26),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ),
      SizedBox(
        height: 54,
        child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.fromLTRB(14, 10, 14, 4), children: [
          for (final f in _filtri)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: _filtro == f.$1,
                onSelected: (_) => setState(() => _filtro = f.$1),
                label: Text(f.$1 == 'tutti' ? f.$2 : '${f.$2} · ${conta[f.$1] ?? 0}', style: const TextStyle(fontFamily: 'AffinitySans')),
                labelStyle: TextStyle(color: _filtro == f.$1 ? const Color(0xFF21132A) : kTesto, fontWeight: FontWeight.w600),
                selectedColor: kOro,
                backgroundColor: const Color(0xFF141832),
                side: const BorderSide(color: Color(0x59E1C287)),
                showCheckmark: false,
              ),
            ),
        ]),
      ),
      Expanded(
        child: _carica
            ? const Scheletro()
            : _errore != null
                ? _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna)
                : lista.isEmpty
                    ? _Messaggio(icona: Icons.task_alt, testo: 'Nessun enigma qui.', onRiprova: _aggiorna)
                    : RefreshIndicator(
                        color: kOro,
                        onRefresh: _aggiorna,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
                          itemCount: lista.length,
                          itemBuilder: (_, i) {
                            final e = lista[i];
                            return _CartaEnigma(
                              e: e,
                              catalogo: true,
                              onProva: () async {
                                final motivo = await Navigator.push<String>(context, MaterialPageRoute(
                                  builder: (_) => RevisioneCieca(enigma: e, gioco: widget.gioco)));
                                if (mounted && motivo != null && motivo.isNotEmpty) {
                                  await _rifai(e, motivo);
                                }
                              },
                              onTieni: () => _decidi(e, 'ok'),
                              onScarta: () => _rifai(e),
                              onElimina: () => _elimina(e),
                              onSegnala: (k) => _segnala(e, k),
                              onPortata: () => cambiaPortata(context, widget.gioco, e, () async {
                                // la scheda del catalogo si ricostruisce dal telefono: si riscarica l'etichetta nuova
                                await widget.gioco.scaricaModificheCatalogo();
                                if (mounted) setState(() {});
                              }),
                            );
                          },
                        ),
                      ),
      ),
    ]);
  }
}

const _motiviRapidi = [
  'Rivela la parola',
  'Troppo vago',
  'Troppo facile',
  'Falso o impreciso',
  'Fuori posto nella scala',
  'Italiano non corretto',
  ];

/// Cosa rifare di un enigma: gli indizi scelti (ognuno col suo perché) oppure tutto.
class _SceltaRifai {
  final bool tutto;
  final List<Map<String, dynamic>> indizi; // [{indice, motivo}]
  const _SceltaRifai.tutto() : tutto = true, indizi = const [];
  const _SceltaRifai.solo(this.indizi) : tutto = false;
  String get descrizione => indizi.length == 1 ? 'l\'indizio ${(indizi.first['indice'] as int) + 1}' : 'gli indizi ${[for (final x in indizi) (x['indice'] as int) + 1].join(', ')}';
}

/// Andrei (7/12/2026): si scelgono gli indizi sbagliati e Mira rifà SOLO quelli; parola e altri indizi restano.
/// Null se si annulla. [scelti] = indici già segnati (es. quelli bocciati dai giocatori) con il loro perché.
Future<_SceltaRifai?> _scegliIndiziDaRifare(BuildContext context, {required String parola, required List<String> indizi, Map<int, String> scelti = const {}}) async {
  final sel = <int, String?>{for (final x in scelti.entries) x.key: null};
  final note = <int, TextEditingController>{for (var i = 0; i < indizi.length; i++) i: TextEditingController(text: scelti[i] ?? '')};
  String perche(int i) {
    final t = [if (sel[i] != null) sel[i]!, if (note[i]!.text.trim().isNotEmpty) note[i]!.text.trim()].join(': ');
    return t.length >= 3 ? t : 'indizio sbagliato, da rifare';
  }
  final r = await showModalBottomSheet<_SceltaRifai>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (c) => StatefulBuilder(
      builder: (c, aggiorna) => Padding(
        padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + MediaQuery.of(c).viewInsets.bottom),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.of(c).size.height * 0.88),
          child: Pannello(
            raggio: 22,
            child: SingleChildScrollView(
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text('Cosa rifare di «$parola»?', style: serif(21)),
                const SizedBox(height: 6),
                const Text('Tocca gli indizi sbagliati: Mira riscrive solo quelli. La parola e gli altri indizi restano uguali.',
                    style: TextStyle(color: kSmorto, fontSize: 13, height: 1.35)),
                const SizedBox(height: 12),
                for (var i = 0; i < indizi.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    decoration: BoxDecoration(
                      color: sel.containsKey(i) ? const Color(0x33FF6B6B) : const Color(0x14FFFFFF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: sel.containsKey(i) ? const Color(0xAAFF8A8A) : const Color(0x22FFFFFF)),
                    ),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => aggiorna(() => sel.containsKey(i) ? sel.remove(i) : sel[i] = null),
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 10, 8),
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Icon(sel.containsKey(i) ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                                color: sel.containsKey(i) ? const Color(0xFFFF8A8A) : kSmorto, size: 22),
                            const SizedBox(width: 8),
                            Text('${i + 1}', style: TextStyle(color: sel.containsKey(i) ? const Color(0xFFFF8A8A) : kSmorto, fontWeight: FontWeight.w800, fontSize: 14.5)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(indizi[i], style: TextStyle(color: sel.containsKey(i) ? kTesto : kSmorto, fontSize: 14.5, height: 1.3))),
                          ]),
                        ),
                      ),
                      if (sel.containsKey(i))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Wrap(spacing: 6, runSpacing: 6, children: [
                              for (final m in _motiviRapidi)
                                ChoiceChip(
                                  selected: sel[i] == m,
                                  onSelected: (_) => aggiorna(() => sel[i] = sel[i] == m ? null : m),
                                  label: Text(m, style: const TextStyle(fontFamily: 'AffinitySans')),
                                  labelStyle: TextStyle(color: sel[i] == m ? const Color(0xFF21132A) : kTesto, fontSize: 12),
                                  selectedColor: kOro,
                                  backgroundColor: const Color(0xFF141832),
                                  side: const BorderSide(color: Color(0x59E1C287)),
                                  visualDensity: VisualDensity.compact,
                                  showCheckmark: false,
                                ),
                            ]),
                            const SizedBox(height: 6),
                            TextField(
                              controller: note[i],
                              maxLength: 160,
                              maxLines: 2,
                              minLines: 1,
                              style: const TextStyle(color: kTesto, fontSize: 13.5),
                              decoration: InputDecoration(
                                isDense: true,
                                hintText: 'Cosa non va (facoltativo)',
                                hintStyle: const TextStyle(color: kSmorto),
                                counterText: '',
                                filled: true,
                                fillColor: const Color(0xCC110E26),
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ]),
                        ),
                    ]),
                  ),
                const SizedBox(height: 4),
                PulsanteOro(
                  sel.isEmpty ? 'Scegli gli indizi da rifare' : 'Rifai solo ${sel.length == 1 ? 'questo indizio' : 'questi ${sel.length} indizi'}',
                  onTap: sel.isEmpty
                      ? null
                      : () {
                          final lista = [
                            for (final i in (sel.keys.toList()..sort()))
                              {
                                'indice': i,
                                'motivo': perche(i),
                              },
                          ];
                          Navigator.pop(c, _SceltaRifai.solo(lista));
                        },
                ),
                const SizedBox(height: 4),
                TextButton(
                  onPressed: () => Navigator.pop(c, const _SceltaRifai.tutto()),
                  child: const Text('Rifai tutto l\'enigma', style: TextStyle(color: kSmorto)),
                ),
              ]),
            ),
          ),
        ),
      ),
    ),
  );
  for (final t in note.values) {
    t.dispose();
  }
  return r;
}

/// Rifai o Elimina: chiede (facoltativo) il perché. Null se si annulla, '' se si conferma senza motivo.
Future<String?> _chiediPerche(BuildContext context, {required String titolo, required String spiega, required String pulsante, String iniziale = ''}) async {
  // iniziale: i motivi del semaforo, già scritti (si possono cambiare o cancellare)
  final ctl = TextEditingController(text: iniziale);
  final lungo = iniziale.isNotEmpty;
  const motivi = [
    'La soluzione non è univoca: più parole soddisfano gli indizi.',
    'Gli indizi non hanno una progressione chiara dal difficile al facile.',
    'Uno o più indizi contengono fatti falsi o non verificabili.',
    'L’enigma è troppo simile a uno già pubblicato.',
    'Il testo contiene contenuti offensivi o inadatti al gioco.',
    'La parola o gli indizi non sono in italiano naturale.',
  ];
  final obbligatorio = pulsante.toLowerCase().contains('elimina');
  final r = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (c) => StatefulBuilder(builder: (c, aggiorna) => Padding(
      padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + MediaQuery.of(c).viewInsets.bottom),
      child: Pannello(
        raggio: 22,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(titolo, style: serif(21)),
          const SizedBox(height: 6),
          Text(spiega, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          const SizedBox(height: 10),
          // un tocco e via: il motivo arriva a Mira, che ne tiene conto negli enigmi nuovi
          if (obbligatorio) ...[
            Row(children: [
              for (final (testo, icona) in const [
                ('Troppo facile', Icons.sentiment_satisfied_alt_rounded),
                ('Sbagliato', Icons.report_gmailerrorred_rounded),
                ('Brutto', Icons.thumb_down_alt_outlined),
              ])
                Expanded(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(c, ctl.text.trim().isEmpty ? testo : '$testo. ${ctl.text.trim()}'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kTesto, padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
                      side: const BorderSide(color: Color(0xFFFF5C7A)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Icon(icona, size: 20, color: const Color(0xFFFF9B9B)),
                      const SizedBox(height: 4),
                      Text(testo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                    ]),
                  ),
                )),
            ]),
            const SizedBox(height: 4),
            const Text('Un tocco elimina con quel motivo. Se vuoi spiegare meglio, scrivi prima qui sotto.', style: TextStyle(color: kSmorto, fontSize: 12)),
            const SizedBox(height: 10),
          ],
          const Text('Motivi pronti', style: TextStyle(color: kOroChiaro, fontSize: 12, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          SizedBox(
            height: 116,
            child: SingleChildScrollView(
              child: Wrap(spacing: 5, runSpacing: 4, children: [
                for (final m in motivi)
                  ActionChip(
                    label: Text(m, style: const TextStyle(color: kTesto, fontSize: 11.5)),
                    backgroundColor: const Color(0xFF2C2456),
                    side: const BorderSide(color: Color(0xFF6853A2)),
                    // con i motivi del semaforo già scritti il motivo pronto si aggiunge, senza cancellarli
                    onPressed: () => aggiorna(() => ctl.text = ctl.text.trim().isEmpty || !lungo ? m : ctl.text.contains(m) ? ctl.text : '${ctl.text.trim()} $m'),
                  ),
              ]),
            ),
          ),
          TextField(
            controller: ctl,
            maxLength: lungo ? 600 : 160,
            maxLines: lungo ? 6 : 2,
            minLines: 1,
            style: const TextStyle(color: kTesto),
            decoration: InputDecoration(
              hintText: obbligatorio ? 'Motivo richiesto per eliminare' : 'Aggiungi dettagli per Surrexi',
              hintStyle: const TextStyle(color: kSmorto),
              filled: true,
              fillColor: const Color(0xCC110E26),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onChanged: (_) => aggiorna(() {}),
          ),
          PulsanteOro(pulsante, onTap: obbligatorio && ctl.text.trim().isEmpty ? null : () => Navigator.pop(c, ctl.text.trim())),
        ]),
      ),
    )),
  );
  ctl.dispose();
  return r;
}

/// Chiede perché un indizio è sbagliato (motivi rapidi + testo libero). Null se si annulla.
Future<String?> _chiediMotivo(BuildContext context, String indizio, int indice, {String iniziale = ''}) async {
    final ctl = TextEditingController(text: iniziale);
    String? scelto;
    final motivo = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => StatefulBuilder(
        builder: (c, aggiorna) => Padding(
          padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + MediaQuery.of(c).viewInsets.bottom),
          child: Pannello(
            raggio: 22,
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Text('Indizio ${indice + 1} sbagliato', style: serif(21)),
              const SizedBox(height: 6),
              Text('«$indizio»', style: const TextStyle(color: kTesto, fontSize: 15, fontStyle: FontStyle.italic, height: 1.35)),
              const SizedBox(height: 12),
              const Text('Perché? Surrexi lo riscrive e impara a non ripetere l\'errore.', style: TextStyle(color: kSmorto, fontSize: 13)),
              const SizedBox(height: 10),
              Wrap(spacing: 8, runSpacing: 8, children: [
                for (final m in _motiviRapidi)
                  ChoiceChip(
                    selected: scelto == m,
                    onSelected: (_) => aggiorna(() => scelto = scelto == m ? null : m),
                    label: Text(m, style: const TextStyle(fontFamily: 'AffinitySans')),
                    labelStyle: TextStyle(color: scelto == m ? const Color(0xFF21132A) : kTesto, fontSize: 13),
                    selectedColor: kOro,
                    backgroundColor: const Color(0xFF141832),
                    side: const BorderSide(color: Color(0x59E1C287)),
                    showCheckmark: false,
                  ),
              ]),
              const SizedBox(height: 10),
              TextField(
                controller: ctl,
                maxLength: iniziale.isEmpty ? 160 : 300,
                maxLines: 2,
                minLines: 1,
                style: const TextStyle(color: kTesto),
                decoration: InputDecoration(
                  hintText: 'Spiega meglio (facoltativo)',
                  hintStyle: const TextStyle(color: kSmorto),
                  filled: true,
                  fillColor: const Color(0xCC110E26),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
              PulsanteOro('Manda a Surrexi', onTap: () {
                final t = [if (scelto != null) scelto!, if (ctl.text.trim().isNotEmpty) ctl.text.trim()].join(': ');
                if (t.length >= 3) Navigator.pop(c, t);
              }),
            ]),
          ),
        ),
      ),
    );
    ctl.dispose();
    return motivo;
}

class _CartaEnigma extends StatelessWidget {
  final Map<String, dynamic> e;
  final VoidCallback onTieni, onScarta, onElimina;

  /// Approva tenendolo per le espansioni (mai gratis): solo per gli enigmi nuovi di Surrexi.
  final VoidCallback? onProva, onEspansione;

  /// Approva tenendolo per i tornei con monete (mai sui telefoni, usato in un solo torneo).
  final VoidCallback? onTornei;

  /// Enigma che Surrexi ha destinato a un'espansione: «Rendi gratis» lo porta nel gioco normale.
  final VoidCallback? onGratis;
  final String? nomeEspansione;
  final void Function(int indice) onSegnala;

  /// Per gli enigmi del catalogo dell'app: «Scarta» li toglie dal gioco, «Approva» accetta la correzione di Surrexi.
  final bool catalogo;

  /// Tocco sull'etichetta 🌍/lingua: si sceglie un'altra etichetta.
  final VoidCallback? onPortata;
  const _CartaEnigma(
      {required this.e, required this.onTieni, required this.onScarta, required this.onElimina, required this.onSegnala, this.catalogo = false, this.onProva, this.onEspansione, this.onTornei, this.onGratis, this.nomeEspansione, this.onPortata});

  @override
  Widget build(BuildContext context) {
    final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
    final stato = (e['stato'] ?? 'nuovo').toString();
    final segnalati = {
      for (final x in e['segnalati'] as List? ?? const [])
        if (x is Map) (x['indice'] as num).toInt(): x['motivo'].toString()
    };
    // ultima revisione di Surrexi per ogni indizio (prima → dopo)
    final rivisti = <int, Map>{};
    for (final x in e['storia'] as List? ?? const []) {
      if (x is Map) rivisti[(x['indice'] as num).toInt()] = x;
    }
    final extra = [
      if (Enigma.nomiDifficolta[e['difficolta']] case final d?) 'difficoltà: ${d.toLowerCase()}',
      if (e['tema'] != null) e['tema'].toString(),
      if (e['creato'] != null) _quando(e['creato'].toString()),
      if ((e['rivisto'] as num? ?? 0) > 0) 'rivisto da Surrexi ${e['rivisto']}×',
      if ((e['rifatto'] as num? ?? 0) > 0) 'rifatto ${e['rifatto']}×',
      if (e['origine'] == 'giocatore') 'proposto da @${e['autore']}',
      if (e['lingua'] is String && e['lingua'] != 'it') 'scritto in ${Enigma.nomiLingue[e['lingua']] ?? e['lingua']}',
      if (e['semaforoLingue'] is Map)
        'lingue ${switch ((e['semaforoLingue'] as Map)['tutto']) { 'verde' => '🟢 tutte a posto', 'giallo' => '🟡 da guardare', _ => '🔴 qualcosa non va' }}'
      else if (e['proposta'] == true)
        'lingue in preparazione',
    ];
    final voti = e['voti'] is Map ? e['voti'] as Map : null;
    final tornato = e['tornato'] == true && stato == 'nuovo';
    final (etichetta, colore) = switch (stato) {
      'ok' => (catalogo ? 'CORRETTO' : 'APPROVATO', const Color(0xFF7BE0A0)),
      'no' => (catalogo ? 'TOLTO DAL GIOCO' : 'SCARTATO', const Color(0xFFFF9B9B)),
      'nuovo' when tornato => ('TORNATO DA SURREXI', const Color(0xFF8FD8FF)),
      'nuovo' when catalogo => ('DA APPROVARE', kOroChiaro),
      'revisione' => ('DA SURREXI', const Color(0xFFFFC46B)),
      _ => ('', kSmorto),
    };
    return Pannello(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(e['parola'].toString().toUpperCase(), style: serif(24, spacing: .12))),
          if (etichetta.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: colore.withValues(alpha: .18)),
              child: Text(etichetta, style: TextStyle(color: colore, fontSize: 11, fontWeight: FontWeight.w800)),
            ),
        ]),
        if (extra.isNotEmpty) Text(extra.join(' · '), style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        if (!catalogo && e['semaforo'] is Map) _SemaforoEnigma(e: e),
        EtichettaPortata(e: e, onTap: onPortata),
        if (onProva != null) TextButton.icon(onPressed: onProva, icon: const Icon(Icons.visibility_outlined), label: Text(tr('Prova alla cieca'))),
        // idea 10: i numeri dell'enigma (partite, quanti lo trovano, indizi e tentativi medi)
        if (e['stat'] is Map && ((e['stat'] as Map)['g'] as num? ?? 0) > 0)
          Builder(builder: (_) {
            final st = e['stat'] as Map, g = (st['g'] as num).toInt(), v = (st['v'] as num? ?? 0).toInt();
            final tv = v / g;
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                  '📊 $g partite · lo trova il ${(100 * tv).round()}% · ${((st['i'] as num? ?? 0) / g).toStringAsFixed(1).replaceAll('.', ',')} indizi · '
                  '${((st['t'] as num? ?? 0) / g).toStringAsFixed(1).replaceAll('.', ',')} tentativi'
                  '${tv > .9 && g >= 5 ? ' · troppo facile?' : tv < .25 && g >= 5 ? ' · troppo difficile?' : ''}',
                  style: const TextStyle(color: kCiano, fontSize: 12.5)),
            );
          }),
        if (voti != null && ((voti['su'] as num? ?? 0) + (voti['giu'] as num? ?? 0)) > 0)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
                'Giocatori: 👍 ${voti['su'] ?? 0} · 👎 ${voti['giu'] ?? 0}'
                '${(voti['inviati'] as num? ?? 0) > 0 ? ' · mandato da solo a Surrexi ${voti['inviati']}×' : ''}',
                style: TextStyle(
                    color: (voti['giu'] as num? ?? 0) > (voti['su'] as num? ?? 0) ? const Color(0xFFFF9B9B) : const Color(0xFF7BE0A0),
                    fontSize: 13,
                    fontWeight: FontWeight.w600)),
          ),
        const SizedBox(height: 10),
        for (var i = 0; i < indizi.length; i++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 24, child: Text('${i + 1}', style: serif(15, color: kOro, spacing: 0))),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (rivisti[i] != null && stato != 'revisione')
                    Text(rivisti[i]!['prima'].toString(),
                        style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 13, decoration: TextDecoration.lineThrough, height: 1.3)),
                  Text(indizi[i],
                      style: TextStyle(
                          color: segnalati.containsKey(i) ? const Color(0xFFFFC46B) : (rivisti[i] != null ? const Color(0xFF7BE0A0) : kTesto),
                          fontSize: 15,
                          height: 1.3)),
                  if (segnalati.containsKey(i))
                    Text('⚠ ${segnalati[i]}', style: const TextStyle(color: Color(0xFFFFC46B), fontSize: 12.5)),
                  if (rivisti[i] != null && stato != 'revisione')
                    Text('Surrexi ha corretto: ${rivisti[i]!['motivo']}', style: const TextStyle(color: kSmorto, fontSize: 12)),
                ]),
              ),
              if (stato != 'revisione')
                GestureDetector(
                  onTap: () => onSegnala(i),
                  child: const Padding(
                    padding: EdgeInsets.only(left: 6, top: 1),
                    child: Icon(Icons.flag_outlined, color: Color(0xFFFFC46B), size: 21),
                  ),
                ),
            ]),
          ),
        if (!catalogo && e['semaforo'] is Map) _LingueAffiancate(e: e),
        const SizedBox(height: 12),
        if (stato == 'revisione')
          const Text('Surrexi sta riscrivendo gli indizi segnalati: appena ha finito l\'enigma torna in «Da approvare».',
              style: TextStyle(color: kSmorto, fontSize: 13, height: 1.35))
        else
          Row(children: [
            Expanded(
              child: _Bottone(
                  testo: 'Elimina', icona: Icons.delete_outline_rounded, colore: const Color(0xFFFF5C7A), attivo: true, onTap: onElimina),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Bottone(
                  testo: e['origine'] == 'giocatore' ? 'Surrexi' : 'Rifai', icona: Icons.autorenew_rounded, colore: const Color(0xFFFFC46B), attivo: true, onTap: onScarta),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Bottone(
                  testo: stato == 'no' ? 'Rimetti' : e['origine'] == 'giocatore' ? 'Pubblica' : 'Approva',
                  icona: Icons.check_rounded,
                  colore: const Color(0xFF66E9AE),
                  attivo: stato != 'ok' && stato != 'base',
                  onTap: onTieni),
            ),
          ]),
        if (e['perEspansione'] != null && stato == 'nuovo')
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text('✦ Surrexi lo mette nell\'espansione «${nomeEspansione ?? e['perEspansione']}»: «Approva» lo manda lì',
                style: const TextStyle(color: Color(0xFFC391FF), fontSize: 12.5)),
          ),
        if (stato == 'nuovo' && onGratis != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: _Bottone(testo: 'Rendi gratis', icona: Icons.lock_open_rounded, colore: kCiano, attivo: true, onTap: onGratis!),
          ),
        if (stato == 'nuovo' && onEspansione != null && !catalogo)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Row(children: [
              Expanded(
                child: _Bottone(testo: 'Espansioni', icona: Icons.auto_awesome, colore: const Color(0xFFC391FF), attivo: true, onTap: onEspansione!),
              ),
              if (onTornei != null) ...[
                const SizedBox(width: 8),
                Expanded(child: _Bottone(testo: 'Tornei', icona: Icons.emoji_events_outlined, colore: kCiano, attivo: true, onTap: onTornei!)),
              ],
            ]),
          ),
        if (stato != 'revisione')
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(
                '${catalogo ? '🚩 un indizio = Surrexi riscrive solo quello' : '🚩 un indizio = versioni pronte da scegliere, oppure Surrexi lo riscrive'} · Rifai = Surrexi rifà tutto l\'enigma e te lo riporta · '
                'Elimina = via per sempre, e Surrexi impara a non ripetere quella struttura',
                style: const TextStyle(color: kSmorto, fontSize: 11.5)),
          ),
      ]),
    );
  }
}

class _Bottone extends StatelessWidget {
  final String testo;
  final IconData icona;
  final Color colore;
  final bool attivo;
  final VoidCallback onTap;
  const _Bottone({required this.testo, required this.icona, required this.colore, required this.attivo, required this.onTap});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: attivo ? 1 : .60,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: attivo ? onTap : null,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Ink(padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: colore.withValues(alpha: .14),
                border: Border.all(color: colore.withValues(alpha: .8), width: 1.3),
              ),
              child: LayoutBuilder(builder: (context, limiti) {
                final compatto = limiti.maxWidth < MediaQuery.textScalerOf(context).scale(112);
                final simbolo = Icon(icona, color: colore, size: 20);
                final etichetta = ParoleIntere(testo, stile: TextStyle(
                  color: colore, fontSize: 15, fontWeight: FontWeight.w800, height: 1.2));
                return compatto
                    ? Column(mainAxisSize: MainAxisSize.min, children: [simbolo, const SizedBox(height: 4), etichetta])
                    : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        simbolo, const SizedBox(width: 6), Flexible(child: etichetta),
                      ]);
              }),
            )),
          ),
        ),
      );
}

class _Messaggio extends StatelessWidget {
  final IconData icona;
  final String testo;
  final VoidCallback onRiprova;
  const _Messaggio({required this.icona, required this.testo, required this.onRiprova});
  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: MessaggioScena(icona: icona, child: Column(
        mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(liveRegion: true, child: Text(testo,
            style: const TextStyle(color: kTesto, fontSize: 15, height: 1.4))),
          TextButton.icon(onPressed: onRiprova, icon: const Icon(Icons.refresh),
            label: const Text('Aggiorna')),
        ],
      )),
    ),
  );
}

// ---------------------------------------------------------------- giocatori e regali

class _Regali extends StatefulWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? prova;
  const _Regali({required this.gioco, this.prova});
  @override
  State<_Regali> createState() => _RegaliState();
}

class _RegaliState extends State<_Regali> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _utenti = [];
  String? _errore;
  bool _carica = true, _invio = false;
  String _chi = '*';
  String _oggetto = '';
  final _monete = TextEditingController(text: '100');
  final _punti = TextEditingController(text: '0');

  /// Idea 11: quando mandare il regalo o il messaggio (null = subito).
  DateTime? _programma;

  /// Ricerca di un giocatore per codice personale (AFF-…), nickname o email.
  String _cerca = '';
  List<Map<String, dynamic>> _programmati = [];
  final _gettoni = TextEditingController(text: '0');
  final _scudi = TextEditingController(text: '0');
  final _messaggio = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  /// Oggetti da regalare: quelli dell'app e i premi/skin del catalogo Studio (anche quelli «manuali»).
  static List<(String, String)> get _oggetti => <(String, String)>[
    ('', 'Nessun oggetto'),
    for (final c in Cornice.tutte)
      if (c.prezzo > 0) (c.id, 'Cornice ${c.nome}'),
    for (final x in StudioRemoto.premi) if (!x.ritirato) (x.id, '${x.tipo == 'skin' ? 'Skin' : 'Studio'} ${x.nome}'),
    for (final t in Titolo.tutti) (t.id, 'Titolo ${t.testo}'),
    for (final r in Ritratto.tutti)
      if (r.prezzo > 0) (r.id, 'Ritratto ${r.nome}'),
  ];

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  @override
  void dispose() {
    _monete.dispose();
    _punti.dispose();
    _gettoni.dispose();
    _scudi.dispose();
    _messaggio.dispose();
    super.dispose();
  }

  /// Idea 90: rinomina un nickname offensivo o blocca un account.
  Future<void> _azioni(Map<String, dynamic> u) async {
    final nick = u['nick'].toString(), bloccato = u['bloccato'] == true, admin = u['admin'] == true;
    final provider = (u['provider'] ?? 'email').toString();
    final conPassword = provider != 'apple' && provider != 'google' && (u['email'] ?? '').toString().contains('@');
    final scelta = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      // con «Segna come giocatore di prova» le voci non stanno più in mezzo schermo: il foglio
      // può salire fino in cima e scorre, così «Elimina account» resta sempre raggiungibile
      isScrollControlled: true,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 20,
          child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('@$nick', style: serif(20)),
            const SizedBox(height: 8),
            ListTile(
              leading: const MedaglioneCeleste(icona: Icons.edit_outlined),
              title: const Text('Cambia nickname', style: TextStyle(color: kTesto)),
              onTap: () => Navigator.pop(c, 'rinomina'),
            ),
            ListTile(
              leading: Icon(admin ? Icons.star : Icons.star_outline, color: kOroChiaro),
              title: Text(admin ? 'Togli admin' : 'Rendi admin', style: const TextStyle(color: kTesto)),
              subtitle: admin ? null : const Text('Vedrà il pannello admin nel suo Profilo', style: TextStyle(color: kSmorto, fontSize: 12)),
              onTap: () => Navigator.pop(c, 'ruolo'),
            ),
            ListTile(
              leading: Icon(bloccato ? Icons.lock_open : Icons.block, color: bloccato ? const Color(0xFF7BE0A0) : const Color(0xFFFF8A8A)),
              title: Text(bloccato ? 'Sblocca account' : 'Blocca account', style: const TextStyle(color: kTesto)),
              subtitle: bloccato ? null : const Text('Non potrà più entrare finché non lo sblocchi', style: TextStyle(color: kSmorto, fontSize: 12)),
              onTap: () => Navigator.pop(c, 'blocca'),
            ),
            ListTile(
              leading: Icon(u['prova'] == true ? Icons.person_outline : Icons.science_outlined, color: kOroChiaro),
              title: Text(u['prova'] == true ? 'Non è di prova (rimettilo in classifica)' : 'Segna come giocatore di prova', style: const TextStyle(color: kTesto)),
              subtitle: u['prova'] == true ? null : const Text('Sparisce da classifiche e statistiche; i dati restano', style: TextStyle(color: kSmorto, fontSize: 12)),
              onTap: () => Navigator.pop(c, 'prova'),
            ),
            // Supporto: il giocatore scrive a supporto@cindrime.eu perché non riesce a entrare o vuole andarsene.
            if (!admin && conPassword)
              ListTile(
                leading: const MedaglioneCeleste(icona: Icons.mark_email_unread_outlined),
                title: const Text('Manda il codice per una nuova password', style: TextStyle(color: kTesto)),
                subtitle: Text('Arriva via email a ${u['email'] ?? '—'} (vale 15 minuti)', style: const TextStyle(color: kSmorto, fontSize: 12)),
                onTap: () => Navigator.pop(c, 'codice-password'),
              ),
            if (!admin)
              ListTile(
                leading: const MedaglioneCeleste(icona: Icons.delete_forever_outlined, colore: Color(0xFFFF6B6B)),
                title: Text(tr('Elimina account'), style: TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700)),
                subtitle: const Text('Cancella per sempre account e progressi', style: TextStyle(color: kSmorto, fontSize: 12)),
                onTap: () => Navigator.pop(c, 'elimina-account'),
              ),
          ])),
        ),
      ),
    );
    if (scelta == null || !mounted) return;
    if (scelta == 'elimina-account') return _eliminaAccount(u);
    Map<String, dynamic> dati;
    if (scelta == 'codice-password') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text('Mandare a @$nick il codice per una nuova password?', style: const TextStyle(color: kTesto, fontSize: 17)),
          content: Text('Arriva a ${u['email']}. Il giocatore apre Allusive, tocca «Password dimenticata?» e scrive il codice e la nuova password.',
              style: const TextStyle(color: kSmorto, fontSize: 14, height: 1.35)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Manda')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      dati = {'nick': nick};
    } else if (scelta == 'ruolo') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(admin ? 'Togliere admin a @$nick?' : 'Rendere admin @$nick?', style: const TextStyle(color: kTesto, fontSize: 17)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(admin ? 'Togli' : 'Rendi admin')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      dati = {'nick': nick, 'admin': !admin};
    } else if (scelta == 'prova') {
      dati = {'nick': nick, 'prova': u['prova'] != true};
    } else if (scelta == 'rinomina') {
      final ctl = TextEditingController();
      final nuovo = await showDialog<String>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text('Nuovo nickname per @$nick', style: const TextStyle(color: kTesto, fontSize: 17)),
          content: TextField(controller: ctl, autofocus: true, style: const TextStyle(color: kTesto)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, ctl.text.trim().toLowerCase()), child: Text(tr('Cambia'))),
          ],
        ),
      );
      ctl.dispose();
      if (nuovo == null || nuovo.isEmpty || !mounted) return;
      dati = {'nick': nick, 'nuovo': nuovo};
    } else {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(bloccato ? 'Sbloccare @$nick?' : 'Bloccare @$nick?', style: const TextStyle(color: kTesto, fontSize: 17)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(bloccato ? 'Sblocca' : 'Blocca')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
      dati = {'nick': nick, 'blocca': !bloccato};
    }
    if (widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione(scelta, dati);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ??
          (scelta == 'codice-password'
              ? 'Codice mandato a ${u['email']}.'
              : scelta == 'prova'
              ? (u['prova'] == true ? '@$nick è di nuovo un giocatore normale.' : '@$nick segnato di prova: non conta più in classifica e statistiche.')
              : scelta == 'rinomina'
              ? 'Nickname cambiato.'
              : scelta == 'ruolo'
                  ? (admin ? '@$nick non è più admin.' : '⭐ @$nick ora è admin.')
                  : (bloccato ? '@$nick sbloccato.' : '@$nick bloccato.'))),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
    _aggiorna();
  }

  /// Elimina l'account su richiesta del giocatore (per esempio via email al supporto):
  /// doppia conferma, la seconda scrivendo il nome utente. Stessa cancellazione completa di «Elimina account» nell'app.
  Future<void> _eliminaAccount(Map<String, dynamic> u) async {
    final nick = u['nick'].toString();
    final primo = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Eliminare l\'account di @$nick?', style: const TextStyle(color: kTesto, fontSize: 17)),
        content: Text(
            'Si cancellano per sempre dal server profilo, email${(u['email'] ?? '').toString().isEmpty ? '' : ' (${u['email']})'}, salvataggi, monete e oggetti, amici, club, leghe, classifiche settimanali e notifiche. '
            'Non si può annullare. Fallo solo se è il giocatore a chiederlo.',
            style: const TextStyle(color: kSmorto, fontSize: 14, height: 1.35)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Continua'), style: TextStyle(color: Color(0xFFFF8A8A)))),
        ],
      ),
    );
    if (primo != true || !mounted) return;
    final ctl = TextEditingController();
    final conferma = await showDialog<String>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, aggiorna) {
          final giusto = ctl.text.trim().toLowerCase().replaceFirst('@', '') == nick.toLowerCase();
          return AlertDialog(
            backgroundColor: const Color(0xFF141832),
            title: const Text('Ultima conferma', style: TextStyle(color: kTesto, fontSize: 17)),
            content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Scrivi il nome utente «$nick» per eliminare l\'account.', style: const TextStyle(color: kSmorto, fontSize: 14)),
              const SizedBox(height: 10),
              TextField(
                key: const Key('conferma-elimina'),
                controller: ctl,
                autofocus: true,
                autocorrect: false,
                onChanged: (_) => aggiorna(() {}),
                style: const TextStyle(color: kTesto),
                decoration: _stile(nick),
              ),
            ]),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'))),
              TextButton(
                onPressed: giusto ? () => Navigator.pop(c, ctl.text.trim()) : null,
                child: Text(tr('Elimina per sempre'),
                    style: TextStyle(color: giusto ? const Color(0xFFFF6B6B) : kSmorto, fontWeight: FontWeight.w800)),
              ),
            ],
          );
        },
      ),
    );
    // si libera dopo l'animazione di chiusura della finestra (che usa ancora il campo)
    Future<void>.delayed(const Duration(seconds: 1), ctl.dispose);
    if (conferma == null || !mounted || widget.prova != null) return;
    final (_, err) = await widget.gioco.account.gestione('elimina-account', {'nick': nick, 'conferma': conferma});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? 'Account di @$nick eliminato.'),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
    if (err == null && _chi == nick) setState(() => _chi = '*');
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    _caricaProgrammati();
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (widget.prova != null) {
      setState(() {
        _utenti = widget.prova!;
        _carica = false;
      });
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('utenti');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) _utenti = [for (final x in j['utenti'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    });
  }

  Future<void> _invia() async {
    FocusScope.of(context).unfocus();
    final monete = int.tryParse(_monete.text.trim()) ?? 0, gettoni = int.tryParse(_gettoni.text.trim()) ?? 0;
    final scudi = (int.tryParse(_scudi.text.trim()) ?? 0).clamp(0, 3);
    final punti = int.tryParse(_punti.text.trim()) ?? 0;
    final a = _chi == '*' ? 'tutti i giocatori (${_utenti.length})' : '@$_chi';
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
        title: Text('Mandare il regalo?', style: serif(20)),
        content: Text(
            'A $a:\n${[
              if (monete > 0) '$monete monete',
              if (punti > 0) '$punti punti',
              if (_messaggio.text.trim().isNotEmpty) '«${_messaggio.text.trim()}»',
              if (gettoni > 0) '$gettoni gettoni indizio',
              if (scudi > 0) '$scudi scudi serie',
              if (_oggetto.isNotEmpty) _oggetti.firstWhere((o) => o.$1 == _oggetto).$2,
            ].join(' + ')}',
            style: const TextStyle(color: kSmorto, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          SizedBox(width: 110, child: PulsanteOro('Manda', altezza: 42, dimensione: 15, onTap: () => Navigator.pop(c, true))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    setState(() => _invio = true);
    String? err;
    if (widget.prova == null) {
      final (_, e) = await widget.gioco.account.gestione('regalo', {
        'tutti': _chi == '*',
        'nick': _chi,
        'monete': monete,
        'punti': punti,
        'gettoni': gettoni,
        'scudi': scudi,
        'oggetto': _oggetto,
        'messaggio': _messaggio.text.trim(),
        if (_programma != null) 'programma': _programma!.toUtc().toIso8601String(),
      });
      err = e;
    }
    if (!mounted) return;
    setState(() => _invio = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ??
          (_programma != null
              ? '⏰ Programmato per il ${_programma!.day}/${_programma!.month} alle ${_programma!.hour}:${_programma!.minute.toString().padLeft(2, '0')}'
              : '🎁 Regalo mandato a $a: arriva quando apre il gioco.')),
      backgroundColor: err == null ? const Color(0xFF1E3A2C) : const Color(0xFF5A1F2A),
    ));
    if (err == null) {
      _messaggio.clear();
      _programma = null;
      _aggiorna();
    }
  }

  /// Idea 42: esporta tutti i giocatori in un CSV e lo apre nella condivisione di iOS.
  Future<void> _esporta() async {
    final (j, e) = await widget.gioco.account.gestione('export');
    if (!mounted) return;
    if (e != null || j == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? 'Esportazione non riuscita')));
      return;
    }
    final nome = 'allusive-giocatori-${Progressi.giorno(DateTime.now())}.csv';
    final file = XFile.fromData(Uint8List.fromList(utf8.encode(j['csv'].toString())), mimeType: 'text/csv', name: nome);
    final box = context.findRenderObject() as RenderBox?;
    await Share.shareXFiles([file], fileNameOverrides: [nome],
        subject: 'Giocatori Allusive', sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size);
  }

  List<Map<String, dynamic>> get _trovati {
    if (_cerca == '!') return [for (final u in _utenti) if (u['sospetti'] is Map) u];
    if (_cerca.isEmpty) return _utenti;
    final q = _cerca.replaceAll('@', '');
    final esatti = [for (final u in _utenti) if ((u['codice'] ?? '').toString().toLowerCase() == q) u];
    if (esatti.isNotEmpty) return esatti;
    return [
      for (final u in _utenti)
        if ((u['codice'] ?? '').toString().toLowerCase().contains(q) ||
            (u['nick'] ?? '').toString().toLowerCase().contains(q) ||
            (u['email'] ?? '').toString().toLowerCase().contains(q))
          u
    ];
  }

  Future<void> _scegliQuando() async {
    final ora = DateTime.now();
    final giorno = await showDatePicker(context: context, firstDate: ora, lastDate: ora.add(const Duration(days: 60)), initialDate: ora);
    if (giorno == null || !mounted) return;
    final orario = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(ora.add(const Duration(hours: 1))));
    if (orario == null || !mounted) return;
    final t = DateTime(giorno.year, giorno.month, giorno.day, orario.hour, orario.minute);
    setState(() => _programma = t.isAfter(DateTime.now()) ? t : null);
  }

  Future<void> _caricaProgrammati() async {
    if (widget.prova != null) return;
    final (j, _) = await widget.gioco.account.gestione('programmati', {});
    if (j != null && mounted) setState(() => _programmati = [for (final x in j['programmati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)]);
  }

  Future<void> _annullaProgrammato(String id) async {
    final (j, _) = await widget.gioco.account.gestione('programmati', {'annulla': id});
    if (j != null && mounted) setState(() => _programmati = [for (final x in j['programmati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)]);
  }

  /// Idea 12: evento a tempo per tutti (monete o punti doppi).
  Future<void> _evento(String? tipo) async {
    if (widget.prova != null) return;
    final (j, e) = await widget.gioco.account.gestione('evento', {if (tipo != null) 'tipo': tipo, 'ore': 48});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(e ?? (tipo == null ? 'Evento fermato.' : '${(j!['evento'] as Map)['titolo']} per 48 ore: parte subito per tutti!')),
      backgroundColor: e == null ? const Color(0xFF1E3A2C) : const Color(0xFF5A1F2A),
    ));
    await widget.gioco.scaricaEvento();
  }

  Future<void> _messaggioATutti() async {
    final testo = _messaggio.text.trim();
    if (testo.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Scrivi prima il messaggio nel campo qui sopra.')));
      return;
    }
    setState(() {
      _chi = '*';
      _monete.text = '0';
      _punti.text = '0';
      _gettoni.text = '0';
      _scudi.text = '0';
      _oggetto = '';
    });
    await _invia();
  }

  InputDecoration _stile(String etichetta) => InputDecoration(
        labelText: etichetta,
        labelStyle: const TextStyle(color: kSmorto),
        filled: true,
        fillColor: const Color(0xCC110E26),
        isDense: true,
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0x59E1C287))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: kOro, width: 1.4)),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_carica) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    if (_errore != null) return _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna);
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 24), children: [
        PannelloConfermaEmail(gioco: widget.gioco, prova: widget.prova == null ? null : const {'premio': 100, 'premioMax': 500, 'premiValore': false, 'account': 12, 'confermati': 7}),
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('🎁  Manda un regalo', style: serif(19)),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _chi,
              isExpanded: true,
              dropdownColor: const Color(0xFF141832),
              style: const TextStyle(color: kTesto, fontSize: 15),
              decoration: _stile('A chi'),
              items: [
                DropdownMenuItem(value: '*', child: Text('Tutti i giocatori (${_utenti.length})')),
                for (final u in _utenti) DropdownMenuItem(value: u['nick'].toString(), child: Text('@${u['nick']}')),
              ],
              onChanged: (v) => setState(() => _chi = v ?? '*'),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextField(
                    controller: _monete, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: _stile('Monete')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                    controller: _punti, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: _stile('Punti')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                    controller: _gettoni, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: _stile('Gettoni')),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                    controller: _scudi, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: _stile('Scudi')),
              ),
            ]),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _oggetto,
              isExpanded: true,
              dropdownColor: const Color(0xFF141832),
              style: const TextStyle(color: kTesto, fontSize: 15),
              decoration: _stile('Oggetto (facoltativo)'),
              items: [for (final o in _oggetti) DropdownMenuItem(value: o.$1, child: Text(o.$2))],
              onChanged: (v) => setState(() => _oggetto = v ?? ''),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _messaggio,
              maxLength: 300,
              maxLines: 3,
              minLines: 1,
              style: const TextStyle(color: kTesto),
              decoration: _stile('Messaggio (facoltativo, o da solo)'),
            ),
            _invio
                ? const Center(child: Padding(padding: EdgeInsets.all(8), child: AttesaCeleste(lato: 36, colore: kOro)))
                : PulsanteOro('Manda regalo', onTap: _invia),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: _scegliQuando,
              icon: const Icon(Icons.schedule, color: kOroChiaro, size: 18),
              label: Text(
                  _programma == null
                      ? 'Subito (tocca per programmarlo)'
                      : 'Parte il ${_programma!.day}/${_programma!.month} alle ${_programma!.hour}:${_programma!.minute.toString().padLeft(2, '0')} · tocca per cambiare',
                  style: const TextStyle(color: kOroChiaro)),
            ),
            if (_programma != null)
              TextButton(onPressed: () => setState(() => _programma = null), child: const Text('Manda subito invece', style: TextStyle(color: kSmorto))),
            const SizedBox(height: 4),
            // idea 9: messaggio a tutti, senza regali (arriva come «Un messaggio per te» all'apertura del gioco)
            OutlinedButton.icon(
              onPressed: _invio ? null : _messaggioATutti,
              icon: const Icon(Icons.campaign_outlined, color: kOroChiaro),
              label: const Text('Solo messaggio a tutti', style: TextStyle(color: kOroChiaro, fontSize: 15)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF8A7049)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ]),
        ),
        if (_programmati.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text('⏰ Programmati', style: serif(18)),
          for (final x in _programmati)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text('${x['a']} · ${DateTime.parse(x['t'].toString()).toLocal().toString().substring(0, 16)}',
                  style: const TextStyle(color: kTesto)),
              subtitle: Text(
                  [
                    if ((x['monete'] as num? ?? 0) > 0) '${x['monete']} monete',
                    if ((x['punti'] as num? ?? 0) > 0) '${x['punti']} punti',
                    if ((x['messaggio'] ?? '').toString().isNotEmpty) '«${x['messaggio']}»',
                  ].join(' · '),
                  style: const TextStyle(color: kSmorto)),
              trailing: IconButton(
                  tooltip: tr('Annulla'),
                  onPressed: () => _annullaProgrammato(x['id'].toString()), icon: const Icon(Icons.close, color: Color(0xFFFF7A7A))),
            ),
        ],
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('⚡ Evento a tempo', style: serif(19)),
            const SizedBox(height: 4),
            Text(
                widget.gioco.evento == null
                    ? 'Nessun evento in corso. Per 48 ore tutte le partite di tutti valgono il doppio.'
                    : 'In corso: ${widget.gioco.evento!['titolo']} fino al ${DateTime.parse(widget.gioco.evento!['fino'].toString()).toLocal().toString().substring(0, 16)}',
                style: const TextStyle(color: kSmorto, height: 1.35)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: PulsanteOro('🪙 Monete ×2', altezza: 44, dimensione: 14, onTap: () async {
                await _evento('monete');
                if (mounted) setState(() {});
              })),
              const SizedBox(width: 8),
              Expanded(child: PulsanteOro('✨ Punti ×2', altezza: 44, dimensione: 14, onTap: () async {
                await _evento('punti');
                if (mounted) setState(() {});
              })),
            ]),
            if (widget.gioco.evento != null)
              TextButton(
                  onPressed: () async {
                    await _evento(null);
                    if (mounted) setState(() {});
                  },
                  child: const Text('Ferma l\'evento', style: TextStyle(color: Color(0xFFFF7A7A)))),
          ]),
        ),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(child: Text('Giocatori registrati · ${_utenti.length}', style: serif(19))),
          TextButton.icon(
            onPressed: _esporta,
            icon: const Icon(Icons.file_download_outlined, color: kOroChiaro, size: 18),
            label: const Text('CSV', style: TextStyle(color: kOroChiaro)),
          ),
        ]),
        if (_utenti.any((u) => u['sospetti'] is Map))
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text('⚠️ ${_utenti.where((u) => u['sospetti'] is Map).length} giocatori con segnali di trucchi: cerca «!» per vederli',
                style: const TextStyle(color: kArancio, fontSize: 13)),
          ),
        const SizedBox(height: 8),
        TextField(
          onChanged: (t) => setState(() => _cerca = t.trim().toLowerCase()),
          style: const TextStyle(color: kTesto),
          decoration: _stile('🔎 Cerca per codice AFF-…, @nick o email'),
        ),
        const SizedBox(height: 8),
        if (_cerca.isNotEmpty && _trovati.isEmpty)
          const Padding(padding: EdgeInsets.all(12), child: Text('Nessun giocatore con questo codice.', style: TextStyle(color: kSmorto))),
        for (final u in _trovati)
          _RigaGiocatore(u: u, onTap: () => setState(() => _chi = u['nick'].toString()), onAzioni: () => _azioni(u)),
      ]),
    );
  }
}

class _RigaGiocatore extends StatelessWidget {
  final Map<String, dynamic> u;
  final VoidCallback onTap, onAzioni;
  const _RigaGiocatore({required this.u, required this.onTap, required this.onAzioni});
  @override
  Widget build(BuildContext context) {
    final app = u['app'] is Map ? Map<String, dynamic>.from(u['app'] as Map) : null;
    final regali = (u['regali'] as num? ?? 0).toInt();
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFF141832),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0x59E1C287)),
        ),
        child: Row(children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Flexible(
                    child: Text('@${u['nick']}',
                        overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700))),
                if (u['admin'] == true) const Padding(padding: EdgeInsets.only(left: 6), child: Text('⭐', style: TextStyle(fontSize: 13))),
                if (u['bloccato'] == true)
                  const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.block, color: Color(0xFFFF8A8A), size: 15)),
                if (u['prova'] == true)
                  const Padding(padding: EdgeInsets.only(left: 6), child: Text('DI PROVA', style: TextStyle(color: kArancio, fontSize: 11, fontWeight: FontWeight.w800))),
              ]),
              // chi è: giorno d'iscrizione, come ha fatto l'accesso, lingua e ultimo accesso (ultimo salvataggio)
              Text(
                  'Iscritto ${_quando((u['creato'] ?? '').toString())} · ${u['provider'] == 'apple' ? 'con Apple' : u['provider'] == 'google' ? 'con Google' : 'con email'}'
                  '${(u['lingua'] ?? '').toString().isEmpty ? '' : ' · lingua ${u['lingua']}'}',
                  style: const TextStyle(color: kOroChiaro, fontSize: 12.5)),
              if ((u['salvataggio'] ?? '').toString().isNotEmpty)
                Text('Ultimo accesso ${_quando(u['salvataggio'].toString())}', style: const TextStyle(color: kSmorto, fontSize: 12)),
              if ((u['codice'] ?? '').toString().isNotEmpty)
                Text(u['codice'].toString(), style: const TextStyle(color: kOroChiaro, fontSize: 12, letterSpacing: 1.2)),
              if ((u['email'] ?? '').toString().isNotEmpty)
                Text(
                    '${u['email']}${u['provider'] == 'apple' ? ' · Apple' : u['provider'] == 'google' ? ' · Google' : ''}',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kSmorto, fontSize: 12)),
              Text(
                  app == null
                      ? 'Non ha ancora giocato dall\'app'
                      : 'Livello ${app['livello']} · ${app['parole']} parole · ${app['punti']} punti',
                  style: const TextStyle(color: kSmorto, fontSize: 12.5)),
              if (regali > 0) Text('🎁 $regali regali in arrivo', style: const TextStyle(color: kCiano, fontSize: 12.5)),
              if (u['sospetti'] is Map)
                Text('⚠️ ${(u['sospetti'] as Map)['n']} segnali: ${((u['sospetti'] as Map)['motivi'] as List? ?? const []).toSet().join(', ')}',
                    style: const TextStyle(color: kArancio, fontSize: 12)),
            ]),
          ),
          if (app != null) Monete((app['monete'] as num? ?? 0).toInt(), dimensione: 14),
          IconButton(
            tooltip: tr('Menu'),
            onPressed: onAzioni,
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.more_vert, color: kSmorto),
          ),
        ]),
      ),
    );
  }
}

class _Sfondo extends StatelessWidget {
  final bool destra;
  const _Sfondo({required this.destra});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: destra ? Alignment.centerRight : Alignment.centerLeft,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: destra ? const Color(0x665A1F2A) : const Color(0x661E3A2C),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(destra ? Icons.delete_outline : Icons.check_circle_outline,
              color: destra ? const Color(0xFFFF8A8A) : const Color(0xFF7BE0A0), size: 30),
          const SizedBox(width: 8),
          Text(destra ? 'Scarta' : 'Approva',
              style: TextStyle(color: destra ? const Color(0xFFFF8A8A) : const Color(0xFF7BE0A0), fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
      );
}

// ---------------------------------------------------------------- segnalati (idea 85)

/// Gli indizi che i giocatori hanno bocciato con il pollice giù.
/// Per gli enigmi di Surrexi: «Manda a Surrexi» li rimanda in revisione, così impara.
class _Segnalati extends StatefulWidget {
  final Gioco gioco;
  /// Prove: come la risposta di /api/gestione/segnalazioni ({segnalazioni, enigmi}) oppure la sola lista.
  final List<Map<String, dynamic>>? prova;
  final Map<String, dynamic>? provaEnigmi;
  const _Segnalati({required this.gioco, this.prova, this.provaEnigmi});
  @override
  State<_Segnalati> createState() => _SegnalatiState();
}

/// Un enigma con gli indizi bocciati dai giocatori (pollice giù), già unito ai dati per decidere.
class _EnigmaSegnalato {
  final String id;
  final List<Map<String, dynamic>> voci; // le segnalazioni sg: (una per indizio)
  final Map<String, dynamic> server; // versione sul server, voti, partite
  final Enigma? locale; // lo stesso enigma nel catalogo dell'app
  _EnigmaSegnalato(this.id, this.voci, this.server, this.locale);

  String get parola => (server['parola'] as String?) ?? locale?.parola ?? (voci.first['parola'] as String?) ?? '';
  List<String> get indizi {
    final s = server['indizi'];
    if (s is List && s.isNotEmpty) return [for (final x in s) '$x'];
    return locale?.indizi ?? const [];
  }

  bool get daMira => id.startsWith('aehtra');
  bool get esiste => indizi.isNotEmpty;
  int get voti => voci.fold(0, (a, v) => a + ((v['n'] as num?) ?? 1).toInt());
  bool get giaInRevisione => server['stato'] == 'revisione';

  /// Quale indizio (da 0) è quello bocciato: si cerca il testo visto dal giocatore, altrimenti il numero.
  int indiceDi(Map<String, dynamic> v) {
    final i = indizi.indexOf('${v['testo']}');
    if (i >= 0) return i;
    final n = ((v['indizio'] as num?) ?? 0).toInt() - 1; // il gioco lo manda contato da 1
    return n >= 0 && n < indizi.length ? n : -1;
  }

  /// Nome leggibile al posto di gen-… / advanced-…
  String get etichetta {
    if (daMira) return 'Creato da Mira · n. ${id.replaceFirst('aehtra-', '')}';
    final d = (server['difficolta'] as String?)?.isNotEmpty == true ? server['difficolta'] as String : locale?.difficolta;
    const nomi = {'easy': 'facile', 'normal': 'normale', 'medium': 'medio', 'hard': 'difficile', 'expert': 'esperto', 'legendary': 'leggendario'};
    return 'Catalogo del gioco${d == null ? '' : ' · ${nomi[d] ?? d}'}';
  }
}

class _SegnalatiState extends State<_Segnalati> with AutomaticKeepAliveClientMixin {
  List<_EnigmaSegnalato> _lista = [];
  String? _errore;
  bool _carica = true;

  static const _bandiere = {'it': '🇮🇹', 'en': '🇬🇧', 'es': '🇪🇸', 'pt': '🇧🇷', 'fr': '🇫🇷', 'de': '🇩🇪'};
  static const _lingue = {'it': 'italiano', 'en': 'inglese', 'es': 'spagnolo', 'pt': 'portoghese', 'fr': 'francese', 'de': 'tedesco'};

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  List<_EnigmaSegnalato> _raggruppa(List<Map<String, dynamic>> voci, Map<String, dynamic> enigmi) {
    final per = <String, List<Map<String, dynamic>>>{};
    for (final v in voci) {
      per.putIfAbsent('${v['enigma']}', () => []).add(v);
    }
    final out = [
      for (final e in per.entries)
        _EnigmaSegnalato(e.key, e.value..sort((a, b) => ((a['indizio'] as num?) ?? 0).compareTo((b['indizio'] as num?) ?? 0)),
            Map<String, dynamic>.from(enigmi[e.key] as Map? ?? const {}), widget.gioco.catalogo.perId(e.key)),
    ];
    out.sort((a, b) => b.voti.compareTo(a.voti));
    return out;
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (widget.prova != null) {
      setState(() {
        _lista = _raggruppa([...widget.prova!], widget.provaEnigmi ?? const {});
        _carica = false;
      });
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('segnalazioni');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) {
        _lista = _raggruppa([for (final x in j['segnalazioni'] as List? ?? const []) Map<String, dynamic>.from(x as Map)],
            Map<String, dynamic>.from(j['enigmi'] as Map? ?? const {}));
      }
    });
  }

  void _avviso(String testo, {bool errore = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(testo),
      duration: const Duration(seconds: 5),
      backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF141832),
    ));
  }

  /// Chiude tutte le segnalazioni di questo enigma (le voci sg: sul server).
  Future<String?> _chiudiVoci(_EnigmaSegnalato e) async {
    for (final v in e.voci) {
      final err = (await widget.gioco.account.gestione('segnalazione-chiudi', {'chiave': v['chiave']})).$2;
      if (err != null) return err;
    }
    return null;
  }

  Future<void> _vaBene(_EnigmaSegnalato e) async {
    setState(() => _lista.remove(e));
    final err = widget.prova != null ? null : await _chiudiVoci(e);
    if (!mounted) return;
    _avviso(err ?? 'Chiusa. Gli indizi restano come sono; se altri giocatori li bocciano, l\'enigma torna qui.', errore: err != null);
    if (err != null) _aggiorna();
  }

  Future<void> _rifai(_EnigmaSegnalato e) async {
    // già segnati: gli indizi bocciati, ognuno con quanti l'hanno bocciato; si possono togliere o aggiungerne altri
    final scelti = <int, String>{};
    for (final v in e.voci) {
      final i = e.indiceDi(v);
      if (i < 0) continue;
      final n = ((v['n'] as num?) ?? 1).toInt();
      scelti[i] = 'bocciato da $n ${n == 1 ? 'giocatore' : 'giocatori'} con il pollice giù';
    }
    final scelta = await _scegliIndiziDaRifare(context, parola: e.parola, indizi: e.indizi, scelti: scelti);
    if (scelta == null || !mounted) return;
    setState(() => _lista.remove(e));
    String? err;
    if (widget.prova == null) {
      final corpo = {'id': e.id, 'parola': e.parola, 'indizi': e.indizi, 'difficolta': e.locale?.difficolta ?? 'normal'};
      final motivoTutto = 'bocciato dai giocatori (${e.voti} pollici giù): rifallo meglio';
      err = (scelta.tutto
              ? await widget.gioco.account.gestione('rifai', {'id': e.id, 'motivo': motivoTutto, if (!e.daMira) 'enigma': corpo})
              : e.daMira
                  ? await widget.gioco.account.gestione('segnala', {'id': e.id, 'indizi': scelta.indizi})
                  : await widget.gioco.account.gestione('catalogo-segnala', {'enigma': corpo, 'indizi': scelta.indizi}))
          .$2;
      err ??= await _chiudiVoci(e);
    }
    if (!mounted) return;
    _avviso(
        err ??
            (scelta.tutto
                ? 'Mandato a Mira da rifare tutto. Lo trovi tra i «Tornati» in «Enigmi» quando è pronto.'
                : 'Mira rifà solo ${scelta.descrizione}. Lo trovi tra i «Tornati» in «Enigmi» quando è pronto; intanto non esce nelle partite.'),
        errore: err != null);
    if (err != null) _aggiorna();
  }

  Future<void> _elimina(_EnigmaSegnalato e) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Eliminare «${e.parola}»?', style: const TextStyle(color: kOroChiaro, fontSize: 18)),
        content: const Text('Non uscirà più nelle partite, su nessun telefono. Mira si ricorda il perché e non rifà quella struttura di indizi.',
            style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla', style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Elimina', style: TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _lista.remove(e));
    String? err;
    if (widget.prova == null) {
      err = (await widget.gioco.account.gestione('elimina', {
        'id': e.id,
        'motivo': 'bocciato dai giocatori (${e.voti} pollici giù) ed eliminato dall\'admin',
        'enigma': {'parola': e.parola, 'indizi': e.indizi},
      })).$2;
      err ??= await _chiudiVoci(e);
    }
    if (!mounted) return;
    _avviso(err ?? 'Eliminato: non esce più nelle partite.', errore: err != null);
    if (err != null) _aggiorna();
  }

  Widget _spiegazione() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
        decoration: BoxDecoration(color: const Color(0xF0152A3A), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x6671E1F4))),
        child: const Text(
          'Qui arrivano gli indizi che i giocatori bocciano con il pollice giù durante la partita. '
          'Non scrivono il perché: guarda l\'indizio insieme agli altri e ai numeri delle partite, poi scegli.\n'
          '• Rifai con Mira: Mira riscrive solo l\'indizio bocciato.\n'
          '• Va bene così: resta com\'è; se lo bocciano ancora torna qui.\n'
          '• Elimina: l\'enigma esce dal gioco.',
          style: TextStyle(color: kTesto, fontSize: 12.5, height: 1.4),
        ),
      );

  String _lingueDi(_EnigmaSegnalato e) {
    final conta = <String, int>{};
    var ignote = 0;
    for (final v in e.voci) {
      final l = v['lingue'];
      if (l is Map && l.isNotEmpty) {
        l.forEach((k, n) => conta['$k'] = (conta['$k'] ?? 0) + ((n as num?) ?? 0).toInt());
      } else if (e.indizi.contains('${v['testo']}')) {
        conta['it'] = (conta['it'] ?? 0) + ((v['n'] as num?) ?? 1).toInt(); // testo uguale all'italiano: giocava in italiano
      } else {
        ignote += ((v['n'] as num?) ?? 1).toInt();
      }
    }
    final parti = [for (final x in conta.entries) '${_bandiere[x.key] ?? ''} ${_lingue[x.key] ?? x.key}${conta.length > 1 || ignote > 0 ? ' ${x.value}' : ''}'];
    if (ignote > 0) parti.add('lingua non registrata${parti.isEmpty ? '' : ' $ignote'}');
    return parti.join(' · ');
  }

  String _numeri(_EnigmaSegnalato e) {
    final p = e.server['partite'] as Map?, v = e.server['voti'] as Map?;
    final parti = <String>[];
    if (p != null) {
      final g = (p['giocate'] as num).toInt(), w = ((p['vinte'] as num?) ?? 0).toInt();
      parti.add('giocato $g ${g == 1 ? 'volta' : 'volte'} · risolto ${g == 0 ? 0 : (w * 100 / g).round()}%');
      if (w > 0) parti.add('in media al ${'${p['indizi']}'.replaceAll('.', ',')}° indizio');
    }
    if (v != null && ((v['su'] as num? ?? 0) + (v['giu'] as num? ?? 0)) > 0) parti.add('enigma intero: 👍 ${v['su']} 👎 ${v['giu']}');
    return parti.isEmpty ? 'Ancora nessun numero sulle partite di questa parola.' : parti.join(' · ');
  }

  Widget _indizio(_EnigmaSegnalato e, int i, String testo) {
    final voci = [for (final v in e.voci) if (e.indiceDi(v) == i) v];
    final bocciato = voci.isNotEmpty;
    final n = voci.fold(0, (a, v) => a + ((v['n'] as num?) ?? 1).toInt());
    final visti = {for (final v in voci) '${v['testo']}'}..remove(testo);
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        color: bocciato ? const Color(0x33FF6B6B) : const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bocciato ? const Color(0xAAFF8A8A) : const Color(0x00000000)),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(
          width: 22,
          child: Text('${i + 1}', style: TextStyle(color: bocciato ? const Color(0xFFFF8A8A) : kSmorto, fontWeight: FontWeight.w800, fontSize: 14)),
        ),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(testo, style: TextStyle(color: bocciato ? kTesto : kSmorto, fontSize: 14.5, height: 1.3)),
            for (final t in visti)
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text('Il giocatore ha visto: «$t»', style: const TextStyle(color: kSmorto, fontSize: 12, fontStyle: FontStyle.italic)),
              ),
          ]),
        ),
        if (bocciato) ...[
          const SizedBox(width: 6),
          Text('👎 $n', style: const TextStyle(color: Color(0xFFFF8A8A), fontWeight: FontWeight.w700, fontSize: 13)),
        ],
      ]),
    );
  }

  Widget _scheda(_EnigmaSegnalato e) {
    final senzaPosto = [for (final v in e.voci) if (e.indiceDi(v) < 0) v];
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
      decoration: BoxDecoration(
        color: const Color(0xFF141832),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0x59E1C287)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(e.parola.isEmpty ? 'Enigma sconosciuto' : e.parola.toUpperCase(),
                  style: const TextStyle(color: kOroChiaro, fontSize: 19, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 2),
              Text(e.etichetta, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
            ]),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(color: const Color(0x33FF6B6B), borderRadius: BorderRadius.circular(20)),
            child: Text('👎 ${e.voti} ${e.voti == 1 ? 'voto' : 'voti'}', style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 12.5, fontWeight: FontWeight.w700)),
          ),
        ]),
        const SizedBox(height: 6),
        Text('Bocciato da chi gioca in: ${_lingueDi(e)}', style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        if (e.giaInRevisione)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('Già da Mira per essere riscritto.', style: TextStyle(color: kCiano, fontSize: 12.5)),
          ),
        const SizedBox(height: 10),
        if (!e.esiste)
          for (final v in e.voci) _indizioSolo(v)
        else ...[
          for (var i = 0; i < e.indizi.length; i++) _indizio(e, i, e.indizi[i]),
          for (final v in senzaPosto) _indizioSolo(v),
        ],
        const SizedBox(height: 4),
        Text(_numeri(e), style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3)),
        const SizedBox(height: 6),
        Wrap(alignment: WrapAlignment.end, spacing: 4, children: [
          if (e.esiste)
            TextButton.icon(
              onPressed: () => _elimina(e),
              icon: const Icon(Icons.delete_outline, color: Color(0xFFFF8A8A), size: 18),
              label: const Text('Elimina', style: TextStyle(color: Color(0xFFFF8A8A))),
            ),
          TextButton(onPressed: () => _vaBene(e), child: Text(e.esiste ? 'Va bene così' : 'Chiudi', style: const TextStyle(color: kSmorto))),
          if (e.esiste && senzaPosto.length < e.voci.length)
            TextButton.icon(
              onPressed: () => _rifai(e),
              icon: const Icon(Icons.auto_fix_high, color: kCiano, size: 18),
              label: const Text('Rifai con Mira', style: TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
            ),
        ]),
      ]),
    );
  }

  /// Un indizio che non si ritrova più nell'enigma (già corretto, o enigma tolto dal gioco).
  Widget _indizioSolo(Map<String, dynamic> v) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text('«${v['testo']}» · 👎 ${v['n']} (indizio non più nel gioco)',
            style: const TextStyle(color: kSmorto, fontSize: 13.5, fontStyle: FontStyle.italic)),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_carica) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    if (_errore != null) return _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna);
    if (_lista.isEmpty) {
      return _Messaggio(icona: Icons.thumb_up_alt_outlined, testo: 'Nessun indizio bocciato dai giocatori.', onRiprova: _aggiorna);
    }
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 24), children: [
        _spiegazione(),
        for (final e in _lista) _scheda(e),
      ]),
    );
  }
}

// ---------------------------------------------------------------- numeri (idea 88)

class _Numeri extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const _Numeri({required this.gioco, this.prova});
  @override
  State<_Numeri> createState() => _NumeriState();
}

class _NumeriState extends State<_Numeri> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _d;
  String? _errore;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    if (widget.prova != null) {
      setState(() => _d = widget.prova);
      return;
    }
    setState(() => _errore = null);
    final (j, e) = await widget.gioco.account.gestione('cruscotto');
    if (!mounted) return;
    setState(() {
      _errore = e;
      if (j != null) _d = j;
    });
  }

  Widget _cifra(String etichetta, Object valore, IconData icona, {num? ieri}) => Expanded(
        child: Container(
          margin: const EdgeInsets.all(4),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF141832),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0x59E1C287)),
          ),
          child: Column(children: [
            Icon(icona, color: kOro, size: 20),
            const SizedBox(height: 4),
            Text('$valore', style: serif(22, spacing: 0)),
            if (ieri != null && valore is num)
              Text(
                  valore > ieri
                      ? '▲ ${valore - ieri} su ieri'
                      : valore < ieri
                          ? '▼ ${ieri - valore} su ieri'
                          : '= come ieri',
                  style: TextStyle(
                      color: valore > ieri ? const Color(0xFF7BE0A0) : valore < ieri ? const Color(0xFFFF8A8A) : kSmorto, fontSize: 11, fontWeight: FontWeight.w700)),
            Text(etichetta, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 11.5)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_errore != null) return _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna);
    final d = _d;
    if (d == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    final giorni = [for (final x in d['giorni'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final difficili = [for (final x in d['difficili'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final massimo = giorni.fold<int>(1, (m, x) => (x['partite'] as num? ?? 0).toInt() > m ? (x['partite'] as num).toInt() : m);
    const nomi = ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'];
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(10, 12, 10, 24), children: [
        Row(children: [
          _cifra('registrati', d['registrati'] ?? 0, Icons.people_alt_outlined),
          _cifra('nuovi in 7 giorni', d['nuovi7'] ?? 0, Icons.person_add_alt),
          _cifra('attivi in 7 giorni', d['attivi7'] ?? 0, Icons.bolt),
        ]),
        Row(children: [
          _cifra('partite oggi', giorni.isEmpty ? 0 : giorni.last['partite'] ?? 0, Icons.sports_esports_outlined,
              ieri: giorni.length < 2 ? null : giorni[giorni.length - 2]['partite'] as num?),
          _cifra('giocatori oggi', giorni.isEmpty ? 0 : giorni.last['giocatori'] ?? 0, Icons.face_outlined,
              ieri: giorni.length < 2 ? null : giorni[giorni.length - 2]['giocatori'] as num?),
          _cifra('monete in giro', d['monete'] ?? 0, Icons.toll_outlined),
        ]),
        Row(children: [
          _cifra('Daily giocati oggi', d['dailyOggi'] ?? 0, Icons.today_outlined),
          _cifra('Daily sospetti oggi', d['sospettiOggi'] ?? 0, Icons.gpp_maybe_outlined),
          _cifra('parole con difficoltà vera', d['parole'] ?? 0, Icons.query_stats),
        ]),
        if (d['eta'] is Map) ...[const SizedBox(height: 12), PannelloEtaAdmin(dati: Map<String, dynamic>.from(d['eta'] as Map))],
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Partite negli ultimi 7 giorni', style: serif(16)),
            const SizedBox(height: 12),
            SizedBox(
              height: 130,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final x in giorni)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${x['partite']}', style: const TextStyle(color: kOroChiaro, fontSize: 11)),
                      const SizedBox(height: 3),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        height: 4 + 86 * (x['partite'] as num? ?? 0) / massimo,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xFF6B4FD8), kCiano]),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(nomi[(DateTime.tryParse('${x['giorno']}')?.weekday ?? 1) - 1],
                          style: const TextStyle(color: kSmorto, fontSize: 11)),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Le parole più difficili', style: serif(16)),
            const SizedBox(height: 2),
            const Text('Meno vinte, più indizi usati (almeno 3 partite)', style: TextStyle(color: kSmorto, fontSize: 12)),
            const SizedBox(height: 8),
            if (difficili.isEmpty) const Text('Servono ancora un po\' di partite.', style: TextStyle(color: kSmorto, fontSize: 13)),
            for (final x in difficili)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  Expanded(child: Text('${x['parola']}', style: const TextStyle(color: kTesto, fontSize: 15, fontWeight: FontWeight.w600))),
                  Text('${x['vinte']}/${x['giocate']} vinte · ${x['indizi']} indizi',
                      style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- pagella di Surrexi (idea 84)

/// Settimana per settimana: quanti enigmi di Surrexi passano, quanti errori fa e su cosa,
/// e quanto indovina la difficoltà. Serve a vedere se sta imparando.
class _Pagella extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const _Pagella({required this.gioco, this.prova});
  @override
  State<_Pagella> createState() => _PagellaState();
}

class _PagellaState extends State<_Pagella> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _d;
  String? _errore;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    if (widget.prova != null) {
      setState(() => _d = widget.prova);
      return;
    }
    setState(() => _errore = null);
    final (j, e) = await widget.gioco.account.gestione('pagella');
    if (!mounted) return;
    setState(() {
      _errore = e;
      if (j != null) _d = j;
    });
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_errore != null) return _Messaggio(icona: Icons.wifi_off, testo: _errore!, onRiprova: _aggiorna);
    final d = _d;
    if (d == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    final sett = [for (final x in d['settimane'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final motivi = [for (final x in d['motivi'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final stime = Map<String, dynamic>.from(d['stime'] as Map? ?? const {});
    int n(Map<String, dynamic> x, String k) => (x[k] as num? ?? 0).toInt();
    double perc(Map<String, dynamic> x) {
      final decisi = n(x, 'approvati') + n(x, 'scartati');
      return decisi == 0 ? 0 : n(x, 'approvati') / decisi;
    }

    final ultima = sett.isEmpty ? null : sett.last, prima = sett.length < 2 ? null : sett[sett.length - 2];
    final tendenza = ultima == null || prima == null ? null : perc(ultima) - perc(prima);
    final maxErr = motivi.fold<int>(1, (m, x) => n(x, 'n') > m ? n(x, 'n') : m);
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(12, 12, 12, 24), children: [
        Pannello(
          child: Row(children: [
            Image.asset(kImgPersonaggio('aehtra', 'base'), height: 74),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(ultima == null ? 'Nessun enigma ancora' : '${(100 * perc(ultima)).round()}% approvati', style: serif(22, spacing: 0)),
                Text(
                    tendenza == null
                        ? 'questa settimana'
                        : tendenza >= 0
                            ? 'questa settimana · +${(100 * tendenza).round()} punti sulla precedente'
                            : 'questa settimana · ${(100 * tendenza).round()} punti sulla precedente',
                    style: TextStyle(color: tendenza == null || tendenza >= 0 ? const Color(0xFF7BE0A0) : const Color(0xFFFF8A8A), fontSize: 12.5)),
                const SizedBox(height: 4),
                Text(
                    n(stime, 'totale') == 0
                        ? 'Stime di difficoltà: servono enigmi giocati almeno 3 volte'
                        : 'Difficoltà indovinata: ${n(stime, 'giuste')} su ${n(stime, 'totale')} (${(100 * n(stime, 'giuste') / n(stime, 'totale')).round()}%)',
                    style: const TextStyle(color: kSmorto, fontSize: 12.5)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Settimana per settimana', style: serif(16)),
            const SizedBox(height: 4),
            const Text('Barra: % approvati sugli enigmi decisi · sotto: creati e errori segnalati', style: TextStyle(color: kSmorto, fontSize: 12)),
            const SizedBox(height: 12),
            SizedBox(
              height: 150,
              child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
                for (final x in sett)
                  Expanded(
                    child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                      Text('${(100 * perc(x)).round()}%', style: const TextStyle(color: kOroChiaro, fontSize: 11)),
                      const SizedBox(height: 3),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        height: 4 + 86 * perc(x),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xFF1E8F6A), Color(0xFF7BE0A0)]),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text('s${'${x['settimana']}'.split('-').last}', style: const TextStyle(color: kSmorto, fontSize: 11)),
                      Text('${n(x, 'creati')} · ${n(x, 'errori')}', style: const TextStyle(color: kSmorto, fontSize: Scala.minima)),
                    ]),
                  ),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Pannello(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Errori più frequenti', style: serif(16)),
            const SizedBox(height: 8),
            if (motivi.isEmpty) const Text('Nessun indizio segnalato finora.', style: TextStyle(color: kSmorto, fontSize: 13)),
            for (final x in motivi)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(children: [
                  SizedBox(
                      width: 150,
                      child: Text('${x['motivo']}'.isEmpty ? '—' : '${x['motivo']}'[0].toUpperCase() + '${x['motivo']}'.substring(1),
                          overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 13.5))),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(value: n(x, 'n') / maxErr, minHeight: 8, color: const Color(0xFFFF8A8A), backgroundColor: const Color(0x22FFFFFF)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${x['n']}', style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ]),
              ),
          ]),
        ),
      ]),
    );
  }
}


/// Idea 39: backup notturni (ogni notte alle 3, si tengono gli ultimi 7) e ripristino.
class _Backup extends StatefulWidget {
  final Gioco gioco;
  final bool aperto;
  final List<Map<String, dynamic>>? prova;
  const _Backup({required this.gioco, this.aperto = false, this.prova});
  @override
  State<_Backup> createState() => _BackupState();
}

class _BackupState extends State<_Backup> {
  List<Map<String, dynamic>>? _l;
  late bool _aperto = widget.aperto;
  bool _lavoro = false;
  String? _erroreElenco;

  @override
  void initState() {
    super.initState();
    if (_aperto) _carica();
  }

  Future<void> _carica() async {
    if (widget.prova != null) {
      setState(() => _l = widget.prova);
      return;
    }
    final (j, errore) = await widget.gioco.account.gestione('backup-elenco');
    if (mounted) setState(() {
      _erroreElenco = errore;
      _l = j == null ? null : [for (final x in j['backup'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    });
  }

  void _avviso(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  static String _titolo(Map<String, dynamic> b) {
    final q = DateTime.tryParse('${b['quando'] ?? ''}');
    return q == null ? '${b['data']}' : 'Fatto ${quandoAdmin(q)}';
  }

  Future<void> _ora() async {
    setState(() => _lavoro = true);
    final (j, e) = await widget.gioco.account.gestione('backup-ora', {});
    if (!mounted) return;
    setState(() => _lavoro = false);
    _avviso(e ?? 'Backup fatto: ${(j?['backup']?['chiavi'] as Map?)?.values.fold<num>(0, (a, b) => a + (b as num))} chiavi salvate');
    await _carica();
  }

  Future<void> _ripristina(Map<String, dynamic> b) async {
    final nick = TextEditingController();
    final scelta = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Ripristina dal ${b['data']}', style: serif(19)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('Un solo giocatore (scrivi il nickname) oppure tutto il gioco. I dati di quel giocatore tornano come erano in quel momento.',
              style: TextStyle(color: kSmorto)),
          const SizedBox(height: 8),
          TextField(controller: nick, style: const TextStyle(color: kTesto), decoration: const InputDecoration(hintText: '@nickname')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, 'tutto'), child: const Text('Tutto', style: TextStyle(color: Color(0xFFFF8A8A)))),
          TextButton(onPressed: () => Navigator.pop(c, 'uno'), child: const Text('Solo lui', style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (scelta == null || !mounted) return;
    if (scelta == 'tutto') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text('Sicuro?', style: serif(20)),
          content: const Text('Tutti i giocatori e gli enigmi tornano come erano in quel backup. Le chiavi create dopo restano. Non si può annullare.',
              style: TextStyle(color: kSmorto)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No', style: TextStyle(color: kSmorto))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sì, ripristina tutto', style: TextStyle(color: Color(0xFFFF8A8A)))),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _lavoro = true);
    final (j, e) = await widget.gioco.account
        .gestione('ripristina', {'data': b['data'], if (scelta == 'uno') 'nick': nick.text.trim().replaceAll('@', '').toLowerCase()});
    if (!mounted) return;
    setState(() => _lavoro = false);
    _avviso(e ?? 'Ripristinate ${j?['ripristinate']} chiavi');
  }

  @override
  Widget build(BuildContext context) => Material(
        color: const Color(0xFF141832),
        borderRadius: BorderRadius.circular(14),
        child: Column(children: [
          ListTile(
            leading: const MedaglioneCeleste(icona: Icons.backup_outlined),
            title: const Text('Backup notturni', style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
            subtitle: const Text('Ogni notte alle 3, gli ultimi 7', style: TextStyle(color: kSmorto, fontSize: 12.5)),
            trailing: Icon(_aperto ? Icons.expand_less : Icons.expand_more, color: kSmorto),
            onTap: () {
              setState(() => _aperto = !_aperto);
              if (_aperto && _l == null) _carica();
            },
          ),
          if (_aperto) ...[
            if (_erroreElenco != null) ErroreCaricamento(_erroreElenco!, riprova: _carica),
            if (_lavoro || (_l == null && _erroreElenco == null)) const LinearProgressIndicator(color: kOro),
            for (final b in _l ?? const <Map<String, dynamic>>[])
              ListTile(
                dense: true,
                title: Text(_titolo(b),
                    style: const TextStyle(color: kTesto)),
                subtitle: Text(((b['chiavi'] as Map?)?['utenti'] ?? 0) == 0 ? '⚠ Nessun giocatore salvato · ${(b['chiavi'] as Map?)?['raccolta'] ?? 0} dati del gioco' : '${(b['chiavi'] as Map?)?['utenti'] ?? 0} chiavi giocatori · ${(b['chiavi'] as Map?)?['raccolta'] ?? 0} dati del gioco (enigmi, voti, casi…)',
                    style: const TextStyle(color: kSmorto, fontSize: 12)),
                trailing: TextButton(onPressed: _lavoro ? null : () => _ripristina(b), child: const Text('Ripristina', style: TextStyle(color: kOroChiaro))),
              ),
            if (_l != null && _l!.isEmpty) const Padding(padding: EdgeInsets.all(8), child: Text('Ancora nessun backup.', style: TextStyle(color: kSmorto))),
            TextButton.icon(
              onPressed: _lavoro ? null : _ora,
              icon: const Icon(Icons.save_outlined, color: kOro),
              label: const Text('Fai un backup adesso', style: TextStyle(color: kOro)),
            ),
          ],
        ]),
      );
}


/// Diagnostica: segnalazioni dei giocatori, errori dell'app, modalità più usate, versione da annunciare.
/// Notifiche ai giocatori (Andrei, 8/12/2026): tasti con messaggi pronti e un messaggio libero
/// scritto in italiano, tradotto dal server nelle altre 5 lingue, controllato qui e poi inviato.
/// Ogni giocatore lo riceve nella lingua impostata nel gioco. Il promemoria delle 19 resta automatico.
class _NotificheAdmin extends StatefulWidget {
  final Gioco gioco;
  const _NotificheAdmin({required this.gioco});
  @override
  State<_NotificheAdmin> createState() => _NotificheAdminState();
}

class _NotificheAdminState extends State<_NotificheAdmin> {
  static const _nomiPronti = {
    'daily': ('Daily pronto', Icons.wb_sunny_rounded),
    'detective': ('Nuovo caso Detective', Icons.search_rounded),
    'torneo': ('Torneo in partenza', Icons.emoji_events_rounded),
    'festa': ('Evento speciale', Icons.celebration_rounded),
    'ritorno': ('Torna a giocare', Icons.favorite_rounded),
  };
  static const _lingue = {'it': 'Italiano', 'en': 'English', 'es': 'Español', 'pt': 'Português', 'fr': 'Français', 'de': 'Deutsch'};
  Map<String, dynamic>? _stato;
  String? _errore;
  bool _lavoro = false;
  final _libero = TextEditingController();
  Map<String, TextEditingController>? _traduzioni;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  @override
  void dispose() {
    _libero.dispose();
    for (final c in _traduzioni?.values ?? const <TextEditingController>[]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _carica() async {
    final (j, e) = await widget.gioco.account.gestione('push');
    if (mounted) setState(() { _stato = j; _errore = e; });
  }

  void _avviso(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

  Future<void> _invia(Map<String, dynamic> corpo, String anteprima) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Inviare a tutti?', style: serif(20)),
        content: Text('«$anteprima»\n\nArriva subito su tutti i telefoni che hanno dato il permesso, ognuno nella sua lingua.',
            style: const TextStyle(color: kSmorto, height: 1.4)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Invia'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (ok != true) return;
    setState(() => _lavoro = true);
    final (j, e) = await widget.gioco.account.gestione('push', corpo);
    if (!mounted) return;
    setState(() => _lavoro = false);
    _avviso(e ?? j?['errore']?.toString() ??
        'Inviata a ${j?['inviate'] ?? 0} telefoni${(j?['tolti'] ?? 0) > 0 ? ' · ${j!['tolti']} non più attivi tolti' : ''}.');
    _carica();
  }

  Future<void> _traduci() async {
    final testo = _libero.text.trim();
    if (testo.isEmpty) return;
    setState(() => _lavoro = true);
    final (j, e) = await widget.gioco.account.gestione('push-traduci', {'testo': testo});
    if (!mounted) return;
    setState(() {
      _lavoro = false;
      if (e != null) {
        _avviso(e);
        return;
      }
      final t = Map<String, dynamic>.from(j?['testi'] as Map? ?? const {});
      _traduzioni = {for (final l in _lingue.keys) l: TextEditingController(text: '${t[l] ?? ''}')};
    });
  }

  @override
  Widget build(BuildContext context) {
    final telefoni = (_stato?['telefoni'] as num?)?.toInt();
    final chiave = _stato?['chiave'] == true;
    final pronti = Map<String, dynamic>.from(_stato?['pronti'] as Map? ?? const {});
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: const Color(0xF0171B38), borderRadius: BorderRadius.circular(14)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Notifiche ai giocatori', style: serif(19)),
        const SizedBox(height: 6),
        if (_errore != null)
          ErroreCaricamento(_errore!, riprova: _carica)
        else
          Text(
            _stato == null
                ? 'Carico…'
                : !chiave
                    ? 'Manca la chiave APNs di Apple sul server: i tasti si attivano appena c\'è. Il promemoria del Daily alle 19 arriva comunque.'
                    : '${telefoni ?? 0} telefoni con le notifiche attive. Ognuno riceve il messaggio nella sua lingua; il promemoria delle 19 resta automatico.',
            style: const TextStyle(color: kSmorto, height: 1.4, fontSize: 13),
          ),
        const SizedBox(height: 10),
        for (final e in _nomiPronti.entries)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: _Bottone(
              testo: e.value.$1,
              icona: e.value.$2,
              colore: kOroChiaro,
              attivo: chiave && !_lavoro,
              onTap: () => _invia({'tipo': e.key}, '${(pronti[e.key] as Map?)?['it'] ?? e.value.$1}'),
            ),
          ),
        const SizedBox(height: 8),
        const Text('Messaggio tuo', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w800)),
        TextField(
          controller: _libero,
          maxLength: 240,
          maxLines: 3,
          minLines: 1,
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(labelText: 'Scrivi in italiano'),
          onChanged: (_) => setState(() => _traduzioni = null),
        ),
        _Bottone(testo: 'Traduci nelle 6 lingue', icona: Icons.translate, colore: kOroChiaro, attivo: !_lavoro, onTap: _traduci),
        if (_traduzioni != null) ...[
          const SizedBox(height: 10),
          const Text('Controlla e correggi se serve:', style: TextStyle(color: kSmorto, fontSize: 13)),
          for (final l in _lingue.entries)
            TextField(
              controller: _traduzioni![l.key],
              maxLines: 3,
              minLines: 1,
              style: const TextStyle(color: kTesto, fontSize: 14),
              decoration: InputDecoration(labelText: l.value),
            ),
          const SizedBox(height: 10),
          _Bottone(
            testo: 'Invia a tutti',
            icona: Icons.send_rounded,
            colore: kOro,
            attivo: chiave && !_lavoro,
            onTap: () => _invia({'testi': {for (final e in _traduzioni!.entries) e.key: e.value.text.trim()}}, _traduzioni!['it']!.text.trim()),
          ),
        ],
      ]),
    );
  }
}

// ---------------------------------------------------------------- pareri dei giocatori

/// «Invia un parere» (dicembre 2026): stelle, testo e foto, con lingua, modello di iPhone e versione.
class _Pareri extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const _Pareri({required this.gioco, this.prova});
  @override
  State<_Pareri> createState() => _PareriState();
}

class _PareriState extends State<_Pareri> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _dati;
  String? _errore;
  /// 0 = tutti, 1-5 = solo quel voto
  int _filtro = 0;
  /// 'tutti' (da leggere + letti), 'nuovi' (solo da leggere), 'archiviati'
  String _vista = 'tutti';

  static const _bandiere = {'it': '🇮🇹', 'en': '🇬🇧', 'es': '🇪🇸', 'pt': '🇧🇷', 'fr': '🇫🇷', 'de': '🇩🇪'};
  static const _rosso = Color(0xFFFF8A8A);
  static const _giorniScelta = [3, 7, 14, 30, 60, 90];
  /// Numeri "normali" nel carattere serif (senza, lo zero sembra una «o»).
  static const _cifre = [FontFeature.liningFigures(), FontFeature.tabularFigures()];

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna([Map<String, dynamic>? corpo]) async {
    if (widget.prova != null) {
      setState(() => _dati = widget.prova);
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('pareri', {...?corpo, if (_vista == 'archiviati') 'vista': 'archiviati'});
    if (!mounted) return;
    setState(() {
      _errore = e;
      if (j != null) _dati = j;
    });
  }

  Future<void> _cambiaVista(String v) async {
    if (v == _vista) return;
    final serve = (v == 'archiviati') != (_vista == 'archiviati');
    setState(() => _vista = v);
    if (serve) await _aggiorna();
  }

  List<Map<String, dynamic>> get _pareri => [for (final x in _dati?['pareri'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];

  int _num(String k) => (_dati?[k] as num?)?.toInt() ?? 0;

  Future<bool> _conferma(String titolo, String testo, String si) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(titolo, style: const TextStyle(color: kTesto, fontSize: 17)),
          content: Text(testo, style: const TextStyle(color: kSmorto, fontSize: 14, height: 1.35)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(si, style: const TextStyle(color: _rosso))),
          ],
        ),
      ) ==
      true;

  Future<void> _elimina(Map<String, dynamic> x) async {
    if (!await _conferma('Eliminare questo parere?', 'Il parere e la sua foto vengono cancellati dal server per sempre.', 'Elimina')) return;
    await _aggiorna({'id': x['id'], 'elimina': true});
  }

  Future<void> _eliminaArchiviati() async {
    final n = _num('archiviati');
    if (!await _conferma(n == 1 ? 'Eliminare il parere archiviato?' : 'Eliminare i $n pareri archiviati?',
        'Vengono cancellati dal server per sempre, con le loro foto. Spariscono anche dai conteggi e dalla media.', 'Elimina')) return;
    await _aggiorna({'eliminaArchiviati': true});
  }

  Future<void> _foto(Map<String, dynamic> x) async {
    final (j, e) = await widget.gioco.account.gestione('pareri', {'foto': x['id']});
    if (!mounted) return;
    final b = j?['foto'] as String?;
    if (b == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? 'Foto non trovata.')));
      return;
    }
    await showDialog<void>(context: context, builder: (c) => Dialog(
      backgroundColor: Colors.black,
      insetPadding: const EdgeInsets.all(12),
      child: GestureDetector(onTap: () => Navigator.pop(c),
        child: InteractiveViewer(child: Image.memory(base64Decode(b), fit: BoxFit.contain))),
    ));
  }

  Widget _stelle(int? n, {double dim = 16}) => Row(mainAxisSize: MainAxisSize.min, children: [
        for (var i = 1; i <= 5; i++)
          Icon(n != null && i <= n ? Icons.star_rounded : Icons.star_outline_rounded, size: dim, color: n != null && i <= n ? kArancio : const Color(0xFF51477F)),
      ]);

  Widget _chip(String etichetta, bool scelto, VoidCallback tocca, {Widget? icona}) => Padding(
        padding: const EdgeInsets.only(right: 6),
        child: ChoiceChip(
          label: Row(mainAxisSize: MainAxisSize.min, children: [Text(etichetta), if (icona != null) icona]),
          showCheckmark: false,
          visualDensity: VisualDensity.compact,
          selected: scelto,
          selectedColor: kOro,
          backgroundColor: const Color(0xFF141832),
          labelStyle: TextStyle(color: scelto ? const Color(0xFF21132A) : kTesto),
          onSelected: (_) => tocca(),
        ),
      );

  Widget _tasto(String testo, IconData icona, VoidCallback tocca, {Color colore = kCiano}) => TextButton.icon(
        onPressed: tocca,
        style: TextButton.styleFrom(visualDensity: VisualDensity.compact, padding: const EdgeInsets.symmetric(horizontal: 8)),
        icon: Icon(icona, size: 17, color: colore),
        label: Text(testo, style: TextStyle(color: colore, fontSize: 13)),
      );

  String _plurale(int n, String uno, String tanti) => '$n ${n == 1 ? uno : tanti}';

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_dati == null && _errore == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    // L'intestazione conta TUTTI i pareri (anche archiviati): il server manda i conteggi già fatti.
    final conta = <int, int>{for (var i = 1; i <= 5; i++) i: ((_dati?['conta'] as Map?)?['$i'] as num?)?.toInt() ?? 0};
    final votati = _num('votati'), totale = _num('totale');
    final nuovi = _num('nuovi'), letti = _num('letti'), archiviati = _num('archiviati');
    final giorni = _num('giorniArchivio') == 0 ? 14 : _num('giorniArchivio');
    final inVista = _pareri.where((x) => _vista == 'archiviati' ? x['stato'] == 'archiviato' : _vista == 'nuovi' ? x['stato'] == 'nuovo' : x['stato'] != 'archiviato');
    final visti = (_filtro == 0 ? inVista : inVista.where((x) => x['stelle'] == _filtro)).toList();
    final titolo = switch (_vista) {
      'archiviati' => archiviati == 0 ? 'Archivio vuoto' : _plurale(archiviati, 'archiviato', 'archiviati'),
      'nuovi' => nuovi == 0 ? 'Niente da leggere' : '$nuovi da leggere',
      _ => nuovi == 0 ? 'Tutto letto' : '$nuovi da leggere${letti > 0 ? ' · ${_plurale(letti, 'letto', 'letti')}' : ''}',
    };
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 32), children: [
        if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(color: const Color(0xFF141832), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x59E1C287))),
          child: Row(children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_dati?['media'] == null ? '–' : '${_dati!['media']}'.replaceAll('.', ','), style: serif(26).copyWith(fontFeatures: _cifre)),
              _stelle(((_dati?['media'] as num?) ?? 0).round(), dim: 18),
              const SizedBox(height: 2),
              Text('${_plurale(votati, 'voto', 'voti')} · ${_plurale(totale, 'parere', 'pareri')}', style: const TextStyle(color: kSmorto, fontSize: 12)),
            ]),
            const SizedBox(width: 16),
            Expanded(child: Column(children: [
              for (var i = 5; i >= 1; i--)
                Row(children: [
                  SizedBox(width: 14, child: Text('$i', style: const TextStyle(color: kSmorto, fontSize: 12))),
                  Expanded(child: ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(
                    value: votati == 0 ? 0 : conta[i]! / votati, minHeight: 7, color: kArancio, backgroundColor: const Color(0x22FFFFFF)))),
                  SizedBox(width: 30, child: Text('${conta[i]}', textAlign: TextAlign.right, style: const TextStyle(color: kOroChiaro, fontSize: 12))),
                ]),
            ])),
          ]),
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          _chip('Tutti · ${nuovi + letti}', _vista == 'tutti', () => _cambiaVista('tutti')),
          _chip('Da leggere · $nuovi', _vista == 'nuovi', () => _cambiaVista('nuovi')),
          _chip('Archiviati · $archiviati', _vista == 'archiviati', () => _cambiaVista('archiviati')),
        ])),
        const SizedBox(height: 4),
        SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
          for (final f in [0, 5, 4, 3, 2, 1])
            _chip(f == 0 ? 'Tutte le stelle' : '$f', _filtro == f, () => setState(() => _filtro = f),
                icona: f == 0 ? null : Icon(Icons.star_rounded, size: 15, color: _filtro == f ? const Color(0xFF21132A) : kArancio)),
        ])),
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 2),
          child: Text(titolo, style: serif(21).copyWith(fontFeatures: _cifre)),
        ),
        Wrap(spacing: 2, children: [
          if (_vista != 'archiviati' && nuovi > 0) _tasto('Segna tutti letti', Icons.done_all_rounded, () => _aggiorna({'tuttiLetti': true})),
          if (_vista != 'archiviati' && letti > 0) _tasto('Archivia tutti i letti', Icons.archive_outlined, () => _aggiorna({'archiviaLetti': true})),
          if (_vista == 'archiviati' && archiviati > 0) _tasto('Elimina archiviati', Icons.delete_sweep_outlined, _eliminaArchiviati, colore: _rosso),
        ]),
        const SizedBox(height: 6),
        if (visti.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Text(
                _vista == 'archiviati'
                    ? 'Qui finiscono i pareri archiviati: restano nei conteggi e nella media finché non li elimini.'
                    : 'Nessun parere qui. I nuovi arrivano in cima con il bordo arancione.',
                textAlign: TextAlign.center,
                style: const TextStyle(color: kSmorto, height: 1.35)),
          ),
        for (final x in visti) _scheda(x),
        const SizedBox(height: 16),
        _archivioAutomatico(giorni),
      ]),
    );
  }

  Widget _scheda(Map<String, dynamic> x) {
    final stato = '${x['stato']}';
    return Container(
      key: ValueKey('parere-${x['id']}'),
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 12, 6, 4),
      decoration: BoxDecoration(
        color: const Color(0xFF141832),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: stato == 'nuovo' ? kArancio : const Color(0xFF3F3578)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Row(children: [
            _stelle((x['stelle'] as num?)?.toInt()),
            const SizedBox(width: 8),
            Expanded(child: Text('${_bandiere[x['lingua']] ?? x['lingua']} ${x['nick'] == null ? 'ospite' : '@${x['nick']}'}',
                overflow: TextOverflow.ellipsis, style: const TextStyle(color: kOroChiaro, fontSize: 12.5, fontWeight: FontWeight.w700))),
            Text(switch (stato) { 'nuovo' => 'Da leggere', 'letto' => 'Letto', _ => 'Archiviato' },
                style: TextStyle(color: stato == 'nuovo' ? kArancio : kSmorto, fontSize: 11.5, fontWeight: FontWeight.w700)),
          ]),
        ),
        const SizedBox(height: 6),
        if ('${x['testo'] ?? ''}'.isNotEmpty)
          Padding(padding: const EdgeInsets.only(right: 6), child: Text('${x['testo']}', style: const TextStyle(color: kTesto, height: 1.35))),
        if (x['foto'] == true)
          TextButton.icon(
            onPressed: () => _foto(x),
            icon: const Icon(Icons.image_outlined, color: kCiano, size: 18),
            label: const Text('Vedi la foto della schermata', style: TextStyle(color: kCiano)),
          ),
        const SizedBox(height: 4),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Text([
            if ('${x['telefono'] ?? ''}'.isNotEmpty) '${x['telefono']}' else if ('${x['sistema'] ?? ''}'.isNotEmpty) '${x['sistema']}',
            if ('${x['ios'] ?? ''}'.isNotEmpty) 'iOS ${x['ios']}',
            'v${x['versione']}',
            if ('${x['dove'] ?? ''}'.isNotEmpty) 'da ${x['dove']}',
            _quando(x['quando']?.toString() ?? ''),
          ].join(' · '), style: const TextStyle(color: kSmorto, fontSize: 11.5)),
        ),
        Wrap(alignment: WrapAlignment.end, spacing: 0, children: [
          if (stato == 'nuovo') _tasto('Segna letto', Icons.done_rounded, () => _aggiorna({'id': x['id'], 'stato': 'letto'})),
          if (stato == 'letto') _tasto('Da leggere', Icons.mark_email_unread_outlined, () => _aggiorna({'id': x['id'], 'stato': 'nuovo'})),
          if (stato != 'archiviato') _tasto('Archivia', Icons.archive_outlined, () => _aggiorna({'id': x['id'], 'stato': 'archiviato'})),
          if (stato == 'archiviato') _tasto('Ripristina', Icons.unarchive_outlined, () => _aggiorna({'id': x['id'], 'stato': 'letto'})),
          _tasto('Elimina', Icons.delete_outline_rounded, () => _elimina(x), colore: _rosso),
        ]),
      ]),
    );
  }

  /// Fondo della scheda: dopo quanti giorni i pareri letti vanno da soli in archivio (si salva sul server).
  Widget _archivioAutomatico(int giorni) => Container(
        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
        decoration: BoxDecoration(color: const Color(0x991B1738), borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0x59E1C287))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.auto_delete_outlined, color: kOroChiaro, size: 18),
            const SizedBox(width: 8),
            const Expanded(child: Text('Archivio automatico', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700))),
            DropdownButton<int>(
              value: _giorniScelta.contains(giorni) ? giorni : null,
              hint: Text('$giorni giorni', style: const TextStyle(color: kTesto)),
              dropdownColor: const Color(0xFF141832),
              underline: const SizedBox.shrink(),
              style: const TextStyle(color: kTesto, fontSize: 14),
              items: [for (final g in _giorniScelta) DropdownMenuItem(value: g, child: Text('$g giorni'))],
              onChanged: (g) {
                if (g != null) _aggiorna({'giorniArchivio': g});
              },
            ),
          ]),
          Text(
            'I pareri letti passano da soli in Archiviati dopo $giorni giorni. Quelli da leggere restano finché non li apri. '
            'Eliminare è sempre a mano (il server toglie da solo solo i pareri più vecchi di 24 mesi, come dice la privacy).',
            style: const TextStyle(color: kSmorto, fontSize: 12, height: 1.35),
          ),
        ]),
      );
}

class _Diagnostica extends StatefulWidget {
  final Gioco gioco;
  const _Diagnostica({required this.gioco});
  @override
  State<_Diagnostica> createState() => _DiagnosticaState();
}

class _DiagnosticaState extends State<_Diagnostica> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _problemi = [], _errori = [];
  List<List<dynamic>> _uso = [];

  /// Le voci vecchie raccolte dalla versione web portano nomi illeggibili (minifiedXx):
  /// si uniscono in una sola riga «Schermata web (nome illeggibile)», senza toccare i dati.
  List<List<dynamic>> _usoLeggibile() {
    final m = <String, num>{};
    for (final x in _uso) {
      final n = x[0].toString();
      final k = n.startsWith('minified') ? 'Schermate web vecchie' : n;
      m[k] = (m[k] ?? 0) + (x[1] as num);
    }
    return [for (final e in m.entries) [e.key, e.value]]..sort((a, b) => (b[1] as num).compareTo(a[1] as num));
  }
  Map<String, dynamic>? _imbuto;
  bool _carico = true;
  String? _erroreProblemi, _erroreRegistro, _erroreUso, _erroreImbuto;
  final _nome = TextEditingController(), _build = TextEditingController(), _note = TextEditingController();
  final _appStore = TextEditingController();

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  @override
  void dispose() {
    _nome.dispose();
    _build.dispose();
    _note.dispose();
    _appStore.dispose();
    super.dispose();
  }

  Future<void> _aggiorna() async {
    final a = widget.gioco.account;
    final ((p, ep), (e, ee), (u, eu), (im, ei)) =
        await (a.gestione('problemi'), a.gestione('errori'), a.gestione('uso'), a.gestione('imbuto')).wait;
    if (!mounted) return;
    setState(() {
      _carico = false;
      _erroreImbuto = ei;
      _imbuto = im;
      if (im != null) _appStore.text = im['appStore']?.toString() ?? '';
      _erroreProblemi = ep;
      _erroreRegistro = ee;
      _erroreUso = eu;
      _problemi = [for (final x in p?['problemi'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
      _errori = [for (final x in e?['errori'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
      _uso = [for (final x in u?['uso'] as List? ?? const []) List<dynamic>.from(x as List)];
    });
  }

  Future<void> _segna(Map<String, dynamic> x) async {
    await widget.gioco.account.gestione('problemi', {'id': x['id'], 'stato': x['stato'] == 'risolto' ? 'nuovo' : 'risolto'});
    await _aggiorna();
  }

  Future<bool> _chiedi(String titolo, String testo) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(titolo, style: serif(20)),
          content: Text(testo, style: const TextStyle(color: kTesto)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Elimina', style: TextStyle(color: kArancio))),
          ],
        ),
      ) ??
      false;

  Future<void> _eliminaSegnalazione(Map<String, dynamic> x) async {
    if (!await _chiedi('Eliminare la segnalazione?', 'Sparisce per sempre.')) return;
    await widget.gioco.account.gestione('problemi', {'id': x['id'], 'elimina': true});
    await _aggiorna();
  }

  Future<void> _eliminaRisolte() async {
    if (!await _chiedi('Eliminare le risolte?', 'Tutte le segnalazioni già segnate «Risolto» spariscono per sempre.')) return;
    await widget.gioco.account.gestione('problemi', {'eliminaRisolte': true});
    await _aggiorna();
  }

  Future<void> _eliminaErrore(Map<String, dynamic> x) async {
    if (!await _chiedi('Eliminare questo errore?', 'Sparisce dall\'elenco.')) return;
    await widget.gioco.account.gestione('errori', {'h': x['h']});
    await _aggiorna();
  }

  Future<void> _svuotaErrori() async {
    if (!await _chiedi('Svuotare tutti gli errori?', 'Tutti gli errori registrati spariscono per sempre.')) return;
    await widget.gioco.account.gestione('errori', {'tutti': true});
    await _aggiorna();
  }

  Future<void> _pubblicaVersione() async {
    final build = int.tryParse(_build.text.trim());
    if (_nome.text.trim().isEmpty || build == null) return;
    final (_, e) = await widget.gioco.account.gestione('versione', {'nome': _nome.text.trim(), 'build': build, 'note': _note.text.trim()});
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(e ?? 'Fatto: chi ha una versione più vecchia vede l\'avviso in Home.')));
  }

  Future<void> _salvaAppStore() async {
    final (j, e) = await widget.gioco.account.gestione('imbuto', {'appStore': _appStore.text.trim()});
    if (!mounted) return;
    if (j != null) setState(() => _imbuto = j);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(e ?? (_appStore.text.trim().isEmpty ? 'Tasto App Store nascosto dalla pagina sfida.' : 'Link App Store salvato.'))));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_carico) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    final nuovi = _problemi.where((x) => x['stato'] != 'risolto').length;
    final lista = _usoLeggibile();
    final massimo = lista.isEmpty ? 1 : (lista.first[1] as num).toInt();
    final imbuto = _imbuto == null ? null : NumeriImbuto.da(_imbuto!);
    final volte = _errori.fold<int>(0, (t, x) => t + ((x['n'] as num?)?.toInt() ?? 0));
    const vuoto = TextStyle(color: kSmorto);
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.fromLTRB(12, 8, 12, 28), children: [
        // in cima, come chiesto da Andrei (13/12/2026): cosa va bene e cosa no
        ColpoDOcchio(
          segnalazioniDaGuardare: _erroreProblemi == null ? nuovi : null,
          errori: _erroreRegistro == null ? _errori.length : null,
          erroriVolte: _erroreRegistro == null ? volte : null,
          imbuto: imbuto,
        ),
        RiquadroAdmin(
          titolo: 'Segnalazioni dei giocatori',
          nota: 'Problemi mandati dai giocatori con «Segnala un problema».',
          destra: _erroreProblemi == null ? _Contatore('$nuovi da guardare', attivo: nuovi > 0) : null,
          children: [
            if (_erroreProblemi != null) ErroreCaricamento(_erroreProblemi!, riprova: _aggiorna)
            else if (_problemi.isEmpty) const Text('Nessuna segnalazione.', style: vuoto),
            for (final x in _problemi)
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFF1B2340),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: x['stato'] == 'risolto' ? const Color(0xFF3F3578) : kArancio),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Expanded(
                        child: Text('@${x['nick']} · ${x['dove']} · ${x['versione']}',
                            style: const TextStyle(color: kOroChiaro, fontSize: 12.5, fontWeight: FontWeight.w700))),
                    TextButton(
                        onPressed: () => _segna(x),
                        child: Text(x['stato'] == 'risolto' ? 'Riapri' : 'Risolto', style: const TextStyle(color: kCiano))),
                    IconButton(
                        tooltip: 'Elimina',
                        visualDensity: VisualDensity.compact,
                        onPressed: () => _eliminaSegnalazione(x),
                        icon: const Icon(Icons.delete_outline, color: kArancio, size: 22)),
                  ]),
                  Text(x['testo'].toString(), style: const TextStyle(color: kTesto, height: 1.35)),
                  Text('${x['dispositivo']} · ${_quando(x['quando']?.toString() ?? '')}',
                      style: const TextStyle(color: kSmorto, fontSize: 11.5)),
                ]),
              ),
            if (_problemi.any((x) => x['stato'] == 'risolto'))
              Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                      onPressed: _eliminaRisolte,
                      icon: const Icon(Icons.delete_sweep_outlined, color: kArancio),
                      label: const Text('Elimina tutte le risolte', style: TextStyle(color: kArancio)))),
          ],
        ),
        RiquadroAdmin(
          titolo: 'Errori dell’app',
          nota: 'Errori registrati da soli sui telefoni dei giocatori. Tocca un errore per i dettagli tecnici.',
          destra: _erroreRegistro == null ? _Contatore('${_errori.length}', attivo: _errori.isNotEmpty) : null,
          children: [
            if (_erroreRegistro != null) ErroreCaricamento(_erroreRegistro!, riprova: _aggiorna)
            else if (_errori.isEmpty) const Text('Nessun errore registrato.', style: vuoto),
            for (final x in _errori)
              ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                title: Text(x['messaggio'].toString(), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 14)),
                subtitle: Text('${x['n']} volte · ultima ${_quando(x['ultimo']?.toString() ?? '')} · ${(x['versioni'] as List? ?? const []).join(', ')}',
                    style: const TextStyle(color: kSmorto, fontSize: 12)),
                children: [
                  SelectableText(x['stack'].toString(), style: const TextStyle(color: kSmorto, fontSize: 11, fontFamily: 'monospace')),
                  Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                          onPressed: () => _eliminaErrore(x),
                          icon: const Icon(Icons.delete_outline, color: kArancio),
                          label: const Text('Elimina', style: TextStyle(color: kArancio)))),
                ],
              ),
            if (_errori.isNotEmpty)
              Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                      onPressed: _svuotaErrori,
                      icon: const Icon(Icons.delete_sweep_outlined, color: kArancio),
                      label: const Text('Svuota tutti gli errori', style: TextStyle(color: kArancio)))),
          ],
        ),
        if (_erroreImbuto != null)
          RiquadroAdmin(titolo: 'Nuovi giocatori', children: [ErroreCaricamento(_erroreImbuto!, riprova: _aggiorna)])
        else if (_imbuto == null)
          const RiquadroAdmin(titolo: 'Nuovi giocatori', children: [Text('Ancora nessun dato.', style: vuoto)])
        else ...[
          PannelloNuoviGiocatori(dati: _imbuto!),
          PannelloLinkSfida(dati: _imbuto!, appStore: _appStore, onSalva: _salvaAppStore),
        ],
        RiquadroAdmin(
          titolo: 'Più usate negli ultimi 7 giorni',
          nota: 'Le schermate aperte più spesso dai giocatori, con quante volte.',
          children: [
            if (_erroreUso != null) ErroreCaricamento(_erroreUso!, riprova: _aggiorna)
            else if (_uso.isEmpty) const Text('Ancora nessun dato.', style: vuoto),
            for (final x in lista.take(20))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  SizedBox(width: 120, child: Text(x[0].toString(), overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto))),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(value: (x[1] as num) / massimo, minHeight: 8, color: kOro, backgroundColor: const Color(0x22FFFFFF)),
                    ),
                  ),
                  SizedBox(width: 44, child: Text('${x[1]}', textAlign: TextAlign.right, style: const TextStyle(color: kOroChiaro))),
                ]),
              ),
          ],
        ),
        _NotificheAdmin(gioco: widget.gioco),
        RiquadroAdmin(
          titolo: 'Annuncia una versione nuova',
          nota: 'Chi ha una build più vecchia vede in Home l’avviso con le note.',
          children: [
            Row(children: [
              Expanded(child: TextField(controller: _nome, style: const TextStyle(color: kTesto), decoration: const InputDecoration(hintText: 'Versione, es. 1.10.0'))),
              const SizedBox(width: 8),
              SizedBox(
                  width: 90,
                  child: TextField(
                      controller: _build,
                      keyboardType: TextInputType.number,
                      style: const TextStyle(color: kTesto),
                      decoration: const InputDecoration(hintText: 'Build'))),
            ]),
            TextField(controller: _note, style: const TextStyle(color: kTesto), decoration: const InputDecoration(hintText: 'Novità in una riga')),
            const SizedBox(height: 10),
            PulsanteOro('Pubblica l\'avviso', altezza: 44, dimensione: 15, onTap: _pubblicaVersione),
          ],
        ),
      ]),
    );
  }
}

/// Pastiglia col numero accanto al titolo di un riquadro (arancio se c'è qualcosa da guardare).
class _Contatore extends StatelessWidget {
  final String testo;
  final bool attivo;
  const _Contatore(this.testo, {required this.attivo});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        decoration: BoxDecoration(
          color: (attivo ? kArancio : kSmorto).withValues(alpha: .14),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: (attivo ? kArancio : kSmorto).withValues(alpha: .55)),
        ),
        child: Text(testo, style: TextStyle(color: attivo ? kArancio : kSmorto, fontSize: 12, fontWeight: FontWeight.w800)),
      );
}


/// Data e ora di produzione di un enigma, nell'ora del telefono (es. «30/11/2026 · 22:14»).
String _quando(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return iso.trim().isEmpty ? 'Data non disponibile' : iso.split('T').first;
  String due(int n) => n.toString().padLeft(2, '0');
  return '${due(d.day)}/${due(d.month)}/${d.year} · ${due(d.hour)}:${due(d.minute)}';
}

// ---------------------------------------------------------------- sottocategorie proposte da Surrexi (1/12/2026)
class _ProposteCategorie extends StatefulWidget {
  final Gioco gioco;
  const _ProposteCategorie({required this.gioco});
  @override
  State<_ProposteCategorie> createState() => _ProposteCategorieState();
}

class _ProposteCategorieState extends State<_ProposteCategorie> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _lista = [];
  String? _errore;
  bool _carica = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    final (j, e) = await widget.gioco.account.gestione('categorie-proposte');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) _lista = [for (final x in j['proposte'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    });
  }

  Future<void> _esito(Map<String, dynamic> p, bool ok) async {
    setState(() => _lista.remove(p));
    final (_, e) = await widget.gioco.account.gestione('categorie-esito', {'categoria': p['categoria'], 'sottocategoria': p['sottocategoria'], 'ok': ok});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(e ?? (ok ? 'Sottocategoria «${p['sottocategoria']}» aggiunta: Surrexi ora può usarla.' : 'Proposta rifiutata.')),
      backgroundColor: e == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
    if (e != null) {
      _aggiorna();
    } else if (ok) {
      widget.gioco.aggiornaCategorie();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_carica) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    return RefreshIndicator(
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Sottocategorie nuove proposte da Surrexi quando un enigma non sta in nessuna di quelle che ci sono. '
            'Se le approvi, compaiono nel gioco e lei può usarle.',
            style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 12),
        if (_errore != null) Text(_errore!, style: const TextStyle(color: Color(0xFFFF8A8A))),
        if (_lista.isEmpty && _errore == null)
          const Padding(padding: EdgeInsets.only(top: 30), child: Center(child: Text('Nessuna proposta da vedere.', style: TextStyle(color: kSmorto)))),
        for (final p in _lista)
          Pannello(
            margin: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${p['categoria']} › ${p['sottocategoria']}', style: serif(17)),
              if ((p['parole'] as List? ?? const []).isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('Per: ${(p['parole'] as List).join(', ')}', style: const TextStyle(color: kCiano, fontSize: 13)),
                ),
              if ((p['perche'] ?? '').toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text('«${p['perche']}»', style: const TextStyle(color: kTesto, fontSize: 13.5, fontStyle: FontStyle.italic)),
                ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: OutlinedButton(onPressed: () => _esito(p, false), child: Text(tr('Rifiuta'), style: TextStyle(color: kSmorto)))),
                const SizedBox(width: 10),
                Expanded(child: FilledButton(style: FilledButton.styleFrom(backgroundColor: kOro), onPressed: () => _esito(p, true), child: const Text('Approva', style: TextStyle(color: Color(0xFF141832))))),
              ]),
            ]),
          ),
      ]),
    );
  }
}

// ---------------------------------------------------------------- parole sconosciute (refusi, dicembre 2026)

/// Parole che tanti giocatori hanno scritto e che il gioco non conosce: farle valere come una parola conosciuta, o ignorarle.
class _ParoleSconosciute extends StatefulWidget {
  final Gioco gioco;
  const _ParoleSconosciute({required this.gioco});
  @override
  State<_ParoleSconosciute> createState() => _ParoleSconosciuteState();
}

class _ParoleSconosciuteState extends State<_ParoleSconosciute> with AutomaticKeepAliveClientMixin {
  List<Map<String, dynamic>> _lista = [];
  int _sotto = 0;
  String? _errore;
  bool _carica = true;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    final (j, e) = await widget.gioco.account.gestione('parole-sconosciute');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      _lista = [for (final x in j?['parole'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
      _sotto = (j?['sotto'] as num? ?? 0).toInt();
    });
  }

  Future<void> _equivale(Map<String, dynamic> p) async {
    final c = TextEditingController(text: widget.gioco.sasd.correzioneSicura(p['parola'].toString()) ?? '');
    final a = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('«${p['parola']}» vale come…', style: serif(20)),
        content: TextField(controller: c, autofocus: true, style: const TextStyle(color: kTesto),
            decoration: const InputDecoration(hintText: 'una parola che il gioco conosce (es. cocomero)')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(d, c.text.trim()), child: const Text('Approva', style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (a == null || a.isEmpty || !mounted) return;
    if (!widget.gioco.sasd.conosce(a)) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Il gioco non conosce «$a»: scegline un\'altra.')));
      return;
    }
    await _decidi(p, {'azione': 'equivale', 'a': a}, '«${p['parola']}» ora vale come «$a».');
  }

  Future<void> _decidi(Map<String, dynamic> p, Map<String, dynamic> corpo, String ok) async {
    final (_, err) = await widget.gioco.account.gestione('parola-esito', {'parola': p['parola'], ...corpo});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err ?? ok)));
    if (err == null) setState(() => _lista.remove(p));
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    if (_carica) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    if (_errore != null) return _Messaggio(icona: Icons.wifi_off_rounded, testo: _errore!, onRiprova: _aggiorna);
    return RefreshIndicator(
      color: kOro,
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.all(14), children: [
        Text('Parole che il gioco non conosce, scritte da almeno 3 giocatori diversi${_sotto > 0 ? ' · altre $_sotto sotto la soglia' : ''}.',
            style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 8),
        if (_lista.isEmpty) const Padding(padding: EdgeInsets.all(20), child: Text('Nessuna parola da decidere.', style: TextStyle(color: kTesto))),
        for (final p in _lista)
          Card(
            color: const Color(0xFF141832),
            child: ListTile(
              title: Text('«${p['parola']}»', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w800)),
              subtitle: Text('${p['giocatori']} giocatori · ${p['volte']} volte', style: const TextStyle(color: kSmorto)),
              trailing: Wrap(spacing: 4, children: [
                IconButton(tooltip: 'Ignora', icon: const Icon(Icons.block, color: Color(0xFFFF5C7A)),
                    onPressed: () => _decidi(p, {'azione': 'ignora'}, 'Ignorata.')),
                IconButton(tooltip: 'Vale come…', icon: const Icon(Icons.check_rounded, color: Color(0xFF66E9AE)), onPressed: () => _equivale(p)),
              ]),
            ),
          ),
      ]),
    );
  }
}


// ---------------------------------------------------------------- regalare l'accesso a Surrexi (dicembre 2026)

/// L'admin regala il pass Surrexi della stagione, messaggi o giorni senza limiti a un giocatore (non servono monete).
class _RegaloAethra extends StatefulWidget {
  final Gioco gioco;
  const _RegaloAethra({required this.gioco});
  @override
  State<_RegaloAethra> createState() => _RegaloAethraState();
}

class _RegaloAethraState extends State<_RegaloAethra> {
  final _nick = TextEditingController(), _crediti = TextEditingController(text: '20'), _giorni = TextEditingController(text: '0');
  bool _pass = true, _occupato = false;
  bool _fuori = false;
  final _msgFuori = TextEditingController();

  @override
  void initState() {
    super.initState();
    _statoServizio();
  }

  Future<void> _statoServizio() async {
    final (j, _) = await widget.gioco.account.gestione('aethra-servizio-stato');
    final sv = j?['servizio'];
    if (!mounted || sv is! Map) return;
    setState(() {
      _fuori = sv['fuori'] == true;
      if (_fuori && (sv['messaggio'] ?? '').toString().isNotEmpty) _msgFuori.text = sv['messaggio'].toString();
    });
  }

  Future<void> _cambiaServizio(bool fuori) async {
    setState(() => _occupato = true);
    final (j, e) = await widget.gioco.account.gestione('aethra-servizio', {'fuori': fuori, 'messaggio': _msgFuori.text.trim()});
    if (!mounted) return;
    setState(() {
      _occupato = false;
      if (e == null && j != null) _fuori = fuori;
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? (fuori ? 'Surrexi è fuori servizio per i giocatori.' : 'Surrexi è di nuovo in servizio.'))));
  }

  @override
  void dispose() {
    _msgFuori.dispose();
    _nick.dispose();
    _crediti.dispose();
    _giorni.dispose();
    super.dispose();
  }

  Future<void> _manda() async {
    final nick = _nick.text.trim().replaceAll('@', '');
    if (nick.isEmpty) return;
    setState(() => _occupato = true);
    final (_, e) = await widget.gioco.account.gestione('aethra-regala', {
      'nick': nick, 'pass': _pass, 'crediti': int.tryParse(_crediti.text.trim()) ?? 0, 'giorni': int.tryParse(_giorni.text.trim()) ?? 0,
    });
    if (!mounted) return;
    setState(() => _occupato = false);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? 'Regalo inviato a @$nick: lo trova nella Posta.')));
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
        PannelloCervello(gioco: widget.gioco),
        const SizedBox(height: 16),
        PannelloServiziSurrexi(gioco: widget.gioco),
        const SizedBox(height: 16),
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_fuori ? 'Surrexi è FUORI SERVIZIO' : 'Surrexi è in servizio', style: serif(20, color: _fuori ? const Color(0xFFFF8A8A) : kOroChiaro)),
          const SizedBox(height: 6),
          const Text('Fuori servizio: i giocatori non possono parlarle e non perdono messaggi né crediti. Tu continui a usare Surrexi come sempre.',
              style: TextStyle(color: kSmorto, fontSize: 12.5)),
          TextField(controller: _msgFuori, style: const TextStyle(color: kTesto), maxLength: 200,
              decoration: const InputDecoration(labelText: 'Messaggio per i giocatori (facoltativo)')),
          FilledButton(onPressed: _occupato ? null : () => _cambiaServizio(!_fuori),
              child: Text(_fuori ? 'Rimetti in servizio' : 'Metti fuori servizio')),
        ])),
        const SizedBox(height: 16),
        Text('Regala l\'accesso a Surrexi', style: serif(21)),
        const SizedBox(height: 6),
        const Text('Il pass vale per la stagione in corso. I messaggi restano anche nelle stagioni dopo; i giorni sono senza limiti di messaggi.',
            style: TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 10),
        TextField(controller: _nick, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Nickname del giocatore')),
        SwitchListTile(value: _pass, onChanged: (v) => setState(() => _pass = v), title: const Text('Pass Surrexi di questa stagione', style: TextStyle(color: kTesto))),
        TextField(controller: _crediti, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Messaggi')),
        TextField(controller: _giorni, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Giorni senza limiti')),
        const SizedBox(height: 14),
        FilledButton(onPressed: _occupato ? null : _manda, child: const Text('Regala')),
      ]);
}


/// Crea un'espansione con nome, descrizione, tema e taglia (es. «Miti e religioni», «Dei moderni e dei antichi»).
/// Restituisce l'ID della nuova espansione, o null.
Future<String?> nuovaEspansione(BuildContext context, Gioco gioco) async {
  final titolo = TextEditingController(), descrizione = TextEditingController(), tema = TextEditingController();
  var taglia = 'piccolo';
  final ok = await showDialog<bool>(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, aggiorna) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('Nuova espansione', style: serif(20)),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titolo, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Nome (es. Dei moderni e dei antichi)')),
            TextField(controller: descrizione, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Descrizione per lo Shop')),
            TextField(controller: tema, style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Tema per Surrexi (cosa deve contenere)')),
            const SizedBox(height: 10),
            Wrap(spacing: 6, children: [
              for (final (v, t) in const [('piccolo', 'Piccola · 5'), ('medio', 'Media · 10'), ('grande', 'Grande · 20')])
                ChoiceChip(label: Text(t, style: const TextStyle(fontFamily: 'AffinitySans')), selected: taglia == v, onSelected: (_) => aggiorna(() => taglia = v)),
            ]),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Crea'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    ),
  );
  if (ok != true || !context.mounted) return null;
  final (j, e) = await gioco.account.gestione('espansione-crea', {
    'titolo': titolo.text.trim(), 'descrizione': descrizione.text.trim(), 'tema': tema.text.trim(), 'taglia': taglia,
  });
  if (!context.mounted) return null;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? 'Espansione «${titolo.text.trim()}» creata.')));
  return j?['id']?.toString();
}


// ---------------------------------------------------------------- casi del Detective (2/12/2026)

/// I gialli preparati da Surrexi sul pod: arrivano ai giocatori solo dopo l'approvazione.
/// «Segnala» li rimanda a Surrexi con il motivo; lei li riscrive e tornano qui.
class _CasiAdmin extends StatefulWidget {
  final Gioco gioco;
  const _CasiAdmin({required this.gioco});
  @override
  State<_CasiAdmin> createState() => _CasiAdminState();
}

class _CasiAdminState extends State<_CasiAdmin> with AutomaticKeepAliveClientMixin {
  static const _filtri = {'nuovi': 'Da approvare', 'revisione': 'Da Surrexi', 'tenuti': 'Approvati', 'scartati': 'Scartati'};
  static const _chiaviConta = {'nuovi': 'nuovo', 'revisione': 'revisione', 'tenuti': 'ok', 'scartati': 'no'};
  static const _motivi = [
    'Il colpevole non si deduce dagli indizi',
    'Una pista falsa in realtà porta al colpevole',
    'Un indizio vero è troppo ovvio',
    'La storia non è coerente',
    'Italiano non corretto',
  ];
  String _filtro = 'nuovi';
  List<Map<String, dynamic>> _casi = [];
  /// Lingua mostrata per ogni caso nella sua scheda (id → it/en/es/pt/fr/de).
  final Map<String, String> _linguaCaso = {};
  Map<String, dynamic> _conta = {};
  String? _errore;
  bool _carica = true;
  bool? _produzioneFerma; // null finché il server non risponde
  Map? _macchinaCasi;
  bool _produzioneOccupato = false;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    final (j, e) = await widget.gioco.account.gestione('casi?filtro=$_filtro');
    if (!mounted) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) {
        _casi = [for (final x in j['casi'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
        _conta = Map<String, dynamic>.from(j['conta'] as Map? ?? const {});
        final p = j['produzione'];
        if (p is Map) {
          _produzioneFerma = p['pausa'] == true;
          _macchinaCasi = p['macchina'] is Map ? p['macchina'] as Map : null;
        }
      }
    });
  }

  Future<void> _cambiaProduzione(bool ferma) async {
    setState(() => _produzioneOccupato = true);
    final (j, e) = await widget.gioco.account.gestione('casi-produzione', {'pausa': ferma});
    if (!mounted) return;
    setState(() {
      _produzioneOccupato = false;
      if (e == null && j != null) _produzioneFerma = j['pausa'] == true;
    });
    if (e == null) Future.delayed(const Duration(seconds: 40), () { if (mounted) _aggiorna(); });
    _avviso(e ?? (ferma ? 'Pausa: Mira finisce il caso in corso e poi si ferma (entro un minuto lo vedi qui).'
        : 'Ripresa: Mira riparte con il caso successivo.'), errore: e != null);
  }

  Widget _interruttore() {
    final ferma = _produzioneFerma == true;
    final giallo = const Color(0xFFFFC46B), verde = const Color(0xFF66E9AE);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF141832),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ferma ? giallo : const Color(0xFF4E4392)),
      ),
      child: Row(children: [
        Icon(ferma ? Icons.pause_circle_outline_rounded : Icons.play_circle_outline_rounded, color: ferma ? giallo : verde, size: 20),
        const SizedBox(width: 8),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
              _produzioneFerma == null ? 'Produzione dei casi…' : (ferma ? 'Produzione di casi in pausa' : 'Produzione di casi attiva'),
              style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
            ),
            if (_produzioneFerma != null) Text(rigaMacchina(_macchinaCasi), style: const TextStyle(color: kSmorto, fontSize: 12)),
          ]),
        ),
        if (_produzioneOccupato)
          const SizedBox(width: 18, height: 18, child: AttesaCeleste(lato: 18, colore: kOroChiaro))
        else if (_produzioneFerma != null)
          OutlinedButton(
            onPressed: () => _cambiaProduzione(!ferma),
            style: OutlinedButton.styleFrom(foregroundColor: ferma ? verde : giallo, side: BorderSide(color: ferma ? verde : giallo)),
            child: Text(ferma ? 'Riprendi' : 'Pausa'),
          ),
      ]),
    );
  }

  void _avviso(String testo, {bool errore = false}) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(testo),
        backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF141832),
      ));

  Future<void> _stato(Map<String, dynamic> c, String stato) async {
    setState(() => _casi.remove(c));
    final (_, e) = await widget.gioco.account.gestione('caso', {'id': c['id'], 'stato': stato});
    if (!mounted) return;
    _avviso(e ?? (stato == 'ok' ? '«${c['titolo']}» approvato: ora arriva ai giocatori.' : '«${c['titolo']}» scartato.'), errore: e != null);
    _aggiorna();
  }

  Future<void> _segnala(Map<String, dynamic> c) async {
    final capitoli = (c['capitoli'] as List? ?? const []).length;
    final posti = ['Tutto il caso', for (var i = 1; i <= capitoli; i++) 'Capitolo $i', 'Colpevole e movente', 'Grande indizio finale'];
    var dove = posti.first;
    String? scelto;
    final altro = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, aggiorna) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text('Cosa non va?', style: serif(19)),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              DropdownButton<String>(
                value: dove,
                isExpanded: true,
                dropdownColor: const Color(0xFF141832),
                style: const TextStyle(color: kTesto),
                items: [for (final p in posti) DropdownMenuItem(value: p, child: Text(p))],
                onChanged: (v) => aggiorna(() => dove = v ?? dove),
              ),
              const SizedBox(height: 6),
              Wrap(spacing: 6, runSpacing: 6, children: [
                for (final m in _motivi)
                  ChoiceChip(
                    label: Text(m, style: TextStyle(color: scelto == m ? kInchiostro : kTesto, fontSize: 12.5)),
                    selected: scelto == m,
                    selectedColor: kOroChiaro,
                    backgroundColor: const Color(0xFF141832),
                    onSelected: (_) => aggiorna(() => scelto = scelto == m ? null : m),
                  ),
              ]),
              const SizedBox(height: 8),
              TextField(
                controller: altro,
                maxLines: 3,
                style: const TextStyle(color: kTesto),
                decoration: const InputDecoration(hintText: 'Spiega a Surrexi cosa correggere (facoltativo)', hintStyle: TextStyle(color: kSmorto)),
              ),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: kOro),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Rimanda a Surrexi', style: TextStyle(color: Color(0xFF141832))),
            ),
          ],
        ),
      ),
    );
    final motivo = [if (scelto != null) scelto!, if (altro.text.trim().isNotEmpty) altro.text.trim()].join('. ');
    altro.dispose();
    if (ok != true || !mounted) return;
    if (motivo.length < 3) {
      _avviso('Scegli o scrivi cosa non va.', errore: true);
      return;
    }
    setState(() => _casi.remove(c));
    final (_, e) = await widget.gioco.account.gestione('caso-segnala', {'id': c['id'], 'dove': dove, 'motivo': motivo});
    if (!mounted) return;
    _avviso(e ?? 'Rimandato a Surrexi: lo riscrive e torna qui.', errore: e != null);
    _aggiorna();
  }

  Widget _carta(Map<String, dynamic> originale) {
    // casi in più lingue (9/12/2026): la scheda si legge in ogni lingua che il caso ha
    final lingue = originale['lingue'] is Map ? Map<String, dynamic>.from(originale['lingue'] as Map) : <String, dynamic>{};
    final lingua = _linguaCaso['${originale['id']}'] ?? 'it';
    final c = lingua != 'it' && lingue[lingua] is Map ? {...originale, ...Map<String, dynamic>.from(lingue[lingua] as Map)} : originale;
    final saga = c['saga'] is Map ? Map<String, dynamic>.from(c['saga'] as Map) : null;
    final sospettati = [for (final x in c['sospettati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final capitoli = [for (final x in c['capitoli'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final verifica = c['verifica'] is Map ? Map<String, dynamic>.from(c['verifica'] as Map) : null;
    final segnalati = [for (final x in c['segnalati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    const piccolo = TextStyle(color: kSmorto, fontSize: 12.5);
    const corpo = TextStyle(color: kTesto, fontSize: 14, height: 1.4);
    Widget etichetta(String t, Color col) => Container(
          margin: const EdgeInsets.only(right: 6, top: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: col.withValues(alpha: .15), borderRadius: BorderRadius.circular(8), border: Border.all(color: col.withValues(alpha: .6))),
          child: Text(t, style: TextStyle(color: col, fontSize: 11.5, fontWeight: FontWeight.w700)),
        );
    return Pannello(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: ExpansionTile(
        key: PageStorageKey(originale['id']),
        title: Text('${c['titolo']}', style: serif(17)),
        subtitle: Wrap(children: [
          if ((c['tema'] ?? '').toString().isNotEmpty) etichetta('${c['tema']}', kCiano),
          if (verifica != null)
            etichetta(verifica['giusta'] == true ? 'Surrexi l\'ha risolto' : 'Non risolto da Surrexi',
                verifica['giusta'] == true ? const Color(0xFF8EE6B0) : const Color(0xFFFF9B9B)),
          if (c['tornato'] == true) etichetta('Riscritto ×${c['rivisto'] ?? 1}', const Color(0xFFBBA6FF)),
          if (saga != null) etichetta('${saga['titolo'] ?? 'Saga'} · episodio ${saga['episodio']}/${saga['totale']}', kOroChiaro),
          if (lingue.isNotEmpty) etichetta('${lingue.length + 1} lingue', const Color(0xFF8EE6B0)),
        ]),
        childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (lingue.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: [
                for (final l in ['it', ...['en', 'es', 'pt', 'fr', 'de'].where(lingue.containsKey)])
                  ChoiceChip(
                    label: Text(l.toUpperCase(), style: TextStyle(color: lingua == l ? kInchiostro : kTesto, fontSize: 12)),
                    selected: lingua == l,
                    selectedColor: kOroChiaro,
                    backgroundColor: const Color(0xFF141832),
                    onSelected: (_) => setState(() => _linguaCaso['${originale['id']}'] = l),
                  ),
              ]),
            ),
          Text('${c['intro']}', style: corpo.copyWith(fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
          Text(tr('Sospettati'), style: serif(15, color: kOroTitolo)),
          for (final x in sospettati)
            Text('${x['nome'] == c['colpevole'] ? '★ ' : '• '}${x['nome']}${(x['ruolo'] ?? '').toString().isEmpty ? '' : ' — ${x['ruolo']}'}${x['nome'] == c['colpevole'] ? '  (colpevole)' : ''}',
                style: corpo.copyWith(color: x['nome'] == c['colpevole'] ? kOroChiaro : kTesto, fontWeight: x['nome'] == c['colpevole'] ? FontWeight.w700 : null)),
          const SizedBox(height: 6),
          if (c['tipo'] == 'mistero') ...[
            Text('Domanda finale · ${c['domanda'] ?? ''}', style: serif(15, color: kOroTitolo)),
            for (final x in c['spiegazioni'] as List? ?? const [])
              Text('${x['vera'] == true ? '★ ' : '• '}${x['testo']}${x['vera'] == true ? '  (giusta)' : ''}',
                  style: corpo.copyWith(color: x['vera'] == true ? kOroChiaro : kTesto, fontWeight: x['vera'] == true ? FontWeight.w700 : null)),
          ] else
            Text('Movente: ${c['movente']}', style: corpo),
          if ((c['moventiFalsi'] as List? ?? const []).isNotEmpty) Text('Moventi falsi: ${(c['moventiFalsi'] as List).join(' · ')}', style: piccolo),
          for (final (i, cap) in capitoli.indexed) ...[
            const SizedBox(height: 10),
            Text('Capitolo ${i + 1}${cap['parola'] == null ? '' : ' · parola: ${cap['parola']}'}', style: serif(15, color: kOroTitolo)),
            Text('${cap['testo']}', style: corpo),
            if ((cap['aiuto'] ?? '').toString().isNotEmpty) Text('Aiuto: ${cap['aiuto']}', style: piccolo),
            for (final ind in cap['indizi'] as List? ?? const [])
              Padding(
                padding: const EdgeInsets.only(top: 3),
                child: Text.rich(TextSpan(style: corpo, children: [
                  TextSpan(text: ind['vero'] == true ? 'VERO  ' : 'FALSO  ', style: TextStyle(color: ind['vero'] == true ? const Color(0xFF8EE6B0) : const Color(0xFFFF9B9B), fontWeight: FontWeight.w800, fontSize: 11.5)),
                  TextSpan(text: '${ind['testo']}'),
                ])),
              ),
          ],
          const SizedBox(height: 10),
          Text('Grande indizio', style: serif(15, color: kOroTitolo)),
          Text('${c['finale']}', style: corpo),
          if ((saga?['epilogo'] ?? c['epilogo'] ?? '').toString().isNotEmpty) ...[
            const SizedBox(height: 10),
            Text('Epilogo (dopo l\'accusa)', style: serif(15, color: kOroTitolo)),
            Text('${saga?['epilogo'] ?? c['epilogo']}', style: corpo),
          ],
          if (verifica != null && verifica['giusta'] != true)
            Padding(padding: const EdgeInsets.only(top: 6), child: Text('Dagli indizi veri Surrexi aveva capito: ${verifica['risposta']}', style: piccolo)),
          if (segnalati.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final x in segnalati) Text('Segnalato · ${x['dove']}: ${x['motivo']}', style: piccolo.copyWith(color: const Color(0xFFFF9B9B))),
          ],
          for (final x in (c['storia'] as List? ?? const []).take(3))
            for (final m in (x['motivi'] as List? ?? const []))
              Text('Corretto dopo: ${m['dove']} — ${m['motivo']}', style: piccolo.copyWith(color: const Color(0xFFBBA6FF))),
          const SizedBox(height: 12),
          if (_filtro != 'revisione')
            Row(children: [
              if (_filtro != 'scartati') Expanded(child: OutlinedButton(onPressed: () => _stato(originale, 'no'), child: Text(tr('Scarta'), style: TextStyle(color: kSmorto)))),
              const SizedBox(width: 8),
              Expanded(child: OutlinedButton(onPressed: () => _segnala(originale), child: Text(tr('Segnala'), style: TextStyle(color: Color(0xFFFF9B9B))))),
              if (_filtro != 'tenuti') ...[
                const SizedBox(width: 8),
                Expanded(
                    child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: kOro),
                        onPressed: () => _stato(originale, 'ok'),
                        child: const Text('Approva', style: TextStyle(color: Color(0xFF141832))))),
              ],
            ])
          else
            const Text('Surrexi lo sta riscrivendo: quando ha finito torna in «Da approvare».', style: piccolo),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return RefreshIndicator(
      onRefresh: _aggiorna,
      child: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Gialli scritti da Surrexi per il Detective. Prima di arrivare qui li ha già risolti lei stessa '
            'conoscendo solo sospettati e indizi veri. Arrivano ai giocatori solo quelli che approvi.',
            style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 10),
        Align(alignment: Alignment.centerLeft, child: TastoImportaJson(gioco: widget.gioco, tipo: 'casi', onFatto: _aggiorna)),
        _interruttore(),
        Align(
          alignment: Alignment.centerLeft,
          child: OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataCopertineCasi(gioco: widget.gioco))),
            icon: const Icon(Icons.photo_library_outlined, color: kOro, size: 18),
            label: const Text('Copertine dei casi', style: TextStyle(color: kOroChiaro)),
            style: OutlinedButton.styleFrom(side: const BorderSide(color: kBordoOro)),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final f in _filtri.entries)
            ChoiceChip(
              label: Text('${f.value} ${_conta[_chiaviConta[f.key]] ?? ''}', style: TextStyle(color: _filtro == f.key ? kInchiostro : kTesto)),
              selected: _filtro == f.key,
              selectedColor: kOroChiaro,
              backgroundColor: const Color(0xFF141832),
              onSelected: (_) {
                setState(() => _filtro = f.key);
                _aggiorna();
              },
            ),
        ]),
        const SizedBox(height: 12),
        if (_carica)
          const Padding(padding: EdgeInsets.only(top: 30), child: Center(child: AttesaCeleste(lato: 36, colore: kOro)))
        else ...[
          if (_errore != null) Text(_errore!, style: const TextStyle(color: Color(0xFFFF8A8A))),
          if (_casi.isEmpty && _errore == null)
            const Padding(padding: EdgeInsets.only(top: 30), child: Center(child: Text('Nessun caso qui.', style: TextStyle(color: kSmorto)))),
          for (final c in _casi) _carta(c),
        ],
      ]),
    );
  }
}

/// Dove compare l'enigma: «🌍 Internazionale» se c'è in tutte e 6 le lingue, «4 lingue su 6» con le bandiere e quelle
/// che mancano se ne ha meno (nel gioco esce solo in quelle), «Solo tedesco» se l'ha limitato l'admin. Con un tocco si cambia.
class EtichettaPortata extends StatelessWidget {
  final Map<String, dynamic> e;
  final VoidCallback? onTap;
  const EtichettaPortata({super.key, required this.e, this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = e['portata'] as String?;
    final inter = p == null || p == 'internazionale';
    final presenti = lingueEnigma(e), mancano = [for (final l in _bandiere.keys) if (!presenti.contains(l)) l];
    // il catalogo dell'app arriva qui senza traduzioni: si contano solo quando ci sono
    final parziale = inter && mancano.isNotEmpty && (e['lingue'] is Map || e['semaforo'] is Map);
    final nome = parziale
        ? '${presenti.length == 1 ? 'Solo in ${Enigma.nomiLingue[presenti.first]}' : '${presenti.length} lingue su 6'} ${presenti.map((l) => _bandiere[l]).join(' ')}'
        : inter ? '🌍 Internazionale' : 'Solo ${Enigma.nomiLingue[p] ?? p}';
    final scartate = e['lingueScartate'] is Map ? e['lingueScartate'] as Map : const {};
    final motivo = parziale
        ? 'nel gioco compare solo ${presenti.length == 1 ? 'in questa' : 'in queste'}. Mancano: ${mancano.map((l) => Enigma.nomiLingue[l]).join(', ')}'
        : (e['motivoPortata'] as String?) ?? (p == null ? 'non ancora controllato: per ora vale come internazionale' : '');
    final colore = parziale ? kCiano : inter ? const Color(0xFF7BE0A0) : const Color(0xFFFFC46B);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10), color: colore.withValues(alpha: .12), border: Border.all(color: colore.withValues(alpha: .5))),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: Text.rich(
                  TextSpan(children: [
                    TextSpan(text: nome, style: TextStyle(color: colore, fontWeight: FontWeight.w800)),
                    if (motivo.isNotEmpty) TextSpan(text: ' · $motivo', style: const TextStyle(color: kSmorto)),
                    if (parziale)
                      for (final l in mancano)
                        if (scartate[l] != null)
                          TextSpan(text: '\n${_bandiere[l]} ${_breve(scartate[l].toString())}', style: const TextStyle(color: kSmorto)),
                  ]),
                  style: const TextStyle(fontSize: 12.5)),
            ),
            if (onTap != null) ...[const SizedBox(width: 6), Icon(Icons.edit_outlined, size: 14, color: colore)],
          ]),
        ),
      ),
    );
  }
}

String _breve(String s) => s.length <= 110 ? s : '${s.substring(0, 108).trimRight()}…';

/// Sceglie un'altra etichetta per l'enigma e la manda al server.
Future<void> cambiaPortata(BuildContext context, Gioco g, Map<String, dynamic> e, VoidCallback aggiorna) async {
  final attuale = (e['portata'] as String?) ?? 'internazionale';
  final scelta = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: const Color(0xFF18152D),
    builder: (c) => SafeArea(
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 6),
            child: Text('Dove vale questo enigma?', style: TextStyle(color: kOroChiaro, fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('Ogni enigma compare solo nelle lingue che ha. Online si gioca se c\'è nelle lingue di tutti i giocatori; il Daily usa solo quelli in 6 lingue.', style: TextStyle(color: kSmorto, fontSize: 13)),
          ),
          for (final x in ['internazionale', ...Enigma.nomiLingue.keys])
            ListTile(
              leading: Icon(x == attuale ? Icons.radio_button_checked : Icons.radio_button_off, color: kOroChiaro),
              title: Text(x == 'internazionale' ? '🌍 In tutte le lingue che ha' : 'Solo ${Enigma.nomiLingue[x]}', style: const TextStyle(color: kTesto)),
              onTap: () => Navigator.pop(c, x),
            ),
        ]),
      ),
    ),
  );
  if (scelta == null || scelta == attuale) return;
  final (j, err) = await g.account.gestione('portata', {'id': e['id'], 'portata': scelta});
  if (!context.mounted) return;
  if (err != null) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err)));
    return;
  }
  e['portata'] = scelta;
  e['motivoPortata'] = (j?['motivo'] as String?) ?? "cambiata dall'admin";
  aggiorna();
}


// ---------------------------------------------------------------- sicurezza (dicembre 2026)

/// Pallino rosso con un numero, come le notifiche delle app.
class Numerino extends StatelessWidget {
  final String testo;
  const Numerino(this.testo, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        constraints: const BoxConstraints(minWidth: 22),
        decoration: BoxDecoration(color: const Color(0xFFE5484D), borderRadius: BorderRadius.circular(11)),
        child: Text(testo, textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w800)),
      );
}

/// «oggi alle 03:02», «ieri alle 21:40», «il 4/12 alle 10:15», nell'ora del telefono.
String quandoAdmin(DateTime t, {DateTime? adesso}) {
  final l = t.toLocal(), ora = (adesso ?? DateTime.now()).toLocal();
  final hh = '${l.hour.toString().padLeft(2, '0')}:${l.minute.toString().padLeft(2, '0')}';
  final giorno = DateTime(l.year, l.month, l.day), oggi = DateTime(ora.year, ora.month, ora.day);
  final diff = oggi.difference(giorno).inDays;
  if (diff == 0) {
    final min = ora.difference(l).inMinutes;
    if (min >= 0 && min < 1) return 'adesso';
    if (min >= 0 && min < 60) return '$min min fa';
    return 'oggi alle $hh';
  }
  if (diff == 1) return 'ieri alle $hh';
  return 'il ${l.day}/${l.month} alle $hh';
}

/// Backup: dove stanno, quando è stato fatto l'ultimo, e un tasto per farne uno subito.
class _BackupPagina extends StatelessWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? prova;
  const _BackupPagina({required this.gioco, this.prova});
  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
        Material(
          color: const Color(0xF0171B38),
          borderRadius: BorderRadius.circular(14),
          child: const Padding(
            padding: EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Dove stanno', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w800)),
              SizedBox(height: 6),
              Text('In un archivio separato sul server del gioco (Cloudflare). Ogni notte alle 3 si salva una copia di tutti i giocatori '
                  'e di tutti gli enigmi; si tengono le ultime 7. Puoi anche farne una adesso, per esempio prima di un cambiamento grosso.',
                  style: TextStyle(color: kSmorto, height: 1.4)),
              SizedBox(height: 8),
              Text('«Ripristina» rimette i dati com’erano in quella copia: per un solo giocatore oppure per tutto il gioco.',
                  style: TextStyle(color: kSmorto, height: 1.4, fontSize: 12.5)),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        _Backup(gioco: gioco, aperto: true, prova: prova),
      ]);
}

/// Stato vero delle produzioni di Mira sulle macchine (A100, A6000…), mandato dai guardiani ogni 30 secondi
/// (strumenti/mira/guardiano_produzione.py) e unito dal server. Con più macchine il dettaglio ha già i nomi
/// («A100: … · A6000: …»), quindi qui niente nome fisso davanti. Senza segnali recenti le macchine sono spente.
String rigaMacchina(Map? m) {
  final quando = DateTime.tryParse(m?['quando']?.toString() ?? '');
  if (m == null || quando == null) return 'Nessun segnale dalle macchine (spente o guardiano non avviato)';
  final min = DateTime.now().difference(quando).inMinutes;
  if (min > 3) return 'Nessun segnale dalle macchine da $min minuti (spente?)';
  final stato = switch (m['stato']?.toString()) {
    'lavora' => 'Mira sta lavorando',
    'si ferma' => 'Mira finisce il lavoro in corso, poi si ferma',
    'in pausa' => 'Mira è ferma in pausa',
    _ => 'nessun lavoro in corso',
  };
  final d = m['dettaglio']?.toString() ?? '';
  return '$stato${d.isEmpty ? '' : ' · $d'}';
}
