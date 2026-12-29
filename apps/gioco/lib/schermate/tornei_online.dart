import '../widget/movimento.dart' show movimentoRidotto;
import '../widget/scena_musica.dart';
import '../widget/lustro_premi.dart';
import 'stanze.dart' show CicloMultiplayer, CodiceInvito;
import '../widget/scheletro.dart';
import 'benvenuto.dart' show InvitoAccount;
import 'negozio.dart' show Intestazione;
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../servizi/dati.dart';
import '../servizi/pubblicita.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/figura_atlante.dart';
import '../widget/scena_destinazione.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/trionfo.dart';
import '../widget/regia_esito.dart';
import '../servizi/lingua.dart';

part 'tornei_righe.dart';
part 'posizione_torneo.dart';

String? _statoFascia(Map dati) {
  final testo = dati['statoTesto'];
  return testo is String && testo.trim().isNotEmpty ? testo.trim() : null;
}

class DettaglioFascia extends StatelessWidget {
  final Map dati;
  final bool vuota;
  final bool mostraFuso;
  const DettaglioFascia(this.dati, {super.key, this.vuota = false, this.mostraFuso = false});

  @override
  Widget build(BuildContext context) {
    if (dati['attivo'] == false || dati['errore'] != null) return const SizedBox.shrink();
    final stato = _statoFascia(dati);
    if (vuota) return Text(stato ?? tr('Le prossime fasce saranno disponibili lunedì.'));
    final inizio = DateTime.tryParse(dati['inizio'].toString())?.toLocal();
    if (inizio == null) return const SizedBox.shrink();
    final orario = _formattaFinale(inizio);
    final tabelloni = dati['tabelloni'];
    final iscritti = tabelloni is List ? tabelloni.whereType<Map>()
        .map((t) => t['posti']).whereType<int>().fold<int>(0, (a, b) => a + b) : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(iscritti == null ? orario : tr('{f} · {t} iscritti', {'f': orario, 't': iscritti})),
      if (mostraFuso)
        Text(tr('Ora locale del telefono ({fuso})', {'fuso': inizio.timeZoneName})),
      if (stato != null) Text(stato, style: const TextStyle(color: kOroChiaro)),
    ]);
  }
}

String _dataFinale(dynamic valore) {
  final d = DateTime.tryParse(valore.toString())?.toLocal();
  return d == null ? '' : _formattaFinale(d);
}

String _formattaFinale(DateTime d) {
  String due(int n) => n.toString().padLeft(2, '0');
  return '${due(d.day)}/${due(d.month)}/${d.year} · ${due(d.hour)}:${due(d.minute)}';
}

/// Regole numeriche dei tornei decise dal server (`dettaglio` in GET tornei, da eco/config.js).
/// Restano in memoria per la sessione; senza rete valgono i numeri di ripiego.
class RegoleTorneoServer {
  static final Map<String, int> _dalServer = {};
  // Vince la regola messa dal pannello admin (tornei.*), poi il numero del Worker, poi il ripiego.
  static int _v(String k, int ripiego) => AspettoRemoto.regola<int>('tornei.$k', _dalServer[k] ?? ripiego);
  static int get secondiEnigma => _v('secondiEnigma', 120);
  static int get iscrizioniOre => _v('iscrizioniOre', 24);
  static int get minimoPartenza => _v('minimoPartenza', 4);
  static void aggiorna(Object? dettaglio) {
    if (dettaglio is! Map) return;
    for (final k in const ['secondiEnigma', 'iscrizioniOre', 'minimoPartenza']) {
      final v = dettaglio[k];
      if (v is num && v > 0) _dalServer[k] = v.toInt();
    }
  }
}

class _QuoteTorneo extends StatelessWidget {
  final Map dati;
  const _QuoteTorneo(this.dati);

  @override
  Widget build(BuildContext context) {
    final quota = dati['quota'] as num? ?? 0;
    final premi = (dati['premiAttuali'] as List? ?? const []);
    final data = _dataFinale(dati['iscrizioniFino']);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(quota == 0 ? tr('Ingresso libero') : tr('Ingresso · {quota} monete', {'quota': quota}), style: serif(19, color: kOroChiaro)),
      if (quota > 0) ...[
        if (dati['incassato'] != null) ...[
          Text(tr("Quote già versate · {incassato} monete", {'incassato': dati['incassato']})),
          Text(tr("Trattenuta del {commissionePercentuale}% · {commissioneAttuale} monete", {'commissionePercentuale': dati['commissionePercentuale'], 'commissioneAttuale': dati['commissioneAttuale']})),
        ],
        if (dati['montepremiAttuale'] != null || dati['montepremi'] != null)
          Text(tr("Montepremi maturato · {montepremiAttuale} monete", {'montepremiAttuale': dati['montepremiAttuale'] ?? dati['montepremi']}), style: const TextStyle(color: kOroChiaro)),
        if (premi.isNotEmpty) Text(tr('Ripartizione attuale · {indexed}', {'indexed': [for (final (i, premio) in premi.indexed) "${i+1}° $premio"].join(" · ")})),
        if (dati['montepremiMassimo'] != null && (dati['posti'] == null || dati['posti'] != dati['capienza']))
          Text(tr("A posti esauriti · {montepremiMassimo} monete", {'montepremiMassimo': dati['montepremiMassimo']}), style: const TextStyle(color: kSmorto)),
      ],
      if (data.isNotEmpty) Text(tr('Chiusura iscrizioni · {data}', {'data': data})),
      if (dati['minimo'] != null) Text(tr("Parte appena è pieno o, alla scadenza, con almeno {minimo} iscritti.", {'minimo': dati['minimo']})),
      if (quota > 0 || (dati['costoCreazione'] as num? ?? 0) > 0)
        Text(tr('Se il torneo viene annullato per iscritti insufficienti, il server rimborsa le quote e il costo di creazione.')),
    ]);
  }
}

// Il saldo confermato va al giocatore che ha inviato il comando anche
// se ha già chiuso la pagina. Non leggere lo State dopo la sua chiusura.
Future<(Map<String, dynamic>?, String?)> _azioneConSaldo(
    Gioco gioco, String rotta, Map<String, dynamic> dati) async {
  final account = gioco.account;
  final token = account.token;
  final esito = await account.acc(rotta, dati);
  if (token != account.token) return (null, tr('Sessione scaduta: accedi di nuovo.'));
  final j = esito.$1;
  if (j != null) account.applicaSaldo(j['saldo']);
  return esito;
}

/// Tornei personalizzati: tutti i dati e i movimenti di monete arrivano dal server.
class TorneiOnline extends StatefulWidget {
  final Gioco gioco;
  final VoidCallback? esplora;
  final bool soloParty;
  const TorneiOnline({super.key, required this.gioco, this.esplora, this.soloParty = false});
  @override
  State<TorneiOnline> createState() => _TorneiOnlineState();
}

class _TorneiOnlineState extends State<TorneiOnline> {
  Map<String, dynamic>? _dati;
  bool _occupato = false;
  String _formato = 'punteggio';
  bool _ingressoLibero = true;
  late String _visibilita = widget.soloParty ? 'party' : 'pubblico';
  int _posti = 8;
  final _codice = TextEditingController();
  CicloMultiplayer? _poll;

  @override
  void initState() {
    super.initState();
    if (!widget.gioco.account.registrato) return;
    _poll = CicloMultiplayer(const Duration(seconds: 12), (_) {
      if (mounted && !_occupato && ModalRoute.isCurrentOf(context) != false &&
          TickerMode.valuesOf(context).enabled) _carica(periodica: true);
    });
    _carica();
  }

  @override
  void dispose() {
    _poll?.cancel();
    _codice.dispose();
    super.dispose();
  }

