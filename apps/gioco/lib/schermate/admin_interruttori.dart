part of 'admin.dart';

/// Scheda «Interruttori» (13/12/2026): TUTTE le funzioni che l'admin può accendere o spegnere, in un posto solo,
/// dovunque siano salvate sul server (eco/interruttori.js, rotta /api/gestione/interruttori).
/// Idee prese da pannelli professionali (solo ispirazione): elenco unico con ricerca e filtri come le console
/// dei «feature flag» (Unleash, GitLab, Harness), interruttori raggruppati per argomento con una riga che dice
/// cosa fanno come nelle linee guida delle impostazioni Android, conferma solo per le voci delicate,
/// stato sempre scritto («Acceso/Spento», non solo il colore) e chi l'ha cambiato e quando.
/// Regola per chi aggiunge funzioni: docs/INTERRUTTORI.md.
class AdminInterruttori extends StatefulWidget {
  final Gioco gioco;
  /// Prove: come la risposta di GET /api/gestione/interruttori.
  final Map<String, dynamic>? prova;
  /// Apre la sezione admin con le impostazioni di dettaglio (per nome, come nella home admin).
  final void Function(String pannello)? apriPannello;
  const AdminInterruttori({super.key, required this.gioco, this.prova, this.apriPannello});
  @override
  State<AdminInterruttori> createState() => _AdminInterruttoriState();
}

enum _Filtro { tutti, accesi, spenti, cambiati }

class _AdminInterruttoriState extends State<AdminInterruttori> {
  List<Map<String, dynamic>> _voci = [];
  List<Map<String, dynamic>> _sezioni = [];
  String? _errore;
  bool _caricato = false;
  int _richiesta = 0;
  final Set<String> _inCorso = {};
  final _cerca = TextEditingController();
  _Filtro _filtro = _Filtro.tutti;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  @override
  void dispose() {
    _cerca.dispose();
    super.dispose();
  }

  void _usa(Map<String, dynamic> j) {
    _voci = [for (final v in j['voci'] as List? ?? const []) Map<String, dynamic>.from(v as Map)];
    _sezioni = [for (final s in j['sezioni'] as List? ?? const []) Map<String, dynamic>.from(s as Map)];
  }

  Future<void> _carica() async {
    if (widget.prova != null) {
      setState(() { _usa(widget.prova!); _caricato = true; });
      return;
    }
    if (_inCorso.isNotEmpty) return;
    final richiesta = ++_richiesta;
    final (j, e) = await widget.gioco.account.gestione('interruttori');
    if (richiesta != _richiesta) return;
    if (!mounted) return;
    setState(() {
      _errore = e;
      _caricato = true;
      if (j != null) _usa(j);
    });
  }

