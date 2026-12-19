import 'benvenuto.dart' show InvitoAccount;
import '../widget/scena_destinazione.dart';
import '../widget/pista_duello.dart' show TestataEsito, CambioArena, movimentoArena;
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/ritmo.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import '../servizi/lingua.dart';

/// Idee 6 e 7: stanze online. «2 contro 2» (4 giocatori, 3 enigmi, un punto per enigma vinto)
/// e «Battaglia» (da 3 a 10, 5 enigmi, punti per posizione). 2 minuti a enigma, tutti nello stesso momento.
class SchermataStanze extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;

  /// Stanza del club: crea subito una battaglia e la segnala al club, oppure entra in quella col codice.
  final bool perClub;
  final String? codiceIniziale;
  const SchermataStanze({super.key, required this.gioco, this.prova, this.perClub = false, this.codiceIniziale});
  @override
  State<SchermataStanze> createState() => _SchermataStanzeState();
}

class _SchermataStanzeState extends State<SchermataStanze> with WidgetsBindingObserver {
  final _codice = TextEditingController();
  Map<String, dynamic>? _s;
  String? _errore;
  Timer? _t;
  bool _inPartita = false, _conCodice = false;
  bool _occupato = false, _leggo = false;
  int _roundGiocato = -1;
  Map<String, dynamic>? _finaleDaConfermare;
  bool _invioFinale = false;
  int _richiesta = 0, _applicata = 0;
  // La partita e la stanza osservano la stessa risposta del server.
  ValueNotifier<bool>? _fineRound;
  final _diretta = ValueNotifier<Map<String, dynamic>?>(null);

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _s = widget.prova;
    if (widget.prova == null && widget.codiceIniziale != null) {
      _codice.text = widget.codiceIniziale!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _entra());
    } else if (widget.prova == null && widget.perClub) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _crea('battaglia'));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _t?.cancel();
    _diretta.dispose();
    _codice.dispose();
    // chi lascia la stanza (anche a partita iniziata) esce davvero: i round non lo aspettano più
    if (_s != null && _s!['finito'] != true) g.account.accOnline('stanza-esci', {'codice': _s!['codice']});
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _t?.isActive == true) {
      _aggiorna();
    }
  }

  Future<void> _aggiorna() async {
    if (_leggo || _occupato || !mounted || _s?['finito'] == true) return;
    _leggo = true;
    try {
      await _chiama('stanza-stato');
    } finally {
      _leggo = false;
    }
  }

  Future<void> _esegui(Future<void> Function() azione) async {
    if (!mounted || _occupato) return;
    setState(() { _occupato = true; _errore = null; });
    try {
      await azione();
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  void _segui() {
    _t?.cancel();
    _t = Timer.periodic(const Duration(seconds: 2), (_) { if (Ritmo.inPrimoPiano) _aggiorna(); });
  }

  Future<void> _chiama(String rotta, [Map<String, dynamic>? extra]) async {
    final richiesta = ++_richiesta;
    final (j, e) = await g.account.accOnline(rotta, {if (_s != null) 'codice': _s!['codice'], ...?extra});
    if (!mounted || richiesta <= _applicata || _s?['finito'] == true) return;
    if (e != null || j?['stanza'] is! Map) {
      final avviso = e ?? tr('Errore del server.');
      _applicata = richiesta;
      if (avviso != _errore) {
        setState(() => _errore = avviso);
        if (_inPartita) _diretta.value = {...?_s, 'avvisoRete': avviso};
      }
      return;
    }
    final nuova = Map<String, dynamic>.from(j!['stanza'] as Map);
    if ((nuova['round'] as num) < (_s?['round'] as num? ?? -1)) return;
    _applicata = richiesta;
    setState(() {
      _errore = null;
      _s = nuova;
    });
    if (_s!['finito'] == true) _t?.cancel();
    _diretta.value = nuova;
    if (nuova['finito'] == true || nuova['round'] != _roundGiocato) {
      _fineRound?.value = true;
    }
    final sospesa = _finaleDaConfermare;
    if (sospesa != null) {
      if (!_stessoRound(sospesa) || (nuova['giocatori'] as List).whereType<Map>().any((g) => g['io'] == true && g['risolta'] == true)) {
        _finaleDaConfermare = null;
        _invioFinale = false;
      } else if (!_invioFinale) {
        unawaited(_inviaFinale(sospesa));
      }
    }
    _forseGioca();
  }

  bool _stessoRound(Map<String, dynamic> dati) => _s?['finito'] != true &&
      _s?['codice'] == dati['codice'] && _s?['round'] == dati['round'] && _s?['enigma'] == dati['enigma'];

  // Una sola mossa terminale per round. Un errore di rete si recupera al
  // prossimo aggiornamento della stanza, senza ripetere mosse già scadute.
  Future<void> _inviaFinale(Map<String, dynamic> dati) async {
    if (!mounted || _invioFinale || !_stessoRound(dati)) return;
    _invioFinale = true;
    if (_finaleDaConfermare == null) setState(() => _finaleDaConfermare = dati);
    final (j, errore) = await g.account.accOnline('stanza-mossa', dati);
    if (!mounted || !identical(_finaleDaConfermare, dati)) return;
    _invioFinale = false;
    if (errore == null && j?['ok'] == true) {
      setState(() => _finaleDaConfermare = null);
    }
  }

  Future<void> _crea(String modo) => _esegui(() async {
    final base = [...g.catalogo.liberi.where((e) => !e.parola.contains(' '))]..shuffle(math.Random());
    if (base.isEmpty) {
      setState(() => _errore = tr('Catalogo non disponibile.'));
      return;
    }
    final ord = base.take(40).toList()
      ..sort((a, b) => Progressi.valoreDifficolta(g.difficoltaDi(a)).compareTo(Progressi.valoreDifficolta(g.difficoltaDi(b))));
    final quanti = modo == 'battaglia' ? 5 : 3;
    // dal più facile al più difficile, presi a intervalli regolari
    final enigmi = [for (var i = 0; i < quanti; i++) ord[(i * (ord.length - 1) / math.max(1, quanti - 1)).round()].id];
    await _apri('stanza-crea', {'modo': modo, 'enigmi': enigmi});
  });

  Future<void> _entra() => _esegui(() async {
    final c = _codice.text.replaceAll(RegExp(r'\D'), '');
    if (c.length != 5) {
      setState(() => _errore = tr('Il codice ha 5 cifre.'));
      return;
    }
    FocusScope.of(context).unfocus();
    await _apri('stanza-entra', {'codice': c});
  });

  Future<void> _apri(String rotta, Map<String, dynamic> dati) async {
    final account = g.account;
    final (j, e) = await account.accOnline(rotta, dati);
    final stanza = j?['stanza'];
    if (!mounted) {
      // Uscita durante l'attesa: non lasciare un posto occupato sul server.
      if (stanza is Map && stanza['codice'] != null) {
        await account.accOnline('stanza-esci', {'codice': stanza['codice']});
      }
      return;
    }
    if (e != null || stanza is! Map) {
      setState(() => _errore = e ?? tr('Errore del server.'));
      return;
    }
    setState(() => _s = Map<String, dynamic>.from(stanza));
    if (widget.perClub && rotta == 'stanza-crea') {
      account.acc('club-stanza', {'codice': _s!['codice']});
    }
    _segui();
  }

  /// Appena il round in corso parte, si apre la partita su quell'enigma.
  Future<void> _forseGioca() async {
    final s = _s!;
    final round = (s['round'] as num).toInt();
    if (!Ritmo.inPrimoPiano || _inPartita || s['finito'] == true || round < 0 || round <= _roundGiocato || (s['attesa'] as num) > 0) return;
    final e = g.catalogo.liberi.where((x) => x.id == s['enigma']).firstOrNull;
    if (e == null) return;
    _inPartita = true;
    _roundGiocato = round;
    final codice = s['codice'];
    void invia(Partita p, {bool arreso = false}) {
      final dati = <String, dynamic>{
        'codice': codice,
        'round': round,
        'enigma': e.id,
        'best': p.migliore,
        'risolta': p.risolta,
        if (p.risolta && p.tentativi.isNotEmpty) 'parola': p.tentativi.last.parola,
        if (arreso) 'arreso': true,
      };
      if (p.risolta || arreso) {
        unawaited(_inviaFinale(dati));
      } else {
        g.account.accOnline('stanza-mossa', dati);
      }
    }

    final fineRound = ValueNotifier(false);
    _fineRound = fineRound;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, fineRound: fineRound,
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '${s['modo'] == '2v2' ? '2 CONTRO 2' : 'BATTAGLIA'} · ${round + 1}/${s['totale']}',
        limite: Duration(seconds: math.max(1, (s['resta'] as num).toInt())),
        sopra: ValueListenableBuilder<Map<String, dynamic>?>(
          valueListenable: _diretta,
          builder: (context, stato, child) => BarraStanza(stanza: stato ?? s, round: round),
        ),
        onMossa: invia,
        onFine: (p) {
          // La soluzione viene già inviata da onMossa, senza aspettare i premi.
          if (!p.risolta) invia(p, arreso: true);
        },
      ),
    ));
    _fineRound = null;
    fineRound.dispose();
    _inPartita = false;
    if (mounted && _s?['finito'] != true) _aggiorna();
  }

  Widget _inizio() => ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
        if (!g.account.registrato) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(
          g.account.nickOnline.isEmpty ? tr('Crea un account per salvare vittorie e classifica.')
            : tr('Giochi come @{nick}. Crea un account per salvare vittorie e classifica.', {'nick': g.account.nickOnline}),
          style: const TextStyle(color: kOroChiaro))),
        Wrap(spacing: 8, runSpacing: 4, children: [
          for (final (codice, titolo) in [(false, tr('Crea stanza')), (true, tr('Entra con codice'))])
            ChoiceChip(label: Text(titolo), selected: _conCodice == codice,
              onSelected: (_) => setState(() { _conCodice = codice; _errore = null; })),
        ]),
        const SizedBox(height: 12),
        if (!_conCodice) ...[
        CartaDestinazione(titolo: tr('2 contro 2'), principale: true,
          descrizione: tr('Quattro giocatori, 3 enigmi. A ogni enigma si sommano i punti dei compagni. Vince chi conquista più enigmi.'),
          arte: kImgArte('lanterne'), icona: Icons.groups_2_rounded, accento: kCiano,
          azione: tr('Crea la stanza'), onTap: () => _crea('2v2')),
        const SizedBox(height: 14),
        CartaDestinazione(titolo: tr('Battaglia'), descrizione: tr('Da 3 a 10 giocatori, 5 enigmi. I primi tre guadagnano 10, 8 e 6 punti. Vince chi totalizza più punti.'),
          arte: kImgArte('arena'), icona: Icons.military_tech_rounded,
          azione: tr('Crea la battaglia'), onTap: () => _crea('battaglia')),
        ] else ...[
        Semantics(header: true, child: Text(tr('Codice della stanza'), style: serif(18))),
        const SizedBox(height: 6),
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextField(
              controller: _codice,
              textAlign: TextAlign.center,
              textInputAction: TextInputAction.go,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) { if (_errore != null) setState(() => _errore = null); },
              onSubmitted: (_) => _entra(),
              keyboardType: TextInputType.number,
              maxLength: 5,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              style: const TextStyle(color: kTesto, fontSize: 20, letterSpacing: 6),
              decoration: InputDecoration(
                hintText: '00000',
                prefixIcon: const Icon(Icons.key_rounded, color: kOroChiaro),
                suffixIcon: const SizedBox.square(dimension: 48),
                filled: true,
                fillColor: const Color(0xFF15122C),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          const SizedBox(height: 8),
          PulsanteOro(tr('Entra'), altezza: 50, dimensione: 15, onTap: _entra),
        ]),
        ],
      ]);

  Widget _riga(Map giocatore, {int? posizione}) {
    final squadra = _s!['modo'] == '2v2' ? giocatore['squadra'] : null;
    final io = giocatore['io'] == true;
    final colore = squadra == 'A' ? kCiano : squadra == 'B' ? const Color(0xFFFFBBAA)
        : switch (posizione) {
            1 => kOroChiaro, 2 => const Color(0xFFDCE4FF),
            3 => const Color(0xFFFFBF96), _ => kSmorto,
          };
    return Container(
      key: ValueKey(giocatore['nick']),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: io ? const Color(0xFF353053) : const Color(0xF114152C),
        border: Border.all(color: io ? kBordoOro : Colors.transparent),
      ),
      child: Row(children: [
        if (_s!['modo'] == '2v2' || posizione != null) ...[
          Container(
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
              color: colore.withAlpha(30)),
            child: Center(child: CambioArena(valore: -(posizione ?? 0),
              child: Text(posizione == null ? '$squadra' : '$posizione',
                style: TextStyle(color: colore, fontWeight: FontWeight.w800)))),
          ),
          const SizedBox(width: 8),
        ],
        Expanded(child: Text("@${giocatore['nick']}${io ? ' · ${tr('TU')}' : ''}${giocatore['uscito'] == true ? ' · ${tr('uscito')}' : ''}",
            style: TextStyle(color: io ? kOroChiaro : kTesto, fontWeight: io ? FontWeight.w800 : FontWeight.w500))),
        if (posizione != null) ...[
          const SizedBox(width: 6),
          CambioArena(valore: giocatore['punti'] ?? 0,
            child: Text("${giocatore['punti']} pt", style: TextStyle(color: colore, fontWeight: FontWeight.w700))),
        ],
      ]),
    );
  }

  Widget _stanza() {
    final s = _s!;
    final gioc = [for (final x in s['giocatori'] as List) Map<String, dynamic>.from(x as Map)];
    final round = (s['round'] as num).toInt();
    final esiti = [for (final x in s['esiti'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final due = s['modo'] == '2v2';
    final fine = s['finito'] == true;
    final io = gioc.where((x) => x['io'] == true).firstOrNull;
    final compagno = gioc.where((x) => x['io'] != true && x['squadra'] == io?['squadra']).firstOrNull;
    final presenti = gioc.where((x) => x['uscito'] != true).toList();
    final mancanti = math.max(0, (due ? 4 : 3) - presenti.length);
    int squadra(String q) => gioc.where((x) => x['squadra'] == q).fold<int>(0, (t, x) => math.max(t, (x['punti'] as num).toInt()));
    bool haVinto(Map x) => fine && s['vince'] != '-' && s['vince'] == x[due ? 'squadra' : 'nick'];
    final vittoria = io != null && haVinto(io);
    final ord = [...gioc]..sort((a, b) {
      // Nei ritiri prevale il vincitore comunicato dal server, anche se era in svantaggio.
      if (haVinto(a) != haVinto(b)) return haVinto(a) ? -1 : 1;
      final punti = (b['punti'] as num).compareTo(a['punti'] as num);
      if (punti != 0) return punti;
      if (due) return a['squadra'].toString().compareTo(b['squadra'].toString());
      return gioc.indexOf(a).compareTo(gioc.indexOf(b));
    });
    final risultato = tr('Squadra A {squadra}  ·  Squadra B {squadra2}  (enigmi vinti)',
        {'squadra': squadra('A'), 'squadra2': squadra('B')});
    return ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
      if (!fine) Pannello(
        child: Column(children: [
          Text(due ? tr('2 contro 2') : tr('Battaglia'), style: serif(22)),
          const SizedBox(height: 4),
          GestureDetector(
            onTap: () => Clipboard.setData(ClipboardData(text: '${s['codice']}')),
            child: Text(tr('Codice {codice}', {'codice': s['codice']}), style: serif(30, color: kOro, spacing: .3)),
          ),
          Text(
              round < 0
                  ? tr('Dai il codice agli altri. {testo}', {'testo': due ? tr('Servono 4 giocatori.') : tr('Da 3 a 10 giocatori.')})
                  : (s['attesa'] as num) > 0
                          ? tr('Enigma {v} di {totale} tra {attesa} s…', {'v': round + 1, 'totale': s['totale'], 'attesa': s['attesa']})
                          : tr('Enigma {v} di {totale} in corso · {resta} s', {'v': round + 1, 'totale': s['totale'], 'resta': s['resta']}),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kSmorto)),
        ]),
      ),
      const SizedBox(height: 12),
      if (fine)
        TestataEsito(
          vittoria: vittoria,
          titolo: s['vince'] == '-' ? tr('Pareggio!') : due
              ? tr('Vince la squadra {vince}!', {'vince': s['vince']})
              : tr('Vince @{vince}!', {'vince': s['vince']}),
          dettaglio: due
              ? Semantics(label: risultato, excludeSemantics: true,
                  child: _PodioStanza([
                    for (final q in ['A', 'B'])
                      (nome: q, valore: '${squadra(q)}',
                        livello: s['vince'] == '-' ? 2 : s['vince'] == q ? 1 : 3,
                        tinta: q == 'A' ? kCiano : const Color(0xFFFFBBAA)),
                  ]))
              : Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(tr('Battaglia'), style: const TextStyle(color: kSmorto, fontWeight: FontWeight.w600)),
                  if (ord.length >= 3 && s['vince'] != '-' && s['motivo'] != 'ritiro')
                    _PodioStanza([
                      for (final i in [1, 0, 2])
                        (nome: "@${ord[i]['nick']}", valore: "${ord[i]['punti']} pt", livello: i + 1,
                          tinta: const [kOroChiaro, Color(0xFFDCE4FF), Color(0xFFFFBF96)][i]),
                    ]),
                ]),
        ),
      if (fine) const SizedBox(height: 10),
      if (s['finito'] == true && s['motivo'] == 'ritiro')
        Padding(
          padding: EdgeInsets.only(bottom: 10),
          child: Text(tr('Gli avversari hanno lasciato la partita.'),
              textAlign: TextAlign.center, style: TextStyle(color: kOroChiaro)),
        ),
      if (due && round >= 0 && !fine)
        CambioArena(valore: risultato,
          child: Text(risultato, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro))),
      if (due && compagno != null)
        Padding(padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text("${tr('Compagno')} · @${compagno['nick']}", textAlign: TextAlign.center,
            style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700))),
      if (round < 0) _TavoloStellare(giocatori: presenti, posti: due ? 4 : 10),
      Semantics(header: true, child: Text(round < 0 ? tr('Nella stanza') : tr('Classifica'), style: serif(19))),
      const SizedBox(height: 6),
      if (round < 0)
        for (final x in gioc) _riga(x)
      else
        for (final (i, x) in ord.indexed) _riga(x, posizione: due ? null : i + 1),
      if (round < 0 && s['ioHost'] == true) ...[
        const SizedBox(height: 14),
        Text(mancanti == 0 ? tr('Il tavolo è pronto') :
          tr('Mancano {mancanti} {testo}. Se avvii ora, il tavolo si completa con altri giocatori.', {'mancanti': mancanti, 'testo': trN(mancanti, 'giocatore', 'giocatori')}),
          textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
        const SizedBox(height: 7),
        PulsanteOro(tr('Avvia la partita'), onTap: () => _esegui(() => _chiama('stanza-avvia'))),
      ],
      if (round < 0 && s['ioHost'] != true)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(tr('Aspetta che @{host} avvii la partita.', {'host': s['host']}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
        ),
      if (_finaleDaConfermare != null)
        Semantics(liveRegion: true, child: Text(tr('Una mossa è in attesa di conferma.'),
          textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)))
      else if (!_inPartita && round >= 0 && s['finito'] != true && (s['attesa'] as num) == 0 && round == _roundGiocato)
        Padding(
          padding: EdgeInsets.only(top: 12),
          child: Text(tr('Hai finito questo enigma: aspetta gli altri.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto)),
        ),
      for (final e in esiti.reversed)
        Pannello(
          margin: const EdgeInsets.only(top: 12),
          opaco: true,
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text(tr('Enigma {e}{testo}', {'e': (e['round'] as num) + 1,
                'testo': due ? ' · A ${e['A']} – B ${e['B']}' : ''}),
                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
              if (due && e['vince'] == '-')
                Text(tr('Pareggio!'), style: const TextStyle(color: kSmorto))
              else if (due && e['vince'] != null)
                Semantics(label: tr('Vince la squadra {vince}!', {'vince': e['vince']}), excludeSemantics: true,
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.star_rounded, size: 18, color: kOro),
                    const SizedBox(width: 3),
                    Text('${e['vince']}', style: const TextStyle(color: kOro, fontWeight: FontWeight.w800)),
                  ])),
            ]),
            const SizedBox(height: 6),
            for (final r in (e['righe'] as List).cast<Map>())
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(children: [
                  if (due) Text("${r['squadra'] ?? ''}  ",
                    style: TextStyle(color: r['squadra'] == 'A' ? kCiano : const Color(0xFFFFAAAA))),
                  Expanded(child: Text("@${r['nick']}", style: TextStyle(
                    color: r['nick'] == io?['nick'] ? kOroChiaro : kTesto))),
                  Text(r['valore'] >= 100 ? tr('trovata') : "${r['valore']}%",
                    style: const TextStyle(color: kTesto)),
                  const SizedBox(width: 8),
                  Text(due ? "${r['valore']} pt" : "+${r['punti']} pt",
                    style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                ]),
              ),
          ]),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: g, titolo: tr('Stanze')),
              if (_occupato) Semantics(liveRegion: true, child: movimentoArena(context)
                  ? LinearProgressIndicator(semanticsLabel: tr('Caricamento…'), color: kOro)
                  : Text(tr('Caricamento…'), style: const TextStyle(color: kOroChiaro))),
              if (_errore != null) Semantics(liveRegion: true, child: Padding(
                padding: const EdgeInsets.all(8),
                child: Text(_errore!, textAlign: TextAlign.center, style: const TextStyle(color: kArancio)))),
              // 16/12/2026: anche gli ospiti (senza account) giocano nelle stanze col codice, come nel duello online;
              // le stanze del club restano agli account. Interruttore admin «Duello online senza account».
              if (!g.account.registrato && widget.prova == null && (widget.perClub || g.account.ospitiSpenti))
                Expanded(child: InvitoAccount(g, tr('Accedi per creare una stanza o entrare con un codice.')))
              else
                Expanded(child: AbsorbPointer(absorbing: _occupato, child: _s == null ? _inizio() : _stanza())),
            ]),
          ),
        ),
      );
}

