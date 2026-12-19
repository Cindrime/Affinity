part of 'espansioni.dart';

class SchermataStorie extends StatelessWidget {
  final Gioco gioco;
  @visibleForTesting
  final List<Map<String, dynamic>>? catalogoProva;
  const SchermataStorie({super.key, required this.gioco, this.catalogoProva});
  @override
  Widget build(BuildContext context) => EspansioniNegozio(
      gioco: gioco, storie: true, catalogoProva: catalogoProva);
}

class _FinaleDemo extends StatelessWidget {
  final Map<String, dynamic> pacchetto;
  const _FinaleDemo({required this.pacchetto});
  @override
  Widget build(BuildContext context) {
    final p = pacchetto,
        capitoli = _capitoliAlbum(p);
    final altre =
        capitoli.fold<int>(0, (n, c) => n + (c['tappe'] as num).toInt()) - 1;
    return AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFF1F1934),
        title: Text(tr('La prima scoperta'), style: serif(25)),
        content:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Image.asset(kImgArte(_arteAlbum(p)),
                  height: 100, fit: BoxFit.cover)),
          const SizedBox(height: 12),
          if (p['demo']?['dopo'] case final String dopo) Text(dopo,
              style: const TextStyle(height: 1.45)),
          if (capitoli.isNotEmpty)
            Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(tr('Prosegui in «{titolo}»', {'titolo': capitoli.first['titolo']}),
                    style: serif(20))),
          if (capitoli.length > 1)
            Text(tr('Poi scoprirai «{titolo}».', {'titolo': capitoli[1]['titolo']}),
                style: const TextStyle(color: kSmorto)),
          const SizedBox(height: 14),
          if (_prezzoAlbum(p) > 0) FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48), textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 15, fontWeight: FontWeight.w800)),
              onPressed: () => Navigator.pop(context, true),
              child: Text(
                  altre > 0 ? tr('Sblocca le altre {altre} tappe · {prezzoMonete} monete', {'altre': altre, 'prezzoMonete': p['prezzoMonete']})
                    : tr('Acquista · {costo} monete', {'costo': _prezzoAlbum(p)}),
                  textAlign: TextAlign.center)),
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(tr('Torna a Storie'), style: TextStyle(fontFamily:'AffinitySans'))),
        ]));
  }
}

extension _PaginaStorie on _EspansioniNegozioState {
  Future<void> _modalita(Widget pagina) async {
    if (widget.gioco.percorsoBloccato) return _avvisa(Gioco.avvisoPercorsoSolo);
    await Navigator.push(context, MaterialPageRoute(builder: (_) => pagina));
    if (mounted) await _carica();
  }