  void _guarda(String id) {
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => _SchermataSpettatoreTorneo(gioco: widget.gioco, partitaId: id)));
  }

  String? _erroreTornei;
  bool _leggendo = false, _rileggi = false;
  Future<void> _carica({bool periodica = false}) async {
    if (!mounted) return;
    if (!widget.gioco.account.registrato) {
      _poll?.cancel();
      setState(() { _dati = null; _erroreTornei = null; });
      return;
    }
    if (_leggendo) {
      // Un'iscrizione o un cambio fascia invalida la lettura già in corso.
      if (!periodica) _rileggi = true;
      return;
    }
    final account = widget.gioco.account;
    final token = account.token;
    _leggendo = true;
    final esito = await _poll?.leggi(() => account.acc('tornei'));
    _leggendo = false;
    if (!mounted) return;
    if (token != account.token) {
      _rileggi = false;
      setState(() { _dati = null; _erroreTornei = null; });
      if (!account.registrato) _poll?.cancel();
      return;
    }
    if (_rileggi) {
      _rileggi = false;
      return _carica();
    }
    if (esito == null) return;
    final (j, e) = esito;
    _poll?.risposta(j != null && e == null);
    if (e != null || j == null) {
      setState(() => _erroreTornei = e ?? tr('Tornei non disponibili.'));
      return;
    }
    RegoleTorneoServer.aggiorna(j['dettaglio']);
    setState(() {
      _erroreTornei = null;
      _dati = j;
      _sistemaPosti();
    });
  }

  /// Posti consentiti dal server per la visibilità e il formato scelti.
  List<int> get _capienze {
    final per = _dati?['capienzePer'] as Map?;
    final lista = (per?[_visibilita] as Map?)?[_formato] as List?;
    if (lista != null) return [for (final x in lista) (x as num).toInt()];
    return [for (final x in _dati?['capienze'] as List? ?? const []) (x as num).toInt()];
  }

  void _sistemaPosti() {
    final c = _capienze;
    if (c.isNotEmpty && !c.contains(_posti)) _posti = c.first;
  }

  int? get _costo {
    final regole = _dati?['regole'] as Map?;
    if (regole == null) return null;
    final categoria = regole[_visibilita] as Map?;
    final formati = categoria?[_formato] as Map?;
    final valore = formati?[_posti.toString()];
    return valore is num ? valore.toInt() : null;
  }

  void _avvisa(String testo) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(testo)));

  Future<void> _crea() async {
    if (_occupato || _costo == null) return;
    setState(() => _occupato = true);
    try {
      await _confermaCreazione(_visibilita, _posti);
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _confermaCreazione(String visibilita, int posti) async {
    final (preventivo, errorePreventivo) = await widget.gioco.account.acc('torneo-preventivo', {
      'formato': _formato, 'visibilita': visibilita, 'capienza': posti, 'ingressoLibero': _ingressoLibero,
    });
    if (!mounted) return;
    if (preventivo == null) {
      _avvisa(errorePreventivo ?? tr('Preventivo non disponibile.'));
      return;
    }
    final costo = (preventivo['costo'] as num? ?? 0).toInt();
    final quota = (preventivo['quota'] as num? ?? 0).toInt();
    final montepremi = (preventivo['montepremi'] as num? ?? 0).toInt();
    final premi = [for (final x in preventivo['premi'] as List? ?? const []) (x as num).toInt()];
    final conferma = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        scrollable: true,
        title: Text(tr('Crea torneo'), style: serif(21)),
        content: Text(visibilita == 'party'
            ? tr('Torneo privato con {posti} posti. Creazione · {costo} monete. Ingresso gratuito, senza montepremi. Riceverai il codice da dare agli amici.', {'posti': posti, 'costo': costo})
            : tr('Torneo online con {posti} posti.\nCosto di creazione · {costo} monete\n{testo}\nPer giocare anche tu, iscriviti dopo averlo creato. Se il torneo viene annullato, ricevi il rimborso della creazione.', {'posti': posti, 'costo': costo, 'testo': quota == 0 ? tr('Ingresso libero · Nessun montepremi') : tr('Ingresso · {quota} monete\nA posti esauriti, {commissione} monete di trattenuta e {montepremi} monete al montepremi ({premi}).', {'quota': quota, 'commissione': preventivo['commissione'], 'montepremi': montepremi, 'premi': premi.join(' / ')})}),
            style: const TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Continua'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (conferma != true || !mounted) return;
    final esito = await _azioneConSaldo(widget.gioco, 'torneo-crea', {'preventivo': preventivo['nonce']});
    if (!mounted) return;
    final (j, e) = esito;
    final codice = (j?['torneo'] as Map?)?['codice'];
    _avvisa(e ?? (j == null ? tr('Torneo non creato.') : codice != null ? tr('Party creato. Codice per gli amici: {codice}', {'codice': codice}) : tr('Torneo creato. Attendi gli iscritti.')));
    _carica();
  }

  Future<void> _entra(Map<String, dynamic> torneo, {String? codice}) async {
    if (_occupato) return;
    setState(() => _occupato = true);
    try {
      if (torneo['finaleCircuito'] == true || torneo['mondiale'] == true) { await _confermaFinale(torneo); }
      else { await _confermaIngresso(torneo, codice); }
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _confermaFinale(Map f) async {
    final mondiale = f['mondiale'] == true;
    final si = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
      icon: const Center(child: ExcludeSemantics(child: IconaRicompensa(Bottino.ticket,
        protagonista: true, ripiego: Icons.confirmation_number, colore: kOroChiaro, lato: 48))),
      scrollable: true, title: Text(mondiale ? tr('Torneo mondiale') : tr('Finale del circuito')),
      content: Text(mondiale ? tr("{inizio}\n\nTabellone da 4 a 8 giocatori. Quarti al meglio di 5. Semifinali al meglio di 7 con 90 secondi di pausa dopo il quarto enigma. Finale al meglio di 10 con tre minuti di pausa dopo il quinto. Sul 5–5 contano indizi, tentativi e tempo totali, poi l’ordine di iscrizione. Il ticket torna disponibile se esci prima dell’inizio o il torneo viene annullato.", {'inizio': _dataFinale(f['inizio'] ?? f['iscrizioniFino'])}) : (Pubblicita.guadagniAccesi ? tr('{inizio}\n\nTorneo a punteggio da 4 a 32 giocatori. A parità di punti contano soluzioni, tempo e ordine di iscrizione. Il podio richiede almeno una soluzione. Il primo vince il ticket mondiale e 30 giorni senza video. Il secondo ne vince 7, il terzo 3. Si accede con quattro ticket, che vengono restituiti se la finale viene annullata o se esci prima dell’inizio.', {'inizio': _dataFinale(f['inizio'] ?? f['iscrizioniFino'])}) : tr('{inizio}\n\nTorneo a punteggio da 4 a 32 giocatori. A parità di punti contano soluzioni, tempo e ordine di iscrizione. Il podio richiede almeno una soluzione. Il primo vince il ticket mondiale. Si accede con quattro ticket, che vengono restituiti se la finale viene annullata o se esci prima dell’inizio.', {'inizio': _dataFinale(f['inizio'] ?? f['iscrizioniFino'])}))),
      actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Indietro'))),
        FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(mondiale ? tr('Usa il ticket mondiale') : tr('Iscriviti con 4 ticket')))],
    ));
    if (si != true || !mounted) return;
    final (j, e) = await widget.gioco.account.acc('finale-iscriviti', {'id': f['id']});
    if (!mounted) return;
    _avvisa(e ?? (j?['iscritto'] == true ? tr('Posto confermato nella finale.') : tr('Iscrizione non confermata.')));
    await _carica();
  }

  Future<void> _scegliQualificazione(List<Map> fasce, int quota, Map? scelto) async {
    final fascia = await showDialog<Map>(context: context, builder: (c) => SimpleDialog(
      title: Text(scelto != null ? tr('Cambia fascia') : quota == 0 ? tr('Ingresso gratuito conquistato') : tr('Ingresso · {quota} monete', {'quota': quota})),
      children: [for (final f in fasce)
        SimpleDialogOption(onPressed: () => Navigator.pop(c, f), child: DettaglioFascia(f, mostraFuso: identical(f, fasce.first))),
      ],
    ));
    if (fascia == null || !mounted || _occupato) return;
    final conferma = await showDialog<bool>(context:context,builder:(c)=>AlertDialog(
      title: Text(tr('Conferma la qualificazione')),
      content: Text(_dataFinale(fascia['inizio']) + (scelto != null
        ? tr('\nLa quota o il vantaggio della prenotazione seguono la nuova fascia.')
        : quota == 0 ? tr('\nIngresso gratis grazie alla tua vittoria.') : tr('\nQuota · {quota} monete', {'quota': quota}))),
      actions: [
        TextButton(onPressed:()=>Navigator.pop(c,false),child:Text(tr('Indietro'))),
        FilledButton(onPressed:()=>Navigator.pop(c,true),child:Text(tr('Conferma'))),
      ],
    ));
    if (conferma != true || !mounted || _occupato) return;
    setState(() => _occupato = true);
    final esito = await _azioneConSaldo(widget.gioco, 'qualificazione-iscriviti', {'fascia':fascia['fascia'],'quota':quota});
    if (!mounted) return;
    final (j, e) = esito;
    setState(() => _occupato = false);
    _avvisa(e ?? tr('Qualificazione confermata.'));
    await _carica();
  }

  Widget _sigilloFinale() {
    final circuito = _dati?['circuito_annuale'] as Map?;
    final f = circuito?['finale'] as Map?;
    final m = circuito?['mondiale'] as Map?;
    if (f == null) return const SizedBox.shrink();
    final pronto = (circuito?['ticket_settimanali'] ?? 0) >= 4;
    final iscritto = f['iscritto'] == true;
    final mondiali = (circuito?['premio']?['mondiali'] as List?)?.length ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (mondiali > 0) Text(tr('Ticket mondiali conquistati · {mondiali}', {'mondiali': mondiali}), style: const TextStyle(color: kOroChiaro)),
      if (m != null && (m['disponibile'] == true || m['iscritto'] == true)) ...[
        Text(tr("Mondiale · {m}", {'m': _dataFinale(m['inizio'])}), style: serif(18)),
        TextButton(onPressed: _occupato ? null : m['iscritto'] == true ? () => _apri(Map<String,dynamic>.from(m))
          : m['aperta'] == false ? null : () => _entra({...Map<String,dynamic>.from(m), 'mondiale':true}),
          child: Text(m['iscritto'] == true ? tr('Apri il Mondiale') : tr('Ingresso al Mondiale'))),
      ],
      if (f['qualificati'] != null) Text(tr("Qualificati · {qualificati}. Le iscrizioni aprono al quarto giocatore con quattro ticket.", {'qualificati': f['qualificati']}), style: const TextStyle(color:kSmorto)),
      if ((pronto || iscritto) && f['id'] != null) ...[
        Semantics(label: tr('Sigillo della finale'), child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0), duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 720),
          builder: (_, v, __) => SizedBox(height: 52, child: Stack(alignment: Alignment.center, children: [
            for (int i = 0; i < 4; i++) Transform.translate(offset: Offset((i - 1.5) * 23 * (1-v), 0),
              child: Opacity(opacity: 1-v, child: const IconaRicompensa(Bottino.ticket, ripiego: Icons.confirmation_number, colore: kOroChiaro, lato: 24))),
            Opacity(opacity: v, child: const IconaRicompensa(Bottino.coppa, protagonista: true, ripiego: Icons.workspace_premium, colore: kOroChiaro, lato: 44))
          ])))),
        Text('${iscritto ? tr('Sei iscritto') : tr('Finale del circuito')} · ${_dataFinale(f['inizio'])}', textAlign: TextAlign.center),
        if (iscritto) TextButton(onPressed: () => _apri(Map<String,dynamic>.from(f)), child: Text(tr('Apri la finale')))
        else PulsanteOro(f['aperta'] == false ? tr('Iscrizioni chiuse') : tr('Scopri la finale'), onTap: _occupato || f['aperta'] == false ? null :
          () => _entra({...Map<String,dynamic>.from(f), 'finaleCircuito': true})),
      ]
    ]);
  }

  Future<void> _confermaIngresso(Map<String, dynamic> torneo, String? codice) async {
    final (preventivo, errorePreventivo) = await widget.gioco.account.acc('torneo-preventivo-iscrizione', {
      if (torneo['id'] != null) 'id': torneo['id'],
      if (codice != null) 'codice': codice,
    });
    if (!mounted) return;
    if (preventivo == null) {
      _avvisa(errorePreventivo ?? tr('Iscrizione non disponibile.'));
      return;
    }
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(tr('Iscriverti al torneo?'), style: serif(21)),
        scrollable: true,
        content: _QuoteTorneo(preventivo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Iscriviti'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    final esito = await _azioneConSaldo(widget.gioco, 'torneo-unisciti', {'id': preventivo['id'], 'preventivo': preventivo['nonce']});
    if (!mounted) return;
    final (j, e) = esito;
    _avvisa(e ?? (j == null ? tr('Iscrizione non riuscita.') : tr('Iscrizione confermata.')));
    // col codice dell'amico si va subito nel suo torneo: può partire appena è pieno e nell'elenco sta più in basso
    if (codice != null && e == null && j != null) {
      _codice.clear();
      await _apri({'id': preventivo['id']});
      return;
    }
    _carica();
  }

  void _entraConCodice() {
    final codice = _codice.text.trim().toUpperCase();
    if (_occupato || codice.isEmpty) return;
    FocusScope.of(context).unfocus();
    _entra(const {}, codice: codice);
  }

  Future<void> _annulla(Map<String, dynamic> t) async {
    if (_occupato) return;
    setState(() => _occupato = true);
    final esito = await _azioneConSaldo(widget.gioco, 'torneo-annulla', {'id': t['id']});
    if (!mounted) return;
    final (j, e) = esito;
    setState(() => _occupato = false);
    _avvisa(e ?? (j == null ? tr('Errore del server.') : tr('Torneo annullato: il costo di creazione è tornato.')));
    _carica();
  }

  Future<void> _nascondi(Map<String, dynamic> t) async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        content: Text(tr('Togliere questo torneo dal tuo elenco?'), style: const TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Togli dall’elenco'), style: const TextStyle(color: kArancio))),
        ],
      ),
    );
    if (!mounted || si != true || _occupato) return;
    setState(() => _occupato = true);
    final (j, e) = await widget.gioco.account.acc('torneo-nascondi', {'id': t['id']});
    if (!mounted) return;
    setState(() => _occupato = false);
    _avvisa(e ?? (j == null ? tr('Errore del server.') : tr('Torneo tolto dal tuo elenco.')));
    _carica();
  }

  Future<void> _apri(Map<String, dynamic> t) async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataTorneoOnline(gioco: widget.gioco, id: t['id'].toString())));
    if (mounted) _carica();
  }

  Widget _arena(List<Map<String, dynamic>> tornei) {
    final live = {for (final p in (_dati?['partite_live'] as List? ?? []).whereType<Map>()) p['id']};
    bool finale(Map t) {
      final tab = t['tabellone'] as Map?;
      return live.contains(t['id']) && tab?['turno'] != null && tab!['turno'] == tab['turni'];
    }
    bool giocaFinale(Map t) {
      final turni = (t['tabellone'] as Map?)?['sfide'] as List?;
      return ((turni?.lastOrNull as List?) ?? []).whereType<Map>().any((sfida) =>
          sfida['mia'] is Map && sfida['mia']['finito'] != true && sfida['vincitore'] == null);
    }
    final t = tornei.where((t) => t['stato'] == 'in_corso' && t['iscritto'] == true &&
          (!finale(t) || giocaFinale(t))).firstOrNull ??
        tornei.where(finale).firstOrNull ??
        tornei.where((t) => t['iscritto'] == true && t['stato'] == 'iscrizioni').firstOrNull ??
        tornei.where((t) => t['stato'] == 'iscrizioni' && t['visibilita'] == 'pubblico' && t['qualificazione'] != true &&
          (_dati?['scritture'] == true || t['quota'] == 0)).firstOrNull ??
        tornei.where((t) => live.contains(t['id'])).firstOrNull;
    final biglietti = ((_dati?['circuito_annuale'] as Map?)?['ticket_settimanali'] as num?)?.toInt();
    String quando(Map t) {
      final aperto = t['stato'] == 'iscrizioni';
      final ora = DateTime.tryParse((t[aperto ? 'iscrizioniFino' : 'iniziato'] ?? '').toString())?.toLocal();
      if (ora == null) return aperto ? tr('Parte al completo o alla chiusura delle iscrizioni') : tr('In corso');
      String due(int n) => n.toString().padLeft(2, '0');
      final data = tr('{day}/{month} alle {hour}:{minute}', {'day': due(ora.day), 'month': due(ora.month), 'hour': due(ora.hour), 'minute': due(ora.minute)});
      return aperto ? tr('Parte al completo · Iscrizioni fino al {data}', {'data': data}) : tr('Iniziato il {data}', {'data': data});
    }
    final guarda = t != null && live.contains(t['id']) && (t['iscritto'] != true || finale(t) && !giocaFinale(t));
    return ScenaDestinazione(arte: kImgArte('arena'), altezzaArte: 118,
      simbolo: const IconaRicompensa(Bottino.coppa, ripiego: Icons.emoji_events_rounded, colore: kOroChiaro, lato: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t == null ? tr('Arena dei tornei') : t['qualificazione'] == true ? tr('Qualificazione settimanale') : t['mondiale'] == true ? tr('Torneo mondiale') : t['finaleCircuito'] == true ? tr('Finale del circuito') :
          '${t['formato'] == 'eliminazione' ? 'Eliminazione' : 'Torneo a punteggio'} · @${t['creatore']}',
          style: serif(24, color: kOroChiaro)),
        if (t != null) ...[
          Text((t['mondiale'] == true || t['finaleCircuito'] == true || t['qualificazione'] == true) && t['stato'] == 'iscrizioni' ? tr('Inizio · {t}', {'t': _dataFinale(t['iscrizioniFino'])}) : quando(t), style: const TextStyle(color: kTesto)),
          Text(t['qualificazione'] == true ? tr("In palio · Ticket e prossimo ingresso gratuito") : t['mondiale'] == true ? tr("Ingresso · 1 ticket mondiale") : t['finaleCircuito'] == true ? tr("{posti}/{capienza} posti · 4 ticket", {'posti': t['posti'], 'capienza': t['capienza']}) : tr("{posti}/{capienza} posti · Quota {quota} monete", {'posti': t['posti'], 'capienza': t['capienza'], 'quota': t['quota']})),
          if (t['mondiale'] != true && t['finaleCircuito'] != true && t['qualificazione'] != true && (t['quota'] as num? ?? 0) > 0) Text(tr("Montepremi {montepremi} monete", {'montepremi': t['montepremi']}), style: const TextStyle(color: kOroChiaro)),
          const SizedBox(height: 8),
          PulsanteOro(guarda ? (finale(t) ? tr('Guarda la finale') : tr('Guarda live')) :
              t['iscritto'] == true ? tr('Rientra') : tr('Iscriviti'),
            onTap: _occupato ? null : () {
              if (guarda) { _guarda(t['id'].toString()); }
              else if (t['iscritto'] == true) { _apri(t); }
              else { _entra(t); }
            }),
        ],
        if (_erroreTornei != null) ErroreCaricamento(_erroreTornei!, riprova: _carica),
        TextButton(onPressed: widget.esplora, child: Text(tr('Esplora i tornei'))),
        const Divider(),
        Semantics(header: true, child: Text(tr('Qualificazione · 4 ticket'), style: serif(19, color: kOroChiaro))),
        if (biglietti == null || biglietti < 4 || _dati?['circuito_annuale']?['finale']?['id'] == null)
          Semantics(label: biglietti == null ? tr('Saldo ticket non disponibile') : tr('{biglietti} ticket settimanali', {'biglietti': biglietti}),
            excludeSemantics: true,
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 10),
              child: Row(children: [
                for (var i = 0; i < 4; i++) ...[
                  if (i > 0) Expanded(child: Divider(thickness: 1.5, color: (biglietti ?? 0) > i ? kOro : kBordoTasto)),
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: (biglietti ?? 0) > i ? const Color(0xFF443248) : kInchiostro,
                      border: Border.all(color: (biglietti ?? 0) > i ? kOro : kBordoTasto)),
                    child: IconaRicompensa(Bottino.ticket, lato: 24, spenta: (biglietti ?? 0) <= i,
                      // Un solo biglietto in primo piano, e solo dopo la conferma del server.
                      protagonista: i + 1 == min(4, biglietti ?? 0),
                      ripiego: (biglietti ?? 0) > i ? Icons.confirmation_number : Icons.confirmation_number_outlined,
                      colore: (biglietti ?? 0) > i ? kOroChiaro : kSmorto)),
                ],
              ]))),
        Text(biglietti == null ? (widget.gioco.account.registrato ? tr('Saldo ticket non disponibile') : tr('Accedi per vedere i tuoi ticket')) : biglietti >= 4 ? tr('Soglia di qualificazione raggiunta · {biglietti} ticket', {'biglietti': biglietti})
          : tr('{biglietti} su 4 · Il primo di ogni qualificazione vince un ticket', {'biglietti': biglietti}), style: const TextStyle(color: kSmorto)),
        _qualificazioni(),
        _sigilloFinale(),
      ]));
  }

  static Map<String, String> get _stati => {'iscrizioni': tr('iscrizioni aperte'), 'in_corso': tr('in corso'), 'concluso': tr('concluso'), 'annullato': tr('annullato')};

  @override
  Widget build(BuildContext context) {
    final capienze = _capienze;
    final tornei = [for (final x in _dati?['tornei'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    if (widget.esplora != null) return _arena(tornei);
    final torneiVisibili = tornei.where((t) => widget.soloParty ? t['visibilita'] == 'party' : t['qualificazione'] != true || t['iscritto'] == true);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (!widget.soloParty) ...[
      CopertinaCeleste(arte: 'arena', sopra: tr('Circuito annuale'), titolo: tr('Arena dei tornei'),
        testo: tr('Puoi giocare una qualificazione a settimana. Il vincitore guadagna un ticket e il prossimo ingresso gratuito. Con 4 ticket puoi entrare nella finale del circuito.')),
      const SizedBox(height: 11),
      Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Builder(builder: (_) {
          final c = _dati?['circuito_annuale'] as Map?;
          if (c == null) {
            return Text(tr('Ticket e accessi verranno mostrati solo dopo la conferma del server.'),
              style: TextStyle(color: kSmorto, fontSize: 11.5));
          }
          return Text(tr('Ticket settimanali: {ticket_settimanali}', {'ticket_settimanali': c['ticket_settimanali']}) ,
            style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700));
        }),
        const SizedBox(height: 4),
        _qualificazioni(),
        _sigilloFinale(),
        Text(Pubblicita.guadagniAccesi ? tr('Finale: 1° ticket mondiale + 1 mese senza pubblicità · 2° una settimana · 3° tre giorni.') : tr('Finale: il 1° vince il ticket mondiale.'),
          style: TextStyle(color: kOroChiaro, height: 1.3, fontSize: 12)),
      ])),
      const SizedBox(height: 12),
      if (_dati != null && (_dati!['partite_live'] as List? ?? const []).isNotEmpty) ...[
        Row(children: [
          const Icon(Icons.live_tv_rounded, color: Color(0xFFFF6B87)),
          const SizedBox(width: 7),
          Expanded(child: Text(tr('In diretta'), style: serif(19, color: kOroTitolo))),
          const _IndicatoreLive(),
        ]),
        const SizedBox(height: 6),
        for (final m in _dati!['partite_live'] as List)
          Builder(builder: (_) {
            final partita = Map<String, dynamic>.from(m as Map);
            final id = (partita['id'] ?? '').toString();
            final giocatori = (partita['giocatori'] as List? ?? const []).map((x) => x.toString()).join('  ·  ');
            return Pannello(margin: const EdgeInsets.only(bottom: 7), child: Row(children: [
              const Icon(Icons.sensors_rounded, color: Color(0xFFFF6B87), size: 24),
              const SizedBox(width: 10),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(giocatori.isEmpty ? tr('Partita del torneo') : giocatori,
                  style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                Text(partita['formato']?.toString() ?? tr('Torneo · in corso'),
                  style: const TextStyle(color: kSmorto, fontSize: 11.5)),
              ])),
              TextButton(onPressed: id.isEmpty ? null : () => _guarda(id),
                child: Text(tr('GUARDA'), style: TextStyle(color: kCiano, fontWeight: FontWeight.w900))),
            ]));
          }),
        const SizedBox(height: 6),
      ],
      ],
      if (_erroreTornei != null) ErroreCaricamento(_erroreTornei!, riprova: _carica),
      if (_dati == null && !widget.gioco.account.registrato)
        InvitoAccount(widget.gioco, tr('Accedi per creare tornei o entrare in un Party.'))
      else if (_dati == null && _erroreTornei == null)
        Center(child: AttesaCeleste(etichetta: tr('Caricamento dei tornei'))),
      if (_dati != null) ...[
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Entra in un Party'), style: serif(19)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(
              child: TextField(
                controller: _codice,
                autocorrect: false,
                enableSuggestions: false,
                onSubmitted: (_) => _entraConCodice(),
                textCapitalization: TextCapitalization.characters,
                style: const TextStyle(color: kTesto, letterSpacing: 2),
                decoration: InputDecoration(hintText: tr('Codice dell\'amico'), hintStyle: TextStyle(color: kSmorto)),
              ),
            ),
            const SizedBox(width: 8),
            SizedBox(
                width: 96,
                child: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _codice,
                  builder: (_, valore, __) => PulsanteOro(tr('Entra'),
                    onTap: _occupato || valore.text.trim().isEmpty ? null : _entraConCodice),
                )),
          ]),
        ])),
        const SizedBox(height: 10),
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Crea il tuo torneo'), style: serif(19)),
          const SizedBox(height: 8),
          Wrap(spacing: 6, children: [
            for (final (v, t) in [('punteggio', tr('A punteggio')), ('eliminazione', tr('A eliminazione'))])
              ChoiceChip(label: Text(t, style: const TextStyle(fontFamily: 'AffinitySans')), selected: _formato == v, onSelected: (_) => setState(() {
                    _formato = v;
                    _sistemaPosti();
                  })),
          ]),
          if (!widget.soloParty) Wrap(spacing: 6, children: [
            for (final (v, t) in [('pubblico', tr('Pubblico')), ('party', tr('Party amici'))])
              ChoiceChip(label: Text(t, style: const TextStyle(fontFamily: 'AffinitySans')), selected: _visibilita == v, onSelected: (_) => setState(() {
                    _visibilita = v;
                    _sistemaPosti();
                  })),
          ]),
          if (capienze.isNotEmpty)
            DropdownButton<int>(
              isExpanded: true,
              value: capienze.contains(_posti) ? _posti : capienze.first, dropdownColor: const Color(0xFF141832),
              items: [for (final p in capienze) DropdownMenuItem(value: p, child: FittedBox(
                fit: BoxFit.scaleDown, child: Text(trN(p, '{n} partecipante', '{n} partecipanti'))))],
              onChanged: (v) => setState(() => _posti = v ?? _posti),
            ),
          if (_visibilita == 'pubblico') Wrap(spacing: 8, children: [
            ChoiceChip(label: Text(tr('Ingresso libero')), selected: _ingressoLibero,
              onSelected: (_) => setState(() => _ingressoLibero = true)),
            ChoiceChip(label: Text(tr('Con quota')), selected: !_ingressoLibero,
              onSelected: (_) => setState(() => _ingressoLibero = false)),
          ]),
          Text(_visibilita == 'party' ? tr('Senza quota e senza montepremi; non cambia la classifica 1v1.') : _ingressoLibero ? tr('Paghi la creazione. I giocatori entrano gratis.') : tr('Il 90% delle quote va al montepremi, ripartito per piazzamento.'),
              style: const TextStyle(color: kCiano)),
          const SizedBox(height: 6),
          Row(children: [
            Expanded(child: Text(_costo == null ? tr('Preventivo non disponibile') : tr('Creazione: {costo} monete', {'costo': _costo}), style: const TextStyle(color: kTesto))),
            if (_costo != null && _costo! > 0) Monete(_costo!, dimensione: 14),
          ]),
          const SizedBox(height: 10),
          PulsanteOro(tr('Crea torneo'), onTap: _costo == null || _occupato ? null : _crea),
        ])),
        const SizedBox(height: 14),
        Text(tr('Tornei'), style: serif(19)),
        if (torneiVisibili.isEmpty) Padding(padding: EdgeInsets.all(8), child: Text(tr('Nessun torneo da mostrare in questo elenco.'), style: TextStyle(color: kSmorto))),
        for (final t in torneiVisibili)
          Pannello(margin: const EdgeInsets.only(top: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t['qualificazione'] == true ? tr('Qualificazione settimanale') : t['mondiale'] == true ? tr('Torneo mondiale') : t['finaleCircuito'] == true ? tr('Finale del circuito') : tr('{testo} {testo2} di @{creatore}', {'testo': t['visibilita'] == 'party' ? tr('Party') : tr('Torneo'), 'testo2': t['formato'] == 'eliminazione' ? tr('a eliminazione') : tr('a punteggio'), 'creatore': t['creatore'] ?? ''}),
                style: serif(18)),
            Text(tr('{posti}/{capienza} giocatori · {stato}', {'posti': t['posti'] ?? 0, 'capienza': t['capienza'] ?? 0, 'stato': _stati[t['stato']] ?? t['stato']}), style: const TextStyle(color: kSmorto)),
            if (t['qualificazione'] == true) Text(tr('In palio · Ticket e prossimo ingresso gratuito'))
            else if (t['mondiale'] == true) Text(tr('Ingresso · Ticket mondiale'))
            else if (t['finaleCircuito'] == true) Text(tr('Ingresso · 4 ticket'))
            else if (t['visibilita'] != 'party')
              Text(tr('Quota {quota} · Montepremi {montepremi} (fino a {montepremiMassimo})', {'quota': t['quota'] ?? 0, 'montepremi': t['montepremi'] ?? 0, 'montepremiMassimo': t['montepremiMassimo'] ?? 0}),
                  style: const TextStyle(color: kOroChiaro)),
            if (t['codice'] != null) CodiceInvito(t['codice'].toString(),
              testo: tr('Codice per gli amici: {codice}', {'codice': t['codice']}), dimensione: 16),
            const SizedBox(height: 8),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              overflowAlignment: OverflowBarAlignment.center,
              children: [
              SizedBox(width: 132,
                child: t['iscritto'] == true || t['stato'] != 'iscrizioni'
                    ? PulsanteOro(t['stato'] == 'in_corso' && t['iscritto'] == true ? tr('Gioca') : tr('Apri'), onTap: () => _apri(t))
                    : PulsanteOro(tr('Iscriviti'), onTap: _occupato ? null : () => _entra(t)),
              ),
              if (t['creatoreIo'] == true && t['stato'] == 'iscrizioni' && ((t['posti'] as num? ?? 0) <= (t['visibilita'] == 'party' ? 1 : 0)))
                TextButton(onPressed: _occupato ? null : () => _annulla(t), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
              if (t['stato'] == 'annullato' || t['stato'] == 'concluso')
                TextButton(onPressed: _occupato ? null : () => _nascondi(t), child: Text(tr('Togli dall’elenco'), style: const TextStyle(color: kArancio))),
            ]),
          ])),
      ],
      const SizedBox(height: 20),
    ]);
  }
}

