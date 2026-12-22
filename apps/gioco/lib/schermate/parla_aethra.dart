import '../servizi/disponibilita_aethra.dart';
import 'package:flutter/material.dart';
import '../servizi/account.dart';
import '../servizi/effetti.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../versione.dart' show firmaSurrexi;
import '../widget/ritratto_vivo.dart';
import 'benvenuto.dart';
import '../servizi/lingua.dart';

/// Chat compresa in Allusive Plus o utilizzabile con un pass Surrexi.
class SchermataParlaAethra extends StatefulWidget {
  final Gioco gioco;
  const SchermataParlaAethra({super.key, required this.gioco});
  @override
  State<SchermataParlaAethra> createState() => _SchermataParlaAethraState();
}

class _SchermataParlaAethraState extends State<SchermataParlaAethra> {
  Map<String, dynamic>? _stato;
  String? _errore;
  bool _occupato = false;
  int _richiestaStato = 0;
  String? _fallito, _chiaveFallita;
  final _chat = <Map<String, String>>[];
  final _testo = TextEditingController();
  final _scorri = ScrollController();

  Account get _account => widget.gioco.account;

  @override
  void initState() {
    super.initState();
    // Il controllo ripristina subito la modalità locale mentre attende la rete.
    final controllo = widget.gioco.aggiornaServiziSurrexi();
    final iniziale = serviziSurrexi.value;
    if (aethraDisponibile) _carica();
    widget.gioco.acquistiPlus.addListener(_dopoAcquistoApple);
    controllo.then((_) {
      final aggiornato = serviziSurrexi.value;
      if (!mounted || aggiornato == iniziale) return;
      setState(() {});
      // Lo stato è già in corso se il server conferma la modalità salvata.
      if (aethraDisponibile && aggiornato.chat != iniziale.chat && !_occupato) _carica();
    });
  }

  String? _ultimoAvviso;
  // Acquisto con l'App Store (chat su «soldi»): quando StoreKit e il server hanno finito, si ricarica lo stato.
  void _dopoAcquistoApple() {
    final p = widget.gioco.acquistiPlus;
    if (!mounted || p.occupato || p.avviso == null || p.avviso == _ultimoAvviso) return;
    _ultimoAvviso = p.avviso;
    _avvisa(p.avviso!);
    _carica();
  }

  Future<void> _compraSoldi(String offerta) async {
    final prodotto = (_stato?['prodottiApple'] as Map?)?[offerta]?.toString();
    if (prodotto == null) return _avvisa(tr('Questo acquisto non è disponibile.'));
    _ultimoAvviso = null;
    final e = await widget.gioco.acquistiPlus.compraSurrexi(prodotto);
    if (e != null && mounted) _avvisa(e);
  }

  @override
  void dispose() {
    widget.gioco.acquistiPlus.removeListener(_dopoAcquistoApple);
    _testo.dispose();
    _scorri.dispose();
    super.dispose();
  }

  Future<void> _carica() async {
    final richiesta = ++_richiestaStato;
    if (!_account.registrato) {
      setState(() => _errore = tr('Accedi al profilo per parlare con Surrexi.'));
      return;
    }
    final sessione = _account.token;
    final (j, e) = await _account.acc('aethra-stato');
    if (!mounted || richiesta != _richiestaStato || sessione != _account.token) return;
    setState(() {
      _errore = e;
      if (j != null) _stato = j;
    });
    if (j != null) _account.applicaSaldo(j['saldo']);
  }