  Widget _paginaStorie(BuildContext context) {
    final g = widget.gioco;
    final account = g.account.registrato || widget.catalogoProva != null;
    final mie = _pacchetti.where((p) => p['possiede'] == true).toList();
    final daScoprire = _pacchetti
        .where((p) => p['possiede'] != true && p['stato'] == 'pronto')
        .toList();
    final lette = {
      for (final p in mie.where((e) => e['avventura'] is Map))
        p['id']: PercorsoStoria.di(g, p)
    };
    final ultima = SegnalibroStorie.ultima(g);
    final indagine = SegnalibroStorie.leggi(g, 'indagine');
    final viaggio = SegnalibroStorie.leggi(g, 'mondo');
    // I vecchi salvataggi incompleti non devono bloccare le altre storie.
    final caso = indagine['caso'] is Map && indagine['capitolo'] is int &&
        indagine['capitolo'] >= 0 ? indagine : const <String, dynamic>{};
    final mondo = viaggio['livello'] is int && viaggio['livello'] >= 0 &&
        viaggio['tema'] is String ? viaggio : const <String, dynamic>{};
    final aperte = mie
        .where((p) =>
            lette[p['id']]?.prossima != null && lette[p['id']]!.prossima >= 0)
        .toList()
      ..sort((a, b) => (b['progresso']?['aggiornato'] ?? '')
          .toString()
          .compareTo((a['progresso']?['aggiornato'] ?? '').toString()));
    final corrente = aperte.where((p) => p['id'] == ultima).firstOrNull ??
        aperte.where((p) => lette[p['id']]!.esplorate.isNotEmpty).firstOrNull ??
        aperte.firstOrNull;
    final anteprime = daScoprire.where((p) => p['demo'] is Map);
    final demo = anteprime.where((p) => p['demoGiocata'] == true && _prezzoAlbum(p) > 0).firstOrNull ??
        anteprime.where((p) => p['demoGiocata'] != true && _demo(p) != null).firstOrNull;
    void detective() => _modalita(SchermataDetective(gioco: g));
    void avventura({bool riprendi = false}) =>
        _modalita(SchermataAvventura(gioco: g, riprendi: riprendi));
    final scegliCaso = caso['caso'] is Map &&
        (ultima == 'detective' || corrente == null && ultima != 'mondi');
    final scegliMondo = mondo.isNotEmpty &&
        (ultima == 'mondi' || corrente == null && !scegliCaso);
    Widget? vetrina;
    if (scegliCaso) {
      vetrina = _CopertinaStoria(
          titolo: caso['caso']['titolo'].toString(),
          fascicolo: true,
          arte: 'cittadella',
          sfondo: ImmagineCaso(gioco: g, id: caso['caso']['id']?.toString(), alignment: const Alignment(0, -.3),
              riserva: Image.asset(kImgArte('cittadella'), fit: BoxFit.cover, width: double.infinity, height: double.infinity)),
          riga: tr('Detective · Capitolo {caso}', {'caso': (caso['capitolo'] as int) + 1}),
          azione: tr("Riprendi dal capitolo {caso}", {'caso': (caso['capitolo'] as int) + 1}),
          onTap: detective);
    } else if (scegliMondo) {
      vetrina = _CopertinaStoria(
          titolo: SegnalibroStorie.titoloMondo(mondo),
          arte: 'avventura',
          riga: tr('Avventura · Livello {mondo}', {'mondo': (mondo['livello'] as int) + 1}),
          azione: tr("Continua dalla tappa {mondo}", {'mondo': (mondo['livello'] as int) + 1}),
          onTap: () => avventura(riprendi: true));
    } else if (corrente != null) {
      final t = lette[corrente['id']]!;
      vetrina = _CopertinaStoria(
          titolo: corrente['titolo'].toString(),
          arte: _arteAlbum(corrente),
          fascicolo: _albumIndagine(corrente), identitaAlbum: _identitaAlbum(corrente),
          riga: tr('Capitolo {numeroCapitolo} · {capitolo}', {'numeroCapitolo': t.numeroCapitolo, 'capitolo': t.capitolo}),
          descrizione: t.tappe[t.prossima]['prima']?.toString(),
          progresso: t,
          azione:
              t.esplorate.isEmpty ? tr('Gioca · {titoloTappa}', {'titoloTappa': t.titoloTappa}) : tr('Riprendi dalla tappa {prossima}', {'prossima': t.prossima + 1}),
          onTap: () => _apri(corrente, riprendi: true));
    } else if (demo != null) {
      final giocata = demo['demoGiocata'] == true;
      vetrina = _CopertinaStoria(
          titolo: demo['titolo'].toString(),
          arte: _arteAlbum(demo),
          fascicolo: _albumIndagine(demo), identitaAlbum: _identitaAlbum(demo),
          riga: giocata ? tr('Prima tappa esplorata') : tr('Prima tappa gratuita'),
          descrizione: (giocata ? demo['demo']['dopo'] : demo['demo']['prima'])
              ?.toString(),
          azione: giocata ? tr('Continua la storia') : tr('Prova la prima tappa'),
          onTap: () => giocata ? _fineDemo(demo) : _provaStoria(demo));
    }
    return Scaffold(
        body: Cosmo(
            scena: 'atlante',
            lettura: true,
            child: SafeArea(
                child: Column(children: [
              TestataScena(
                  arte: 'atlante',
                  child: Row(children: [
                    const BackButton(),
                    Expanded(
                        child: Semantics(header: true, child: Text(
                            widget.soloBiblioteca ? tr('Espansioni') : tr('Storie'),
                            style: serif(23))))
                  ])),
              Expanded(
                  child: RefreshIndicator(
                      onRefresh: _carica,
                      child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                          children: [
                            if (!widget.soloBiblioteca && vetrina != null) ...[
                              vetrina,
                              const SizedBox(height: 18)
                            ],
                            if (_caricamento)
                              LinearProgressIndicator(
                                  semanticsLabel: tr('Caricamento delle storie')),
                            if (!widget.soloBiblioteca) ...[
                              if (g.percorsoBloccato)
                                Padding(padding: const EdgeInsets.only(bottom: 12),
                                  child: Text(Gioco.avvisoPercorsoSolo, style: const TextStyle(color: kOroChiaro))),
                              LayoutBuilder(builder: (context, limiti) {
                                final casi = _IngressoRacconto(
                                    detective: true, segnalibro: caso, onTap: detective, gioco: g);
                                final mondi = _IngressoRacconto(
                                    detective: false, segnalibro: mondo,
                                    onTap: () => avventura(riprendi: mondo.isNotEmpty));
                                if (limiti.maxWidth < 320 || MediaQuery.textScalerOf(context).scale(22) > 27) {
                                  return Column(crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [casi, const SizedBox(height: 10), mondi]);
                                }
                                return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Expanded(child: casi),
                                  const SizedBox(width: 10),
                                  Expanded(child: mondi),
                                ]);
                              }),
                              const SizedBox(height: 10),
                              _Scaffale(
                                  onTap: () => _modalita(EspansioniNegozio(
                                      gioco: g,
                                      storie: true,
                                      soloBiblioteca: true,
                                      catalogoProva: widget.catalogoProva))),
                            ],
                            const SizedBox(height: 18),
                            Row(children: [
                              const Icon(Icons.auto_stories_rounded, color: kOro, size: 17),
                              const SizedBox(width: 8),
                              Flexible(flex: 4, child: Semantics(header: true, child: Text(tr('La mia biblioteca'),
                                  style: serif(19, color: kOroChiaro)))),
                              const SizedBox(width: 12),
                              const Expanded(child: Divider(color: kBordoOro, height: 1)),
                              const Icon(Icons.auto_awesome, size: 12, color: kOro),
                            ]),
                            const SizedBox(height: 8),
                            if (!account)
                              InvitoAccount(g, tr('Accedi per ritrovare le espansioni del tuo account.'))
                            else if (_errore != null)
                              Pannello(
                                  child: TextButton.icon(
                                      onPressed: _carica,
                                      icon: const Icon(Icons.refresh),
                                      label: Text(
                                          tr('Biblioteca non disponibile. Riprova'))))
                            else if (mie.isEmpty && !_caricamento)
                              StatoVuoto.informativo(arte: 'carta_diario',
                                  frase: tr('Le espansioni che acquisti compariranno qui.')),
                            for (final p in (widget.soloBiblioteca ? mie : mie.take(3)))
                              _Volume(
                                  p: p,
                                  percorso: lette[p['id']],
                                  stelleAlbum: lette[p['id']] != null ? const [] : [
                                    for (final e in _enigmiAlbum(p)) g.progressi.risolti.contains(e.id),
                                  ],
                                  onTap: () => _apri(p,
                                      riprendi:
                                          lette[p['id']]?.completo != true)),
                            if (account && widget.soloBiblioteca && daScoprire.isNotEmpty) ...[
                              const SizedBox(height: 18),
                              Semantics(header: true, child: Text(tr('Espansioni da scoprire'), style: serif(19))),
                              const SizedBox(height: 8),
                              for (final p in daScoprire)
                                _Volume(
                                    p: p,
                                    onTap:
                                        _occupato || _prezzoAlbum(p) == 0 ? null : () => _acquista(p)),
                            ],
                          ]))),
            ]))));
  }
}