class _TavoloStellare extends StatelessWidget {
  final List<Map<String, dynamic>> giocatori;
  final int posti;
  const _TavoloStellare({required this.giocatori, required this.posti});

  @override
  Widget build(BuildContext context) => SizedBox(height: 160, child: Stack(alignment: Alignment.center, children: [
    FractionallySizedBox(widthFactor: .82, heightFactor: .78, child: DecoratedBox(
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(80), border: Border.all(color: kBordoOro),
        image: DecorationImage(image: AssetImage(kImgArte('osservatorio')), fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Color(0xBB17132C), BlendMode.srcATop))))),
    Text('${giocatori.length}/$posti', style: serif(21, color: kOroChiaro)),
    for (var i = 0; i < posti; i++)
      Align(alignment: Alignment(.87 * math.sin(2 * math.pi * i / posti), -.88 * math.cos(2 * math.pi * i / posti)),
        child: AnimatedSwitcher(duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 320),
          child: Tooltip(key: ValueKey((i, i < giocatori.length ? giocatori[i]['nick'] : null)),
            message: i < giocatori.length ? '@${giocatori[i]['nick']}' : tr('Posto libero'),
            child: Container(width: 30, height: 30, alignment: Alignment.center,
              decoration: BoxDecoration(shape: BoxShape.circle, color: kInchiostro,
                border: Border.all(color: i < giocatori.length ? kOroChiaro : kSmorto),
                boxShadow: [if (i < giocatori.length) const BoxShadow(color: kOro, blurRadius: 8)]),
              child: Icon(i < giocatori.length ? Icons.star_rounded : Icons.star_border_rounded,
                color: i < giocatori.length ? kOroChiaro : kSmorto, size: 18))))),
  ]));
}

