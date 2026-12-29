import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';

import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'tempo_stanza.dart';
import '../widget/cartiglio_arena.dart';
import '../widget/modalita/campo_parola.dart';
import '../widget/pista_duello.dart' show CambioArena;
import '../widget/tastiera.dart';

String get regoleIntesa => tr(
    '4 giocatori, 3 enigmi. Avete indizi diversi. Passa al compagno una sola parola già provata per enigma.');
String get regoleBluff => tr(
    'Da 3 a 10 giocatori, 5 enigmi. Rischia o chiedi un indizio. Dopo la rivelazione hai un solo tentativo.');

/// Il server determina indizi, passaggi e dichiarazioni. L'input appartiene
/// solo al round corrente (chiave stanza + turno + enigma nel genitore).
class RoundStanza extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> stanza;
  final Enigma enigma;
  final TempoStanza? tempo;
  final Future<bool> Function(Map<String, dynamic> mossa) invia;
  const RoundStanza(
      {super.key,
      required this.gioco,
      required this.stanza,
      required this.enigma,
      this.tempo,
      required this.invia});

  @override
  State<RoundStanza> createState() => _RoundStanzaState();
}

class _RoundStanzaState extends State<RoundStanza> {
  String _testo = '';
  String? _errore;
  bool _invio = false, _resa = false;
  String? _daPassare;
  String? _inAttesa;

  Map get _s => widget.stanza;
  bool get _intesa => _s['variante'] == 'intesa';
  Map get _dati => _s[_intesa ? 'intesa' : 'bluff'] as Map;
  bool get _scelta => !_intesa && _dati['fase'] == 'scelta';
  bool get _finito => _dati['finito'] == true;
  List<Map> get _giocatori => (_s['giocatori'] as List).cast<Map>();
  Map get _io => _giocatori.firstWhere((g) => g['io'] == true);
  Map? get _compagno => _giocatori
      .where((g) => g['io'] != true && g['squadra'] == _io['squadra'])
      .firstOrNull;
  List<String> get _tentativi =>
      (_dati['tentativi'] as List? ?? const []).whereType<String>().toList();
  bool get _scrive => !_finito && !_scelta && !_resa && _daPassare == null;

  @override
  void didUpdateWidget(RoundStanza oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Una lettura può confermare il passaggio dopo una risposta di rete persa.
    if (_dati['inviata'] != null) _daPassare = null;
    // Un invio di Intesa può essere arrivato anche se la risposta HTTP
    // è andata persa. Non cancellare una nuova bozza nel frattempo.
    if (_inAttesa != null && _tentativi.contains(_inAttesa)) {
      _inAttesa = null;
      _testo = '';
    }
  }

  Future<void> _manda(Map<String, dynamic> mossa) async {
    if (!mounted || _invio || _finito || widget.tempo?.value == 0) return;
    setState(() {
      _invio = true;
      if (_intesa && mossa['azione'] == null && mossa['parola'] is String) {
        _inAttesa = mossa['parola'];
      }
      _errore = null;
    });
    try {
      final ok = await widget.invia(mossa);
      if (mounted && ok) {
        if (mossa['parola'] != null && mossa['azione'] != 'passa') {
          _inAttesa = null;
          _testo = '';
        }
        _daPassare = null;
        _resa = false;
      }
    } finally {
      if (mounted) setState(() => _invio = false);
    }
  }

  void _modifica(String testo) {
    if (!mounted || !_scrive || _invio || testo.length > 40) return;
    setState(() {
      _errore = null;
      _inAttesa = null;
      _testo = testo;
    });
  }

  bool _cerca = false;
  Future<void> _prova() async {
    if (!mounted || !_scrive || _invio || _cerca) return;
    final testo = _testo.trim();
    if (testo.isEmpty) return;
    if (!_intesa) {
      // La sola risposta del Bluff si gioca alla conferma, senza
      // anticipare alcuna correzione o percentuale al giocatore.
      _manda({'azione': 'finale', 'parola': testo});
      return;
    }
    if (widget.gioco.sasd.daCercare(testo, widget.enigma)) {
      _cerca = true;
      await widget.gioco.cercaParola(testo, widget.enigma);
      _cerca = false;
      if (!mounted || !_scrive || _invio) return;
    }
    final r = widget.gioco.sasd.riconosci(widget.enigma, testo);
    final parola = r.parola ?? testo;
    if (_tentativi.contains(parola)) {
      setState(() => _errore = tr('Hai già provato questa parola.'));
      return;
    }
    _manda({'parola': parola, 'risolta': r.esatta});
  }