class _CopertinaStoria extends StatelessWidget {
  final String titolo, arte, riga, azione;
  final String? descrizione, identitaAlbum;
  final bool fascicolo;
  final PercorsoStoria? progresso;
  final VoidCallback onTap;
  /// Se c'è prende il posto dell'arte (per esempio la copertina del caso Detective fatta da Mira).
  final Widget? sfondo;
  const _CopertinaStoria(
      {required this.titolo,
      required this.arte,
      required this.riga,
      required this.azione,
      required this.onTap,
      this.descrizione,
      this.fascicolo = false, this.identitaAlbum,
      this.progresso, this.sfondo});
  @override
  Widget build(BuildContext context) => Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
          color: const Color(0xFF17162E),
          borderRadius: BorderRadius.circular(22),
          boxShadow: const [BoxShadow(color: Color(0x80090A1F), blurRadius: 18, offset: Offset(0, 7))],
          border: Border.all(color: kBordoOro)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Stack(alignment: Alignment.bottomLeft, children: [
          Positioned.fill(child: sfondo ?? Image.asset(kImgArte(arte), excludeFromSemantics: true, fit: BoxFit.cover)),
          const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Color(0x0017162E), Color(0xB017162E), Color(0xFF17162E)],
              stops: [0, .35, 1])))),
          Positioned.fill(child: LuceRacconto(tinta: fascicolo ? kOroChiaro : kCiano)),
          if (identitaAlbum != null)
            Positioned(top: 8, right: 12, width: 130, height: 70,
              child: ExcludeSemantics(child: fascicolo ? _ProveFascicolo(progresso?.esplorate.length ?? -1) : FiguraAtlante(
                identita: identitaAlbum!,
                prossima: progresso?.prossima,
                accese: progresso == null
                    ? const [true, true, true, true, true, true, true]
                    : [for (final x in progresso!.tappe) progresso!.esplorate.contains(x['enigma'])],
              ))),
          Padding(padding: const EdgeInsets.fromLTRB(17, 88, 17, 4),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(riga, style: const TextStyle(color: kOroChiaro, fontSize: 13, fontWeight: FontWeight.w700)),
              Semantics(header: true, child: Text(titolo, style: serif(24, spacing: .025))),
            ])),
        ]),
        Padding(
            padding: const EdgeInsets.fromLTRB(17, 2, 17, 14),
            child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (descrizione?.isNotEmpty == true)
                    Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(descrizione!,
                            style: const TextStyle(color: kTesto, fontSize: 15, height: 1.45))),
                  if (progresso case final t?) ...[
                    const SizedBox(height: 10),
                    if (t.tappe.isNotEmpty) ...[
                      ExcludeSemantics(child: Row(children: [
                        for (final tappa in t.tappe)
                          Expanded(child: Container(
                            height: 5, margin: const EdgeInsets.symmetric(horizontal: 1),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(5),
                              color: t.esplorate.contains(tappa['enigma']) ? kCiano : const Color(0xFF414264),
                            ),
                          )),
                      ])),
                      const SizedBox(height: 6),
                    ],
                    Text(
                        tr('{esplorate} di {tappe} tappe esplorate', {'esplorate': t.esplorate.length, 'tappe': t.tappe.length}),
                        style: const TextStyle(color: kSmorto, fontSize: 12))
                  ],
                  const SizedBox(height: 8),
                  FilledButton(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48), textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 15, fontWeight: FontWeight.w800)),
                      onPressed: onTap,
                      child: Text(azione, textAlign: TextAlign.center)),
                ])),
      ]));
}

