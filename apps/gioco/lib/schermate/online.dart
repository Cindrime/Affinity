import '../widget/scultura_3d.dart';
import '../widget/podio_celeste.dart';
import '../widget/scheletro.dart';
import '../widget/stato_vuoto.dart';
import 'benvenuto.dart' show InvitoAccount;
import 'tempo_locale.dart';
import '../servizi/modi.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/scelta_affinity.dart';
import 'sociale.dart';
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import 'tornei_online.dart';
import 'torneo_serale.dart';
import '../servizi/lingua.dart';

// ---------------------------------------------------------------- idee 13 e 5: classifica globale e tra amici

class SchermataClassifica extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const SchermataClassifica({super.key, required this.gioco, this.prova});
  @override
  State<SchermataClassifica> createState() => _SchermataClassificaState();
}

class _SchermataClassificaState extends State<SchermataClassifica> {
  String _tipo = 'duelli', _ambito = 'tutti';
  Map<String, dynamic>? _d;
  String? _errore;
  bool _carica = true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  int _richiesta = 0;

  Future<void> _aggiorna() async {
    final richiesta = ++_richiesta;
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (_tipo == 'rivali' || (!widget.gioco.account.registrato && widget.prova == null)) return;
    final tipo = _tipo, ambito = _ambito;
    final sessione = widget.gioco.account.token;
    if (widget.prova != null) {
      setState(() {
        _d = widget.prova;
        _carica = false;
      });
      return;
    }
    final (j, e) = await widget.gioco.account.acc('classifica', {'tipo': _tipo, 'ambito': _ambito});
    if (!mounted || richiesta != _richiesta || tipo != _tipo || ambito != _ambito ||
        sessione != widget.gioco.account.token) return;
    setState(() {
      _carica = false;
      _errore = e ?? (j == null ? tr('Errore del server.') : null);
      if (j != null && e == null) _d = j;
    });
  }

