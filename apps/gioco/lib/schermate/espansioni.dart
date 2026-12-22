import 'dart:math' as math;
import '../widget/pc_largo.dart';
import '../widget/stato_vuoto.dart';
import '../widget/movimento.dart' show movimentoRidotto, SuperficieTattile;
import 'avventura.dart' show SchermataAvventura;
import 'detective.dart';
import 'benvenuto.dart' show InvitoAccount, rottaBenvenuto;
import '../servizi/segnalibro_storie.dart';
import '../servizi/copertine_casi.dart';
import '../widget/copertina_caso.dart';
import 'avventura_espansione.dart';
import '../widget/figura_atlante.dart';
import 'allenamento.dart';
import '../widget/sigillo_stellare.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

part 'storie.dart';

int _prezzoAlbum(Map p) {
  final n = p['prezzoMonete'];
  return n is num && n.isFinite && n > 0 && n == n.toInt() ? n.toInt() : 0;
}

List<Map> _capitoliAlbum(Map p) {
  final racconto = p['racconto'];
  if (racconto is! Map || racconto['capitoli'] is! List) return const [];
  return (racconto['capitoli'] as List).whereType<Map>().where((c) =>
      c['titolo'] is String && c['tappe'] is int && c['tappe'] > 0).toList();
}

(String, Emblema, Color) _copertina(Object? taglia) => switch (taglia) {
  'grande' => ('cittadella', Emblema.arena, Color(0xFFFFC782)),
  'medio' => ('lanterne', Emblema.festa, Color(0xFFD8A9FF)),
  _ => ('atlante', Emblema.atlante, kCiano),
};

String _temaAlbum(Map dati) {
  final tema = (dati['tema'] ?? '').toString().trim();
  if (tema.isNotEmpty) return tema;
  final categorie = (dati['categorie'] as Map? ?? {}).entries.toList()
    ..sort((a,b) => (b.value as num).compareTo(a.value as num));
  return categorie.isEmpty ? (dati['titolo'] ?? tr('Atlante delle parole')).toString() : categorie.first.key.toString();
}
String _arteAlbum(Map dati) {
  if (dati['racconto'] is Map) return (dati['racconto']['scena'] ?? 'osservatorio').toString();
  final tema = _temaAlbum(dati).toLowerCase();
  if(RegExp('geograf|viagg|città|paes').hasMatch(tema)) return 'atlante';
  if(RegExp('stori|regni|castell').hasMatch(tema)) return 'castello';
  if(RegExp('musica|arte|teatro').hasMatch(tema)) return 'anfiteatro';
  if(RegExp('scienz|spazio|cielo').hasMatch(tema)) return 'osservatorio';
  const scene=['lanterne','orizzonte','cittadella','avventura','atlante'];
  return scene[FiguraAtlante.seme(tema)%scene.length];
}
String _identitaAlbum(Map dati) => dati['id']?.toString() ?? _temaAlbum(dati);

bool _albumIndagine(Map p) => RegExp(r'detective|indagin|giall[oi]|mister[oi]|delitt|investig',
    caseSensitive: false).hasMatch("${p['titolo']} ${_temaAlbum(p)} ${p['racconto']?['genere'] ?? ''}");

class _ProveFascicolo extends StatelessWidget {
  final int prove;
  const _ProveFascicolo(this.prove);
  @override
  Widget build(BuildContext context) => Center(child: Transform.rotate(angle: -.08,
    child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xFF3B2933),
      border: Border.all(color: const Color(0xFFDCBC91), width: 2), borderRadius: BorderRadius.circular(4)),
      child: Padding(padding: const EdgeInsets.all(4), child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.fingerprint, color: Color(0xFFFFDC9A), size: 23),
        Text(prove < 0 ? tr('Dossier') : trN(prove, '{n} prova', '{n} prove'), style: const TextStyle(color: kOroChiaro, fontSize: 11)),
      ])))));
}