/// Una fotografia fissata al fascicolo e una rotta disegnata sulla carta celeste.
class _IngressoRacconto extends StatelessWidget {
  final bool detective;
  final VoidCallback onTap;
  final Map segnalibro;
  final Gioco? gioco;
  const _IngressoRacconto({required this.detective, required this.segnalibro, required this.onTap, this.gioco});
  @override
  Widget build(BuildContext context) {
    final g = gioco;
    if (!detective || g == null) return _carta(context, null);
    // Regola delle copertine: il riquadro mostra la copertina del caso in corso o del prossimo caso pronto.
    final inCorso = segnalibro['caso'] is Map ? (segnalibro['caso'] as Map)['id']?.toString() : null;
    if (CopertineCasi.valido(inCorso)) return _carta(context, (id: inCorso!, titolo: (segnalibro['caso']['titolo'] ?? '').toString()));
    if (inCorso != null) return _carta(context, null);
    return FutureBuilder(future: CopertineCasi.prossimo(g), initialData: CopertineCasi.prossimoNoto,
        builder: (context, s) => _carta(context, s.data ?? CopertineCasi.prossimoNoto));
  }

  Widget _carta(BuildContext context, ({String id, String titolo})? copertina) {
    final livello = (segnalibro['livello'] as int?) ?? 0;
    final capitolo = (segnalibro['capitolo'] as int?) ?? 0;
    final prove = segnalibro['scelte'] is Map ? (segnalibro['scelte'] as Map).values.where((v) => v == true).length : 0;
    final totale = segnalibro['totale'];
    final tappe = totale is int && totale > 0 ? totale.clamp(1, 32) : (livello + 1).clamp(6, 32);
    final tinta = detective ? const Color(0xFFFFCB98) : kCiano;
    final base = detective ? const Color(0xFF302333) : const Color(0xFF142C3A);
    return Semantics(
        button: true,
        child: Material(
            color: base,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(color: tinta.withValues(alpha: .6))),
            child: InkWell(
                onTap: onTap,
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ExcludeSemantics(
                          child: SizedBox(
                              height: 120,
                              child: Stack(fit: StackFit.expand, children: [
                                copertina != null && gioco != null
                                  ? ImmagineCaso(gioco: gioco!, id: copertina.id, alignment: const Alignment(0, -.35),
                                      riserva: _artePolaroid(prove))
                                  : detective ? _artePolaroid(prove) : Stack(fit: StackFit.expand, children: [
                                Image.asset(kImgScena('avventura'), fit: BoxFit.cover),
                                  Center(
                                      child: FiguraAtlante(
                                          identita: segnalibro['tema']?.toString() ?? tr('Mondi del viaggio'),
                                          prossima: livello,
                                          accese: [for (var i = 0; i < tappe; i++) i < livello],
                                          altezza: 76)),
                              ]),
                                DecoratedBox(decoration: BoxDecoration(
                                  gradient: LinearGradient(begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter, stops: const [0, .66, 1],
                                    colors: [Colors.transparent, base.withValues(alpha: .08), base]))),
                                // La chiusura del volume anticipa il tipo di avventura.
                                Positioned(left: 12, right: 12, bottom: 1,
                                  child: Row(children: [
                                    Expanded(child: Divider(color: tinta.withValues(alpha: .45), height: 1)),
                                    Container(
                                      width: 30, height: 30, alignment: Alignment.center,
                                      decoration: BoxDecoration(shape: BoxShape.circle, color: base,
                                        border: Border.all(color: tinta),
                                        boxShadow: [BoxShadow(color: tinta.withValues(alpha: .18), blurRadius: 9)]),
                                      child: Icon(detective ? Icons.fingerprint_rounded : Icons.explore_outlined,
                                          color: tinta, size: 18)),
                                    Expanded(child: Divider(color: tinta.withValues(alpha: .45), height: 1)),
                                  ])),
                                if (segnalibro.isNotEmpty)
                                  Positioned(right: 10, top: -4,
                                    child: Icon(Icons.bookmark_rounded, color: tinta, size: 31,
                                      shadows: const [Shadow(color: Colors.black87, blurRadius: 6)])),
                              ]))),
                      Padding(
                          padding: const EdgeInsets.fromLTRB(10, 4, 10, 10),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(children: [
                                  Expanded(child: Text(detective ? tr('Detective') : tr('Avventura'),
                                      style: serif(19, color: tinta))),
                                  const SizedBox(width: 4),
                                  Icon(Icons.arrow_forward_rounded, size: 16, color: tinta),
                                ]),
                                const SizedBox(height: 4),
                                Text(
                                    detective
                                        ? (segnalibro['caso'] is Map ? tr('Riprendi dal capitolo {capitolo}', {'capitolo': capitolo + 1})
                                            : copertina != null && copertina.titolo.isNotEmpty ? tr('Nuovo caso: «{titolo}»', {'titolo': copertina.titolo})
                                            : tr('Apri il fascicolo'))
                                        : (segnalibro.isNotEmpty ? tr('Continua dalla tappa {livello}', {'livello': livello + 1}) : tr('Esplora i mondi')),
                                    style: const TextStyle(
                                        fontSize: 13, height: 1.35, color: kTesto)),
                              ])),
                    ]))));
  }
  /// L'arte di sempre: le carte con la foto della cittadella fissata con lo spillo.
  Widget _artePolaroid(int prove) => Stack(fit: StackFit.expand, children: [
        Image.asset(kImgArte('carte'), fit: BoxFit.cover),
        Center(
                                      child: Transform.rotate(
                                          angle: -.11,
                                          child: Container(
                                              width: 78,
                                              height: 68,
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      4, 4, 4, 10),
                                              color: const Color(0xFFEDD7B6),
                                              child: Stack(
                                                  fit: StackFit.expand,
                                                  children: [
                                                    Image.asset(
                                                        kImgArte('cittadella'),
                                                        fit: BoxFit.cover),
                                                    const Align(
                                                        alignment:
                                                            Alignment.topCenter,
                                                        child: Icon(
                                                            Icons.push_pin,
                                                            color: Color(
                                                                0xFFBA5262),
                                                            size: 15)),
                                                    if (prove > 0) Align(alignment: Alignment.bottomRight,
                                                      child: ColoredBox(color: const Color(0xFF38202D), child: Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 3),
                                                        child: Text(trN(prove, '{n} prova', '{n} prove'), style: const TextStyle(fontSize: Scala.minima, color: kOroChiaro))))),
                                                  ])))),
      ]);
}