/// Un torneo online in corso: enigmi, cronometro e risultati arrivano dal server.
class SchermataTorneoOnline extends StatefulWidget {
  final Gioco gioco;
  final String id;
  const SchermataTorneoOnline({super.key, required this.gioco, required this.id});
  @override
  State<SchermataTorneoOnline> createState() => _SchermataTorneoOnlineState();
}

class _SchermataTorneoOnlineState extends State<SchermataTorneoOnline> with ScenaMusica<SchermataTorneoOnline> {
  @override
  String get scenaMusica => 'battaglia';

  Map<String, dynamic>? _t;
  String? _errore, _esito;
  bool _occupato = false;
  late final CicloMultiplayer _timer;
  late final String? _tokenIniziale;
  bool _scaduta = false;

  // Un invio in sospeso appartiene alla sessione che ha aperto il torneo.
  // Non trasferirlo al profilo successivo, neppure con «Recupera invio».
  bool _sessioneValida() {
    if (!mounted || _scaduta) return false;
    if (_tokenIniziale == widget.gioco.account.token) return true;
    _timer.cancel();
    _parola.clear();
    setState(() {
      _scaduta = true;
      _t = null;
      _inSospeso = null;
      _occupato = false;
    });
    return false;
  }

  final _parola = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tokenIniziale = widget.gioco.account.token;
    final salvato = widget.gioco.prefs.getString(_chiaveInvio);
    if (salvato != null) {
      try {
        final dati = jsonDecode(salvato);
        if (dati is Map<String, dynamic> && dati['id'] == widget.id && dati['azione'] is String) {
          _inSospeso = dati;
        } else {
          widget.gioco.prefs.remove(_chiaveInvio);
        }
      } on FormatException { widget.gioco.prefs.remove(_chiaveInvio); }
    }
    _timer = CicloMultiplayer(const Duration(seconds: 4), (_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true && TickerMode.valuesOf(context).enabled) _aggiorna();
    });
    _aggiorna();
  }

  @override
  void dispose() {
    _timer.cancel();
    _parola.dispose();
    super.dispose();
  }

  Future<void> _aggiorna() async {
    if (_occupato || !_timer.attivo || !_sessioneValida()) return;
    if (_t == null && _errore != null) setState(() => _errore = null);
    final versione = _versioneRichiesta;
    final account = widget.gioco.account;
    final id = widget.id;
    final esito = await _timer.leggi(() => account.acc('torneo-stato', {'id': id}));
    if (esito == null || !_sessioneValida() || _occupato || versione != _versioneRichiesta) return;
    final (j, e) = esito;
    setState(() {
      final dati = j?['torneo'];
      if (dati is Map && dati['stato'] is String) {
        _errore = null;
        _t = Map<String, dynamic>.from(dati);
      } else {
        _errore = e ?? tr('Errore del server.');
      }
    });
    _timer.risposta(_errore == null);
    await _verificaChiusura();
  }

  Future<void> _verificaChiusura() async {
    if (_timer.attivo && (_t?['stato'] == 'concluso' || _t?['stato'] == 'annullato')) {
      _timer.cancel();
      await widget.gioco.account.aggiorna();
    }
  }

  String get _chiaveInvio => 'torneo-invio:${widget.gioco.account.nick}:${widget.id}';
  Map<String,dynamic>? _inSospeso;
  int _versioneRichiesta = 0;

  /// Errori di battitura (dicembre 2026): una parola che non esiste diventa la parola vera più vicina,
  /// solo se è una sola (stessa regola della partita). Le parole vere restano come sono.
  String _corretta(String parola) {
    final s = widget.gioco.sasd;
    return s.forma(parola) ?? s.correzioneSicura(parola) ?? parola;
  }

  bool _cerca = false;
  Future<void> _mossa(String azione, {int? indice, String? parola}) async {
    if (_occupato || _cerca || !_sessioneValida()) return;
    if (parola != null && widget.gioco.sasd.daCercare(parola)) {
      _cerca = true;
      await widget.gioco.cercaParola(parola);
      _cerca = false;
      if (!mounted || _occupato || !_sessioneValida()) return;
    }
    final dati = _inSospeso ?? {
      'id': widget.id, 'azione': azione,
      'invio': List.generate(4, (_) => Random.secure().nextInt(1<<24).toRadixString(16).padLeft(6,'0')).join(),
      if (_attuale.$1?['mano'] case final int mano) 'mano': mano,
      if (indice != null) 'indice': indice,
      if (parola != null) 'parola': _corretta(parola),
    };
    _versioneRichiesta++;
    setState(() { _occupato = true; _inSospeso = dati; });
    final gioco = widget.gioco;
    final chiave = _chiaveInvio;
    final token = _tokenIniziale;
    final bozza = jsonEncode(dati);
    await gioco.prefs.setString(chiave, bozza);
    if (!_sessioneValida()) return;
    final (j, e) = await gioco.account.acc('torneo-mossa', dati);
    final torneo = j?['torneo'];
    final confermata = torneo is Map && torneo['stato'] is String;
    if (confermata && gioco.account.token == token && gioco.prefs.getString(chiave) == bozza) {
      await gioco.prefs.remove(chiave);
    }
    if (!_sessioneValida()) return;
    setState(() {
      _occupato = false;
      if (!confermata) {
        _esito = e ?? tr('Errore del server.');
        return;
      }
      _inSospeso = null;
      _errore = null;
      _t = Map<String, dynamic>.from(torneo);
      if (dati['azione'] == 'prova') _parola.clear();
      final percentuale = j?['percentuale'] as num?;
      _esito = e ?? (j?['giusta'] == true ? tr('Esatto! 100,00%') : percentuale != null
          ? '${Lingua.cita(dati['parola'])} · ${formattaPct(percentuale.toDouble())}' : null);
    });
    if (confermata) {
      _timer.risposta(true);
      await _verificaChiusura();
    }
  }

  Future<void> _esci() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(tr('Uscire dal torneo?'), style: serif(20)),
        content: Text(_t?['stato'] == 'iscrizioni'
            ? (_t?['mondiale'] == true ? tr('Il ticket mondiale tornerà disponibile.') : _t?['finaleCircuito'] == true ? tr('I quattro ticket torneranno al tuo account.') : tr('Il torneo non è iniziato: la quota ti torna indietro.'))
            : tr('Resti in classifica con quello che hai fatto, ma non puoi più giocare e la quota non torna.'),
            style: const TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Resta'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Esci'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (si != true || !_sessioneValida() || _occupato) return;
    setState(() => _occupato = true);
    final esito = await _azioneConSaldo(widget.gioco, 'torneo-esci', {'id': widget.id});
    if (!_sessioneValida()) return;
    final (j, errore) = esito;
    setState(() => _occupato = false);
    if (j?['ok'] == true) {
      Navigator.of(context).pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore ?? tr('Uscita non confermata. Riprova.'))));
    }
  }

  /// L'enigma da giocare ora (dati del server) e il suo indice.
  (Map<String, dynamic>?, int?) get _attuale {
    final t = _t;
    if (t == null || t['stato'] != 'in_corso') return (null, null);
    if (t['formato'] == 'punteggio') {
      final mio = t['mio'] as Map?;
      for (final e in mio?['enigmi'] as List? ?? const []) {
        final m = Map<String, dynamic>.from(e as Map);
        if (m['stato'] == 'da_aprire' || m['stato'] == 'in_corso') return (m, (m['indice'] as num).toInt());
      }
      return (null, null);
    }
    final turni = (t['tabellone'] as Map?)?['sfide'] as List? ?? const [];
    if (turni.isEmpty) return (null, null);
    for (final s in turni.last as List) {
      final m = (s as Map)['mia'];
      if (m is Map && s['vincitore'] == null && m['finito'] != true) return (Map<String, dynamic>.from(m), null);
    }
    return (null, null);
  }

  Iterable<Map> _mieSerie(Map t) sync* {
    final turni = t['tabellone']?['sfide'] as List? ?? const [];
    for (final turno in turni) {
      for (final sfida in (turno as List).whereType<Map>()) {
        if (sfida['sala'] is Map) yield sfida;
      }
    }
  }

  /// Ha perso una sfida del tabellone: non ci sono altri turni da aspettare.
  bool _eliminato(Map t) {
    final io = widget.gioco.account.nickOnline.toLowerCase();
    bool mio(Object? nick) => nick != null && nick.toString().toLowerCase() == io;
    return [for (final turno in t['tabellone']?['sfide'] as List? ?? const []) ...(turno as List).whereType<Map>()]
        .any((s) => s['vincitore'] != null && !mio(s['vincitore']) && (mio(s['a']) || mio(s['b'])));
  }

  Widget _sala(Map serie) {
    final sala = serie['sala'] as Map;
    return Pannello(child: Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr("Sfida contro @{avversario}", {'avversario': sala['avversario']}),style:serif(20)),
      Text(tr("Al meglio di {limite} · {vinteA}–{vinteB}", {'limite': serie['limite'], 'vinteA': serie['vinteA'], 'vinteB': serie['vinteB']})),
      if ((sala['pausaDopo'] as num) > 0)
        Text(tr("Pausa dopo l’enigma {pausaDopo}", {'pausaDopo': sala['pausaDopo']})),
      const SizedBox(height: 8),
      Semantics(liveRegion: true, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(sala['rivalePronto'] == true ? Icons.check_circle_rounded : Icons.schedule_rounded,
          size: 19, color: sala['rivalePronto'] == true ? kCiano : kOroChiaro),
        const SizedBox(width: 8),
        Flexible(child: Text(sala['rivalePronto'] == true ? tr('Avversario presente') : tr('In attesa della conferma dell’avversario'),
          style: const TextStyle(color: kTesto, height: 1.35))),
      ])),
      if (sala['pronto'] != true) TextButton(onPressed:_occupato || _inSospeso != null ? null : () => _mossa('pronto'),child:Text(tr('Ci sono')))
      else Text(tr('Presenza confermata'),style:TextStyle(color:kCiano)),
      if (sala['decisiva'] == true) Text(tr('Puoi chiudere la serie con questo enigma'),style:serif(17,color:kOroChiaro)),
    ]));
  }

  Widget _verdetto(Map serie) {
    final a = serie['totaliA'] as Map, b = serie['totaliB'] as Map;
    final criterio = serie['motivo'];
    return Pannello(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr("5–5 · Vince @{vincitore}", {'vincitore': serie['vincitore']}),style:serif(22,color:kOroChiaro)),
      for (final (chiave, titolo, motivo) in [
        ('indizi',tr('Indizi'),tr('meno indizi totali')),('tentativi',tr('Tentativi'),tr('meno tentativi totali')),
        ('millisecondi',tr('Tempo'),tr('meno tempo totale')),
      ]) TweenAnimationBuilder<double>(
        tween:Tween(begin:0,end:1),
        duration:MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds:700),
        builder: (_,luce,__) => Text(
          "$titolo · ${chiave == 'millisecondi' ? (a[chiave]/1000).toStringAsFixed(3) : a[chiave]} – ${chiave == 'millisecondi' ? (b[chiave]/1000).toStringAsFixed(3) : b[chiave]}${chiave == 'millisecondi' ? ' s' : ''}",
          style:TextStyle(color:criterio==motivo ? Color.lerp(kTesto,kOroChiaro,luce) : kTesto,
            fontWeight:criterio==motivo ? FontWeight.bold : FontWeight.normal)),
      ),
      Text(criterio.toString(), style:const TextStyle(color:kOroChiaro)),
    ]));
  }

  Future<void> _apriStoricoSerie() async {
    final (j, errore) = await widget.gioco.account.acc('torneo-stato', {'id':widget.id,'storicoSerie':true});
    if (!mounted) return;
    if (j == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore ?? tr('Storico non disponibile.'))));
      return;
    }
    final concluse = (j['torneo']?['mancheConcluse'] as List? ?? const []).whereType<Map>();
    await showDialog<void>(context:context, builder:(c) => AlertDialog(
      scrollable:true, title: Text(tr('Le tue manche concluse')),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children:[
        if (concluse.isEmpty) Text(tr('Le tue parole appariranno alla fine della manche.')),
        for (final m in concluse) ...[
          Text(tr("Turno {turno} · Enigma {manche}", {'turno': m['turno'], 'manche': m['manche']}), style:serif(18)),
          _storico(m),
        ],
      ]),
      actions:[TextButton(onPressed:() => Navigator.pop(c), child: Text(tr('Chiudi')))],
    ));
  }

  Widget _storico(Map mano) {
    final voci = (mano['storico'] as List? ?? const []).whereType<Map>().toList();
    String esito(Map t) => t['affinita'] is num ? formattaPct((t['affinita'] as num).toDouble()) : tr('Percentuale indisponibile');
    final valutati = voci.where((t) => t['affinita'] is num);
    final record = valutati.isEmpty ? null : valutati.reduce((a,b) => a['affinita'] >= b['affinita'] ? a : b);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (record != null) Text(tr("Record · {parola} · {record} · {toDouble}", {'parola': record['parola'], 'record': esito(record), 'toDouble': temperaturaAffinita((record['affinita'] as num).toDouble()).$1}),
          style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.bold)),
      if (voci.isNotEmpty) Text(tr("Ultimo · {parola} · {last}", {'parola': voci.last['parola'], 'last': esito(voci.last)})),
      ExpansionTile(tilePadding: EdgeInsets.zero, title: Text(tr("I tuoi tentativi · {tentativi}", {'tentativi': mano['tentativi']})), children: [
        for (final t in voci.reversed) ListTile(dense: true, title: Text("${t['ordine']}. ${t['parola']}"), trailing: Text(esito(t))),
        if (voci.length < (mano['tentativi'] as num? ?? 0)) Text(tr('Alcune parole di questa partita precedente non sono disponibili.')),
      ]),
    ]);
  }

  Widget _gioco(Map<String, dynamic> e, int? indice) {
    final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
    final pausa = (e['pausaSecondi'] as num?)?.toInt() ?? 0;
    if (pausa > 0) return Pannello(child: Text(tr("Pausa ufficiale · {pausa}:{padLeft}", {'pausa': pausa ~/ 60, 'padLeft': (pausa % 60).toString().padLeft(2,'0')}), style: serif(21, color:kOroChiaro)));
    final daAprire = e['stato'] == 'da_aprire' || (indizi.isEmpty && e['finito'] != true);
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(indice == null ? tr('La tua sfida') : _t?['enigmiTotali'] is num
          ? tr('Enigma {indice} di {totale}', {'indice': indice + 1, 'totale': _t!['enigmiTotali']})
          : tr('Enigma {indice}', {'indice': indice + 1}), style: serif(20)),
      if (e['secondiRimasti'] != null) Text(tr('Tempo rimasto: {secondiRimasti} s', {'secondiRimasti': e['secondiRimasti']}), style: const TextStyle(color: kArancio)),
      const SizedBox(height: 8),
      if (daAprire)
        PulsanteOro(tr('Apri l\'enigma (parte il cronometro)'), onTap: _occupato ? null : () => _mossa('apri', indice: indice))
      else ...[
        for (var i = 0; i < indizi.length; i++) Text('${i + 1}. ${indizi[i]}', style: const TextStyle(color: kTesto, fontSize: 16, height: 1.5)),
        const SizedBox(height: 8),
        if ((e['tentativi'] as num? ?? 0) > 0) _storico(e),
        TextField(
          controller: _parola,
          style: const TextStyle(color: kTesto, fontSize: 18),
          textInputAction: TextInputAction.send,
          onSubmitted: (v) => v.trim().isEmpty ? null : _mossa('prova', indice: indice, parola: v.trim()),
          decoration: InputDecoration(hintText: tr('La tua risposta'), hintStyle: TextStyle(color: kSmorto)),
        ),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: TextButton(onPressed: _occupato ? null : () => _mossa('indizio', indice: indice), child: Text(tr('Altro indizio')))),
          Expanded(child: TextButton(onPressed: _occupato ? null : () => _mossa('arrenditi', indice: indice), child: Text(tr('Passa')))),
          Expanded(
              child: PulsanteOro(tr('Prova'), altezza: 42, dimensione: 15,
                  onTap: _occupato ? null : () => _parola.text.trim().isEmpty ? null : _mossa('prova', indice: indice, parola: _parola.text.trim()))),
        ]),
      ],
      if (_esito != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_esito!, style: const TextStyle(color: kCiano))),
    ]));
  }

  // ---------------------------------------------------------------------------
  // Schermata a schede (dicembre 2026): testata piccola con lo stato, poi
  // Gioca / Classifica (o Tabellone) / Regole. Un torneo annullato mostra la sua storia.

  int _scheda = 0;
  int? _regolaAperta;

  // Stessi numeri di eco/config.js (SECONDI_ENIGMA, ISCRIZIONI_ORE, MINIMO_PARTENZA):
  // le regole qui sotto dicono le stesse cose di REGOLE_PUBBLICHE in eco/utenti.js.
  // Valori di ripiego: quelli veri arrivano dal server (RegoleTorneoServer) e cambiano senza build.
  static int get _secondiEnigma => RegoleTorneoServer.secondiEnigma;
  static int get _oreIscrizioni => RegoleTorneoServer.iscrizioniOre;
  static int get _minimoPartenza => RegoleTorneoServer.minimoPartenza;

  bool _speciale(Map t) => t['mondiale'] == true || t['finaleCircuito'] == true || t['qualificazione'] == true;
  bool _conTicket(Map t) => t['mondiale'] == true || t['finaleCircuito'] == true;

  String _titolo(Map t) {
    if (t['mondiale'] == true) return tr('Torneo mondiale');
    if (t['finaleCircuito'] == true) return tr('Finale del circuito');
    if (t['qualificazione'] == true) return tr('Qualificazione settimanale');
    final creatore = (t['creatore'] ?? '').toString();
    if (t['visibilita'] == 'party') return creatore.isEmpty ? tr('Party') : tr('Party di @{creatore}', {'creatore': creatore});
    return t['formato'] == 'eliminazione' ? tr('Torneo a eliminazione') : tr('Torneo a punteggio');
  }

  String _sottotitolo(Map t) {
    final quota = (t['quota'] as num? ?? 0);
    final creatore = (t['creatore'] ?? '').toString();
    return [
      t['formato'] == 'eliminazione' ? tr('Eliminazione') : tr('Punteggio'),
      tr('{posti}/{capienza} iscritti', {'posti': t['posti'] ?? 0, 'capienza': t['capienza'] ?? 0}),
      if (t['visibilita'] == 'party') tr('senza quota')
      else if (_conTicket(t)) tr('con ticket')
      else if (quota > 0) trN(quota, 'quota {n} moneta', 'quota {n} monete')
      else if (t['qualificazione'] != true) tr('ingresso libero'),
      if (t['visibilita'] != 'party' && !_speciale(t) && creatore.isNotEmpty) tr('di @{creatore}', {'creatore': creatore}),
    ].join(' · ');
  }

  Widget _etichettaStato(String? stato) {
    final (testo, colore) = switch (stato) {
      'iscrizioni' => (tr('Iscrizioni'), kOro),
      'in_corso' => (tr('In corso'), kCiano),
      'concluso' => (tr('Concluso'), kSmorto),
      'annullato' => (tr('Annullato'), kArancio),
      _ => (tr('In aggiornamento'), kSmorto),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(color: colore.withValues(alpha: .18), borderRadius: BorderRadius.circular(99), border: Border.all(color: colore.withValues(alpha: .7))),
      child: Text(testo.toUpperCase(), style: TextStyle(color: colore, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .6)),
    );
  }

  Widget _testata(Map t) {
    final assegnate = (t['risultato'] as Map?)?['premiAccreditati'];
    final premio = t['mondiale'] == true ? tr('Eliminazione diretta')
        : t['finaleCircuito'] == true ? (Pubblicita.guadagniAccesi ? tr('Podio · Ticket mondiale e giorni senza video') : tr('Podio · Ticket mondiale'))
        : t['qualificazione'] == true ? tr('In palio · Ticket e prossimo ingresso gratuito')
        : t['stato'] == 'concluso' && assegnate is num && (t['montepremi'] as num? ?? 0) > assegnate
            ? tr('Premi accreditati · {assegnate}/{totale} monete', {'assegnate': assegnate, 'totale': t['montepremi']})
        : (t['visibilita'] != 'party' && t['stato'] != 'iscrizioni' && t['stato'] != 'annullato' && (t['montepremi'] as num? ?? 0) > 0)
            ? tr('Montepremi: {montepremi} monete', {'montepremi': t['montepremi']}) : null;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_titolo(t), style: serif(23)),
          const SizedBox(height: 2),
          Text(_sottotitolo(t), style: const TextStyle(color: kSmorto, fontSize: 14)),
        ])),
        const SizedBox(width: 10),
        Padding(padding: const EdgeInsets.only(top: 4), child: _etichettaStato(t['stato']?.toString())),
      ]),
      if (premio != null) Padding(padding: const EdgeInsets.only(top: 6), child: Text(premio, style: const TextStyle(color: kOroChiaro))),
    ]);
  }

  Widget _schede(Map t) {
    final voci = [tr('Gioca'), t['formato'] == 'eliminazione' ? tr('Tabellone') : tr('Classifica'), tr('Regole')];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: .07), borderRadius: BorderRadius.circular(14)),
      child: Row(children: [
        for (final (i, voce) in voci.indexed)
          Expanded(child: Semantics(
            button: true, selected: _scheda == i, label: voce, excludeSemantics: true,
            onTap: () => setState(() => _scheda = i),
            child: InkWell(
              borderRadius: BorderRadius.circular(11),
              onTap: () => setState(() => _scheda = i),
              child: AnimatedContainer(
                duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 180),
                constraints: const BoxConstraints(minHeight: 44),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _scheda == i ? kOro : Colors.transparent, borderRadius: BorderRadius.circular(11)),
                child: Text(voce, textAlign: TextAlign.center,
                    style: TextStyle(color: _scheda == i ? const Color(0xFF2A1D05) : kSmorto, fontWeight: _scheda == i ? FontWeight.w700 : FontWeight.w400, fontSize: 15)),
              ),
            ),
          )),
      ]),
    );
  }

  // --- Scheda «Gioca»

  List<Widget> _schedaGioca(Map<String, dynamic> t) {
    final (attuale, indice) = _attuale;
    final stato = t['stato'];
    if (stato == 'iscrizioni') return [_attesaIscrizioni(t)];
    if (stato == 'concluso') return [_podio(t), _tastoTogli];
    return [
      for (final serie in _mieSerie(t))
        if (serie['vincitore'] == null && attuale != null) _sala(serie)
        else if (t['mondiale'] == true && serie['limite'] == 10 && serie['vinteA'] == 5 && serie['vinteB'] == 5 && serie['totaliA'] is Map) _verdetto(serie),
      if (_inSospeso != null && _occupato)
        Pannello(child: Semantics(liveRegion: true, child: Text(tr('Caricamento…'),
          textAlign: TextAlign.center, style: const TextStyle(color: kCiano))))
      else if (_inSospeso != null)
        Pannello(child: Column(children: [
          Semantics(liveRegion: true, child: Text(_esito ?? tr('Una mossa è in attesa di conferma.'),
            textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro))),
          const SizedBox(height: 10),
          PulsanteOro(tr('Recupera invio'), onTap: _occupato ? null : () => _mossa('')),
          TextButton(onPressed: _occupato ? null : () async {
            if (!_sessioneValida()) return;
            await widget.gioco.prefs.remove(_chiaveInvio);
            if (mounted) { setState(() { _inSospeso = null; _esito = null; }); await _aggiorna(); }
          }, child: Text(tr('Torna allo stato del server'))),
        ]))
      else if (attuale != null) _gioco(attuale, indice),
      if (t['iscritto'] == true && attuale == null && _inSospeso == null)
        Pannello(child: Text(_eliminato(t) ? tr('Sei fuori dal torneo: puoi seguire le altre sfide da «Tabellone».')
          : tr('Hai finito per ora: aspetta gli altri giocatori o il prossimo turno.'), style: const TextStyle(color: kTesto))),
      if (t['iscritto'] != true)
        Pannello(child: Text(tr('Non sei iscritto a questo torneo: puoi seguirlo da «{scheda}».', {'scheda': t['formato'] == 'eliminazione' ? tr('Tabellone') : tr('Classifica')}), style: const TextStyle(color: kTesto))),
      if (t['mio'] is Map) _mieiPunti(t),
      ..._proiezione(t),
    ];
  }

  Widget _mieiPunti(Map t) {
    final mio = t['mio'] as Map;
    final totali = (t['enigmiTotali'] as num?)?.toInt();
    return Pannello(child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('I tuoi punti'), style: const TextStyle(color: kSmorto)),
        Text('${mio['punti'] ?? 0}', style: serif(28, color: kOroChiaro)),
      ])),
      Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
        Text(tr('Risolti'), style: const TextStyle(color: kSmorto)),
        Text(totali == null ? '${mio['risolti'] ?? 0}' : tr('{risolti} su {totali}', {'risolti': mio['risolti'] ?? 0, 'totali': totali}), style: serif(28)),
      ])),
    ]));
  }

  Widget _attesaIscrizioni(Map t) {
    final posti = (t['posti'] as num? ?? 0).toInt(), capienza = max(1, (t['capienza'] as num? ?? 1).toInt());
    final minimo = min(capienza, (t['minimo'] as num?)?.toInt() ?? _minimoPartenza);
    final codice = t['codice']?.toString();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('In attesa di giocatori'), style: serif(22, color: kOroChiaro)),
        const SizedBox(height: 4),
        Semantics(liveRegion: true, child: Text(trN(posti, '{n} iscritto su {capienza}', '{n} iscritti su {capienza}', {'capienza': capienza}),
          style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600))),
        const SizedBox(height: 8),
        TraguardoPremio(capienza > 0 ? posti / capienza : 0),
        const SizedBox(height: 10),
        Text(_speciale(t)
            ? tr('Inizio del torneo · {t}', {'t': _dataFinale(t['iscrizioniFino'])})
            : tr('Parte appena è pieno. Se alla scadenza ({data}) non è pieno, parte con almeno {minimo} iscritti; altrimenti si annulla e tutti riprendono le monete.', {'data': _dataFinale(t['iscrizioniFino']), 'minimo': minimo}),
            style: const TextStyle(color: kSmorto)),
      ])),
      if (codice != null && codice.isNotEmpty) ...[
        const SizedBox(height: 12),
        Pannello(child: Column(children: [
          Text(tr('Codice per gli amici'), style: const TextStyle(color: kTesto)),
          CodiceInvito(codice),
        ])),
      ],
      if (t['visibilita'] != 'party' && !_speciale(t)) ...[
        const SizedBox(height: 12),
        Pannello(child: _QuoteTorneo(t)),
      ],
    ]);
  }

  Widget _podio(Map t) => PodioTorneo(t:t, io:widget.gioco.account.nick,
    classificaCompleta: () => setState(() => _scheda = 1));

  // --- Scheda «Classifica» / «Tabellone»

  Iterable<Widget> _proiezione(Map t) sync* {
    if (_errore == null && _inSospeso == null && t['stato'] == 'in_corso' && t['iscritto'] == true) {
      if (t['mio']?['proiezione'] case final Map p) yield _ProiezioneTorneo(p);
    }
  }

  List<Widget> _schedaClassifica(Map<String, dynamic> t) {
    final risultato = t['risultato'] as Map?;
    final io = widget.gioco.account.nick;
    return [
      ..._proiezione(t),
      if (t['stato'] == 'iscrizioni')
        Pannello(child: Text(tr('La classifica appare quando il torneo inizia.'), style: const TextStyle(color: kTesto))),
      if (t['tabellone'] is Map) ...[
        if (_mieSerie(t).isNotEmpty) Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: _apriStoricoSerie,
            icon: const Icon(Icons.history), label: Text(tr('Le tue manche concluse')))),
        for (final (i, turno) in ((t['tabellone'] as Map)['sfide'] as List? ?? const []).indexed)
          Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('Turno {i}', {'i': i + 1}), style: serif(19, color: kOroChiaro)),
            for (final s in (turno as List).whereType<Map>()) _rigaSfida(s, io),
          ])),
        for (final turno in (t['tabellone']?['sfide'] as List? ?? const []))
          for (final sfida in (turno as List).whereType<Map>())
            if (sfida['mia'] case final Map mano when mano['finito'] == true && (mano['tentativi'] as num? ?? 0) > 0)
              Pannello(child: _storico(mano)),
      ],
      if (t['mio'] is Map && ((t['mio'] as Map)['enigmi'] as List? ?? const []).any((e) => (e as Map)['soluzione'] != null))
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('I tuoi enigmi'), style: serif(19)),
          for (final e in (t['mio'] as Map)['enigmi'] as List? ?? const [])
            if ((e as Map)['soluzione'] != null) ...[
              const SizedBox(height: 6),
              Text(tr('Enigma {e}: {soluzione} · {punti} punti', {'e': (e['indice'] as num) + 1, 'soluzione': e['soluzione'], 'punti': e['punti']}), style: const TextStyle(color: kTesto)),
              if ((e['tentativi'] as num? ?? 0) > 0) _storico(e),
            ],
        ])),
      if (risultato != null)
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('Classifica finale'), style: serif(19)),
          ..._righeFinali((risultato['classifica'] as List? ?? const []).whereType<Map>(), io),
        ]))
      else if (t['stato'] == 'in_corso' && t['formato'] != 'eliminazione')
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(tr('La classifica completa arriva alla fine del torneo.'), style: const TextStyle(color: kTesto)),
          if ((t['iscrittiNick'] as List? ?? const []).isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(tr('Giocatori: {nomi}', {'nomi': [for (final n in t['iscrittiNick'] as List) '@$n'].join(', ')}), style: const TextStyle(color: kSmorto)),
          ],
        ])),
    ];
  }

  // --- Scheda «Regole»: 4 riquadri, uno si apre con la spiegazione completa

  List<(IconData, String, String, String)> _regole(Map t) {
    final eliminazione = t['formato'] == 'eliminazione';
    final sfide = [for (final turno in (t['tabellone']?['sfide'] as List? ?? const [])) ...(turno as List).whereType<Map>()];
    final vecchioTabellone = eliminazione && sfide.isNotEmpty && sfide.every((s) => s['limite'] == null);
    final tempo = (Icons.timer_outlined, tr('{n} secondi', {'n': _secondiEnigma}), tr('per ogni enigma. Il tempo corre anche se esci.'),
        tr('Il tempo parte quando apri l\'enigma e non si ferma se esci dall\'app. Quando rientri ritrovi l\'enigma dove l\'avevi lasciato, con il tempo che resta.')
        + (vecchioTabellone ? ' ${tr('Chi non apre l\'enigma entro il tempo perde la sfida.')}' : ''));
    final vince = !eliminazione
        ? (Icons.emoji_events_outlined, tr('Più punti'), tr('vince. A parità: più enigmi risolti, poi meno tempo.'),
            tr('Vince chi fa più punti. A parità di punti vince chi ha risolto più enigmi, poi chi ha usato meno tempo. Se è tutto uguale è pari merito: i premi di quelle posizioni si dividono e quello che avanza va a chi si è iscritto prima.')
            + (t['finaleCircuito'] == true ? ' ${tr('Per salire sul podio serve almeno un enigma risolto.')}' : ''))
        : vecchioTabellone
            ? (Icons.emoji_events_outlined, tr('Uno contro uno'), tr('vince chi usa meno indizi, poi meno tentativi.'),
                tr('In ogni sfida vince chi risolve con meno indizi, poi con meno tentativi, poi in meno tempo. Se è ancora pari si gioca uno spareggio (al massimo {n}); poi passa chi si è iscritto prima.', {'n': 3}))
            : t['mondiale'] == true
                ? (Icons.emoji_events_outlined, tr('Sfide a serie'), tr('al meglio di 5, semifinale di 7, finale di 10.'),
                    tr('Ogni sfida è uno contro uno. I quarti si giocano al meglio di 5, le semifinali al meglio di 7 (pausa di 90 secondi dopo il 4° enigma), la finale al meglio di 10 (pausa di 3 minuti dopo il 5°). Se la serie finisce pari contano indizi, tentativi e tempo totali, poi l\'ordine di iscrizione.'))
                : (Icons.emoji_events_outlined, tr('Sfide a serie'), tr('al meglio di 3; semifinale e finale al meglio di 5.'),
                    tr('Ogni sfida è uno contro uno: passa chi vince più enigmi. Si gioca al meglio di 3, semifinale e finale al meglio di 5. Se la serie finisce pari contano indizi, tentativi e tempo totali, poi l\'ordine di iscrizione.'));
    final iscrizioni = tr('Iscrizioni aperte {ore} ore: il torneo parte appena è pieno, oppure alla scadenza con almeno {minimo} iscritti. Altrimenti si annulla.', {'ore': _oreIscrizioni, 'minimo': _minimoPartenza});
    final creatore = tr('Chi l\'ha creato può annullarlo finché non si iscrive nessun altro; dopo, solo l\'admin.');
    final soldi = t['visibilita'] == 'party'
        ? (Icons.celebration_outlined, tr('Solo per gioco'), tr('Niente quota, niente premi, il rating non cambia.'),
            '${tr('Il Party con amici non ha quota né montepremi e non cambia il rating.')} $iscrizioni $creatore')
        : _conTicket(t)
            ? (Icons.confirmation_number_outlined, tr('Ticket'), tr('torna se esci prima dell\'inizio o se si annulla.'),
                '${t['mondiale'] == true ? tr('Si entra con il ticket mondiale. Torna disponibile se esci prima dell\'inizio o se il torneo viene annullato.') : tr('Si entra con quattro ticket. Tornano se esci prima dell\'inizio o se la finale viene annullata.')} ${tr('Se esci durante il torneo resti in classifica con quello che hai fatto.')}')
            : (Icons.savings_outlined, tr('Quota e rimborsi'), tr('se il torneo si annulla, tutti riprendono le monete.'),
                [
                  if (t['qualificazione'] != true) iscrizioni,
                  tr('Se il torneo si annulla, tutti riprendono le monete, anche il costo di creazione.'),
                  tr('Se esci prima dell\'inizio la quota torna. Se esci durante il torneo resti in classifica con i punti fatti, ma la quota non torna.'),
                  if (t['qualificazione'] != true) creatore,
                ].join(' '));
    final giusto = (Icons.lock_outline, tr('Tutto giusto'), tr('Enigmi scelti dal server. Nessuno vede la soluzione prima.'),
        tr('Gli enigmi li sceglie il server. Nessuno vede la soluzione prima di aver finito il proprio enigma.'));
    return [tempo, vince, soldi, giusto];
  }

  List<Widget> _schedaRegole(Map t) {
    final regole = _regole(t);
    Widget riquadro(int i) {
      final (icona, titolo, riga, _) = regole[i];
      final aperto = _regolaAperta == i;
      return Semantics(
        button: true, expanded: aperto, label: '$titolo, $riga', excludeSemantics: true,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => setState(() => _regolaAperta = aperto ? null : i),
          child: Container(
            constraints: const BoxConstraints(minHeight: 132),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xE0211A45), borderRadius: BorderRadius.circular(18),
              border: Border.all(color: aperto ? kCiano.withValues(alpha: .7) : kOro.withValues(alpha: .25))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Icon(icona, color: aperto ? kCiano : kOro, size: 26),
              const SizedBox(height: 6),
              Text(titolo, style: serif(20, color: kOroChiaro)),
              const SizedBox(height: 3),
              Text(riga, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.3)),
            ]),
          ),
        ),
      );
    }
    Widget coppia(int a) => IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Expanded(child: riquadro(a)), const SizedBox(width: 10), Expanded(child: riquadro(a + 1)),
    ]));
    final aperta = _regolaAperta;
    return [
      coppia(0),
      const SizedBox(height: 10),
      coppia(2),
      const SizedBox(height: 12),
      if (aperta != null)
        Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(regole[aperta].$1, color: kCiano, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(regole[aperta].$2, style: serif(20))),
          ]),
          const SizedBox(height: 6),
          Text(regole[aperta].$4, style: const TextStyle(color: kTesto, fontSize: 15, height: 1.4)),
        ]))
      else
        Text(tr('Tocca un riquadro per i dettagli'), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
    ];
  }

  // Stessa rotta e stesse frasi del tasto nell'elenco (torneo-nascondi): vale solo per chi lo toglie.
  Future<void> _togliDallElenco() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        content: Text(tr('Togliere questo torneo dal tuo elenco?'), style: const TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Togli dall’elenco'), style: const TextStyle(color: kArancio))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    final (j, e) = await widget.gioco.account.acc('torneo-nascondi', {'id': widget.id});
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e ?? tr('Torneo tolto dal tuo elenco.'))));
    if (j?['ok'] == true) Navigator.of(context).maybePop();
  }

  Widget get _tastoTogli => OutlinedButton(
    onPressed: _togliDallElenco,
    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(48), foregroundColor: kSmorto,
        side: BorderSide(color: kSmorto.withValues(alpha: .4)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
    child: Text(tr('Togli dall’elenco')),
  );

  // --- Torneo annullato: la sua storia passo per passo

  Widget _storiaAnnullato(Map t) {
    final annullato = (t['annullato'] as Map?) ?? const {};
    final da = annullato['da']?.toString();
    final capienza = (t['capienza'] as num? ?? 0).toInt(), posti = (t['posti'] as num? ?? 0).toInt();
    final minimo = min(capienza, (t['minimo'] as num?)?.toInt() ?? _minimoPartenza);
    final motivo = annullato['motivo']?.toString() ?? '';
    final gratis = t['visibilita'] == 'party' && (t['quota'] as num? ?? 0) == 0 && (t['costoCreazione'] as num? ?? 0) == 0;
    final passi = <(IconData, Color, String, String)>[
      (Icons.check, kCiano, tr('Torneo creato'), [tr('{n} posti', {'n': capienza}), if (t['creato'] != null) _dataFinale(t['creato'])].join(' · ')),
      (Icons.check, kCiano, trN(posti, '{n} iscritto su {capienza}', '{n} iscritti su {capienza}', {'capienza': capienza}),
          da == 'sistema' ? tr('ne servivano almeno {minimo}', {'minimo': minimo}) : tr('il torneo non era ancora iniziato')),
      switch (da) {
        'creatore' => (Icons.close, kArancio, tr('Annullato dal creatore'), _dataFinale(annullato['quando'])),
        'admin' => (Icons.close, kArancio, tr('Annullato dall\'admin'),
            [if (motivo.isNotEmpty && motivo != 'annullato dall\'admin') motivo, _dataFinale(annullato['quando'])].join(' · ')),
        'sistema' => (Icons.close, kArancio, tr('Annullato in automatico'), [tr('a iscrizioni chiuse'), _dataFinale(annullato['quando'])].join(' · ')),
        _ => (Icons.close, kArancio, tr('Annullato'), [if (motivo.isNotEmpty) motivo, _dataFinale(annullato['quando'])].join(' · ')),
      },
      _conTicket(t)
          ? (Icons.undo, kCiano, tr('Ticket restituiti'), tr('sono di nuovo nel tuo account'))
          : gratis
              ? (Icons.undo, kCiano, tr('Nessuna moneta persa'), tr('il Party è gratis'))
              : (Icons.undo, kCiano, tr('Monete restituite'), tr('a tutti, anche il costo di creazione')),
    ];
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Pannello(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, (icona, colore, titolo, sotto)) in passi.indexed) ...[
          if (i > 0) Padding(padding: const EdgeInsets.only(left: 13),
              child: Align(alignment: Alignment.centerLeft, child: Container(width: 2, height: 22, color: kSmorto.withValues(alpha: .3)))),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CircleAvatar(radius: 14, backgroundColor: colore, child: Icon(icona, size: 16, color: const Color(0xFF14122D))),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titolo, style: TextStyle(color: colore == kArancio ? kArancio : (i == passi.length - 1 ? kCiano : kTesto), fontSize: 16)),
              if (sotto.isNotEmpty) Text(sotto, style: const TextStyle(color: kSmorto, fontSize: 13.5)),
            ])),
          ]),
        ],
      ])),
      const SizedBox(height: 14),
      PulsanteOro(tr('Torna ai tornei'), onTap: () => Navigator.of(context).maybePop()),
      const SizedBox(height: 10),
      _tastoTogli,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final t = _t;
    final annullato = t?['stato'] == 'annullato';
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'torneo', child: SafeArea(child: Column(children: [
        Intestazione(gioco: widget.gioco,
          titolo: t?['mondiale'] == true ? tr('Torneo mondiale') : t?['finaleCircuito'] == true ? tr('Finale del circuito') : tr('Torneo'),
          azioni: [if (t != null && t['iscritto'] == true && (t['stato'] == 'iscrizioni' || t['stato'] == 'in_corso'))
            TextButton(onPressed: _occupato ? null : _esci, child: Text(tr('Esci')))]),
        Expanded(child: _scaduta
          ? Center(child: Text(tr('Sessione scaduta: accedi di nuovo.'), style: const TextStyle(color: kTesto)))
          : t == null
          ? Center(child: _errore != null
              ? SingleChildScrollView(child: ErroreCaricamento(_errore!, riprova: _aggiorna))
              : Text(tr('Caricamento…'), style: const TextStyle(color: kTesto)))
          : ListView(padding: const EdgeInsets.all(14), children: [
              if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
              _testata(t),
              const SizedBox(height: 12),
              if (annullato) _storiaAnnullato(t)
              else ...[
                _schede(t),
                const SizedBox(height: 12),
                for (final w in switch (_scheda) { 0 => _schedaGioca(t), 1 => _schedaClassifica(t), _ => _schedaRegole(t) })
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: w),
              ],
            ]))]))),
    );
  }
}

