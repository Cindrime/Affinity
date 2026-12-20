part of 'detective.dart';

const _rameVerbale = Color(0xFFFFCB98);
String _tv(String frase, [Map<String, Object?> valori = const {}]) =>
    testoVerbali(Lingua.codice.value, frase, valori);
String get _titoloVerbali => _tv('Il testimone bugiardo');

// Salvataggio separato dai casi di Surrexi. Un fascicolo può essere riaperto
// senza perdere il verdetto raggiunto, anche se si esce durante una rilettura.
Map<String, dynamic> _archivio(Gioco g) =>
    SegnalibroStorie.leggi(g, 'verbali-v1');

class _InvitoTestimone extends StatefulWidget {
  final Gioco gioco;
  const _InvitoTestimone({required this.gioco});
  @override
  State<_InvitoTestimone> createState() => _InvitoTestimoneState();
}

class _InvitoTestimoneState extends State<_InvitoTestimone> {
  @override
  Widget build(BuildContext context) {
    final verbali = verbaliPer(Lingua.codice.value);
    final stati = _archivio(widget.gioco);
    final risolti = verbali.where((c) => stati[c.id] == 2).length;
    final riprendi = verbali.any((c) => stati[c.id] == 1);
    return SuperficieTattile(
      borderRadius: BorderRadius.circular(14),
      onTap: () async {
        await Navigator.push<void>(
            context,
            MaterialPageRoute(
              builder: (_) => _Testimone(gioco: widget.gioco),
            ));
        if (mounted) setState(() {});
      },
      child: _FoglioCaso(
          child: Row(children: [
        const Icon(Icons.manage_search_rounded, color: _rameVerbale, size: 26),
        const SizedBox(width: 10),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_titoloVerbali, style: serif(19, color: kOroChiaro)),
          const SizedBox(height: 4),
          Text(
              '${riprendi ? tr('Riprendi') : _tv('Casi speciali')} · $risolti/${verbali.length}',
              style: const TextStyle(color: _rameVerbale, fontSize: 13)),
          const SizedBox(height: 4),
          Text(_tv('Trova la parola e smaschera chi mente.'),
              style: TextStyle(color: kTesto, fontSize: 13.5)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: kOroChiaro, size: 20),
      ])),
    );
  }
}

class _Testimone extends StatefulWidget {
  final Gioco gioco;
  const _Testimone({required this.gioco});
  @override
  State<_Testimone> createState() => _TestimoneState();
}

class _TestimoneState extends State<_Testimone> {
  final verbali = verbaliPer(Lingua.codice.value);
  late final _stati = _archivio(widget.gioco);
  late Verbale _caso;
  final _scagionati = <String>{};
  final _scorrimento = ScrollController();
  String _testo = '';
  String? _accusato, _errore;
  bool _scrive = false, _trovata = false, _risolto = false;
  int _tentativi = 0;

  @override
  void initState() {
    super.initState();
    _apri(verbali.firstWhere((v) => _stati[v.id] == 1,
        orElse: () => _prossimo ?? verbali.first));
  }

  @override
  void dispose() {
    _scorrimento.dispose();
    super.dispose();
  }

  Verbale? get _prossimo => verbali.where((v) => _stati[v.id] != 2).firstOrNull;
  void _inizio() {
    if (_scorrimento.hasClients) _scorrimento.jumpTo(0);
  }

  void _apri(Verbale v, {bool rigioca = false}) {
    _caso = v;
    _risolto = !rigioca && _stati[v.id] == 2;
    _trovata = _risolto || (!rigioca && _stati[v.id] == 1);
    _scrive = false;
    _accusato = _errore = null;
    _testo = '';
    _tentativi = 0;
    _scagionati.clear();
    _inizio();
  }

  void _salva(int fase) {
    if (_stati[_caso.id] == 2) return;
    _stati[_caso.id] = fase;
    SegnalibroStorie.scrivi(widget.gioco, 'verbali-v1', _stati);
  }

  void _prova() {
    if (!_scrive || _trovata) return;
    final risposta = senzaAccenti(normalizza(_testo));
    if (risposta.isEmpty) return;
    setState(() {
      _testo = '';
      if (!_caso.accetta(risposta)) {
        _tentativi++;
        final invito = _tentativi < 2
            ? tr('Riprova')
            : _tv('Inizia con {lettera}',
                {'lettera': _caso.parola[0].toUpperCase()});
        _errore = "$invito · ${_tv('{n} lettere', {'n': _caso.lettere})}";
        Effetti.vibra(1);
        return;
      }
      _trovata = true;
      _scrive = false;
      _errore = null;
      _salva(1);
      Effetti.suono('indizio');
      _inizio();
    });
  }