class _Volume extends StatelessWidget {
  final Map<String, dynamic> p;
  final PercorsoStoria? percorso;
  final VoidCallback? onTap;
  final List<bool> stelleAlbum;
  const _Volume({required this.p, this.percorso, this.onTap, this.stelleAlbum = const []});
  @override
  Widget build(BuildContext context) {
    final t = percorso, mio = p['possiede'] == true;
    final accese = t == null ? stelleAlbum : [for (final x in t.tappe) t.esplorate.contains(x['enigma'])];
    final prossima = accese.indexOf(false);
    final fatte = accese.where((v) => v).length;
    final stato = !mio
        ? [
            if (_prezzoAlbum(p) > 0) trN(_prezzoAlbum(p), '{n} moneta', '{n} monete')
            else tr('Prezzo non disponibile'),
            if (_prezzoAlbum(p) > 0 && p['demo'] is Map)
              p['demoGiocata'] == true ? tr('Prima tappa esplorata') : tr('Prima tappa gratuita'),
          ].join(' · ')
        : accese.isEmpty ? tr('Album acquistato · Gioca')
        : prossima < 0 ? tr('Completata · Rileggi')
        : fatte == 0 ? tr('Da iniziare · Gioca') : _albumIndagine(p) ? tr('Riprendi dal caso {prossima}', {'prossima': prossima + 1}) : tr('Riprendi dalla tappa {prossima}', {'prossima': prossima + 1});
    final (_, segno, tinta) = _copertina(p['taglia']);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xFF19192E),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: tinta.withValues(alpha: .5))),
        child: Semantics(button: true, enabled: onTap != null, child: InkWell(onTap: onTap, child: Row(children: [
          ExcludeSemantics(child: Container(
            margin: const EdgeInsets.all(8), width: accese.isEmpty || MediaQuery.sizeOf(context).width < 365 ? 58 : 90, height: 76,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              image: DecorationImage(image: AssetImage(kImgArte(_arteAlbum(p))), fit: BoxFit.cover),
              border: Border(left: BorderSide(color: tinta, width: 4)),
            ),
            child: _albumIndagine(p) ? _ProveFascicolo(mio ? fatte : -1) : accese.isEmpty ? SigilloStellare(segno, tinta, 35)
              : ColoredBox(color: const Color(0x8010142C), child: FiguraAtlante(
                  identita: _identitaAlbum(p), prossima: prossima, accese: accese,
                )))),
          Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(p['titolo'].toString(), style: serif(20)),
              const SizedBox(height: 3),
              Text(stato, style: const TextStyle(color: kTesto, fontSize: 13)),
              if (accese.isNotEmpty)
                Padding(padding: const EdgeInsets.only(top: 8),
                  child: LinearProgressIndicator(
                    value: fatte / accese.length, color: tinta,
                    semanticsLabel: tr('Tappe esplorate, {fatte} di {accese}', {'fatte': fatte, 'accese': accese.length}),
                  )),
            ]))),
          if (onTap != null) Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.chevron_right, color: tinta)),
        ]))),
      ),
    );
  }
}