  void _avvisa(String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(testoDellaGuida(t))));

  Future<void> _compra(String id, Map o) async {
    if (_occupato) return;
    final sessione = _account.token;
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(testoDellaGuida(o['nome'].toString()), style: serif(20)),
        content: Text(tr('Costo: {monete} monete.', {'monete': o['monete']}), style: const TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Conferma'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (si != true || !mounted || _occupato || sessione != _account.token) return;
    ++_richiestaStato;
    setState(() => _occupato = true);
    final (j, e) = await _account.acc('aethra-acquista', {'offerta': id, 'chiave': Account.nuovaChiave()});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (sessione != _account.token) return;
    if (j != null) _account.applicaSaldo(j['saldo']);
    _avvisa(e ?? tr('Fatto: {nome}.', {'nome': o['nome']}));
    _carica();
  }

  Future<void> _manda({bool riprova = false}) async {
    final t = riprova ? (_fallito ?? '') : _testo.text.trim();
    if (t.isEmpty || _occupato) return;
    final chiave = t == _fallito ? (_chiaveFallita ?? Account.nuovaChiave()) : Account.nuovaChiave();
    // Una lettura dello stato partita prima dell'invio non deve ripristinare il saldo precedente.
    ++_richiestaStato;
    setState(() {
      _occupato = true;
      _chat.add({'role': 'user', 'content': t});
      if (!riprova) _testo.clear();
    });
    _giu();
    final (j, e) = await _account.richiestaLibera('/api/aethra-gioco/parla', {
      'chiave': chiave,
      'messaggi': [
        for (final m in (_chat.length > 12 ? _chat.sublist(_chat.length - 12) : _chat))
          if (m['pronta'] == null) {'role': m['role'], 'content': m['content']}
      ],
    });
    if (!mounted) return;
    setState(() {
      _occupato = false;
      if (j != null && j['risposta'] is String && (j['risposta'] as String).trim().isNotEmpty) {
        if (ModalRoute.of(context)?.isCurrent == true) Effetti.suono('risposta_guida');
        _fallito = _chiaveFallita = null;
        _chat.add({'role': 'assistant', 'content': testoDellaGuida(j['risposta'].toString()), if (j['pronta'] == true) 'pronta': '1'});
        final a = j['accesso'];
        if (a is Map && _stato != null) _stato = {..._stato!, ...Map<String, dynamic>.from(a)};
      } else {
        _chat.removeLast();
        _fallito = t;
        _chiaveFallita = chiave;
        if (_testo.text.isEmpty) _testo.value = TextEditingValue(text: t, selection: TextSelection.collapsed(offset: t.length));
        _avvisa(e ?? tr('Surrexi ora non risponde.'));
      }
    });
    _giu();
    if (j == null && _stato?['inclusoInPlus'] == true) await _carica();
  }

  void _giu() => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scorri.hasClients) return;
        final fine = _scorri.position.maxScrollExtent;
        if (MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context)) {
          _scorri.jumpTo(fine);
        } else {
          _scorri.animateTo(fine, duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
        }
      });

  Widget _offerte() {
    final s = _stato!;
    final offerte = s['offerte'];
    final fino = DateTime.tryParse('${s['senzaLimitiFino']}');
    final fine = DateTime.tryParse('${s['fineStagione']}');
    final date = MaterialLocalizations.of(context);
    final pass = s['passAttivo'] == true;
    final incluso = s['inclusoInPlus'] == true;
    final soldi = serviziSurrexi.value.chat == 'soldi';
    final puoiComprare = !_occupato && (soldi ? serviziSurrexi.value.soldiPronti : s['scritture'] != false);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.auto_awesome, color: kCiano, size: 30),
          const SizedBox(width: 10),
          Expanded(child: Text(tr('Parla con Surrexi'), style: serif(22))),
        ]),
        const SizedBox(height: 8),
        Text(
            incluso
                ? tr('Surrexi è inclusa in Allusive Plus. {s}. La quota si rinnova a mezzanotte, ora italiana.', {'s': _quotaPlus(s)})
                : pass
                ? tr('Hai il pass di questa stagione. Messaggi: {crediti}{testo}.', {'crediti': s['crediti'] ?? 0, 'testo': fino != null ? tr(' · senza limiti fino al {substring}', {'substring': date.formatMediumDate(fino.toLocal())}) : ''})
                : fine == null || s['stagione'] == null ? tr('Data non disponibile')
                : tr('Per parlare con Surrexi serve il pass Surrexi di questa stagione (stagione {stagione}, fino al {substring}).', {'stagione': s['stagione'], 'substring': date.formatMediumDate(fine.toLocal())}),
            style: const TextStyle(color: kTesto, height: 1.4)),
        if (!incluso && soldi && !serviziSurrexi.value.soldiPronti)
          Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(tr('Gli acquisti non sono disponibili finché l’App Store non è pronto. I regali dell\'admin funzionano già.'),
                style: TextStyle(color: kSmorto, fontSize: 12.5)),
          ),
      ])),
      const SizedBox(height: 12),
      if (offerte is Map<String, dynamic>)
      for (final e in offerte.entries)
        if (!incluso && e.value is Map && ((e.value as Map)['tipo'] == 'pass' ? !pass : pass))
          Padding(padding: const EdgeInsets.only(bottom: 9), child: SuperficieCeleste(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon((e.value as Map)['tipo'] == 'pass' ? Icons.workspace_premium_outlined : (e.value as Map)['tipo'] == 'tempo' ? Icons.timer_outlined : Icons.chat_bubble_outline,
                  color: kOro),
              title: Text(testoDellaGuida((e.value as Map)['nome'].toString()), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
              trailing: Text(soldi ? '${(e.value as Map)['euro'] ?? ''}' : '${(e.value as Map)['monete']} 🪙',
                  style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w800)),
              onTap: !puoiComprare ? null : soldi ? () => _compraSoldi(e.key) : () => _compra(e.key, e.value as Map),
            ),
          )),
      if (!incluso && !pass && s['puoParlare'] != true && (fine == null || s['stagione'] == null))
        TextButton(onPressed: _carica, child: Text(tr('Riprova'))),
      if (s['puoParlare'] == true) ...[
        const SizedBox(height: 10),
        PulsanteOro(tr('Torna alla chat'), onTap: () => setState(() => _vediOfferte = false)),
      ],
    ]);
  }

  String _quotaPlus(Map<String, dynamic> stato) {
    final tetto = stato['tettoGiorno'];
    final rimasti = stato['rimastiOggi'];
    if (rimasti is! int || tetto is! int) return tr('Inclusa in Plus');
    return tr('{rimasti} di {tetto} rimasti oggi', {'rimasti': rimasti, 'tetto': tetto});
  }

  bool _vediOfferte = false;

  /// Le parole di Surrexi sotto il suo ritratto.
  Widget _parole(String titolo, String testo, [Widget? sotto]) => DecoratedBox(
    decoration: const BoxDecoration(gradient: RadialGradient(radius: 1.1,
      colors: [Color(0xCC090C21), Color(0x99090C21), Color(0x00090C21)], stops: [0, .55, 1])),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Text(firmaSurrexi, textAlign: TextAlign.center, style: TextStyle(color: kOroVivo, fontSize: 13, letterSpacing: .4, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Semantics(header: true, child: Text(titolo, textAlign: TextAlign.center, style: serif(31, color: kAvorio))),
      const SizedBox(height: 9),
      Text(testo, textAlign: TextAlign.center, style: serif(19, color: const Color(0xFFE9E6F8), weight: FontWeight.w500).copyWith(height: 1.32)),
      if (sotto != null) ...[const SizedBox(height: 20), sotto],
    ]),
  );

  @override
  Widget build(BuildContext context) {
    if (!aethraDisponibile) {
      return Scaffold(body: Cosmo(scena: 'osservatorio', child: ScenaSurrexi(cielo: .02, child: SafeArea(
        child: LayoutBuilder(builder: (context, spazio) => SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 22),
          child: Center(child: ConstrainedBox(constraints: BoxConstraints(maxWidth: 440, minHeight: (spazio.maxHeight - 22).clamp(0, double.infinity).toDouble()),
            child: Column(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Padding(padding: EdgeInsets.only(bottom: spazio.maxHeight * .42), child: Align(alignment: Alignment.centerLeft,
                child: IconButton.filled(tooltip: tr('Indietro'), onPressed: () => Navigator.maybePop(context),
                  style: IconButton.styleFrom(backgroundColor: const Color(0xC81D2041), foregroundColor: kAvorio,
                    minimumSize: const Size.square(48), side: const BorderSide(color: kFiletto)),
                  icon: const Icon(Icons.arrow_back_rounded, size: 21)))),
              _parole(tr('Surrexi è in viaggio'), messaggioViaggioAethra,
                PulsanteOro(tr('Continua a giocare'), onTap: () => Navigator.maybePop(context))),
            ])))),
      )))));
    }
    final s = _stato;
    final parla = s != null && s['puoParlare'] == true && !_vediOfferte;
    final compatta = MediaQuery.sizeOf(context).width < 400 ||
        MediaQuery.textScalerOf(context).scale(14) > 16;
    final illimitato = s?['senzaLimitiFino'] != null;
    final plus = s?['inclusoInPlus'] == true;
    final crediti = s?['crediti'] is num ? (s!['crediti'] as num).toInt() : 0;
    final quota = plus ? _quotaPlus(s!) : illimitato
        ? tr('Senza limiti') : trN(crediti, '{n} messaggio', '{n} messaggi');
    final residuo = plus ? (s!['rimastiOggi'] ?? 'Plus') : illimitato ? '∞' : crediti;
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        flexibleSpace: const DecoratedBox(decoration: BoxDecoration(
          color: Color(0xE80E1130), border: Border(bottom: BorderSide(color: kFiletto))), child: SizedBox.expand()),
        title: Row(children: [
          if (parla) ...[
            SizedBox.square(dimension: 32, child: RitrattoVivo(
              id: 'aehtra', battuta: _chat.length,
              stato: _occupato ? StatoVivo.pensa : _fallito != null ? StatoVivo.errore
                  : _chat.isNotEmpty ? StatoVivo.parla : StatoVivo.riposo,
            )),
            const SizedBox(width: 6),
          ],
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(
            parla && compatta ? firmaSurrexi.replaceFirst(' ', '\n') : firmaSurrexi,
            semanticsLabel: firmaSurrexi, style: serif(parla && compatta ? 16 : 22)))),

        ]),
        actions: [
          if (parla)
            Tooltip(message: quota, child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * (compatta ? .29 : .36)),
              child: TextButton(
                onPressed: () => setState(() => _vediOfferte = true),
                child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (compatta) ...[
                    const Icon(Icons.chat_bubble_outline, color: kOroChiaro, size: 16),
                    const SizedBox(width: 6),
                  ],
                  Text(compatta ? '$residuo' : quota, style: const TextStyle(color: kOroChiaro)),
                ])),
              ),
            )),
        ],
      ),
      body: Cosmo(scena: 'osservatorio', child: ScenaSurrexi(cielo: 0, child: s == null
          ? Center(child: SingleChildScrollView(padding: const EdgeInsets.all(20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SizedBox(height: MediaQuery.sizeOf(context).height * .32),
                Pannello(opaco: true, child: Column(children: [
                  Text(tr('Parla con Surrexi'), textAlign: TextAlign.center, style: serif(27)),
                  const SizedBox(height: 8),
                  if (_errore == null) const AttesaCeleste(lato: 36, colore: kOro)
                  else ...[
                    Semantics(liveRegion: true, child: Text(testoDellaGuida(_errore!), textAlign: TextAlign.center, style: const TextStyle(color: kTesto))),
                    const SizedBox(height: 14),
                    if (_account.registrato)
                      PulsanteOro(tr('Riprova'), onTap: _carica)
                    else
                      PulsanteOro(tr('Accedi o crea un account'), onTap: () async {
                        await Navigator.of(context).push(rottaBenvenuto(widget.gioco));
                        if (mounted) await _carica();
                      }),
                  ],
                ])),
              ])))
          : !parla
              ? _offerte()
              : Column(children: [
                  Expanded(
                    child: ListView(controller: _scorri, padding: const EdgeInsets.all(14), children: [
                      if (_chat.isEmpty && _fallito == null)
                        Padding(
                          padding: EdgeInsets.fromLTRB(6, MediaQuery.sizeOf(context).height * .34, 6, 12),
                          child: _parole(tr('Parliamo di parole'),
                            tr('Chiedi a Surrexi quello che vuoi: parole, curiosità, consigli sul gioco. Non ti dirà le soluzioni degli enigmi.')),
                        ),
                      for (final m in _chat)
                        Align(
                          alignment: m['role'] == 'user' ? Alignment.centerLeft : Alignment.centerRight,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                            constraints: BoxConstraints(maxWidth: (MediaQuery.sizeOf(context).width * .82).clamp(0.0, 520.0).toDouble()),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                                colors: m['role'] == 'user'
                                    ? const [Color(0xF02F3464), Color(0xF01C2044)]
                                    : const [Color(0xF0232648), Color(0xF0141832)]),
                              borderRadius: const BorderRadius.all(Radius.circular(18)).copyWith(
                                bottomLeft: m['role'] == 'user' ? const Radius.circular(4) : null,
                                bottomRight: m['role'] == 'user' ? null : const Radius.circular(4)),
                              border: Border.all(color: m['role'] == 'user' ? const Color(0x559FB2E8) : kFiletto),
                            ),
                            child: Text(m['content'] ?? '',
                                style: TextStyle(color: m['pronta'] != null ? kSmorto : kTesto, height: 1.5, fontStyle: m['pronta'] != null ? FontStyle.italic : FontStyle.normal)),
                          ),
                        ),
                      if (_fallito != null && !_occupato)
                        ValueListenableBuilder<TextEditingValue>(
                          valueListenable: _testo,
                          builder: (context, bozza, _) => bozza.text.trim() == _fallito
                              ? const SizedBox.shrink()
                              : ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(_fallito!, maxLines: 2, overflow: TextOverflow.ellipsis),
                                  trailing: TextButton(onPressed: () => _manda(riprova: true), child: Text(tr('Riprova'))),
                                ),
                        ),
                      if (_occupato) Align(alignment: Alignment.centerRight, child: Semantics(liveRegion: true, child: Text(tr('Surrexi sta scrivendo…'), style: const TextStyle(color: kSmorto)))),
                    ]),
                  ),
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
                      child: Row(children: [
                        Expanded(
                          child: TextField(
                            controller: _testo,
                            minLines: 1,
                            maxLines: 4,
                            maxLength: 1500,
                            style: const TextStyle(color: kTesto),
                            decoration: InputDecoration(hintText: tr('Scrivi a Surrexi…'), hintStyle: TextStyle(color: kSmorto), counterText: ''),
                          ),
                        ),
                        IconButton(tooltip: tr('Invia'), onPressed: _occupato ? null : _manda, icon: const Icon(Icons.send_rounded, color: kOro)),
                      ]),
                    ),
                  ),
                ]))),
    );
  }
}