/// Minimal live viewer. It asks the server for public match events only; it never
/// receives a target word or hidden clue.
class _SchermataSpettatoreTorneo extends StatefulWidget {
  final Gioco gioco;
  final String partitaId;
  const _SchermataSpettatoreTorneo({required this.gioco, required this.partitaId});
  @override
  State<_SchermataSpettatoreTorneo> createState() => _SchermataSpettatoreTorneoState();
}

class _SchermataSpettatoreTorneoState extends State<_SchermataSpettatoreTorneo> {
  Map<String, dynamic>? _dati;
  String? _errore;
  CicloMultiplayer? _poll;

  @override
  void initState() {
    super.initState();
    _poll = CicloMultiplayer(const Duration(seconds: 3), (_) {
      if (mounted && ModalRoute.isCurrentOf(context) == true && TickerMode.valuesOf(context).enabled) _carica();
    });
    _carica();
  }

  @override
  void dispose() {
    _poll?.cancel();
    super.dispose();
  }

  Future<void> _carica() async {
    final account = widget.gioco.account;
    final token = account.token;
    final id = widget.partitaId;
    final esito = await _poll?.leggi(() => account.acc('torneo-spettatore', {'partita': id}));
    if (esito == null || !mounted || token != account.token) return;
    final (j, e) = esito;
    if (e != null || j == null || j['finita'] is! bool || j['eventi'] is! List) {
      _poll?.risposta(false);
      setState(() => _errore = e ?? tr('Errore del server.'));
      return;
    }
    _poll?.risposta(true);
    if (j['finita'] == true) _poll?.cancel();
    setState(() {
      _dati = j;
      _errore = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final eventi = _dati?['eventi'] as List? ?? const [];
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'anfiteatro', child: SafeArea(child: Column(children: [
        TestataScena(arte: 'anfiteatro', child: Row(children: [
          IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
          Expanded(child: Text(_dati?['finita'] == true ? tr('Riepilogo partita') : tr('Partita in diretta'), style: serif(22, color: kOroTitolo))),
          if (_dati != null && _errore == null && _dati!['finita'] != true)
            const Padding(padding: EdgeInsets.only(right: 16), child: _IndicatoreLive()),
        ])),
        Expanded(child: _dati == null
          ? (_errore != null ? ErroreCaricamento(_errore!, riprova: _carica) : const Scheletro())
          : ListView(padding: const EdgeInsets.all(16), children: [
              if (_errore != null) ErroreCaricamento(_errore!, riprova: _carica),
              Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text((_dati!['torneo'] ?? tr('Torneo')).toString(), style: serif(20)),
                Text((_dati!['turno'] ?? tr('Partita in corso')).toString(),
                  style: const TextStyle(color: kCiano)),
                const SizedBox(height: 4),
                Text(_dati!['finita'] == true ? tr('La partita è terminata. Qui trovi gli ultimi tentativi.') : tr('Segui i tentativi in diretta. Le parole si rivelano alla fine del duello.'),
                  style: const TextStyle(color: kSmorto, fontSize: 12)),
              ])),
              const SizedBox(height: 10),
              for (final d in (_dati?['duelli'] as List? ?? const []).whereType<Map>()) _CieloDuello(d),
              for (final x in eventi)
                Pannello(margin: const EdgeInsets.only(bottom: 7), child: Row(children: [
                  const Icon(Icons.bolt_rounded, color: Color(0xFFFFD978)),
                  const SizedBox(width: 8),
                  Expanded(child: Text(
                    '${x is Map ? (x['giocatore'] ?? 'Giocatore') : 'Giocatore'}  ·  '
                    '${x is Map ? (x['tentativo'] ?? 'ha giocato') : 'ha giocato'}',
                    style: const TextStyle(color: kTesto, fontSize: 14))),
                  if (x is Map && x['affinita'] is num)
                    Text(formattaPct((x['affinita'] as num).toDouble()), style: const TextStyle(color: kCiano, fontWeight: FontWeight.w800)),
                ])),
            ])),
      ]))),
    );
  }
}