class _Scaffale extends StatelessWidget {
  final VoidCallback onTap;
  const _Scaffale({required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      child: Material(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: kBordoOro)),
          clipBehavior: Clip.antiAlias,
          color: const Color(0xFF2C2038),
          child: InkWell(
              onTap: onTap,
              child: Row(children: [
                ExcludeSemantics(
                    child: SizedBox(
                        width: 92,
                        height: 85,
                        child: Stack(fit: StackFit.expand, children: [
                          Image.asset(kImgArte('osservatorio'),
                              fit: BoxFit.cover),
                          Align(
                              alignment: Alignment.bottomCenter,
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    for (final (colore, h, segno) in const [
                                      (
                                        Color(0xFF345967),
                                        52.0,
                                        Icons.nights_stay
                                      ),
                                      (
                                        Color(0xFF67435B),
                                        65.0,
                                        Icons.star_rounded
                                      ),
                                      (Color(0xFF424578), 58.0, Icons.sunny)
                                    ])
                                      Container(
                                          width: 19,
                                          height: h,
                                          margin:
                                              const EdgeInsets.only(right: 2),
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(
                                              gradient: LinearGradient(
                                                colors: [Color.lerp(colore, Colors.black, .45)!,
                                                  colore, Color.lerp(colore, kOroChiaro, .18)!, colore],
                                                stops: const [0, .28, .42, 1]),
                                              border:
                                                  Border.all(color: kOroChiaro),
                                              borderRadius:
                                                  const BorderRadius.vertical(
                                                      top: Radius.circular(3))),
                                          child: Icon(segno,
                                              size: 13, color: kOroChiaro)),
                                  ])),
                        ]))),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                      Text(tr('Espansioni'), style: serif(19, color: kOroChiaro)),
                      Text(tr('Sfoglia tutti gli episodi'),
                          style: TextStyle(fontSize: 13))
                    ])),
                const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.chevron_right, color: kOroChiaro)),
              ]))));
}
