import '../widget/scheletro.dart';
import '../widget/stato_vuoto.dart';
import '../servizi/account.dart' show rimuoviAmico, ReazioniSfide;
import '../servizi/aspetto_remoto.dart';
import 'benvenuto.dart' show InvitoAccount;
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'modalita.dart' show SchermataDuello;
import 'package:flutter/services.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/condividi.dart';
import '../widget/invito_duello.dart';
import '../widget/qr_amico.dart';
import 'filo.dart';
import 'partita.dart';
import 'sociale.dart';
import 'club.dart';
import '../servizi/lingua.dart';

/// Idea 94, 95, 27: amici con il codice AFF-…, sfide dirette (stesso enigma, vince chi usa
/// meno indizi), Filo condiviso (stessi 5 enigmi) e inviti con premio.
class SchermataAmici extends StatefulWidget {
  final Gioco gioco;

  /// Solo per le foto di prova.
  final Map<String, dynamic>? amiciProva, sfideProva, invitiProva;
  const SchermataAmici({super.key, required this.gioco, this.amiciProva, this.sfideProva, this.invitiProva});
  @override
  State<SchermataAmici> createState() => _SchermataAmiciState();
}

class _SchermataAmiciState extends State<SchermataAmici> with WidgetsBindingObserver {
  Gioco get g => widget.gioco;
  Map<String, dynamic>? _amici, _sfide, _inviti;
  String? _erroreAmici, _erroreSfide, _erroreInviti;
  bool _aggiornamento = false, _rimozione = false;
  final _reazioni = ReazioniSfide();
  bool _daAggiornare = false;

  int get _daGiocare => (_sfide?['sfide'] as List? ?? const [])
      .whereType<Map>().where((s) => s['mio'] == null).length;

  Set<String> get _nickAmici => {
    for (final amico in (_amici?['amici'] as List? ?? const []).whereType<Map>())
      if (amico['nick'] is String) amico['nick'] as String,
  };

  Future<void> _reagisci(Map<String, dynamic> sfida, String scelta) async {
    final sessione = g.account.token;
    if (sessione == null || !_reazioni.possibile(sfida, _nickAmici)) return;
    final richiesta = _reazioni.invia(g.account.acc, sfida, _nickAmici, scelta);
    setState(() {});
    final ok = await richiesta;
    if (!mounted || sessione != g.account.token) return;
    setState(() {});
    if (!ok) {
      _messaggio(tr('Reazione non confermata. Aggiorna le sfide.'), errore: true);
      await _aggiorna();
    }
  }

  int _revisioneAmici = 0;
  final _codice = TextEditingController();
  bool _codiceMancante = false, _aggiunta = false;
  final _enigmaCondiviso = TextEditingController();