class _Frontespizio extends StatelessWidget {
  final String taglia;
  final double altezza;
  final Map? dati;
  final List<bool>? progressi;
  const _Frontespizio(this.taglia, {this.altezza = 96,this.dati,this.progressi});
  @override
  Widget build(BuildContext context) {
    final (scena, segno, colore) = _copertina(taglia);
    return Container(height: altezza, alignment: Alignment.center,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(12),
        image: DecorationImage(image: AssetImage(kImgArte(dati==null ? scena : _arteAlbum(dati!))), fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Color(0x44160D2E), BlendMode.srcATop)),
        border: Border.all(color: colore)),
      child: dati==null ? SigilloStellare(segno, colore, altezza * .63) :
        _albumIndagine(dati!) ? _ProveFascicolo(progressi?.where((v) => v).length ?? -1) :
        FiguraAtlante(identita:_identitaAlbum(dati!), accese:progressi ?? List.filled(7,true),
          prossima: progressi?.indexOf(false), altezza:altezza));
  }
}

/// Il server restituisce soltanto pacchetti completi e approvati.
class EspansioniNegozio extends StatefulWidget {
  final Gioco gioco;
  final bool storie, soloBiblioteca;
  @visibleForTesting final List<Map<String, dynamic>>? catalogoProva;
  const EspansioniNegozio({super.key, required this.gioco, this.storie = false, this.soloBiblioteca = false, this.catalogoProva});
  @override
  State<EspansioniNegozio> createState() => _EspansioniNegozioState();
}