  Widget _riga(IconData icona, String testo, Color tinta) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icona, size: 18, color: tinta),
        const SizedBox(width: 8),
        Expanded(
            child: Text(testo,
                style: TextStyle(
                    color: tinta,
                    height: 1.28,
                    fontSize: 14,
                    fontWeight: FontWeight.w600))),
      ]));

  Widget _indizi() {
    final secondi = (_s['resta'] as num?)?.toInt() ?? 0;
    final indici = _intesa
        ? (_dati['indici'] as List).cast<int>().take(secondi <= 20 ? 3 : 2)
        : [0, 1, if (!_scelta && _dati['scelta'] == 'indizio') 2];
    return CartiglioArena(
        sinistra: _intesa ? kCiano : kArancio,
        destra: kOroChiaro,
        arte: _intesa ? 'lanterne' : 'arena',
        turno: _s['round'],
        totale: _s['totale'],
        padding: const EdgeInsets.fromLTRB(13, 15, 13, 12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (final i in indici)
            if (i >= 0 && i < widget.enigma.indizi.length)
              _riga(
                  i == indici.first
                      ? Icons.auto_awesome_rounded
                      : Icons.diamond_outlined,
                  widget.enigma.indizi[i],
                  i == indici.last && indici.length == 3 ? kOroChiaro : kTesto),
        ]));
  }

  List<Widget> _bluff() {
    final scelta = _dati['scelta'];
    final rischia = scelta == 'rischia';
    if (_scelta) {
      return [
        _indizi(),
        const SizedBox(height: 10),
        Pannello(
            opaco: true,
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (scelta == null) ...[
                    Text(
                        tr('Scegli in segreto. Se aspetti, ricevi un indizio.'),
                        style: const TextStyle(color: kTesto)),
                    const SizedBox(height: 12),
                    PulsanteOro("${tr('Rischio')}  ·  +15 / −5",
                        onTap: () => _manda({'azione': 'rischia'})),
                    const SizedBox(height: 8),
                    OutlinedButton(
                        onPressed: () => _manda({'azione': 'indizio'}),
                        child: Text("${tr('Indizio')}  ·  +10 / 0")),
                  ] else ...[
                    _riga(Icons.lock_outline_rounded,
                        rischia ? tr('Rischio') : tr('Indizio'), kOroChiaro),
                    Text(tr('Scelta segreta. Attendi gli altri.'),
                        style: const TextStyle(color: kTesto)),
                  ],
                ])),
      ];
    }
    final nomi = (_dati['dichiarati'] as List? ?? const [])
        .map((n) => '@$n')
        .join(' · ');
    return [
      Semantics(
          liveRegion: true,
          child: Pannello(
              opaco: true,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              child: _riga(
                  Icons.style_outlined,
                  nomi.isEmpty
                      ? tr('Nessuno ha rischiato.')
                      : tr('Chi rischia · {nomi}', {'nomi': nomi}),
                  kOroChiaro))),
      const SizedBox(height: 7),
      _indizi(),
      const SizedBox(height: 7),
      Text("${tr('Un solo tentativo')}  ·  ${rischia ? '+15 / −5' : '+10 / 0'}",
          textAlign: TextAlign.center,
          style:
              const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
    ];
  }

  List<Widget> _intesaInCorso() {
    final passata = _dati['inviata'], ricevuta = _dati['ricevuta'];
    final compagno = _compagno;
    final passa = passata == null &&
        compagno != null &&
        compagno['uscito'] != true &&
        compagno['risolta'] != true;
    final ultimo = _dati['ultimo'] as Map?;
    final tentativi = _tentativi.reversed.toList();
    return [
      Pannello(
          opaco: true,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: Column(children: [
            if (compagno != null)
              _riga(
                  Icons.group_outlined,
                  "@${compagno['nick']}  ·  ${compagno['uscito'] == true ? tr('uscito') : compagno['risolta'] == true ? tr('trovata') : formattaPct((compagno['best'] as num? ?? 0).toDouble())}",
                  kCiano),
            if (ricevuta != null)
              Semantics(
                  liveRegion: true,
                  child: _riga(
                      Icons.south_west_rounded,
                      tr('Hai ricevuto «{parola}»', {'parola': ricevuta}),
                      kOroChiaro)),
            if (passata != null)
              _riga(Icons.north_east_rounded,
                  tr('Hai passato «{parola}»', {'parola': passata}), kSmorto),
          ])),
      const SizedBox(height: 6),
      _indizi(),
      const SizedBox(height: 6),
      if (ultimo != null)
        Semantics(
            liveRegion: true,
            child: Pannello(
                opaco: true,
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: _riga(
                    Icons.star_rounded,
                    "${ultimo['parola']} · ${formattaPct((ultimo['best'] as num).toDouble())}",
                    kOroChiaro))),
      if (passa && tentativi.isNotEmpty) ...[
        const SizedBox(height: 6),
        Text(tr('Passa una parola al compagno'),
            style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
        SizedBox(
            height: MediaQuery.textScalerOf(context).scale(14) + 38,
            child: ListView.separated(
                key: ValueKey(tentativi.first),
                scrollDirection: Axis.horizontal,
                itemCount: tentativi.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (context, i) => ActionChip(
                    avatar: const Icon(Icons.forward_to_inbox_outlined,
                        size: 16, color: kCiano),
                    label: Text(tentativi[i]),
                    onPressed: () =>
                        setState(() => _daPassare = tentativi[i])))),
      ] else if (ultimo == null && (_s['resta'] as num) > 20)
        Text(tr('Ultimo indizio in comune a 20 secondi dalla fine.'),
            style: const TextStyle(color: kSmorto)),
      TextButton(
          onPressed: () => setState(() => _resa = true),
          child: Text(tr('Abbandona'))),
    ];
  }

  Widget _esito() {
    final trovata = _intesa ? _io['risolta'] == true : _dati['risolta'] == true;
    return Pannello(
        opaco: true,
        child: Column(children: [
          Icon(
              trovata
                  ? Icons.auto_awesome_rounded
                  : Icons.hourglass_bottom_rounded,
              color: kOroChiaro,
              size: 28),
          const SizedBox(height: 10),
          if (trovata) Text(tr('Hai trovato la parola'), style: serif(20)),
          if (!_intesa)
            Text(
                _dati['scelta'] == 'rischia'
                    ? (trovata ? '+15 pt' : '−5 pt')
                    : (trovata ? '+10 pt' : '0 pt'),
                style: serif(20)),
          Text(tr('Hai finito questo enigma: aspetta gli altri.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kTesto)),
        ]));
  }

  Widget _conferma() {
    final p = _daPassare;
    return Pannello(
        opaco: true,
        child: Column(children: [
          Text(
              p == null
                  ? tr('Abbandonare questo enigma?')
                  : tr('Passare «{parola}»? Hai un solo invio.', {'parola': p}),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kTesto)),
          Wrap(spacing: 10, children: [
            TextButton(
                onPressed: () => setState(() {
                      _resa = false;
                      _daPassare = null;
                    }),
                child: Text(tr('Annulla'))),
            FilledButton(
                onPressed: () => _manda(p == null
                    ? {'arreso': true}
                    : {'azione': 'passa', 'parola': p}),
                child: Text(tr('Conferma'))),
          ])
        ]));
  }

  @override
  Widget build(BuildContext context) {
    final secondi = _scelta ? _dati['secondi'] : _s['resta'];
    final titolo = _intesa ? tr('Intesa') : tr('Bluff');
    return LayoutBuilder(builder: (context, box) {
      final tastiera = _scrive && box.maxHeight >= 330;
      return Column(children: [
        Expanded(
            child: ListView(
                key: ValueKey((_finito, _scelta, _resa, _daPassare)),
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                children: [
              Row(children: [
                Expanded(
                    child: Text(
                        "$titolo  ·  ${(_s['round'] as int) + 1}/${_s['totale']}",
                        style: serif(18))),
                Icon(Icons.hourglass_top_rounded, color: kOroChiaro, size: 16),
                if (widget.tempo case final tempo?)
                  ValueListenableBuilder<int>(
                    valueListenable: tempo,
                    builder: (_, sec, __) => _conto(sec),
                  )
                else
                  _conto(secondi),
              ]),
              const SizedBox(height: 6),
              CambioArena(
                  valore: (_scelta, _finito, _dati['scelta']),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (_finito)
                          _esito()
                        else if (!_scrive && !_scelta)
                          _conferma()
                        else if (_intesa)
                          ..._intesaInCorso()
                        else
                          ..._bluff(),
                      ])),
              if (_scrive && !tastiera) ..._input(32),
            ])),
        if (tastiera) ..._input(box.maxHeight < 560 ? 32 : 48),
      ]);
    });
  }

  Widget _conto(int sec) => Text(sec == 0 ? tr('In attesa…') : ' $sec s',
      style: TextStyle(
          color: sec > 0 && sec <= 5 ? const Color(0xFFFF9B9B) : kOroChiaro,
          fontWeight: FontWeight.w700,
          fontFeatures: const [
            FontFeature.liningFigures(),
            FontFeature.tabularFigures()
          ]));

  List<Widget> _input(double altezza) => [
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
            child: CampoParola(
                parola: _testo,
                invito: _intesa
                    ? tr('Scrivi una parola…')
                    : tr('Un solo tentativo'),
                errore: _errore)),
        Tastiera(
            aFondo: true,
            attiva: !_invio,
            altezzaTasto: altezza,
            onLettera: (l) => _modifica(_testo + l),
            onCancella: () => _modifica(
                _testo.isEmpty ? '' : _testo.substring(0, _testo.length - 1)),
            onDettata: (p) {
              _modifica(p);
              return false;
            },
            onInvio: _prova),
      ];
}