  void _accusa() {
    if (!_trovata || _risolto || _accusato == null) return;
    setState(() {
      if (_accusato == _caso.mente) {
        _risolto = true;
        _salva(2);
        Effetti.vibra(3);
        Effetti.suono('trovata');
      } else {
        _scagionati.add(_accusato!);
        _errore = _tv(
            '{nome} dice la verità. Rileggi la prova.', {'nome': _accusato});
        _accusato = null;
        Effetti.vibra(1);
      }
      _inizio();
    });
  }

  Future<void> _fascicoli() async {
    final scelto = await showModalBottomSheet<Verbale>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: kPannello,
      builder: (c) => SafeArea(
          child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 14),
              children: [
            Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 12, 8),
                child: Text(_titoloVerbali, style: serif(20))),
            for (final v in verbali)
              ListTile(
                selected: v == _caso,
                selectedColor: kOro,
                leading: Icon(
                    switch (_stati[v.id]) {
                      2 => Icons.verified_rounded,
                      1 => Icons.find_in_page_rounded,
                      _ => Icons.folder_outlined
                    },
                    color: _rameVerbale),
                title: Text(v.titolo, style: serif(17)),
                subtitle: Text(
                    switch (_stati[v.id]) {
                      2 => _tv('Risolto'),
                      1 => tr('Parola trovata'),
                      _ => _tv('Da indagare')
                    },
                    style: const TextStyle(color: kSmorto)),
                onTap: () => Navigator.pop(c, v),
              ),
          ])),
    );
    if (!mounted || scelto == null || scelto == _caso) return;
    setState(() => _apri(scelto));
  }

  @override
  Widget build(BuildContext context) {
    void chiudiTastiera() => setState(() => _scrive = false);
    return PopScope(
      canPop: !_scrive,
      onPopInvokedWithResult: (fatto, _) {
        if (!fatto && _scrive) chiudiTastiera();
      },
      child: Scaffold(
          body: Cosmo(
              scena: 'cittadella',
              lettura: true,
              accento: _rameVerbale,
              child: SafeArea(
                child: Column(children: [
                  TestataScena(
                      arte: 'carta_detective',
                      child: Row(children: [
                        IconButton(
                            onPressed: _scrive
                                ? chiudiTastiera
                                : () => Navigator.pop(context),
                            tooltip: _scrive
                                ? _tv('Chiudi tastiera')
                                : tr('Torna ai casi'),
                            icon: Icon(
                                _scrive
                                    ? Icons.keyboard_hide_rounded
                                    : Icons.arrow_back,
                                color: kOroChiaro)),
                        Expanded(
                            child: Semantics(
                                header: true,
                                child: Text(_caso.titolo,
                                    style: serif(19, spacing: .015),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis))),
                        Tooltip(
                            message: _tv('Scegli un caso'),
                            child: TextButton(
                                onPressed: _fascicoli,
                                child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                          '${verbali.indexOf(_caso) + 1}/${verbali.length}',
                                          style: const TextStyle(
                                              color: _rameVerbale,
                                              fontSize: 13)),
                                      const Icon(Icons.expand_more_rounded,
                                          color: _rameVerbale, size: 18),
                                    ]))),
                      ])),
                  Expanded(child: LayoutBuilder(builder: (c, v) {
                    final compatto = v.maxHeight < 360;
                    final comandi = _comandi();
                    final lettura = ListView(
                        controller: _scorrimento,
                        padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                        children: [
                          _fascicolo(),
                          if (!_risolto)
                            Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                    _trovata
                                        ? _tv(
                                            'Chi mente? Tocca una deposizione.')
                                        : _tv(
                                            'Cinque testimoni. Uno solo mente.'),
                                    style: const TextStyle(
                                        color: kOroChiaro,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 13.5))),
                          if (!_risolto)
                            Pannello(
                                opaco: true,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 3),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      for (final (nome, frase)
                                          in _caso.voci) ...[
                                        if (nome != _caso.voci.first.$1)
                                          const Divider(
                                              height: 1,
                                              color: Color(0x33DEAE80)),
                                        _deposizione(nome, frase),
                                      ],
                                    ])),
                          if (_risolto) ...[
                            const SizedBox(height: 14),
                            _deposizione(
                                _caso.mente,
                                _caso.voci
                                    .firstWhere((v) => v.$1 == _caso.mente)
                                    .$2),
                            const SizedBox(height: 10),
                            Pannello(
                                opaco: true,
                                child: Text(_caso.spiegazione,
                                    style: const TextStyle(
                                        color: kTesto,
                                        fontSize: 15,
                                        height: 1.45))),
                            const SizedBox(height: 16),
                            TextButton(
                                onPressed: () =>
                                    setState(() => _apri(_caso, rigioca: true)),
                                child: Text(_tv('Rigioca il caso'))),
                          ],
                          if (compatto) comandi,
                        ]);
                    return compatto
                        ? lettura
                        : Column(children: [Expanded(child: lettura), comandi]);
                  })),
                ]),
              ))),
    );
  }

  Widget _fascicolo() => _FoglioCaso(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(
              _risolto
                  ? Icons.verified_rounded
                  : _trovata
                      ? Icons.lock_open_rounded
                      : Icons.history_edu_rounded,
              color: _rameVerbale,
              size: 18),
          const SizedBox(width: 7),
          Expanded(
              child: Semantics(
                  liveRegion: true,
                  child: Text(
                      _risolto
                          ? _tv('Caso risolto · {nome} ha mentito',
                              {'nome': _caso.mente})
                          : _trovata
                              ? "${tr('Parola trovata')} · ${_caso.parola}"
                              : _tv('La parola scomparsa'),
                      style: const TextStyle(
                          color: _rameVerbale,
                          fontWeight: FontWeight.w700,
                          fontSize: 13)))),
        ]),
        if (_trovata) ...[
          const SizedBox(height: 5),
          Text(_caso.documento, style: serif(18)),
        ],
        const SizedBox(height: 6),
        Text(_trovata ? _caso.prova : _caso.scena,
            style:
                const TextStyle(color: kTesto, fontSize: 14.5, height: 1.38)),
        if (_errore != null && _trovata)
          Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Semantics(
                  liveRegion: true,
                  child: Text(_errore!,
                      style: const TextStyle(color: kArancio, fontSize: 14)))),
      ]));

  Widget _deposizione(String nome, String frase) {
    final innocente = _scagionati.contains(nome);
    final scelto = _accusato == nome || _risolto;
    final tocco = _trovata && !_risolto && !innocente;
    return Semantics(
        selected: _trovata && !_risolto ? scelto : null,
        button: tocco,
        child: Material(
            color: scelto ? const Color(0xFF48293C) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: tocco
                  ? () => setState(() {
                        _accusato = nome;
                        _errore = null;
                      })
                  : null,
              child: Container(
                  constraints: const BoxConstraints(minHeight: 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
                  child: Row(children: [
                    Expanded(
                        child: Text.rich(TextSpan(
                            style: const TextStyle(
                                color: kTesto, fontSize: 14, height: 1.36),
                            children: [
                          TextSpan(
                              text: '$nome  ',
                              style: const TextStyle(
                                  color: _rameVerbale,
                                  fontWeight: FontWeight.w700)),
                          TextSpan(text: frase),
                        ]))),
                    if (_trovata)
                      Padding(
                          padding: const EdgeInsets.only(left: 4),
                          child: Icon(
                              _risolto
                                  ? Icons.cancel_outlined
                                  : innocente
                                      ? Icons.verified_user_rounded
                                      : scelto
                                          ? Icons.radio_button_checked_rounded
                                          : Icons
                                              .radio_button_unchecked_rounded,
                              color: innocente ? kCiano : _rameVerbale,
                              size: 19,
                              semanticLabel:
                                  innocente ? _tv('Scagionato') : null)),
                  ])),
            )));
  }

  Widget _comandi() {
    final prossimo = _prossimo;
    if (_scrive) {
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
            padding: const EdgeInsets.fromLTRB(12, 2, 12, 5),
            child: CampoParola(
                parola: _testo,
                invito: _tv('Quale oggetto?'),
                errore: _errore)),
        Tastiera(
            altezzaTasto: MediaQuery.sizeOf(context).height < 700 ? 34 : null,
            onLettera: (l) => setState(() {
                  if (_testo.length < 32) _testo += l;
                  _errore = null;
                }),
            onCancella: () => setState(() {
                  if (_testo.isNotEmpty)
                    _testo = _testo.substring(0, _testo.length - 1);
                  _errore = null;
                }),
            onInvio: _prova),
      ]);
    }
    return Padding(
        padding: const EdgeInsets.fromLTRB(14, 5, 14, 9),
        child: _risolto
            ? PulsanteOro(
                prossimo == null ? tr('Torna ai casi') : _tv('Prossimo caso'),
                onTap: () => prossimo == null
                    ? Navigator.pop(context)
                    : setState(() => _apri(prossimo)))
            : _trovata
                ? PulsanteOro(
                    _accusato == null
                        ? _tv('Scegli chi mente')
                        : _tv('Accusa {nome}', {'nome': _accusato}),
                    onTap: _accusato == null ? null : _accusa)
                : PulsanteOro(tr('Scrivi la parola'),
                    onTap: () => setState(() => _scrive = true)));
  }
}