class _CieloDuello extends StatelessWidget {
  final Map duello;
  const _CieloDuello(this.duello);

  @override
  Widget build(BuildContext context) {
    final giocatori = (duello['giocatori'] as List? ?? const []).whereType<Map>().toList();
    if (giocatori.length < 2 || giocatori.any((g) => g['migliore'] is! num || g['tentativi'] is! int)) {
      return Pannello(child: Text(tr('In attesa di giocatori'), style: const TextStyle(color: kSmorto)));
    }
    final primo = giocatori.first, secondo = giocatori.last;
    final delta = ((primo['migliore'] as num) - (secondo['migliore'] as num));
    final nome = delta > 0 ? primo['nick'] : secondo['nick'];
    String numero(num n) => Lingua.decimale(n, 2);
    return Pannello(margin: const EdgeInsets.only(bottom: 10), child: Column(children: [
      Text(duello['chiusa'] == true ? (duello['vincitore'] == null ? tr("Enigma in parità") : tr("Vince {vincitore}", {'vincitore': duello['vincitore']})) :
        delta == 0 ? tr('Affinità in parità') : tr('{nome} avanti di {delta} punti di affinità', {'nome': nome, 'delta': numero(delta.abs())}), style: serif(17)),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        for (final g in giocatori) Expanded(child: Column(children: [
          Text(g['nick'].toString(), textAlign: TextAlign.center),
          FiguraAtlante(identita: "${duello['enigma']}:${g['nick']}", altezza: 64,
            accese: [for (var i = 0; i < ((g['tentativi'] as int) + 1).clamp(8, 201); i++) i < (g['tentativi'] as int)]),
          Text(tr("{g}% · {tentativi} tent.", {'g': numero(g['migliore']), 'tentativi': g['tentativi']}), style: const TextStyle(color: kCiano)),
        ])),
      ]),
      if (duello['sorpasso'] != null) Text(tr("Ultimo sorpasso · {sorpasso}", {'sorpasso': duello['sorpasso']}), style: const TextStyle(color: kOroChiaro)),
      if (duello['chiusa'] == true) ExpansionTile(title: Text(tr('Parole del duello')), children: [
        for (final g in giocatori) ListTile(title: Text(g['nick'].toString()),
          subtitle: Text((g['parole'] as List? ?? const []).join(' · '))),
      ])
    ]));
  }
}