/// Un solo aggiornamento della stanza alimenta anche la barra. Alla fine
/// lasciamo che il normale riepilogo della parola restituisca il controllo
/// alla classifica, senza aprire un secondo dialogo sopra il primo.
class BarraStanza extends StatelessWidget {
  final Map<String, dynamic> stanza;
  final int round;
  const BarraStanza({super.key, required this.stanza, required this.round});

  @override
  Widget build(BuildContext context) {
    if (stanza['finito'] == true || stanza['round'] != round) {
      return Center(child: TextButton.icon(
        icon: const Icon(Icons.leaderboard_outlined),
        label: Text(tr('Classifica')),
        onPressed: () {
          if (ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
        },
      ));
    }
    final giocatori = (stanza['giocatori'] as List).cast<Map>();
    final io = giocatori.where((x) => x['io'] == true).firstOrNull;
    final altri = giocatori.where((x) => x['io'] != true).toList();
    final due = stanza['modo'] == '2v2';
    final compagno = due ? altri.where((x) => x['squadra'] == io?['squadra']).firstOrNull : null;
    final rivali = altri.where((x) => x != compagno).toList();
    final resta = (stanza['resta'] as num?)?.toInt();

    Widget scheda(Map x, Color colore) {
      final risolta = x['risolta'] == true && x['uscito'] != true;
      final valore = x['uscito'] == true ? '–' : x['risolta'] == true ? '✓'
          : formattaPct((x['best'] as num? ?? 0).toDouble());
      final nick = x['nick'].toString();
      final descrizione = "@$nick · ${x['uscito'] == true ? tr('uscito') : risolta ? tr('trovata') : valore}";
      return Semantics(label: descrizione, excludeSemantics: true, child: Tooltip(
        message: descrizione,
        child: Container(
          margin: const EdgeInsets.all(2),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Color.alphaBlend(colore.withAlpha(risolta ? 68 : 30), const Color(0xFF15122C)),
              const Color(0xFF15122C),
            ]),
            border: Border.all(color: colore.withAlpha(risolta ? 220 : 110)), borderRadius: BorderRadius.circular(10)),
          child: Row(children: [
            Expanded(child: Text(nick, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: kTesto, fontSize: 12))),
            const SizedBox(width: 4),
            CambioArena(valore: valore,
              child: Text(valore, style: TextStyle(color: colore, fontWeight: FontWeight.w700, fontSize: 12))),
          ]),
        ),
      ));
    }

    return LayoutBuilder(builder: (context, box) {
      final colonne = box.maxWidth >= MediaQuery.textScalerOf(context).scale(137) * 2 ? 2 : 1;
      final larghezza = box.maxWidth / colonne;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (stanza['avvisoRete'] case final String avviso)
          Semantics(liveRegion: true, child: Text(avviso, textAlign: TextAlign.center,
            style: const TextStyle(color: kArancio, fontSize: 13))),
        if (resta != null && resta <= 10 && resta > 0)
          ExcludeSemantics(child: RepaintBoundary(child: TweenAnimationBuilder<double>(
            tween: Tween(begin: resta / 10, end: resta / 10),
            duration: movimentoArena(context) ? const Duration(milliseconds: 420) : Duration.zero,
            builder: (_, v, child) => LinearProgressIndicator(
              minHeight: 3, value: v.clamp(0, 1).toDouble(),
              color: resta <= 5 ? const Color(0xFFFF897B) : kArancio,
              backgroundColor: const Color(0xFF3B263D)),
          ))),
        if (compagno != null)
          Row(children: [
            const Icon(Icons.group_rounded, color: kCiano, size: 18),
            const SizedBox(width: 4),
            Flexible(child: Text("${tr('Compagno')} · ${io?['squadra']}",
              style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700, fontSize: 12))),
            Expanded(flex: 2, child: scheda(compagno, kCiano)),
          ]),
        if (rivali.isNotEmpty)
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.textScalerOf(context).scale(64)),
            child: SingleChildScrollView(
              primary: false,
              child: Wrap(children: [
                for (final x in rivali)
                  SizedBox(width: larghezza, child: scheda(x, due ? const Color(0xFFFFBBAA) : kOroChiaro)),
              ]),
            ),
          ),
      ]);
    });
  }
}

