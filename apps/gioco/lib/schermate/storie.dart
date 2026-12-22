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
        backgroundColor: const Color(0xFF141832),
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
                                return CoppiaCeleste(children: [casi, mondi]);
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
                            SezioneCeleste(tr('La mia biblioteca'), margine: EdgeInsets.zero),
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
  Widget build(BuildContext context) => VetrinaLibro(
      sopra: riga,
      titolo: titolo,
      testo: descrizione,
      sfondo: Image.asset(kImgArte(arte), fit: BoxFit.cover, cacheWidth: 900),
      copertina: Stack(fit: StackFit.expand, children: [
        sfondo ?? Image.asset(kImgArte(arte), excludeFromSemantics: true, fit: BoxFit.cover, cacheWidth: 500),
        if (identitaAlbum != null) Align(alignment: const Alignment(0, -.35), child: SizedBox(width: 92, height: 60,
          child: fascicolo ? _ProveFascicolo(progresso?.esplorate.length ?? -1) : FiguraAtlante(
            identita: identitaAlbum!,
            prossima: progresso?.prossima,
            accese: progresso == null
                ? const [true, true, true, true, true, true, true]
                : [for (final x in progresso!.tappe) progresso!.esplorate.contains(x['enigma'])]))),
      ]),
      dettaglio: progresso == null ? null : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        BarraDiLuce(progresso!.esplorate.length / math.max(1, progresso!.tappe.length)),
        Text(
            tr('{esplorate} di {tappe} tappe esplorate', {'esplorate': progresso!.esplorate.length, 'tappe': progresso!.tappe.length}),
            style: const TextStyle(color: kNebbia, fontSize: 12.5)),
      ]),
      comando: FilledButton.icon(
          onPressed: onTap,
          icon: Icon(fascicolo ? Icons.fingerprint_rounded : Icons.menu_book_outlined, size: 19),
          label: Text(azione, textAlign: TextAlign.center)));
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
    return TesseraCeleste(
        altezza: 156,
        arte: detective ? kImgArte('carta_detective') : kImgScena('avventura'),
        titolo: detective ? tr('Detective') : tr('Avventura'),
        testo: detective
            ? (segnalibro['caso'] is Map ? tr('Riprendi dal capitolo {capitolo}', {'capitolo': capitolo + 1})
                : copertina != null && copertina.titolo.isNotEmpty ? tr('Nuovo caso: «{titolo}»', {'titolo': copertina.titolo})
                : tr('Apri il fascicolo'))
            : (segnalibro.isNotEmpty ? tr('Continua dalla tappa {livello}', {'livello': livello + 1}) : tr('Esplora i mondi')),
        onTap: onTap);
  }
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
        color: const Color(0xED141832),
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17),
          side: const BorderSide(color: kFiletto)),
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
  Widget build(BuildContext context) => RigaCeleste(
      margine: EdgeInsets.zero, icona: Icons.collections_bookmark_outlined,
      titolo: tr('Espansioni'), testo: tr('Sfoglia tutti gli episodi'), onTap: onTap);
}