class _IndicatoreLive extends StatelessWidget {
  const _IndicatoreLive();
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    Container(width: 7, height: 7, decoration: const BoxDecoration(color: Color(0xFFFF526F), shape: BoxShape.circle,
      boxShadow: [BoxShadow(color: Color(0xFFFF526F), blurRadius: 9)])),
    const SizedBox(width: 5),
    const Text('LIVE', style: TextStyle(color: Color(0xFFFF8296), fontWeight: FontWeight.w900, fontSize: 11, letterSpacing: 1)),
  ]);
}

/// Premio del podio del circuito come lo scrive il server («Ticket mondiale · 30 giorni senza video»).
/// Con «Guadagni» spento i giorni senza video non hanno senso: si mostra solo il ticket.
String _premioCircuito(Object? premio) {
  if (premio == null) return '';
  if (Pubblicita.guadagniAccesi) return ' · $premio';
  return '$premio'.startsWith('Ticket') ? ' · ${tr('Ticket mondiale')}' : '';
}

/// Il podio usa soltanto il risultato confermato, senza leggere o scrivere saldi.
class PodioTorneo extends StatelessWidget {
  final Map t;
  final String io;
  final VoidCallback? classificaCompleta;
  const PodioTorneo({super.key, required this.t, required this.io, this.classificaCompleta});