class _EspansioniNegozioState extends State<EspansioniNegozio> {
  List<Map<String, dynamic>> _pacchetti = [];
  bool _occupato = false, _caricamento = false;
  String? _errore, _tokenLista;
  int _richiesta = 0;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (widget.catalogoProva != null) { setState(() => _pacchetti = widget.catalogoProva!); return; }
    final richiesta = ++_richiesta;
    final token = widget.gioco.account.token;
    if (_tokenLista != token) { _tokenLista = token; _pacchetti = []; }
    if (token == null) { setState(() { _pacchetti = []; _errore = null; _caricamento = false; }); return; }
    setState(() { _caricamento = true; _errore = null; });
    final (j, e) = await widget.gioco.account.acc('espansioni');
    if (!mounted || richiesta != _richiesta) return;
    if (token != widget.gioco.account.token) return _carica();
    final elenco = j?['pacchetti'];
    setState(() {
      _caricamento = false;
      if (e != null || elenco is! List) {
        _errore = tr('Catalogo non disponibile.');
        return;
      }
      _pacchetti = [
        for (final x in elenco)
          if (x is Map && (x['stato'] == 'pronto' || x['possiede']==true)) Map<String, dynamic>.from(x),
      ];
    });
  }

  void _avvisa(String testo) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(testo)));

  Enigma? _demo(Map dati) {
    if (dati['demo'] is Map) {
      // Mai registrare un enigma locale come prima tappa di un altro album.
      try {
        final d = Enigma.daJson(Map<String, dynamic>.from(dati['demo'])).inLingua(Lingua.codice.value);
        if (d.disponibileIn(Lingua.codice.value) && d.indizi.isNotEmpty && d.parola.trim().isNotEmpty) return d;
      } catch (_) { /* Una demo incompleta non deve bloccare il catalogo. */ }
      return null;
    }
    final g=widget.gioco;
    final categorie=(dati['categorie'] as Map? ?? {}).keys.map((v)=>v.toString().toLowerCase()).toSet();
    final tema=_temaAlbum(dati).toLowerCase();
    final base=g.catalogo.liberi.where((e)=>e.indizi.isNotEmpty && !g.catalogoFermi.contains(e.id)).toList();
    final affini=base.where((e)=>g.temaDi(e)?.toLowerCase()==tema ||
      categorie.contains(e.categoria?.toLowerCase()) || categorie.contains(g.categorie.di(e)?.$1.toLowerCase())).toList();
    final lista=affini.isEmpty ? base : affini;
    return lista.isEmpty ? null : lista[FiguraAtlante.seme("${dati['id']} · ${_temaAlbum(dati)}")%lista.length];
  }

  Future<void> _acquista(Map<String, dynamic> pacchetto) async {
    if (_occupato) return;
    if (!widget.gioco.account.registrato) {
      _avvisa(tr('Accedi al profilo per acquistare un’espansione.'));
      return;
    }
    final costo = _prezzoAlbum(pacchetto);
    final sessione = widget.gioco.account.token;
    if (costo <= 0) return;
    final demo = _demo(pacchetto);
    final scelta = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        scrollable: true,
        title: Text((pacchetto['titolo'] ?? tr('Espansione')).toString(), style: serif(21)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _Frontespizio((pacchetto['taglia'] ?? 'piccolo').toString(), dati:pacchetto),
          Text(_temaAlbum(pacchetto),style:serif(18)),
          const SizedBox(height: 12),
          if ((pacchetto['descrizione'] ?? '').toString().isNotEmpty)
            Text(pacchetto['descrizione'].toString(), style: const TextStyle(color: kTesto)),
          if (pacchetto['racconto'] is Map) ...[
            const SizedBox(height: 10),
            if (pacchetto['racconto']['prologo'] case final String prologo) Text(prologo),
            for (final c in _capitoliAlbum(pacchetto)) Text(tr('✦ {titolo} · {tappe} tappe', {'titolo': c['titolo'], 'tappe': c['tappe']})),
            if (pacchetto['racconto']['premio'] case final String premio)
              Text(tr('Ricordo finale: {premio}', {'premio': premio})),
          ],
          const SizedBox(height: 6),
          Text(tr('{costo} monete · Gli enigmi resteranno nella tua collezione.', {'costo': costo}), style: const TextStyle(color: kOroChiaro)),
        ]),
        actions: [
          if (demo != null) TextButton(onPressed: () => Navigator.pop(c, 'demo'),
              child: Text(pacchetto['demo'] is Map ? tr('Gioca la prima tappa gratuita') : tr('Prova un enigma gratuito'))),
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Indietro'))),
          FilledButton(onPressed: () => Navigator.pop(c, 'compra'), child: Text(tr('Acquista · {costo} monete', {'costo': costo}))),
        ],
      ),
    );
    if (!mounted || sessione != widget.gioco.account.token) return;
    if (scelta == 'demo' && demo != null) {
      if (widget.gioco.percorsoBloccato) return _avvisa(Gioco.avvisoPercorsoSolo);
      if (pacchetto['demo'] is Map) { await _provaStoria(pacchetto); }
      else { await Navigator.push(context, MaterialPageRoute(builder: (pagina) => Allenamento(
        gioco: widget.gioco, enigma: demo, titolo: tr('Enigma dimostrativo'), esci: () => Navigator.pop(pagina),
        azioni: (_) => PulsanteOro(tr('Torna all’album'), onTap: () => Navigator.pop(pagina))))); }
    } else if (scelta == 'compra') { await _compra(pacchetto); }
  }

  Future<void> _provaStoria(Map<String, dynamic> p) async {
    if (widget.gioco.percorsoBloccato) return _avvisa(Gioco.avvisoPercorsoSolo);
    if (_occupato || p['demo'] is! Map || p['possiede'] == true) return;
    final e = _demo(p);
    if (e == null) return _avvisa(tr('Contenuti non ancora scaricati. Riprova quando sei online.'));
    final g = widget.gioco, account = g.account.codice;
    Future<void>? registrazione;
    await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataPartita(
      gioco: g, enigma: e, modo: Modo.classic, titolo: tr('PRIMA TAPPA GRATUITA'),
      unoSolo: true, etichettaUscita: tr('Continua'), avventura: true,
      onFine: (risultato) { registrazione = g.account.accInCoda('espansione-tappa', {
        'id': p['id'], 'demo': true, 'enigma': e.id, 'risolta': risultato.risolta,
        'parola': risultato.risolta ? e.parola : '', 'account': account}); })));
    if (registrazione == null) return;
    await registrazione;
    if (!mounted || g.account.codice != account) return;
    await _fineDemo(p);
  }

  Future<void> _fineDemo(Map<String, dynamic> p) async {
    final sessione = widget.gioco.account.token;
    final compra = await showDialog<bool>(context: context, builder: (c) => _FinaleDemo(pacchetto: p));
    if (!mounted || sessione != widget.gioco.account.token) return;
    if (compra == true) { await _compra(p); return; }
    if (compra == false && widget.soloBiblioteca) { Navigator.pop(context); return; }
    if (compra == false && !widget.storie) {
      await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStorie(gioco: widget.gioco)));
    }
    if (mounted) await _carica();
  }

  Future<void> _compra(Map<String, dynamic> pacchetto) async {
    if (_occupato || !widget.gioco.account.registrato || pacchetto['possiede'] == true) return;
    if (_prezzoAlbum(pacchetto) == 0) return;
    final sessione = widget.gioco.account.token;
    setState(() => _occupato = true);
    final (j, err) = await widget.gioco.account.acc('espansione-acquista', {'id': pacchetto['id']});
    if (sessione == widget.gioco.account.token && j != null && err == null) {
      widget.gioco.account.applicaSaldo(j['saldo']);
      await widget.gioco.account.aggiorna();
    }
    if (!mounted) return;
    if (sessione == widget.gioco.account.token) {
      _avvisa(err ?? (j == null ? tr('Acquisto non disponibile.') : tr('Espansione sbloccata!')));
    }
    final riuscito = j != null && err == null;
    if (riuscito || sessione != widget.gioco.account.token) await _carica();
    if (!mounted) return;
    setState(() => _occupato = false);
    if (!riuscito || sessione != widget.gioco.account.token || ModalRoute.of(context)?.isCurrent != true) return;
    for (final aggiornato in _pacchetti) {
      if (aggiornato['id'] == pacchetto['id'] && aggiornato['possiede'] == true) {
        await _apri(aggiornato, riprendi: widget.storie);
        break;
      }
    }
  }

  List<Enigma> _enigmiAlbum(Map pacchetto) {
    final enigmi = <Enigma>[];
    for (final dato in pacchetto['enigmi'] as List? ?? const []) {
      try {
        final Enigma? enigma = dato is Map
            ? Enigma.daJson(Map<String, dynamic>.from(dato))
            : widget.gioco.catalogo.perId(dato.toString());
        // nella lingua del giocatore; quelli senza traduzione non escono (mai in italiano in un'altra lingua)
        final l = enigma?.inLingua(Lingua.codice.value);
        if (l != null && l.disponibileIn(Lingua.codice.value)) enigmi.add(l);
      } catch (_) { /* Un elemento non valido non deve nascondere gli altri enigmi. */ }
    }
    return enigmi;
  }

  Future<void> _apri(Map<String, dynamic> pacchetto, {bool riprendi = false}) async {
    if (pacchetto['possiede'] != true) {
      await _acquista(pacchetto);
      return;
    }
    if (widget.gioco.percorsoBloccato) return _avvisa(Gioco.avvisoPercorsoSolo);
    final enigmi = _enigmiAlbum(pacchetto);
    if (!mounted) return;
    if (enigmi.isEmpty) {
      _avvisa(tr('Contenuti non ancora scaricati. Riprova quando sei online.'));
      return;
    }
    final riduci = movimentoRidotto(context);
    await Navigator.of(context).push(PageRouteBuilder<void>(
      transitionDuration: riduci ? Duration.zero : const Duration(milliseconds: 340),
      reverseTransitionDuration: riduci ? Duration.zero : const Duration(milliseconds: 220),
      // col telefono girato resta nella colonna di sempre
      pageBuilder: (c, __, ___) => ColonnaPc(larga: LayoutPc.di(c), child: pacchetto['avventura'] is Map
        ? SchermataAvventuraEspansione(gioco: widget.gioco, pacchetto: pacchetto, enigmi: enigmi, riprendi: riprendi)
        : _AlbumEspansione(gioco: widget.gioco, pacchetto: pacchetto, enigmi: enigmi, riprendi: riprendi)),
      transitionsBuilder: (_, animation, __, child) => FadeTransition(opacity: animation,
        child: ScaleTransition(scale: Tween(begin: .975, end: 1.0).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)), child: child)),
    ));
    if (mounted) await _carica();
  }

  @override
  Widget build(BuildContext context) => widget.storie ? _paginaStorie(context) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(2, 14, 2, 6),
          child: Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Semantics(header: true, child: Text(tr('Espansioni di Surrexi'), style: serif(19, color: kOroTitolo, spacing: .025))),
            TextButton.icon(icon: const Icon(Icons.auto_stories_outlined, size: 18), label: Text(tr('Apri Storie')), onPressed: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStorie(gioco: widget.gioco)));
              if (mounted) await _carica();
            })]),
        ),
        if (_caricamento && _pacchetti.isEmpty)
          LinearProgressIndicator(semanticsLabel: tr('Caricamento delle espansioni'))
        else if (_errore != null)
          TextButton.icon(onPressed: _carica, icon: const Icon(Icons.refresh), label: Text(tr('{errore} Riprova', {'errore': _errore})))
        else if (_pacchetti.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), image: DecorationImage(image: AssetImage(kImgArte('emporio')), fit: BoxFit.cover, colorFilter: const ColorFilter.mode(Color(0xDC10112A), BlendMode.srcATop)),
                border: Border.all(color: const Color(0xFF815CB6))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                for (final taglia in const ['piccolo', 'medio', 'grande'])
                  Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Column(children: [
                      _Frontespizio(taglia, altezza: 64),
                      const SizedBox(height: 4),
                      Text(switch (taglia) { 'piccolo' => tr('piccolo'), 'medio' => tr('medio'), _ => tr('grande') },
                        textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontSize: 13)),
                    ]))),
              ]),
              const SizedBox(height: 12),
              Text(widget.gioco.account.registrato ? tr('Nuovi universi in preparazione') : tr('Espansioni e collezione'), style: serif(18)),
              const SizedBox(height: 4),
              Text(widget.gioco.account.registrato ? tr('I prossimi album appariranno qui quando gli enigmi saranno pronti.') :
                tr('Le tue espansioni si conservano nel tuo account.'), style: const TextStyle(color: kTesto)),
              if (!widget.gioco.account.registrato) TextButton(onPressed: () => Navigator.push(context, rottaBenvenuto(widget.gioco)), child: Text(tr('Accedi o crea account'))),
            ]),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final p in _pacchetti) ...[
                if (p != _pacchetti.first) const SizedBox(width: 10),
                _CartaEspansione(dati: p, onTap: _occupato ? null : () => _apri(p)),
              ],
            ]),
          ),
      ]);
}