  Widget _scelta(String valore, String testo, String attuale, void Function(String) cambia, {IconData? icona}) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: SceltaAffinity(
          testo: testo, icona: icona,
          attiva: attuale == valore,
          onTap: () {
            if (attuale == valore && _carica) return;
            // Aggiornando lo stesso filtro, conserva la graduatoria fino alla
            // risposta. Non mostrare punteggi vecchi sotto un filtro diverso.
            if (attuale != valore) _d = null;
            cambia(valore);
            _aggiorna();
          },
        ),
      );

  String _valore(num v) => switch (_tipo) { 'livello' || 'duelli' => '${v.round()}', _ => '${v.round()} pt' };

  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    final lista = _d?['classifica'] as List? ?? const [];
    final mia = _d?['mia'] as Map?;
    final podio = lista.length >= 3 && lista[0]['pos'] == 1 && lista[1]['pos'] == 2 && lista[2]['pos'] == 3;
    TextSpan nome(Map x) => TextSpan(children: [
      if (Lingua.nomi[x['lingua']] != null)
        TextSpan(text: "${x['lingua'].toString().toUpperCase()} ",
          semanticsLabel: "${Lingua.nomi[x['lingua']]} ",
          style: const TextStyle(fontSize: 11, color: kSmorto)),
      if ((x['sigla'] ?? '').toString().isNotEmpty)
        TextSpan(text: '[${x['sigla']}] ', style: const TextStyle(color: kCiano, fontSize: 13, fontWeight: FontWeight.w800)),
      TextSpan(text: '@${x['nick']}'),
    ]);
    void apri(Map x) => Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataProfiloPubblico(gioco: g, nick: x['nick'].toString())));
    Widget riga(Map x) => _RigaClassifica(
      posto: x['pos'], personale: x['io'] == true, punti: _valore(x['valore'] as num),
      onTap: () => apri(x),
      nome: Text.rich(nome(x), style: const TextStyle(color: kTesto, fontSize: 15, fontWeight: FontWeight.w600)),
    );
    return Scaffold(
      body: Cosmo(scena: 'anfiteatro', luce: kOro, sfondoAnimato: false,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Classifica')),
            SizedBox(
              height: 32 + MediaQuery.textScalerOf(context).scale(20),
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                // la scheda che si apre (Classificata 1v1) va per prima: in fondo restava fuori dallo schermo (18/12/2026)
                _scelta('duelli', tr('Classificata 1v1'), _tipo, (v) => _tipo = v),
                _scelta('livello', tr('Abilità enigmi'), _tipo, (v) => _tipo = v),
                _scelta('settimana', tr('Settimana'), _tipo, (v) => _tipo = v),
                _scelta('mese', tr('Stagione (mese)'), _tipo, (v) => _tipo = v),
              ]),
            ),
            SizedBox(
              height: 32 + MediaQuery.textScalerOf(context).scale(20),
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                _scelta('tutti', tr('Tutti'), _ambito, (v) => _ambito = v, icona: Icons.public_rounded),
                _scelta('amici', tr('Amici'), _ambito, (v) => _ambito = v, icona: Icons.people_alt_rounded),
              ]),
            ),
            if (_tipo == 'mese')
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: ConstrainedBox(constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .17),
                  child: SingleChildScrollView(primary: false, child: Text(tr('Stagione: a fine mese 1° posto 1000 monete e titolo «Campione», dal 2° al 10° 400 e «Élite», fino al 100° 100 e «Stella».'),
                    style: const TextStyle(color: kSmorto, fontSize: 12.5)))),
              ),
            if (!g.account.registrato && widget.prova == null)
              Expanded(child: InvitoAccount(g, tr('Accedi per vedere la classifica e confrontare i tuoi risultati.'), arte: 'trofei'))
            else
              Expanded(
                child: _carica && lista.isEmpty
                    ? const Scheletro()
                    : _errore != null && lista.isEmpty
                        ? ErrorePagina(_errore!, riprova: _aggiorna)
                        : lista.isEmpty
                            ? Center(
                                child: SingleChildScrollView(
                                  primary: false,
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: StatoVuoto.informativo(
                                    arte: 'trofei',
                                    frase: tr('Ancora nessuno qui: gioca una partita!'),
                                  ),
                                ),
                              )
                            : RefreshIndicator(
                                color: kOro,
                                backgroundColor: kInchiostro,
                                onRefresh: _aggiorna,
                                child: ListView.custom(
                                  physics: const AlwaysScrollableScrollPhysics(),
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                                  // Il podio occupa una riga, ma contiene tre posizioni.
                                  // Avvisi e riepilogo personale non sono concorrenti.
                                  semanticChildCount: lista.length,
                                  childrenDelegate: SliverChildBuilderDelegate((context, indice) {
                                    if (_errore != null) {
                                      if (indice == 0) return ErroreCaricamento(_errore!, riprova: _aggiorna);
                                      indice--;
                                    }
                                    if (mia != null && indice == 0) return Padding(
                                      padding: const EdgeInsets.only(bottom: 10),
                                      child: SuperficieCeleste(tinta: kCiano, child: SizedBox(width: double.infinity,
                                      child: Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        spacing: 12,
                                        runSpacing: 4,
                                        children: [
                                          Semantics(header: true, child: Text(
                                            tr('Tu: {pos}° su {totale}', {'pos': mia['pos'], 'totale': _d!['totale']}),
                                            style: serif(21, color: kAvorio))),
                                          Text(tr('{n} punti', {'n': (mia['valore'] as num).round()}),
                                              style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700,
                                                fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                                        ],
                                      ),
                                    )));

                                    final posizione = indice - (mia == null ? 0 : 1);
                                    if (podio && posizione == 0) {
                                      final primi = lista.take(3).cast<Map>();
                                      return PodioCeleste(
                                        posti: [for (final x in primi)
                                          (nome: nome(x), io: x['io'] == true, punti: _valore(x['valore'] as num), apri: () => apri(x))],
                                        alternativa: Column(children: [
                                          for (var i = 0; i < 3; i++)
                                            IndexedSemantics(index: i, child: riga(lista[i] as Map)),
                                        ]),
                                      );
                                    }
                                    final i = posizione + (podio ? 2 : 0);
                                    return IndexedSemantics(index: i, child: riga(lista[i] as Map));
                                  }, addSemanticIndexes: false,
                                    childCount: lista.length - (podio ? 2 : 0) +
                                        (mia == null ? 0 : 1) + (_errore == null ? 0 : 1)),
                                ),
                              ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// La medaglia resta riconoscibile anche quando si evidenzia la propria riga.
class _RigaClassifica extends StatelessWidget {
  final Object? posto;
  final bool personale;
  final Widget nome;
  final String punti;
  final VoidCallback? onTap;
  const _RigaClassifica({required this.posto, required this.personale, required this.nome, required this.punti, this.onTap});

  @override
  Widget build(BuildContext context) {
    final metallo = switch (posto) {
      1 => kOro,
      2 => const Color(0xFFCEE0FD),
      3 => const Color(0xFFF2A87E),
      _ => null,
    };
    final accento = personale ? kCiano : metallo;
    final compatta = MediaQuery.sizeOf(context).width < 380 || MediaQuery.textScalerOf(context).scale(14) > 18;
    final valore = Text(punti, style: TextStyle(
      color: personale ? kOroChiaro : metallo ?? kOroChiaro,
      fontWeight: FontWeight.w700,
      fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()],
    ));
    final contenuto = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(children: [
        SizedBox(
          width: 34,
          child: metallo != null && posto is int
              ? MedagliaPodio(posto as int, lato: 32)
              : FittedBox(fit: BoxFit.scaleDown, child: Text('$posto°', style: const TextStyle(color: kOroChiaro))),
        ),
        const SizedBox(width: 8),
        Expanded(child: compatta
            ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [nome, valore])
            : Row(children: [
                Expanded(child: nome),
                const SizedBox(width: 8),
                ConstrainedBox(constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .34), child: valore),
              ])),
      ]),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: DecoratedBox(
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(15),
          boxShadow: personale ? const [BoxShadow(color: Color(0x4471E1F4), blurRadius: 12)] : null),
        child: Material(
        color: const Color(0xED141832),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: personale ? kCiano : accento?.withValues(alpha: .45) ?? kFiletto, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Ink(
          decoration: BoxDecoration(gradient: LinearGradient(colors: [
            (accento ?? kOro).withValues(alpha: accento == null ? .03 : .16),
            const Color(0x00141832),
          ])),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Semantics(
              selected: personale,
              button: onTap != null,
              child: onTap == null ? contenuto : InkWell(onTap: onTap, child: contenuto),
            ),
          ),
        ),
      )),
    );
  }
}