/// Il podio usa sempre l'ordine ufficiale, senza ricalcolare i punteggi.
/// Per i nomi completi e i caratteri grandi resta la classifica sottostante.
class _PodioStanza extends StatelessWidget {
  final List<({String nome, String valore, int livello, Color tinta})> posti;
  const _PodioStanza(this.posti);

  @override
  Widget build(BuildContext context) {
    final animato = movimentoArena(context);
    return ExcludeSemantics(child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final p in posti)
          Expanded(child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              if (p.livello == 1) const Icon(Icons.workspace_premium_rounded, color: kOroChiaro, size: 20),
              Text(p.nome, maxLines: 1, overflow: TextOverflow.ellipsis,
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: p.tinta)),
              const SizedBox(height: 4),
              RepaintBoundary(child: TweenAnimationBuilder<double>(
                tween: Tween(begin: animato ? 0 : 1, end: 1),
                duration: animato ? Duration(milliseconds: 720 - 85 * p.livello) : Duration.zero,
                curve: Curves.easeOutCubic,
                builder: (_, v, child) => ClipRect(
                  child: Transform.translate(offset: Offset(0, 60 * (1 - v)), child: child)),
                child: Container(
                  alignment: Alignment.topCenter,
                  padding: const EdgeInsets.fromLTRB(2, 6, 2, 5),
                  constraints: BoxConstraints(minHeight: 72.0 - 12 * p.livello),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [p.tinta.withAlpha(84), p.tinta.withAlpha(12)]),
                    border: Border.all(color: p.tinta.withAlpha(135)),
                  ),
                  child: FittedBox(fit: BoxFit.scaleDown,
                    child: Text(p.valore, style: const TextStyle(
                      color: kTesto, fontSize: 16, fontWeight: FontWeight.w800))),
                ),
              )),
            ]),
          )),
      ],
    ));
  }
}