class _CartaEspansione extends StatelessWidget {
  final Map<String, dynamic> dati;
  final VoidCallback? onTap;
  const _CartaEspansione({required this.dati, this.onTap});

  @override
  Widget build(BuildContext context) {
    final taglia = (dati['taglia'] ?? 'piccolo').toString();
    final (_, segno, colore) = _copertina(taglia);
    final scena=_arteAlbum(dati);
    final costo = _prezzoAlbum(dati);
    final apri = dati['possiede'] == true || costo > 0 ? onTap : null;
    return Semantics(
      button: true,
      enabled: apri != null,
      child: SuperficieTattile(
        borderRadius: BorderRadius.circular(20),
        onTap: apri,
        child: Ink(
          width: MediaQuery.textScalerOf(context).scale(176).clamp(176.0, 270.0),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            image: DecorationImage(image: AssetImage(kImgArte(scena)), fit: BoxFit.cover, colorFilter: const ColorFilter.mode(Color(0xAC121027), BlendMode.srcATop)),
            border: Border.all(color: colore, width: 1.3),
            boxShadow: [BoxShadow(color: colore.withValues(alpha: .3), blurRadius: 16)],
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              SigilloStellare(segno, colore, 38),
              const SizedBox(width: 4),
              Expanded(child: Text(tr(taglia).toUpperCase(), textAlign: TextAlign.end, style: TextStyle(color: colore, fontSize: Scala.minima, fontWeight: FontWeight.w900, letterSpacing: 1.4))),
            ]),
            FiguraAtlante(identita:_identitaAlbum(dati), accese:List.filled(7,true), altezza:34),
            Text((dati['titolo'] ?? tr('Nuova costellazione')).toString(),
                style: serif(19, color: kTesto)),
            const SizedBox(height: 4),
            Text(((dati['numeroEnigmi'] as num?)?.toInt() ?? (dati['enigmi'] as List? ?? const []).length).toString() + (dati['racconto'] is Map ? tr(' tappe narrative · ricordo finale') : tr(' enigmi da esplorare')),
                style: const TextStyle(color: kTesto, fontSize: 12)),
            const SizedBox(height: 8),
            dati['possiede'] == true
                ? Text(tr('GIOCA ›'), style: TextStyle(color: kCiano, fontWeight: FontWeight.w900))
                : costo > 0
                    ? Monete(costo, dimensione: 15)
                    : Text(tr('Prezzo non disponibile'), style: const TextStyle(color: kSmorto)),
          ]),
        ),
      ),
    );
  }
}