// ---------------------------------------------------------------- idea 2: torneo del weekend

class SchermataTorneo extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  final bool soloParty;
  const SchermataTorneo({super.key, required this.gioco, this.prova, this.soloParty = false});
  @override
  State<SchermataTorneo> createState() => _SchermataTorneoState();
}

class _SchermataTorneoState extends State<SchermataTorneo> {
  Map<String, dynamic>? _d;
  String? _errore;
  bool _attesa = false;

  Gioco get g => widget.gioco;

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
    if (widget.soloParty || !g.account.registrato || _attesa) return;
    setState(() {
      _attesa = true;
      _errore = null;
    });
    final (j, e) = await g.account.acc('torneo', {});
    if (!mounted) return;
    setState(() {
      _attesa = false;
      final valida = e == null && j?['attivo'] is bool && j?['enigmi'] is List;
      if (valida) _d = j;
      _errore = valida ? null : e ?? tr('Errore del server.');
    });
  }

  bool _inPartita = false;

  Future<void> _gioca(int i, Enigma e) async {
    if (_inPartita || ModalRoute.isCurrentOf(context) == false) return;
    setState(() => _inPartita = true);
    try {
      await _partita(i, e);
    } finally {
      if (mounted) setState(() => _inPartita = false);
    }
  }

  Future<void> _partita(int i, Enigma e) async {
    final account = g.account;
    final weekend = _d!['weekend'].toString();
    Partita? fatta;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, 
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '${tr('Torneo').toUpperCase()} · ${i + 1}/5',
        onFine: (p) => fatta = p,
      ),
    ));
    final p = fatta;
    if (p != null) {
      final (j, errore) = await account.acc('torneo-esito', {
        'weekend': weekend, 'enigma': e.id, if (p.risolta) 'parola': p.tentativi.last.parola,
        'indice': i,
        'risolta': p.risolta,
        'indizi': p.indiziUsati,
        'secondi': p.durata.inSeconds,
      });
      if (!mounted) return;
      if (errore != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore)));
      if (errore == null && j?['attivo'] is bool && j?['enigmi'] is List) {
        setState(() => _d = j);
        return;
      }
    }
    if (mounted) await _aggiorna();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final attivo = d?['attivo'] == true;
    final fatti = {for (final x in (d?['mio'] as Map?)?['fatti'] as List? ?? const []) (x as num).toInt()};
    final enigmi = [for (final id in (d?['enigmi'] as List? ?? const [])) g.catalogo.perId(id.toString())];
    final lista = [for (final x in d?['classifica'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return Scaffold(
      body: Cosmo(scena: 'torneo', luce: kViola, sfondoAnimato: false,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: widget.soloParty ? tr('Tornei Party') : tr('Tornei')),
            Expanded(
              child: !g.account.registrato && widget.prova == null
                  ? InvitoAccount(g, widget.soloParty ? tr('Accedi per creare un torneo privato o entrare con un codice.') : tr('Accedi per iscriverti ai tornei e seguire le partite.'), arte: 'anfiteatro')
                  : widget.soloParty
                      ? ListView(padding: const EdgeInsets.all(16), children: [TorneiOnline(gioco: g, soloParty: true)])
                      : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
                          TorneiOnline(gioco: g),
                          TorneoSerale(gioco: g),
                          Row(children: [
                            Expanded(child: TitoloIllustrato(tr('Torneo del weekend'), arte: 'trofei')),
                            if (d != null && widget.prova == null)
                              IconButton(tooltip: tr('Aggiorna'), icon: const Icon(Icons.refresh_rounded, color: kOroChiaro),
                                onPressed: _inPartita || _attesa ? null : _aggiorna),
                          ]),
                          const SizedBox(height: 8),
                          if (d == null)
                            _errore != null ? ErroreCaricamento(_errore!, riprova: _aggiorna)
                                : Scheletro.inLinea(righe: 2, descrizione: tr('Caricamento del torneo del weekend'))
                          else ...[
                            Pannello(
                              child: Column(children: [
                                SizedBox.square(dimension: 90, child: Scultura3D(
                                  percorso: 'assets/grafica/coppe/coppa_torneo.webp',
                                  alternativa: Image.asset('assets/grafica/coppe/coppa_torneo.webp', height: 90))),
                                const SizedBox(height: 6),
                                Text(attivo ? tr('Il torneo è aperto!') : tr('Il torneo apre sabato'), style: serif(21)),
                                const SizedBox(height: 4),
                                Text(
                                    tr('5 enigmi uguali per tutti, si gioca sabato e domenica. Ogni enigma una volta sola: meno indizi usi, più punti fai. Ai primi 3: {d} monete e la coppa del torneo.', {'d': (d['premi'] as List? ?? const []).join(' · ')}),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                                if ((d['mio'] as Map?)?['punti'] != null && fatti.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(tr('I tuoi punti: {punti}{testo}', {'punti': (d['mio'] as Map?)?['punti'], 'testo': (d['posizione'] as num? ?? 0) > 0 ? tr(' · {posizione}° posto', {'posizione': d['posizione']}) : ''}),
                                      style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 15)),
                                ],
                              ]),
                            ),
                            const SizedBox(height: 12),
                            if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
                            if (_inPartita || _attesa)
                              Semantics(liveRegion: true, child: Text(tr('Caricamento…'), textAlign: TextAlign.center, style: const TextStyle(color: kCiano))),
                            for (var i = 0; i < enigmi.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Material(
                                  color: const Color(0xFF141832),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14), side: BorderSide(color: fatti.contains(i) ? kBordoOro : const Color(0xFF3F3578))),
                                  child: ListTile(
                                    enabled: attivo && !_attesa && _errore == null && !_inPartita && !fatti.contains(i) && enigmi[i] != null,
                                    leading: Text('${i + 1}', style: serif(22, color: kOro)),
                                    title: Text(fatti.contains(i) && enigmi[i] != null ? enigmi[i]!.parola.toUpperCase() : tr('Enigma {i}', {'i': i + 1}),
                                        style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                                    subtitle: Text(fatti.contains(i) ? tr('Già giocato') : enigmi[i] == null ? tr('Questo enigma richiede un catalogo aggiornato') : _errore != null ? tr('Riprova') : (attivo ? tr('tocca per giocare') : tr('apre sabato')),
                                        style: const TextStyle(color: kSmorto)),
                                    trailing: Icon(fatti.contains(i) ? Icons.check_circle : attivo && _errore == null && enigmi[i] != null ? Icons.play_circle_outline : Icons.lock_outline_rounded,
                                        color: fatti.contains(i) ? const Color(0xFF7BE0A0) : attivo && _errore == null && enigmi[i] != null ? kOroChiaro : kSmorto),
                                    onTap: enigmi[i] == null ? null : () => _gioca(i, enigmi[i]!),
                                  ),
                                ),
                              ),
                            if (attivo && lista.isEmpty)
                              StatoVuoto.informativo(arte: 'trofei', frase: tr('Ancora nessuno qui: gioca una partita!')),
                            if (lista.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(tr('Classifica del torneo'), style: serif(19)),
                              const SizedBox(height: 8),
                              for (var k = 0; k < lista.length; k++)
                                _RigaClassifica(
                                  posto: k + 1,
                                  personale: lista[k]['io'] == true,
                                  nome: Text('@${lista[k]['nick']}', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                                  punti: tr('{punti} pt · {fatti}/5', {'punti': lista[k]['punti'], 'fatti': lista[k]['fatti']}),
                                ),
                            ],
                          ],
                        ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- idea 14: se nessuno risponde, si gioca contro LOKI

/// Una partita contro LOKI: lui «gioca» in parallelo (la sua percentuale sale col tempo) e trova la parola
/// dopo un tempo che dipende dalla difficoltà. Se la trovi prima tu, vinci 15 monete.
Future<void> giocaControLoki(BuildContext context, Gioco g) async {
  final e = g.enigmaPerTe();
  final caso = math.Random();
  final secondiLoki = 45 + caso.nextInt(40) + (Progressi.valoreDifficolta(g.difficoltaDi(e)) - 1000).clamp(0, 600) ~/ 10;
  final sessione = (g.account.token, g.account.codice);
  Future<PremioModo>? premio;
  bool terminata = false;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => SchermataPartita(unoSolo: true, 
      gioco: g,
      enigma: e,
      modo: Modo.classic,
      titolo: tr('DUELLO · LOKI'),
      sopra: _BarraLoki(secondi: secondiLoki),
      onFine: (p) {
        if (terminata || sessione != (g.account.token, g.account.codice)) return;
        terminata = true;
        if (p.risolta && p.durata.inSeconds < secondiLoki) {
          premio = PremioModo.riscuoti(g, 'duello-loki', 15);
        }
      },
    ),
  ));
  if (!terminata) return;
  final ricevuta = await premio;
  if (!context.mounted || sessione != (g.account.token, g.account.codice)) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(ricevuta?.avviso((n) => tr('Hai battuto LOKI: +15 monete!').replaceFirst('15', Lingua.numero(n)))
        ?? tr('LOKI ha vinto questa volta. «Ritenta, se hai coraggio.»')),
    backgroundColor: const Color(0xFF141832),
  ));
}

class _BarraLoki extends StatefulWidget {
  final int secondi;
  const _BarraLoki({required this.secondi});
  @override
  State<_BarraLoki> createState() => _BarraLokiState();
}

class _BarraLokiState extends State<_BarraLoki> {
  late final TempoLocale _t;
  int _passati = 0;

  @override
  void initState() {
    super.initState();
    // Anche la vittoria dipende dal tempo reale (Partita.durata).
    _t = TempoLocale(widget.secondi, (restano) {
      if (mounted) setState(() => _passati = widget.secondi - restano);
    });
  }

  @override
  void dispose() {
    _t.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fatto = _passati >= widget.secondi;
    // curva credibile: sale in fretta all'inizio, poi rallenta prima della parola
    final pct = fatto ? 100.0 : (95 * (1 - math.exp(-3.2 * _passati / widget.secondi))).clamp(0, 94.9).toDouble();
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xDE23182D),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x55FF7A7A)),
      ),
      child: Row(children: [
        Icon(fatto ? Icons.emoji_events_rounded : Icons.bolt, color: fatto ? kOroChiaro : const Color(0xFFFF9B9B), size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Text(fatto ? tr('LOKI ha trovato la parola') : 'LOKI: ${formattaPct(pct)}',
              style: const TextStyle(color: kTesto, fontSize: 14, fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
        ),
        SizedBox(
          width: 70,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: pct / 100, minHeight: 6, color: const Color(0xFFFF9B9B), backgroundColor: const Color(0x33FFFFFF)),
          ),
        ),
      ]),
    );
  }
}