  Future<void> _cambia(Map<String, dynamic> v, bool acceso) async {
    final id = '${v['id']}';
    if (_inCorso.contains(id)) return;
    if (v['delicato'] == true) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF141832),
          title: Text('${acceso ? 'Accendere' : 'Spegnere'} «${v['nome']}»?', style: serif(20)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${v['cosa']}', style: const TextStyle(color: kTesto, height: 1.4)),
            const SizedBox(height: 10),
            const Text('Vale subito per tutti i giocatori. Puoi rimetterlo come prima quando vuoi.', style: TextStyle(color: kSmorto, fontSize: 12.5)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(acceso ? 'Accendi' : 'Spegni')),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    if (_inCorso.contains(id) || !_voci.contains(v)) return;
    _richiesta++;
    final prima = v['acceso'];
    setState(() { _inCorso.add(id); v['acceso'] = acceso; });
    if (widget.prova != null) {
      setState(() { _inCorso.remove(id); v['cambiato'] = acceso != v['predefinito']; });
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('interruttori', {'id': id, 'acceso': acceso});
    if (!mounted) return;
    final nuova = j?['voce'];
    final valida = e == null && nuova is Map && nuova['id'] == id && nuova['acceso'] == acceso;
    setState(() {
      _inCorso.remove(id);
      if (valida) {
        final i = _voci.indexWhere((x) => x['id'] == id);
        if (i >= 0) _voci[i] = Map<String, dynamic>.from(nuova);
      } else {
        v['acceso'] = prima;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(valida ? '«${v['nome']}» ${acceso ? 'acceso' : 'spento'}. I giocatori lo vedono al prossimo avvio dell’app.' : e ?? 'Modifica non confermata. Aggiorna il pannello.')));
  }

  bool _passa(Map<String, dynamic> v) {
    final q = _cerca.text.trim().toLowerCase();
    if (q.isNotEmpty && !'${v['nome']} ${v['cosa']} ${v['id']}'.toLowerCase().contains(q)) return false;
    return switch (_filtro) {
      _Filtro.tutti => true,
      _Filtro.accesi => v['acceso'] == true,
      _Filtro.spenti => v['acceso'] != true,
      _Filtro.cambiati => v['cambiato'] == true,
    };
  }

  Widget _riepilogo() {
    final attivi = _voci.where((v) => v['inArrivo'] == null);
    final accesi = attivi.where((v) => v['acceso'] == true).length;
    final cambiati = attivi.where((v) => v['cambiato'] == true).length;
    final arrivo = _voci.length - attivi.length;
    Widget numero(String n, String etichetta, Color c) => MergeSemantics(child: Column(children: [
          Text(n, style: serif(22, color: c, spacing: 0).copyWith(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
          Text(etichetta, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 11.5)),
        ]));
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(header: true, child: Text('Tutte le funzioni accendibili', style: serif(19, spacing: .025))),
      const SizedBox(height: 4),
      const Text('Ogni modifica vale per tutti i giocatori e finisce nel Registro azioni.', style: TextStyle(color: kSmorto, fontSize: 12.5, height: 1.35)),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) {
        final colonne = box.maxWidth < MediaQuery.textScalerOf(context).scale(arrivo > 0 ? 340 : 260)
            ? 2 : (arrivo > 0 ? 4 : 3);
        final dati = [
        numero('$accesi', 'accese', const Color(0xFF8FE5BE)),
        numero('${attivi.length - accesi}', 'spente', kSmorto),
        numero('$cambiati', 'diverse dal\npredefinito', kArancio),
        if (arrivo > 0) numero('$arrivo', 'in arrivo', kViola),
        ];
        return Wrap(runSpacing: 12, alignment: WrapAlignment.center, children: [
          for (final valore in dati) SizedBox(width: box.maxWidth / colonne, child: valore),
        ]);
      }),
    ]));
  }

  Widget _barraRicerca() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _cerca,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(color: kTesto),
          decoration: InputDecoration(
            labelText: 'Cerca funzione',
            hintText: 'Es. tornei',
            prefixIcon: const Icon(Icons.search_rounded, color: kSmorto),
            suffixIcon: _cerca.text.isEmpty ? null : IconButton(
              tooltip: 'Cancella la ricerca',
              onPressed: () => setState(_cerca.clear),
              icon: const Icon(Icons.close_rounded, color: kSmorto)),
            filled: true,
            fillColor: const Color(0xFF172036),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          for (final (f, t) in const [(_Filtro.tutti, 'Tutti'), (_Filtro.accesi, 'Accesi'), (_Filtro.spenti, 'Spenti'), (_Filtro.cambiati, 'Cambiati')])
            ChoiceChip(label: Text(t), selected: _filtro == f, onSelected: (_) => setState(() => _filtro = f)),
        ]),
      ]);

  Widget _stato(bool acceso) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: (acceso ? const Color(0xFF8FE5BE) : kSmorto).withValues(alpha: .16),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: (acceso ? const Color(0xFF8FE5BE) : kSmorto).withValues(alpha: .6)),
        ),
        child: Text(acceso ? 'ACCESO' : 'SPENTO',
            style: TextStyle(color: acceso ? const Color(0xFF8FE5BE) : kSmorto, fontSize: Scala.minima, fontWeight: FontWeight.w900, letterSpacing: 1)),
      );

  Widget _riga(Map<String, dynamic> v) {
    final id = '${v['id']}';
    final acceso = v['acceso'] == true;
    final modificabile = v['modificabile'] == true && !_inCorso.contains(id);
    final quando = DateTime.tryParse('${v['quando'] ?? ''}');
    final dettagli = <String>[
      if (v['cambiato'] == true) 'Predefinito: ${v['predefinito'] == true ? 'acceso' : 'spento'}',
      if (quando != null) 'Cambiato ${quandoAdmin(quando)}${'${v['chi'] ?? ''}'.isEmpty ? '' : ' da @${v['chi']}'}',
    ];
    final nota = v['inArrivo'] != null
        ? 'Arriva con la ${v['inArrivo']}: si potrà accendere dopo l’unione.'
        : v['cloudflare'] != null
            ? 'Si cambia su Cloudflare (variabile ${v['cloudflare']}).'
            : v['nonLetto'] == true ? 'Stato non letto dal server: riprova più tardi.' : null;
    return Semantics(
      toggled: acceso,
      label: '${v['nome']}, ${acceso ? 'acceso' : 'spento'}',
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Wrap(spacing: 8, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
              Text('${v['nome']}', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w800, fontSize: 15)),
              _stato(acceso),
              if (v['delicato'] == true)
                const Tooltip(message: 'Chiede conferma', child: Icon(Icons.warning_amber_rounded, color: kArancio, size: 16)),
            ]),
            const SizedBox(height: 3),
            Text('${v['cosa']}', style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.35)),
            if (dettagli.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3),
                child: Text(dettagli.join(' · '), style: const TextStyle(color: kArancio, fontSize: 11.5))),
            if (nota != null) Padding(padding: const EdgeInsets.only(top: 3),
                child: Text(nota, style: const TextStyle(color: kViola, fontSize: 11.5))),
            if (v['pannello'] != null && widget.apriPannello != null)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact, foregroundColor: kCiano),
                onPressed: () => widget.apriPannello!('${v['pannello']}'),
                icon: const Icon(Icons.tune_rounded, size: 15),
                label: Text('Altre impostazioni in «${v['pannello']}»', style: const TextStyle(fontSize: 12)),
              ),
            if (v['cloudflare'] != null)
              TextButton.icon(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, visualDensity: VisualDensity.compact, foregroundColor: kCiano),
                onPressed: () => launchUrl(Uri.parse('https://dash.cloudflare.com/?to=/:account/workers/services/view/affinity/production/settings'),
                    mode: LaunchMode.externalApplication),
                icon: const Icon(Icons.open_in_new_rounded, size: 15),
                label: const Text('Apri le variabili del Worker su Cloudflare', style: TextStyle(fontSize: 12)),
              ),
          ])),
          const SizedBox(width: 8),
          if (_inCorso.contains(id))
            const Padding(padding: EdgeInsets.all(12), child: SizedBox(width: 22, height: 22, child: AttesaCeleste(lato: 22)))
          else if (v['modificabile'] != true)
            const Padding(padding: EdgeInsets.all(12), child: SegnoComando(SegnoCeleste.blocco, colore: kSmorto, lato: 22))
          else
            Switch(
              value: acceso,
              activeThumbColor: const Color(0xFF8FE5BE),
              onChanged: modificabile ? (x) => _cambia(v, x) : null,
            ),
        ]),
      ),
    );
  }

  Widget _sezione(Map<String, dynamic> s, List<Map<String, dynamic>> voci) {
    final tutte = _voci.where((v) => v['sezione'] == s['id'] && v['inArrivo'] == null);
    final accese = tutte.where((v) => v['acceso'] == true).length;
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(15, 12, 10, 6),
        decoration: BoxDecoration(
          color: const Color(0xFF172036),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBordoOro.withValues(alpha: .45)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text('${s['nome']}', style: serif(19))),
            Text('$accese di ${tutte.length} accese', style: const TextStyle(color: kSmorto, fontSize: 11.5)),
          ]),
          if ('${s['nota'] ?? ''}'.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 2, bottom: 4),
              child: Text('${s['nota']}', style: const TextStyle(color: kSmorto, fontSize: 12))),
          for (final (i, v) in voci.indexed) ...[
            if (i > 0) Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
            _riga(v),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_caricato) return const Scheletro();
    if (_errore != null && _voci.isEmpty) return ListView(padding: const EdgeInsets.all(16), children: [ErroreCaricamento(_errore!, riprova: _carica)]);
    final gruppi = [
      for (final s in _sezioni) (s, [for (final v in _voci) if (v['sezione'] == s['id'] && _passa(v)) v]),
    ].where((g) => g.$2.isNotEmpty).toList();
    return RefreshIndicator(
      color: kOro,
      onRefresh: _carica,
      child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 12, 14, 28), children: [
        _riepilogo(),
        const SizedBox(height: 12),
        _barraRicerca(),
        if (_errore != null) ErroreCaricamento(_errore!, riprova: _carica),
        if (_voci.isEmpty)
          const Padding(padding: EdgeInsets.all(16), child: Text('Nessuna funzione disponibile.'))
        else if (gruppi.isEmpty)
          const Padding(padding: EdgeInsets.all(24), child: Text('Nessun interruttore con questa ricerca.', textAlign: TextAlign.center, style: TextStyle(color: kSmorto))),
        for (final (s, voci) in gruppi) _sezione(s, voci),
      ]),
    );
  }
}