  bool get _prova => widget.amiciProva != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (_prova) _aggiorna();
  }

  Timer? _giro;
  bool _visibile = false;
  bool get _inPrimoPiano {
    final stato = WidgetsBinding.instance.lifecycleState;
    return _visibile && (stato == null || stato == AppLifecycleState.resumed);
  }
  int _giriParziali = 0;
  DateTime? _prossimo;
  static const _intervallo = Duration(seconds: 20);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _visibile = ModalRoute.isCurrentOf(context) ?? true;
    _programma();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) => _programma();

  // Nessun risveglio a pagina coperta. Alla ripresa recuperiamo una sola
  // lettura scaduta, anche dopo aver lasciato il telefono bloccato a lungo.
  void _programma() {
    if (_prova || !_inPrimoPiano || !g.account.registrato) {
      _giro?.cancel();
      _giro = null;
      return;
    }
    if (_aggiornamento) return;
    if (_daAggiornare) {
      _aggiorna();
      return;
    }
    if (_giro != null) return;
    final attesa = _prossimo?.difference(DateTime.now());
    if (attesa == null || attesa <= Duration.zero) {
      _aggiorna();
      return;
    }
    _giro = Timer(attesa > _intervallo ? _intervallo : attesa, () {
      _giro = null;
      _aggiorna(automatico: true);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _giro?.cancel();
    _codice.dispose();
    _enigmaCondiviso.dispose();
    super.dispose();
  }

  Future<void> _aggiorna({bool automatico = false}) async {
    if (_prova) {
      setState(() {
        _amici = widget.amiciProva;
        _sfide = widget.sfideProva ?? {};
        _inviti = widget.invitiProva ?? {};
      });
      return;
    }
    if (!g.account.registrato) return;
    // Un esito può arrivare prima che la pagina torni visibile, oppure
    // durante una lettura precedente. Recuperalo una sola volta al rientro.
    if (_aggiornamento || !_inPrimoPiano) {
      if (!automatico) _daAggiornare = true;
      return;
    }
    _daAggiornare = false;
    _giro?.cancel();
    _giro = null;
    _aggiornamento = true;
    // Amici e sfide cambiano durante il gioco. Inviti e catalogo delle
    // reazioni bastano una volta al minuto, salvo errori o gesto manuale.
    final completa = !automatico || _giriParziali >= 2 ||
        _erroreAmici != null || _erroreInviti != null;
    _giriParziali = completa ? 0 : _giriParziali + 1;
    final revisione = _revisioneAmici;
    try {
      final sessione = g.account.token;
      final (amici, sfide, inviti) = await (
        g.account.acc('amici'),
        g.account.acc('sfide'),
        completa ? g.account.acc('inviti') : Future.value(null),
      ).wait;
      if (!mounted || sessione != g.account.token) return;
      final lista = sfide.$1?['sfide'];
      if ((completa || _reazioni.testi.isEmpty) &&
          lista is List && lista.whereType<Map>().any((s) => s['esito'] != null)) {
        if (!_inPrimoPiano) {
          _daAggiornare = true;
        } else {
          _reazioni.carica(g.account.acc, Lingua.codice.value).then((_) {
            if (mounted && sessione == g.account.token) setState(() {});
          });
        }
      }
      setState(() {
        if (revisione == _revisioneAmici) {
          _amici = amici.$1 ?? _amici;
          _erroreAmici = amici.$2;
        }
        _sfide = sfide.$1 ?? _sfide;
        _erroreSfide = sfide.$2;
        if (inviti != null) {
          _inviti = inviti.$1 ?? _inviti;
          _erroreInviti = inviti.$2;
        }
      });
    } finally {
      _aggiornamento = false;
      if (mounted) {
        _prossimo = DateTime.now().add(_intervallo);
        _programma();
        unawaited(_controllaDuelli());
      }
    }
  }

  /// Un invito a un duello dal vivo vale tre minuti: chi aspetta qui l'amico lo riceve
  /// senza dover tornare alla Home.
  Future<void> _controllaDuelli() async {
    if (_prova || !_inPrimoPiano || g.percorsoBloccato) return;
    final codice = await chiediInvitoDuello(context, g.account, ammesso: () => mounted && _inPrimoPiano);
    if (codice == null || !mounted) return;
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataDuello(gioco: g, codiceInvito: codice)));
  }

  void _messaggio(String t, {bool errore = false}) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t), backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF141832)));

  Future<void> _aggiungi() async {
    if (_aggiunta) return;
    final c = _codice.text.trim();
    if (c.isEmpty) {
      setState(() => _codiceMancante = true);
      return;
    }
    final sessione = g.account.token;
    setState(() => _aggiunta = true);
    final (j, e) = await g.account.acc('amico-aggiungi', {'codice': c});
    if (!mounted) return;
    setState(() => _aggiunta = false);
    if (sessione != g.account.token) return;
    if (e != null || j?['amici'] is! List) {
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context).showSnackBar(avvisoIscrizione(e ?? tr('Errore del server.'), amici: true));
      return;
    }
    if (_codice.text.trim() == c) _codice.clear();
    setState(() {
      ++_revisioneAmici;
      _erroreAmici = null;
      _amici = {...?_amici, 'amici': j!['amici']};
    });
    _messaggio(tr('Amico aggiunto!'));
  }

  Future<void> _rimuovi(String nick) async {
    if (_rimozione || _prova) return;
    final sessione = g.account.token;
    _rimozione = true;
    try {
      final elenco = await rimuoviAmico(nick,
        abilitato: () => mounted && sessione != null && g.account.token == sessione &&
            AspettoRemoto.funzione('rimuovi_amico'),
        conferma: () async => await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            title: Text(tr('Rimuovere @{nick} dagli amici?', {'nick': nick})),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
              TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Rimuovi'))),
            ],
          ),
        ) == true,
        invia: (via, dati) => g.account.acc(via, dati),
      );
      if (!mounted || elenco == null) return;
      setState(() {
        _revisioneAmici++;
        _amici = {...?_amici, 'amici': elenco};
        _erroreAmici = null;
      });
    } catch (_) {
      if (mounted) _messaggio(tr('Impossibile rimuovere questo amico. Riprova.'), errore: true);
    } finally {
      _rimozione = false;
    }
  }

  /// App Store 1.2: segnalare un giocatore (arriva nell'admin tra le segnalazioni) o bloccarlo.
  Future<void> _segnalaOBlocca(String nick, String azione) async {
    if (azione == 'segnala') {
      final motivo = TextEditingController();
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(tr('Segnala @{nick}', {'nick': nick}), style: serif(20)),
          content: TextField(
            controller: motivo,
            maxLength: 300,
            style: const TextStyle(color: kTesto),
            decoration: InputDecoration(hintText: tr('Cosa è successo? (facoltativo)')),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Invia'))),
          ],
        ),
      );
      if (ok != true) return;
      final (_, e) = await g.account.acc('giocatore-segnala', {'nick': nick, 'motivo': motivo.text});
      if (!mounted) return;
      return e != null ? _messaggio(e, errore: true) : _messaggio(tr('Grazie: controlleremo entro 24 ore.'));
    }
    final ok = await confermaAzioneDistruttiva(context,
      titolo: tr('Bloccare @{nick}?', {'nick': nick}),
      dettaglio: tr('Non sarete più amici e non potrà più invitarti né sfidarti.'),
      conferma: tr('Blocca'),
    );
    if (!ok || !mounted) return;
    final sessione = g.account.token;
    final (j, e) = await g.account.acc('giocatore-blocca', {'nick': nick});
    if (!mounted || sessione != g.account.token) return;
    if (e != null || j?['amici'] is! List) return _messaggio(e ?? tr('Errore del server.'), errore: true);
    setState(() {
      ++_revisioneAmici;
      _amici = {...?_amici, 'amici': j!['amici']};
      _erroreAmici = null;
    });
    _messaggio(tr('@{nick} è bloccato.', {'nick': nick}));
  }

  Future<void> _sfida(String nick) async {
    if (g.percorsoBloccato) return _messaggio(Gioco.avvisoPercorsoSolo);
    final tipo = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 20,
          child: ColonnaFinestra(children: [
            Text(tr('Sfida @{nick}', {'nick': nick}), style: serif(20)),
            ListTile(
              leading: const MedaglioneCeleste(icona: Icons.bolt),
              title: Text(tr('Duello dal vivo'), style: TextStyle(color: kTesto)),
              subtitle: Text(tr('Gli arriva l\'invito: quando accetta giocate lo stesso enigma insieme'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
              onTap: () => Navigator.pop(c, 'vivo'),
            ),
            ListTile(
              leading: const MedaglioneCeleste(icona: Icons.linear_scale),
              title: Text(tr('Filo condiviso'), style: TextStyle(color: kTesto)),
              subtitle: Text(tr('Gli stessi 5 enigmi a tema: poi confrontate i percorsi'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
              onTap: () => Navigator.pop(c, 'filo'),
            ),
          ]),
        ),
      ),
    );
    if (tipo == null) return;
    if (tipo == 'vivo') {
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataDuello(gioco: g, invita: nick)));
      return;
    }
    final e = tipo == 'enigma' ? g.enigmaPerTe() : null;
    final (j, err) = await g.account.acc('sfida-crea', {
      'nick': nick,
      'tipo': tipo,
      if (e != null) 'enigma': e.id,
      if (tipo == 'filo') 'seme': math.Random().nextInt(999999999) + 1,
    });
    if (!mounted) return;
    if (err != null) return _messaggio(err, errore: true);
    _messaggio(tr('Sfida lanciata a @{nick}: ora tocca a te giocarla!', {'nick': nick}));
    await _gioca(Map<String, dynamic>.from(j!['sfida'] as Map));
  }

  Future<void> _gioca(Map<String, dynamic> sf) async {
    if (g.percorsoBloccato) return _messaggio(Gioco.avvisoPercorsoSolo);
    final avversario = sf['avversario'];
    Map<String, dynamic>? esito;
    if (sf['tipo'] == 'filo') {
      final f = Filo.crea(g.catalogo.liberi, g.temaDi, {}, rnd: math.Random((sf['seme'] as num).toInt()));
      if (f == null) return;
      final inizio = DateTime.now();
      // L'esito parte appena il filo è finito: chi chiude il gioco sul risultato non perde la sfida.
      void finito() => _inviaEsito(sf, {
        'punti': f.trovate * 20 + (f.indovinato ? (6 - (f.ipotesiDopo ?? 5)) * 10 : 0),
        'secondi': DateTime.now().difference(inizio).inSeconds,
        'risolta': f.trovate == f.enigmi.length,
        'percorso': tr('{trovate}/{enigmi} trovate{testo}', {'trovate': f.trovate, 'enigmi': f.enigmi.length, 'testo': f.indovinato ? tr(', tema indovinato dopo {ipotesiDopo}', {'ipotesiDopo': f.ipotesiDopo}) : ''}),
      });
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataFilo(gioco: g, filo: f, onFinito: finito)));
      if (mounted && !f.finito) _messaggio(tr('Il Filo non è finito: la sfida resta aperta.'));
      return;
    } else {
      final e = g.catalogo.perId(sf['enigma'].toString());
      if (e == null) return _messaggio(tr('Questo enigma non c\'è sul tuo telefono: aggiorna l\'app.'), errore: true);
      await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(unoSolo: true, 
          gioco: g,
          enigma: e,
          modo: Modo.classic,
          titolo: tr('SFIDA CON @{nome}', {'nome': avversario.toString().toUpperCase()}),
          onFine: (p) => esito = {'risolta': p.risolta, 'indizi': p.indiziUsati, 'tentativi': p.tentativi.length, 'secondi': p.durata.inSeconds,
            // il server controlla la parola prima di dare la vittoria (buchi di monete, QA 7/12)
            if (p.risolta && p.tentativi.isNotEmpty) 'parola': p.tentativi.last.parola},
        ),
      ));
    }
    if (esito != null) await _inviaEsito(sf, esito!);
  }

  Future<void> _inviaEsito(Map<String, dynamic> sf, Map<String, dynamic> esito) async {
    if (!mounted) return;
    final avversario = sf['avversario'];
    final (j, err) = await g.account.acc('sfida-esito', {'id': sf['id'], ...esito});
    if (err == null && g.progressi.posseduti.add('medaglia_amicizia')) await g.progressi.salva();
    if (!mounted) return;
    if (err != null) return _messaggio(err, errore: true);
    final v = Map<String, dynamic>.from(j!['sfida'] as Map);
    _messaggio(switch (v['esito']) {
      'vinta' => tr('Hai vinto contro @{avversario}! +30 monete in arrivo', {'avversario': avversario}),
      'persa' => tr('@{avversario} ha fatto meglio questa volta', {'avversario': avversario}),
      'pari' => tr('Pareggio con @{avversario}', {'avversario': avversario}),
      _ => tr('Fatto! Aspettiamo che giochi @{avversario}', {'avversario': avversario}),
    });
    _aggiorna();
  }

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 3,
        animationDuration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : null,
        child: Scaffold(
          body: Cosmo(scena: 'lanterne', 
            child: SafeArea(
              child: Column(children: [
                TestataScena(arte: 'lanterne', child: Row(children: [
                  IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                  Expanded(child: Text(tr('Amici e sfide'), style: serif(24))),
                ])),
                if (!g.account.registrato && !_prova)
                  Expanded(child: InvitoAccount(g, tr('Accedi per aggiungere amici, invitarli e sfidarli.'), arte: 'lanterne'))
                else ...[
                  ColoredBox(color: const Color(0xB3090C21), child: TabBar(
                    tabs: [
                      Tab(text: tr('Amici')),
                      Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(tr('Sfide')),
                        if (_daGiocare > 0) ...[
                          const SizedBox(width: 6),
                          Badge(
                            backgroundColor: kOro,
                            textColor: kInchiostro,
                            label: Semantics(
                              label: '${tr('Gioca la sfida')} · $_daGiocare',
                              excludeSemantics: true,
                              child: Text('$_daGiocare'),
                            ),
                          ),
                        ],
                      ]))),
                      Tab(text: tr('Invita')),
                    ],
                  )),
                  Expanded(
                    child: TabBarView(children: [_schedaAmici(), _schedaSfide(), _schedaInviti()]),
                  ),
                ],
              ]),
            ),
          ),
        ),
      );

  Widget _codiceMio(String? codice) => CopertinaCeleste(
        arte: 'cittadella', sopra: tr('Il tuo codice amico'), titolo: codice ?? '…',
        testo: tr('Condividilo: dopo 5 partite ricevete 100 monete a testa.'),
        figlio: Wrap(spacing: 8, runSpacing: 8, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.qr_code_2, size: 19),
            label: Text(tr('Mostra il codice QR')),
            onPressed: codice == null ? null : () => mostraQrAmico(context, codice: codice, nick: g.account.nick),
          ),
          IconButton(
            style: _tondoAmici,
            tooltip: tr('Copia il codice'),
            icon: const Icon(Icons.copy, size: 19),
            onPressed: codice == null
                ? null
                : () {
                    Clipboard.setData(ClipboardData(text: codice));
                    _messaggio(tr('Codice copiato'));
                  },
          ),
          Builder(
            builder: (b) => IconButton(
              style: _tondoAmici,
              tooltip: tr('Condividi'),
              icon: const Icon(Icons.share, size: 19),
              onPressed: codice == null
                  ? null
                  : () => condividi(b, tr('Gioca con me ad Allusive! Quando crei l\'account inserisci il mio codice {codice}: dopo 5 partite riceviamo 100 monete a testa.', {'codice': codice})),
            ),
          ),
        ]),
      );
  static final _tondoAmici = IconButton.styleFrom(minimumSize: const Size.square(48), foregroundColor: const Color(0xFFFFEBC5),
      backgroundColor: const Color(0xE81B1E3E), side: const BorderSide(color: kFiletto));

  Future<void> _giocaCondiviso() async {
    if (g.percorsoBloccato) return _messaggio(Gioco.avvisoPercorsoSolo);
    var t = _enigmaCondiviso.text.trim();
    final i = t.indexOf('/e/');
    if (i >= 0) {
      // Un link troncato può contenere una sequenza percentuale incompleta.
      final id = t.substring(i + 3).split(RegExp(r'[?#\s]')).first;
      try {
        t = Uri.decodeComponent(id);
      } on FormatException {
        t = '';
      } on ArgumentError {
        t = '';
      }
    }
    final e = g.catalogo.perId(t);
    if (e == null) {
      _messaggio(tr('Non trovo questo enigma: forse il tuo amico ha una versione più nuova del gioco.'), errore: true);
      return;
    }
    _enigmaCondiviso.clear();
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: e, modo: Modo.classic, titolo: tr('ENIGMA CONDIVISO')),
    ));
    if (mounted) setState(() {});
  }

  Widget _schedaAmici() {
    if (_amici == null) {
      return _erroreAmici != null
          ? ErrorePagina(_erroreAmici!, riprova: _aggiorna)
          : const Scheletro();
    }
    final l = _amici!['amici'] as List? ?? const [];
    final testata = <Widget>[
        if (_erroreAmici != null) ErroreCaricamento(_erroreAmici!, riprova: _aggiorna),
        _codiceMio(_amici!['codice'] as String?),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _codice,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _aggiungi(),
              onChanged: (testo) {
                if (_codiceMancante && testo.trim().isNotEmpty) setState(() => _codiceMancante = false);
              },
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: kTesto),
              decoration: InputDecoration(
                hintText: tr('Codice AFF-… o @nickname'),
                errorText: _codiceMancante ? tr('Inserisci un codice AFF-… o un @nickname.') : null,
                errorMaxLines: 5,
                filled: true,
                fillColor: const Color(0xFF141832),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 110, child: PulsanteOro(tr('Aggiungi'), altezza: 50, dimensione: 15, onTap: _aggiunta ? null : _aggiungi)),
        ]),
        const SizedBox(height: 14),
        // idea 6: un enigma condiviso da un amico (link o codice)
        Text(tr('Gioca un enigma condiviso'), style: serif(17)),
        const SizedBox(height: 6),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _enigmaCondiviso,
              textInputAction: TextInputAction.go,
              onSubmitted: (_) => _giocaCondiviso(),
              style: const TextStyle(color: kTesto),
              decoration: InputDecoration(
                hintText: tr('Incolla il link o il codice'),
                filled: true,
                fillColor: const Color(0xFF141832),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(width: 110, child: PulsanteOro(tr('Gioca'), altezza: 50, dimensione: 15, onTap: _giocaCondiviso)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAttivita(gioco: widget.gioco))),
              icon: const Icon(Icons.dynamic_feed_outlined, color: kOroChiaro, size: 18),
              label: Text(tr('Attività'), style: TextStyle(color: kOroChiaro)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: kBordoOro)),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataClub(gioco: widget.gioco))),
              icon: const Icon(Icons.shield_outlined, color: kOroChiaro, size: 18),
              label: Text(tr('Club'), style: TextStyle(color: kOroChiaro)),
              style: OutlinedButton.styleFrom(side: const BorderSide(color: kBordoOro)),
            ),
          ),
        ]),
        const SizedBox(height: 14),
        if (l.isEmpty) StatoVuoto(arte: 'avatar',
          frase: tr('Ancora nessun amico: scambiatevi i codici!'),
          azione: tr('Aggiorna'), onTap: _aggiorna),
    ];
    return RefreshIndicator(
      color: kOro,
      backgroundColor: kInchiostro,
      onRefresh: _aggiorna,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(14),
        itemCount: testata.length + l.length,
        itemBuilder: (_, indice) {
          if (indice < testata.length) return testata[indice];
          final a = l[indice - testata.length] as Map;
          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 7, 8, 7),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xE9202C48), Color(0xF512142D)]),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kBordoTasto),
            ),
            child: Row(children: [
              Expanded(
                child: Semantics(
                  button: true,
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
                        SchermataProfiloPubblico(gioco: widget.gioco, nick: a['nick'].toString()))),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('@${a['nick']} ›', style: const TextStyle(color: kTesto, fontSize: 15, fontWeight: FontWeight.w600)),
                        if (a['livello'] != null) ...[
                          const SizedBox(height: 3),
                          Text(a['elo'] == null
                              ? tr('Liv. {livello}', {'livello': a['livello']})
                              : tr('Livello {livello} · livello onesto {elo}', {'livello': a['livello'], 'elo': a['elo']}),
                            style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                        ],
                      ]),
                    ),
                  ),
                ),
              ),
              SizedBox(width: 96, child: PulsanteOro(tr('Sfida'), altezza: 48, dimensione: 14, onTap: () => _sfida(a['nick'].toString()))),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert, color: kSmorto),
                color: const Color(0xFF141832),
                onSelected: (v) => v == 'rimuovi'
                    ? _rimuovi(a['nick'].toString())
                    : _segnalaOBlocca(a['nick'].toString(), v),
                itemBuilder: (_) => [
                  if (AspettoRemoto.funzione('rimuovi_amico') && !_prova)
                    PopupMenuItem(value: 'rimuovi', child: Text(tr('Rimuovi'), style: const TextStyle(color: kTesto))),
                  PopupMenuItem(value: 'segnala', child: Text(tr('Segnala'), style: const TextStyle(color: kTesto))),
                  PopupMenuItem(value: 'blocca', child: Text(tr('Blocca'), style: const TextStyle(color: Color(0xFFFF8A8A)))),
                ],
              ),
            ]),
          );
        },
      ),
    );
  }

  Widget _schedaSfide() {
    // Prima i turni che richiedono un’azione. Mantieni la cronologia in ciascun gruppo.
    final tutte = (_sfide?['sfide'] as List? ?? const []).whereType<Map>();
    final l = [
      for (final daGiocare in [true, false])
        for (final x in tutte)
          if ((x['mio'] == null) == daGiocare) Map<String, dynamic>.from(x),
    ];
    if (_erroreSfide != null && l.isEmpty) return ErrorePagina(_erroreSfide!, riprova: _aggiorna);
    if (_sfide == null) return const Scheletro();
    if (l.isEmpty) {
      return Center(child: SingleChildScrollView(
        primary: false,
        child: StatoVuoto.informativo(arte: 'anfiteatro', frase: tr('Nessuna sfida. Sfida un amico dalla scheda Amici!')),
      ));
    }
    String riga(Map? e, bool filo, {bool mio = false}) => e == null
        ? (mio ? tr('devi ancora giocare') : tr('deve ancora giocare'))
        : e['fatto'] == true
            ? (mio ? tr('hai già giocato') : tr('ha già giocato'))
            : filo
                ? tr('{percorso} · {punti} punti', {'percorso': e['percorso'], 'punti': e['punti']})
                : e['risolta'] == true
                    ? tr('{indizi} indizi, {tentativi} tentativi', {'indizi': e['indizi'], 'tentativi': e['tentativi']})
                    : tr('non trovata');
    return RefreshIndicator(
      color: kOro,
      backgroundColor: kInchiostro,
      onRefresh: _aggiorna,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
        if (_erroreSfide != null) ErroreCaricamento(_erroreSfide!, riprova: _aggiorna),
        for (final s in l)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight,
                colors: [
                  switch (s['esito']) {
                    'vinta' => const Color(0xFF193A40),
                    'persa' => const Color(0xFF382039),
                    _ => s['mio'] == null ? const Color(0xFF433153) : const Color(0xFF141832),
                  },
                  const Color(0xF512142D),
                ],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                  color: switch (s['esito']) {
                'vinta' => const Color(0xFF7BE0A0),
                'persa' => const Color(0xFFFF8A8A),
                _ => s['mio'] == null ? kOro : const Color(0xFF3F3578),
              }),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(s['mio'] == null ? Icons.play_circle_outline_rounded :
                    s['tipo'] == 'filo' ? Icons.linear_scale : Icons.bolt,
                    color: s['mio'] == null ? kOroChiaro : kSmorto, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(tr('{testo} con @{avversario}', {'testo': s['tipo'] == 'filo' ? tr('Filo condiviso') : tr('Sfida'), 'avversario': s['avversario']}),
                        style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700))),
                if (s['esito'] != null)
                  Text(
                      switch (s['esito']) {
                        'vinta' => tr('VINTA'),
                        'persa' => tr('PERSA'),
                        _ => tr('PARI'),
                      },
                      style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w800, letterSpacing: 1)),
              ]),
              const SizedBox(height: 6),
              Text('${tr('Tu')}: ${riga(s['mio'] as Map?, s['tipo'] == 'filo', mio: true)}', style: const TextStyle(color: kSmorto, fontSize: 13)),
              Text('@${s['avversario']}: ${riga(s['suo'] as Map?, s['tipo'] == 'filo')}', style: const TextStyle(color: kSmorto, fontSize: 13)),
              if (s['reazione'] != null)
                ReazioneRicevuta(s, _reazioni.testi),
              if (_reazioni.possibile(s, _nickAmici)) ...[
                const SizedBox(height: 8),
                Text(tr('Una reazione per entrambi. Vale la prima inviata.'), style: const TextStyle(color: kOroChiaro)),
                Wrap(spacing: 6, children: [
                  for (final voce in _reazioni.testi.entries)
                    ActionChip(label: Text(voce.value), onPressed: () => _reagisci(s, voce.key)),
                ]),
              ],
              if (s['mio'] == null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: PulsanteOro(tr('Gioca la sfida'), altezza: 40, dimensione: 15, onTap: () => _gioca(s)),
                ),
            ]),
          ),
      ]),
    );
  }

  Widget _schedaInviti() {
    if (_erroreInviti != null && _inviti == null) return ErrorePagina(_erroreInviti!, riprova: _aggiorna);
    if (_inviti == null) return const Scheletro();
    final l = [for (final x in _inviti?['invitati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return RefreshIndicator(
      color: kOro, backgroundColor: kInchiostro,
      onRefresh: _aggiorna,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
      if (_erroreInviti != null) ErroreCaricamento(_erroreInviti!, riprova: _aggiorna),
      _codiceMio(_inviti?['codice'] as String? ?? _amici?['codice'] as String?),
      const SizedBox(height: 12),
      Text(
        tr('Manda il tuo codice a un amico. Quando crea l\'account lo inserisce: dopo le sue prime 5 partite ricevete 100 monete a testa.'),
        style: TextStyle(color: kSmorto, fontSize: 14, height: 1.4),
      ),
      const SizedBox(height: 14),
      for (final x in l)
        Material(
          type: MaterialType.transparency,
          child: ListTile(
          tileColor: kPannello,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          leading: ExcludeSemantics(child: SizedBox.square(
            dimension: 24,
            child: x['premiato'] == true
              ? const Icon(Icons.check_circle, color: Color(0xFF7BE0A0))
              : Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(
                    value: (((x['partite'] as num?) ?? 0) / 5).clamp(0, 1).toDouble(),
                    color: kOro, backgroundColor: const Color(0x33FFFFFF),
                    strokeWidth: 2, strokeCap: StrokeCap.round,
                  ),
                  const Icon(Icons.star_rounded, color: kOroChiaro, size: 15),
                ]),
          )),
          title: Text('@${x['nick']}', style: const TextStyle(color: kTesto)),
          subtitle: Text(x['premiato'] == true ? tr('Premio ricevuto') : tr('{partite}/5 partite', {'partite': x['partite'] ?? 0}),
              style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        )),
    ]));
  }
}

class ReazioneRicevuta extends StatelessWidget {
  final Map<String, dynamic> sfida;
  final Map<String, String> testi;
  const ReazioneRicevuta(this.sfida, this.testi, {super.key});

  @override
  Widget build(BuildContext context) {
    final r = sfida['reazione'];
    final nick = sfida['avversario'];
    if (sfida['esito'] == null || nick is! String || nick.isEmpty ||
        r is! Map || r['mia'] != false) return const SizedBox.shrink();
    final testo = testi[r['id']];
    if (testo == null || testo.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text(tr('Reazione di @{nick} · {testo}', {'nick': nick, 'testo': testo}),
          style: const TextStyle(color: kOroChiaro)),
    );
  }
}