  @override
  Widget build(BuildContext context) {
    final classifica = ((t['risultato'] as Map?)?['classifica'] as List? ?? const []).whereType<Map>().toList();
    final mia = classifica.where((r) => r['nick'] == io).firstOrNull;
    final accreditato = mia?['premio'] as num? ?? 0;
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      // Il premio in monete può arrivare anche fuori dal podio. Fa fede
      // soltanto la classifica definitiva, compresi i primi a pari merito.
      if (mia?['posizione'] == 1 && (mia?['risolti'] ?? 1) != 0 &&
          AspettoRemoto.funzione('vittorie_astrali'))
        const RegiaEsito(child: Stack(alignment: Alignment.center, children: [
          Positioned.fill(child: LuceTrionfo(Trionfo.torneo)),
          Center(child: IconaRicompensa(Bottino.coppa, lato: 72, protagonista: true,
              ripiego: Icons.emoji_events_rounded, colore: kOroChiaro)),
        ])),
      Semantics(header: true, child: Text(tr('Torneo concluso'), style: serif(22, color: kOroChiaro))),
      if (mia != null) Text(tr('La tua posizione: {posizione}°', {'posizione': mia['posizione']}), style: const TextStyle(color: kCiano, fontSize: 16)),
      if (mia != null && t['mio']?['confronto'] is Map)
        ..._distaccoTorneo(t['mio']['confronto'] as Map),
      if (accreditato > 0)
        Text(tr('Premio accreditato · {premio}', {
          'premio': trN(accreditato, '{n} moneta', '{n} monete'),
        }), style: const TextStyle(color: kOroChiaro)),
      const SizedBox(height: 10),
      for (final r in classifica.take(3))
        Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(14),
            gradient: LinearGradient(colors: [
              (r['nick'] == io ? kCiano : LustroPremio.metallo((r['posizione'] as num?)?.toInt() ?? 1)).withValues(alpha: .14), const Color(0x10122035)
            ])),
          child: Row(children: [
            if (r['posizione'] is int && r['posizione'] >= 1 && r['posizione'] <= 3)
              LustroPremio(colore: LustroPremio.metallo(r['posizione']),
                child: MedagliaPodio(r['posizione'], lato: 34))
            else Text('${r['posizione'] ?? '—'}', style: const TextStyle(color: kOroChiaro)),
            const SizedBox(width: 10),
            Expanded(child: Wrap(alignment: WrapAlignment.spaceBetween, spacing: 10, children: [
              Text('@${r['nick']}', style: TextStyle(color: r['nick'] == io ? kCiano : kTesto, fontSize: 16, fontWeight: FontWeight.w700)),
              if (r['punti'] != null) Text(trN(r['punti'] as num, '{n} punto', '{n} punti'), style: const TextStyle(color: kOroChiaro)),
            ])),
          ])),
      if (classifica.isEmpty) Text(tr('Classifica in arrivo.'), style: const TextStyle(color: kSmorto)),
      const SizedBox(height: 8),
      if (classificaCompleta != null) TextButton(onPressed: classificaCompleta,
          child: Text(t['formato'] == 'eliminazione' ? tr('Vedi il tabellone') : tr('Vedi la classifica completa'))),
    ]));
  }
}