class _AlbumEspansione extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> pacchetto;
  final List<Enigma> enigmi;
  final bool riprendi;
  const _AlbumEspansione({required this.gioco, required this.pacchetto, required this.enigmi, required this.riprendi});
  @override
  State<_AlbumEspansione> createState() => _AlbumEspansioneState();
}

class _AlbumEspansioneState extends State<_AlbumEspansione> {
  @override
  void initState() {
    super.initState();
    if (widget.riprendi) WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final prossima = widget.enigmi.where((e) => !widget.gioco.progressi.risolti.contains(e.id)).firstOrNull;
      if (prossima != null) _gioca(prossima);
    });
  }

  Future<void> _gioca(Enigma enigma) async {
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(gioco: widget.gioco, enigma: enigma, modo: Modo.classic,
        unoSolo: true, etichettaUscita: tr('Torna all’album'),
        titolo: '${tr('Espansione').toUpperCase()} · ${widget.pacchetto['titolo'] ?? ''}'),
    ));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'emporio', child: SafeArea(child: Column(children: [
          TestataScena(arte: _arteAlbum(widget.pacchetto), child: Row(children: [
            IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
            Expanded(child: Text((widget.pacchetto['titolo'] ?? tr('Espansione')).toString(), style: serif(22))),
          ])),
          Expanded(child: ListView(padding: const EdgeInsets.all(16), children: [
            Pannello(child: Column(children: [
              _Frontespizio((widget.pacchetto['taglia'] ?? 'piccolo').toString(),dati:widget.pacchetto,
                progressi:[for(final enigma in widget.enigmi) widget.gioco.progressi.risolti.contains(enigma.id)]),
              Text(_temaAlbum(widget.pacchetto),style:serif(19)),
              Text(tr('{id} di {enigmi} stelle accese', {'id': widget.enigmi.where((e)=>widget.gioco.progressi.risolti.contains(e.id)).length, 'enigmi': widget.enigmi.length})),
              const SizedBox(height: 8),
              Text((widget.pacchetto['descrizione'] ?? tr('Una nuova costellazione di parole.')).toString(), textAlign: TextAlign.center,
                  style: const TextStyle(color: kTesto, height: 1.4)),
            ])),
            const SizedBox(height: 12),
            for (var i = 0; i < widget.enigmi.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  tileColor: const Color(0xE0191938),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: Color(0x804F5082))),
                  leading: Icon(widget.gioco.progressi.risolti.contains(widget.enigmi[i].id) ? Icons.star_rounded : Icons.auto_awesome_outlined, color: kOro),
                  title: Text(widget.gioco.progressi.risolti.contains(widget.enigmi[i].id) ? widget.enigmi[i].parola : tr('Enigma {i}', {'i': i + 1}),
                      style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                  subtitle: Text(widget.gioco.progressi.risolti.contains(widget.enigmi[i].id) ? tr('Completato · rigiocabile') : tr('Da scoprire'),
                      style: const TextStyle(color: kSmorto)),
                  trailing: const Icon(Icons.chevron_right, color: kOroChiaro),
                  onTap: () => _gioca(widget.enigmi[i]),
                ),
              ),
          ])),
        ]))),
      );
}
