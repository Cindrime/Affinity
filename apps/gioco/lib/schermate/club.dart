import '../widget/progresso_sociale.dart';
import '../widget/osservatorio_club.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import '../widget/scheletro.dart';
import '../widget/stato_vuoto.dart';
import '../servizi/disponibilita_aethra.dart';
import 'benvenuto.dart' show InvitoAccount;
import '../widget/figura_atlante.dart';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/stemma.dart';
import '../widget/vfx_cosmici.dart' show ApparizioneCosmica;
import 'modalita.dart' show SchermataDuello;
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import 'sociale.dart' show SchermataProfiloPubblico;
import 'stanze.dart';
import '../servizi/lingua.dart';

List<String> get nomiLeghe => [tr('Bronzo'), tr('Argento'), tr('Oro'), tr('Diamante')];
const coloriLeghe = [Color(0xFFCD8B5A), Color(0xFFC9D1E0), Color(0xFFE9C88D), Color(0xFF71E1F4)];

/// Il club del giocatore salvato sul telefono (stemma, sigla, acquisti), per mostrarlo anche nel profilo.
Map<String, dynamic>? clubSalvato(Gioco g) {
  try {
    final s = g.prefs.getString('affinity-club');
    return s == null ? null : Map<String, dynamic>.from(jsonDecode(s) as Map);
  } catch (_) {
    return null;
  }
}

/// Il server traduce il rifiuto e inserisce il limite configurato.
/// Non ricavarlo dal numero di giocatori mostrato sul telefono.
SnackBar avvisoIscrizione(String messaggio, {required bool amici}) => SnackBar(
  duration: const Duration(seconds: 7),
  showCloseIcon: true,
  backgroundColor: const Color(0xFF5A1F2A),
  content: Row(children: [
    Icon(amici ? Icons.person_add_disabled : Icons.groups_outlined, color: Colors.white),
    const SizedBox(width: 10),
    Expanded(child: Text(messaggio.trim().isEmpty ? tr('Errore del server.') : messaggio.trim(),
        style: const TextStyle(color: Colors.white))),
  ]),
);

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

class SchermataClub extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const SchermataClub({super.key, required this.gioco, this.prova});
  @override
  State<SchermataClub> createState() => _SchermataClubState();
}

class _SchermataClubState extends State<SchermataClub> {
  Map<String, dynamic>? _d;
  String? _errore;
  int _sezione = 0;
  bool _occupato = false;
  bool _sempre = false;
  String? _chiusuraAppenaVista;
  int _ricerca = 0, _lettura = 0;
  bool _inRicerca = false;
  ({String? sessione, String testo, bool aperti, bool posti, bool livello})? _ultimaQuery;
  String? _erroreRicerca;
  List<Map<String, dynamic>>? _risultati;
  final _nome = TextEditingController(), _sigla = TextEditingController(), _cerca = TextEditingController();

  Gioco get g => widget.gioco;
  Map<String, dynamic>? get _c => _d?['club'] is Map ? Map<String, dynamic>.from(_d!['club'] as Map) : null;
  bool get _staff => ['capo', 'vice'].contains(_c?['ruolo']);

  @override
  void initState() {
    super.initState();
    if (widget.prova != null) {
      _d = widget.prova;
    } else {
      _carica();
    }
  }

  @override
  void dispose() {
    _nome.dispose();
    _sigla.dispose();
    _cerca.dispose();
    super.dispose();
  }

  void _ricorda() {
    final c = _c;
    if (c == null) {
      if (g.prefs.containsKey('affinity-club')) g.prefs.remove('affinity-club');
      return;
    }
    final dati = jsonEncode({'nome': c['nome'], 'sigla': c['sigla'], 'stemma': c['stemma'], 'acquisti': c['acquisti'] ?? const []});
    if (g.prefs.get('affinity-club') != dati) g.prefs.setString('affinity-club', dati);
  }

  Future<void> _carica() async {
    if (!mounted || !g.account.registrato) return;
    final sessione = g.account.token;
    final lettura = ++_lettura;
    final (j, e) = await g.account.acc('club');
    if (!mounted || lettura != _lettura || sessione != g.account.token) return;
    setState(() {
      if (j != null) _d = j;
      _errore = e;
    });
    if (j != null) _ricorda();
  }

  /// Chiama il server; se va bene aggiorna tutto. Ritorna la risposta (null se errore).
  Future<Map<String, dynamic>?> _fai(String rotta, [Map<String, dynamic>? dati]) async {
    if (!mounted || _occupato) return null;
    final sessione = g.account.token;
    setState(() => _occupato = true);
    final (j, e) = await g.account.acc(rotta, dati ?? {});
    if (!mounted) return null;
    setState(() => _occupato = false);
    if (sessione != g.account.token) return null;
    if (e != null) {
      if (const {'club-entra', 'club-accetta', 'club-fusione', 'club-fusione-rispondi'}.contains(rotta)) {
        ScaffoldMessenger.of(context).showSnackBar(avvisoIscrizione(e, amici: false));
      } else {
        _avviso(context, e);
      }
      return null;
    }
    if (j != null && j.containsKey('classifica')) {
      setState(() {
        // La risposta a un aggiornamento precedente non deve ripristinare il vecchio club.
        _lettura++;
        _errore = null;
        _d = {...?_d, ...j};
      });
      _ricorda();
    }
    return j;
  }

  // ---------------------------------------------------------------- partite del club
  // Il server decide le tappe per entrambi i club, anche se il primo
  // telefono ha già scaricato un catalogo diverso da quello degli altri.
  void _cercaGuerra() => _fai('club-guerra-cerca');

  void _mancaEnigma() => _avviso(context, tr('Questo enigma del club non è disponibile nella tua lingua. Riprova più tardi.'));

  Enigma? _enigma(String id, Object? scheda) {
    final lingua = Lingua.codice.value;
    if (scheda is Map && scheda['id'] == id && scheda['lingua'] == lingua) {
      try {
        final e = Enigma.daJson(Map<String, dynamic>.from(scheda));
        if (e.parola.isNotEmpty && e.indizi.length >= 3 && e.disponibileIn(lingua)) return e;
      } on Object {
        // Una scheda incompleta non deve impedire di usare la copia inclusa.
      }
    }
    final locale = g.catalogo.liberi.where((x) => x.id == id && x.disponibileIn(lingua)).firstOrNull;
    return locale?.inLingua(lingua);
  }

  Future<Partita?> _gioca(Enigma e, String titolo) async {
    Partita? fatta;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: e, modo: Modo.classic, titolo: titolo, onFine: (p) => fatta = p),
    ));
    return fatta;
  }

  Future<void> _enigmaDelGiorno() async {
    if (g.percorsoBloccato) return _avviso(context, Gioco.avvisoPercorsoSolo);
    final sessione = g.account.token;
    final risposta = await _fai('club-enigma', {'apri': true});
    if (risposta == null || !mounted || ModalRoute.isCurrentOf(context) != true) return;
    final oggi = _c?['enigma'] as Map?;
    if (oggi?['fatto'] == true) return;
    final id = oggi?['id']?.toString();
    final e = id == null ? null : _enigma(id, risposta['scheda']);
    if (e == null) return _mancaEnigma();
    final p = await _gioca(e, tr('ENIGMA DEL CLUB'));
    if (p != null && mounted && sessione == g.account.token) {
      if (p.risolta && oggi?['bonus'] != true) _chiusuraAppenaVista = oggi?['giorno']?.toString();
      await _fai('club-enigma', {'risolta': p.risolta, 'id': e.id, 'lingua': e.lingua, if (p.risolta) 'parola': e.parola});
    }
  }

  Future<void> _giocaGuerra(int i, String id) async {
    if (g.percorsoBloccato) return _avviso(context, Gioco.avvisoPercorsoSolo);
    final sessione = g.account.token;
    final guerra = (_c?['guerra'] as Map?)?['id'];
    final tappa = {'guerra': guerra, 'indice': i, 'id': id};
    final risposta = await _fai('club-guerra-tappa', tappa);
    if (risposta == null || !mounted || ModalRoute.isCurrentOf(context) != true) return;
    final e = _enigma(id, risposta['scheda']);
    if (e == null) return _mancaEnigma();
    final p = await _gioca(e, "${tr('Guerra tra club').toUpperCase()} · ${i + 1}/3");
    if (p != null && mounted && sessione == g.account.token) {
      await _fai('club-guerra-esito', {...tappa, 'risolta': p.risolta, 'indizi': p.indiziUsati,
        'lingua': e.lingua, if (p.risolta) 'parola': e.parola});
    }
  }

  // ---------------------------------------------------------------- finestre
  Future<String?> _chiediTesto(String titolo, {String suggerimento = '', String iniziale = '', int max = 80, int righe = 1}) async {
    final t = TextEditingController(text: iniziale);
    final r = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        scrollable: true,
        title: Text(titolo, style: serif(20)),
        content: TextField(
          controller: t,
          autofocus: true,
          maxLength: max,
          maxLines: righe,
          textInputAction: righe == 1 ? TextInputAction.done : TextInputAction.newline,
          onSubmitted: righe == 1 ? (_) => FocusScope.of(c).unfocus() : null,
          style: const TextStyle(color: kTesto),
          decoration: InputDecoration(hintText: suggerimento, hintStyle: const TextStyle(color: kSmorto)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, t.text.trim()), child: Text(tr('Conferma'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    t.dispose();
    return r;
  }

  Future<void> _nuovoIndovinello() async {
    final parola = TextEditingController(), i1 = TextEditingController(), i2 = TextEditingController(), i3 = TextEditingController();
    Widget campo(TextEditingController t, String h) => TextField(
        controller: t, textInputAction: t == i3 ? TextInputAction.done : TextInputAction.next,
        maxLength: 20, style: const TextStyle(color: kTesto), decoration: InputDecoration(hintText: h, counterText: '', hintStyle: const TextStyle(color: kSmorto)));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        scrollable: true,
        title: Text(tr('Nuovo indovinello'), style: serif(20)),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(tr('Scegli una parola e 3 indizi: gli altri membri hanno 5 tentativi.'), style: TextStyle(color: kSmorto, fontSize: 13)),
          campo(parola, tr('La parola segreta')),
          campo(i1, tr('Indizio 1')),
          campo(i2, tr('Indizio 2')),
          campo(i3, tr('Indizio 3')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Pubblica'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (ok == true) await _fai('club-indovinello-crea', {'parola': parola.text, 'indizi': [i1.text, i2.text, i3.text]});
    for (final t in [parola, i1, i2, i3]) {
      t.dispose();
    }
  }

  Future<void> _provaIndovinello(Map x) async {
    final r = await _chiediTesto(tr('Indizi: {x}', {'x': (x['indizi'] as List).join(' · ')}),
        suggerimento: tr('{lettere} lettere · {x} tentativi rimasti', {'lettere': x['lettere'], 'x': 5 - (x['tentativi'] as num).toInt()}), max: 20);
    if (r == null || r.isEmpty) return;
    final j = await _fai('club-indovinello-prova', {'id': x['id'], 'parola': r});
    if (j == null || !mounted) return;
    _avviso(context, j['giusto'] == true ? tr('Esatto! +3 gettoni club') : (j['parola'] ?? '').toString().isNotEmpty ? tr('Tentativi finiti: era «{parola}»', {'parola': j['parola']}) : tr('Non è quella. Riprova!'));
  }

  Future<void> _editorStemma() async {
    final c = _c!;
    final liv = (c['livello'] as num).toInt();
    final st = Map<String, dynamic>.from(c['stemma'] as Map? ?? const {});
    final r = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF141832),
      builder: (c2) => StatefulBuilder(builder: (c2, set) {
        Widget scelta(String k, int n, Widget Function(int) w, int Function(int) liv0) => Wrap(spacing: 6, runSpacing: 6, children: [
              for (var i = 0; i < n; i++)
                GestureDetector(
                  onTap: () {
                    if (liv < liv0(i)) return _avviso(context, tr('Si sblocca al livello {i} del club', {'i': liv0(i)}));
                    set(() => st[k] = i);
                  },
                  child: Opacity(
                    opacity: liv < liv0(i) ? .35 : 1,
                    child: Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10), border: Border.all(color: (st[k] ?? 0) == i ? kOro : const Color(0xFF3F3578), width: (st[k] ?? 0) == i ? 2 : 1)),
                      child: w(i),
                    ),
                  ),
                ),
            ]);
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.of(c2).viewInsets.bottom),
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Center(child: Stemma(dati: st, dimensione: 96)),
              const SizedBox(height: 10),
              Text(tr('Forma'), style: TextStyle(color: kSmorto)),
              scelta('f', 6, (i) => Stemma(dati: {...st, 'f': i}, dimensione: 38), (i) => i >= 3 ? 3 : 0),
              const SizedBox(height: 10),
              Text(tr('Simbolo'), style: TextStyle(color: kSmorto)),
              scelta('s', simboliStemma.length, (i) => Icon(simboliStemma[i], color: kOroChiaro, size: 26), (i) => i >= 8 ? 5 : 0),
              const SizedBox(height: 10),
              Text(tr('Colore di fondo'), style: TextStyle(color: kSmorto)),
              scelta('c1', 12, (i) => CircleAvatar(radius: 13, backgroundColor: coloriStemma[i]), (_) => 0),
              const SizedBox(height: 10),
              Text(tr('Colore del bordo e del simbolo'), style: TextStyle(color: kSmorto)),
              scelta('c2', 12, (i) => CircleAvatar(radius: 13, backgroundColor: coloriStemma[i]), (_) => 0),
              const SizedBox(height: 14),
              PulsanteOro(tr('Salva lo stemma'), altezza: 46, dimensione: 15, onTap: () => Navigator.pop(c2, st)),
            ]),
          ),
        );
      }),
    );
    if (r != null) await _fai('club-modifica', {'stemma': r});
  }

  Future<void> _azioniMembro(Map m) async {
    final c = _c!;
    final capo = c['ruolo'] == 'capo', staff = _staff, nick = m['nick'].toString();
    final scelta = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF141832),
      builder: (c2) => SafeArea(
        child: ColonnaFinestra(children: [
          ListTile(title: Text('@$nick', style: serif(19))),
          ListTile(leading: const MedaglioneCeleste(icona: Icons.person_outline), title: Text(tr('Profilo'), style: TextStyle(color: kTesto)), onTap: () => Navigator.pop(c2, 'profilo')),
          if (m['io'] != true)
            ListTile(
                leading: const MedaglioneCeleste(icona: Icons.sports_kabaddi_outlined),
                title: Text(tr('Duello amichevole'), style: TextStyle(color: kTesto)),
                subtitle: Text(tr('Non cambia il punteggio duelli'), style: TextStyle(color: kSmorto)),
                onTap: () => Navigator.pop(c2, 'duello')),
          if (capo && m['io'] != true) ...[
            ListTile(
                leading: const MedaglioneCeleste(icona: Icons.military_tech_outlined),
                title: Text(m['ruolo'] == 'vice' ? tr('Togli il ruolo di vice') : tr('Nomina vice'), style: const TextStyle(color: kTesto)),
                onTap: () => Navigator.pop(c2, 'vice')),
            ListTile(leading: const MedaglioneCeleste(icona: Icons.swap_horiz), title: Text(tr('Cedi il ruolo di capo'), style: TextStyle(color: kTesto)), onTap: () => Navigator.pop(c2, 'cedi')),
          ],
          if (staff && m['io'] != true && m['ruolo'] != 'capo' && (capo || m['ruolo'] != 'vice'))
            ListTile(
                leading: const MedaglioneCeleste(icona: Icons.person_remove_outlined, colore: Color(0xFFFF8A8A)),
                title: Text(tr('Togli dal club'), style: TextStyle(color: Color(0xFFFF8A8A))),
                onTap: () => Navigator.pop(c2, 'espelli')),
        ]),
      ),
    );
    if (!mounted || scelta == null) return;
    switch (scelta) {
      case 'profilo':
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataProfiloPubblico(gioco: g, nick: nick)));
      case 'duello':
        if (g.percorsoBloccato) return _avviso(context, Gioco.avvisoPercorsoSolo);
        Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataDuello(gioco: g, invita: nick, amichevole: true)));
      case 'vice':
        await _fai('club-vice', {'nick': nick});
      case 'cedi':
        await _fai('club-cedi', {'nick': nick});
      case 'espelli':
        await _fai('club-espelli', {'nick': nick});
    }
  }

  // ---------------------------------------------------------------- pezzi grafici
  Widget _titolo(String t, {Widget? destra}) => _TitoloClub(t, destra: destra);

  List<Widget> _riquadri(List<Widget> elementi) {
    final sezioni = <Widget>[];
    var gruppo = <Widget>[];
    void chiudi() {
      if (gruppo.isEmpty) return;
      sezioni.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Pannello(opaco: true, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: gruppo)),
      ));
      gruppo = [];
    }
    for (final elemento in elementi) {
      if (elemento is _TitoloClub) chiudi();
      gruppo.add(elemento);
    }
    chiudi();
    return sezioni;
  }

  /// Le missioni arrivano dal server in italiano: qui si scrivono nella lingua del giocatore.
  String _missione(Map m) {
    final n = m['obiettivo'];
    return switch (m['id']) {
      'parole' => tr('Trovate {n} parole oggi', {'n': n}),
      'partite' => tr('Giocate {n} partite oggi', {'n': n}),
      'gioc' => n == 1 ? tr('Un membro del club gioca oggi') : tr('{n} membri diversi giocano oggi', {'n': n}),
      _ => m['testo'].toString(),
    };
  }

  /// «2026-12-31» del server come data breve della lingua del telefono.
  String _dataBreve(Object? data) {
    final d = DateTime.tryParse('$data');
    return d == null ? '$data' : MaterialLocalizations.of(context).formatCompactDate(d);
  }

  Widget _barra(double v, {Color colore = kOro, double altezza = 8}) =>
      SizedBox(width: double.infinity, child: ProgressoSociale(valore: v, colore: colore, altezza: altezza));

  Widget _riga(IconData i, String t, {String? destra, Color colore = kOro, VoidCallback? onTap, Widget? fine, Bottino? bottino}) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: onTap == null ? 0 : 48),
          child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            bottino != null ? IconaRicompensa(bottino, ripiego: i, colore: colore, lato: 21) : Icon(i, color: colore, size: 21),
            const SizedBox(width: 10),
            Expanded(child: Text(t, style: const TextStyle(color: kTesto, fontSize: 14.5))),
            if (destra != null) ConstrainedBox(constraints: const BoxConstraints(maxWidth: 140), child: Text(destra, textAlign: TextAlign.end, style: const TextStyle(color: kOroChiaro, fontSize: 13.5))),
            if (fine != null) fine,
          ]),
        )),
      );

  Widget _badgeLega(int l) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          color: coloriLeghe[l.clamp(0, 3)].withValues(alpha: .12),
          border: Border.all(color: coloriLeghe[l.clamp(0, 3)]),
        ),
        child: Text(nomiLeghe[l.clamp(0, 3)], style: TextStyle(color: coloriLeghe[l.clamp(0, 3)], fontSize: 11.5, fontWeight: FontWeight.w700)),
      );

  Widget _intestazioneClub(Map<String, dynamic> c) {
    final acq = (c['acquisti'] as List? ?? const []);
    final liv = (c['livello'] as num).toInt(), xp = (c['xp'] as num).toInt(), prossimo = (c['xpProssimo'] as num).toInt();
    final stemma = c['stemma'] as Map?;
    final membri = [for (final m in c['membri'] as List? ?? const []) if (m is Map) m];
    final lato = (MediaQuery.sizeOf(context).width * .54).clamp(170.0, 250.0);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(children: [
        AstrolabioCeleste(lato: lato, child: Stemma(dati: stemma, dimensione: lato * .56,
          animato: !movimentoRidotto(context) && acq.contains('stemma_animato'))),
        Semantics(header: true, child: Text(c['nome'].toString(), textAlign: TextAlign.center, style: serif(32, color: kAvorio).copyWith(height: 1.05))),
        const SizedBox(height: 7),
        Wrap(alignment: WrapAlignment.center, spacing: 9, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
          Text('[${c['sigla']}]', style: TextStyle(color: acq.contains('sigla_oro') ? kOro : kAcqua, fontWeight: FontWeight.w800)),
          _badgeLega((c['lega'] as num).toInt()),
          Text(tr('Livello {liv}', {'liv': liv}), style: const TextStyle(color: kNebbia, fontSize: 13)),
          Text(tr('{posizione}° tra i club', {'posizione': c['posizione']}), style: const TextStyle(color: kNebbia, fontSize: 13)),
        ]),
        const SizedBox(height: 10),
        // Il rapporto e la lettura vocale seguono gli XP complessivi mostrati accanto.
        Semantics(value: '${(xp / math.max(1, prossimo) * 100).round()}%', child: BarraDiLuce(xp / math.max(1, prossimo))),
        Align(alignment: Alignment.centerRight,
          child: Text(tr('{xp}/{prossimo} xp', {'xp': xp, 'prossimo': prossimo}), style: const TextStyle(color: kNebbia, fontSize: 12.5))),
        if (membri.isNotEmpty) Semantics(button: true, child: InkWell(
          borderRadius: BorderRadius.circular(24),
          onTap: () => setState(() => _sezione = 1),
          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48), child: Row(mainAxisSize: MainAxisSize.min, children: [
            ExcludeSemantics(child: SizedBox(height: 34, width: 34 + 22.0 * (math.min(5, membri.length) - 1), child: Stack(children: [
              for (final (i, m) in membri.take(5).indexed) Positioned(left: i * 22.0, child: _TondoMembro(m)),
            ]))),
            const SizedBox(width: 10),
            Flexible(child: Text(tr('Tutti i membri'), style: const TextStyle(color: kOroVivo, fontWeight: FontWeight.w700))),
            const Icon(Icons.chevron_right_rounded, color: kOroVivo, size: 20),
          ])))),
      ]),
    );
  }

  // ---------------------------------------------------------------- sezioni
  List<Widget> _sezioneClub(Map<String, dynamic> c) {
    final punti = (c['punti'] as num).toInt(), obiettivo = (c['obiettivo'] as num).toInt();
    final en = c['enigma'] as Map?;
    final servono = (en?['servono'] as num?)?.toInt() ?? (((c['membri'] as List?)?.length ?? 0) / 2).ceil();
    final risolti = (en?['risolti'] as num?)?.toInt() ?? 0;
    final mancano = math.max(0, servono - risolti);
    final quanti = math.max(servono, risolti);
    final autori = en?['autori'] as List? ?? const [];
    String etichetta(int i) => i >= risolti ? tr('Stella da accendere') :
      i < autori.length && autori[i] != null ? tr('Stella di @{i}', {'i': autori[i]}) : tr('Contributo del club');
    final boost = (c['boostFino'] as num? ?? 0).toInt() > DateTime.now().millisecondsSinceEpoch;
    final serie = (c['serie'] as num?)?.toInt() ?? 0;
    return [
      if (AspettoRemoto.funzione('osservatorio_club') && c['atlante'] is Map && c['atlante']['osservatorio'] is Map)
        OsservatorioClub(dati: c['atlante']['osservatorio'] as Map),
      _titolo(tr('Obiettivo della settimana'), destra: c['obiettivoFatto'] == true ? const Icon(Icons.check_circle, color: Color(0xFF7BE0A0)) : null),
      Semantics(value: '${(punti / math.max(1, obiettivo) * 100).round()}%', child: BarraDiLuce(punti / math.max(1, obiettivo))),
      Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(tr('{punti} / {obiettivo} punti{testo}{testo2}', {'punti': punti, 'obiettivo': obiettivo, 'testo': c['obiettivoFatto'] == true ? tr(' · raggiunto: +150 monete a tutti!') : tr(' · premio: 150 monete a tutti'), 'testo2': boost ? tr(' · BOOST punti doppi attivo') : ''}),
            style: const TextStyle(color: kSmorto, fontSize: 12.5)),
      ),
      _titolo(tr('Missioni di oggi'), destra: serie > 0
          ? Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.local_fire_department_rounded, color: Color(0xFFFFB566), size: 18),
              const SizedBox(width: 4),
              Flexible(child: Text(trN(serie, 'Serie di {n} giorno', 'Serie di {n} giorni'),
                style: const TextStyle(color: Color(0xFFFFB566)))),
            ])
          : null),
      for (final m in c['missioni'] as List? ?? const [])
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(children: [
            Icon(m['fatta'] == true ? Icons.check_circle : Icons.radio_button_unchecked, color: m['fatta'] == true ? kAcqua : const Color(0xFFB7A3F0), size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(_missione(m as Map), style: const TextStyle(color: kTesto))),
            Text('${math.min((m['valore'] as num).toInt(), (m['obiettivo'] as num).toInt())}/${m['obiettivo']}', style: const TextStyle(color: kOroChiaro)),
          ]),
        ),
      Text(tr('Ogni missione: +1 xp al club, 15 monete nella cassa e 2 gettoni club a tutti. La serie conta i giorni in cui giocano almeno 5 membri e aumenta i punti.'),
          style: TextStyle(color: kSmorto, fontSize: 12)),
      _titolo(tr('Enigma del club')),
      Text(en?['bonus'] == true ? (en?['chiusaDaMe'] == true ? tr('La tua stella ha completato la figura') : tr('Costellazione completata'))
          : servono == 0 ? tr('Gioca insieme al club') : mancano == 1 ? tr('Manca una stella') : tr('Mancano {mancano} stelle', {'mancano': mancano}), style: serif(20, color: kOroChiaro)),
      if (quanti > 0) FiguraAtlante(identita: '${c['nome']} · ${en?['giorno'] ?? en?['id'] ?? ''}', altezza: 100,
        accese: [for (var i = 0; i < quanti; i++) i < risolti], chiusa: en?['bonus'] == true,
        animaChiusura: !MediaQuery.disableAnimationsOf(context) && en?['chiusaDaMe'] == true && _chiusuraAppenaVista != null && _chiusuraAppenaVista == en?['giorno'],
        etichette: List.generate(quanti, etichetta),
        toccaStella: (i) => _avviso(context, etichetta(i))),
      if (servono > 0) Text(tr("{testo} · Obiettivo {servono}", {'testo': risolti == 1 ? tr('1 contributo') : tr('{n} contributi', {'n':risolti}), 'servono': servono}), style: const TextStyle(color: kSmorto)),
      const SizedBox(height: 8),
      if (en?['fatto'] == true)
        Text(tr('Completato ✓'), style: TextStyle(color: kCiano))
      else
        PulsanteOro(tr('Gioca l’enigma'), onTap: _occupato ? null : _enigmaDelGiorno, altezza: 44, dimensione: 15),
      if (en?['bonus'] == true) Text(tr('Bonus sbloccato: 20 monete a tutti!'), style: TextStyle(color: Color(0xFF7BE0A0), fontSize: 12.5)),
      if (c['atlante'] case final Map atlante) ...[
        _titolo(tr('Atlante settimanale')),
        if (atlante['corrente'] case final Map figura) _SettimanaClub(figura),
        if ((atlante['archivio'] as List? ?? []).isNotEmpty) ExpansionTile(
          title: Text(tr('Figure completate')), children: [
            for(final figura in atlante['archivio'] as List)
              if(figura is Map) _SettimanaClub(figura),
          ]),
      ],
      _titolo(tr('Costellazione del club')),
      _Costellazione(stelle: [for (final x in c['stelle'] as List? ?? const []) Map<String, dynamic>.from(x as Map)]),
    ];
  }

  List<Widget> _sezioneAttivita(Map<String, dynamic> c) {
    final punti = (c['punti'] as num).toInt();
    final g0 = c['guerra'] is Map ? Map<String, dynamic>.from(c['guerra'] as Map) : null;
    final ev = c['evento'] as Map?, riv = c['rivale'] as Map?, stanza = c['stanza'] as Map?;
    return [
      _titolo(tr('Guerra tra club')),
      if (g0 == null || g0['chiusa'] == true) ...[
        if (g0 != null)
          Text(g0['vince'] == c['nome'] ? tr('Ultima guerra vinta contro «{avversario}» ({noi} a {loro})', {'avversario': g0['avversario'], 'noi': g0['noi'], 'loro': g0['loro']}) : g0['vince'] == '-' ? tr('Ultima guerra pareggiata') : tr('Ultima guerra persa contro «{avversario}» ({noi} a {loro})', {'avversario': g0['avversario'], 'noi': g0['noi'], 'loro': g0['loro']}),
              style: const TextStyle(color: kSmorto)),
        if (_staff)
          _riga(Icons.flag_outlined, tr('Dichiara guerra: 24 ore, 3 enigmi uguali per tutti'), destra: tr('Cerca'), onTap: _cercaGuerra)
        else
          Text(tr('Il capo o un vice può dichiarare una guerra contro un club di forza simile.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
      ] else if (g0['cerca'] == true)
        Text(tr('Cerco un club avversario… (al massimo qualche minuto)'), style: TextStyle(color: kSmorto))
      else ...[
        Row(children: [
          Expanded(child: Text(tr('Noi {noi}', {'noi': g0['noi']}), style: serif(18, color: kOro))),
          Text('${g0['loro']}  ${Lingua.cita(g0['avversario'])}', style: serif(15, color: const Color(0xFFFF8FB1))),
        ]),
        const SizedBox(height: 4),
        _barra((g0['noi'] as num) / math.max(1, (g0['noi'] as num) + (g0['loro'] as num)), colore: kOro),
        Text(tr('Finisce {g0}', {'g0': _tra((g0['fine'] as num).toInt())}), style: const TextStyle(color: kSmorto, fontSize: 12)),
        for (var i = 0; i < 3; i++)
          _riga(Icons.extension_outlined, tr('Enigma {i} della guerra', {'i': i + 1}),
              destra: ((g0['fatti'] as List).length > i && ((g0['fatti'] as List)[i] as num) > 0) ? '+${(g0['fatti'] as List)[i]}' : tr('Gioca'),
              onTap: ((g0['fatti'] as List).length > i && ((g0['fatti'] as List)[i] as num) > 0) ? null : () => _giocaGuerra(i, (g0['enigmi'] as List)[i].toString())),
      ],
      _titolo(tr('Stanza del club')),
      if (stanza != null)
        _riga(Icons.meeting_room_outlined, tr('@{nick} ha aperto una battaglia', {'nick': stanza['nick']}), destra: tr('Entra'),
            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataStanze(gioco: g, codiceIniziale: stanza['codice'].toString()))))
      else
        _riga(Icons.meeting_room_outlined, tr('Apri una battaglia per i membri del club'), destra: tr('Apri'),
            onTap: () async {
              await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataStanze(gioco: g, perClub: true)));
              _carica();
            }),
      if (ev != null) ...[
        _titolo(tr('Evento: {nome}', {'nome': tr(ev['nome'].toString())})),
        _barra((ev['mie'] as num) / (ev['parole'] as num), colore: const Color(0xFFF47FA5)),
        Text(ev['fatto'] == true ? tr('Completato! Premio ricevuto.') : tr('{mie} / {parole} parole trovate dal club · premio {monete} monete a tutti · fino al {fino}', {'mie': ev['mie'], 'parole': ev['parole'], 'monete': ev['monete'], 'fino': _dataBreve(ev['fino'])}),
            style: const TextStyle(color: kSmorto, fontSize: 12.5)),
      ],
      _titolo(tr('Club rivale'), destra: _staff ? TextButton(onPressed: _scegliRivale, child: Text(tr('Scegli'), style: TextStyle(color: kOroChiaro))) : null),
      if (riv == null)
        Text(tr('Nessun rivale: il capo può sceglierne uno per un testa a testa ogni settimana.'), style: TextStyle(color: kSmorto, fontSize: 12.5))
      else ...[
        Row(children: [
          Expanded(child: Text(tr('Noi {punti}', {'punti': punti}), style: serif(17, color: kOro))),
          Text('${riv['punti']}  ${Lingua.cita(riv['nome'])}', style: serif(15, color: const Color(0xFFFF8FB1))),
        ]),
        const SizedBox(height: 4),
        _barra(punti / math.max(1, punti + (riv['punti'] as num).toInt())),
      ],
      _titolo(tr('Torneo dei club del weekend')),
      Text((c['torneo'] as Map?)?['attivo'] == true ? tr('In corso: conta la media dei 5 migliori membri nel torneo del weekend.') : tr('Sabato e domenica: la media dei 5 migliori membri nel torneo decide il club vincitore (+50 monete a tutti).'),
          style: const TextStyle(color: kSmorto, fontSize: 12.5)),
      for (final (i, x) in ((c['torneo'] as Map?)?['classifica'] as List? ?? const []).take(5).indexed)
        _riga(Icons.emoji_events_outlined, '${i + 1}° ${x['nome']}', destra: '${x['punti']}', bottino: i < 3 ? Bottino.coppa : null),
      if ((c['aethra'] as Map?)?['commento'].toString().isNotEmpty == true) ...[
        _titolo(tr('Il commento di Surrexi')),
        Text('${Lingua.cita(testoDellaGuida((c['aethra'] as Map)['commento'].toString()))}', style: const TextStyle(color: kCiano, fontStyle: FontStyle.italic)),
      ],
      if ((c['onori'] as List? ?? const []).isNotEmpty) ...[
        _titolo(tr('Onori della settimana scorsa')),
        for (final o in c['onori'] as List) _riga(Icons.workspace_premium_outlined, o['titolo'].toString(), destra: '@${o['nick']}'),
      ],
      _titolo(tr('Trofei del club')),
      if ((c['trofei'] as List? ?? const []).isEmpty) Text(tr('Ancora nessuno: il primo arriva con 100 parole trovate.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (final t in c['trofei'] as List? ?? const [])
          Chip(
            avatar: const Icon(Icons.emoji_events, color: kOro, size: 16),
            label: Text(t.toString(), style: const TextStyle(color: kTesto, fontSize: 12)),
            backgroundColor: const Color(0xFF141832),
            side: const BorderSide(color: Color(0x59E1C287)),
          ),
      ]),
    ];
  }

  String _tra(int ms) {
    final d = DateTime.fromMillisecondsSinceEpoch(ms).difference(DateTime.now());
    if (d.isNegative) return tr('a momenti');
    return d.inHours > 0 ? tr('tra {inHours} h {inMinutes} min', {'inHours': d.inHours, 'inMinutes': d.inMinutes % 60}) : tr('tra {inMinutes} min', {'inMinutes': d.inMinutes});
  }

  Future<void> _scegliRivale() async {
    final lista = [for (final x in _d?['classifica'] as List? ?? const []) Map<String, dynamic>.from(x as Map)].where((x) => x['nome'] != _c!['nome']).toList();
    final r = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFF141832),
      builder: (c2) => SafeArea(
        child: ListView(shrinkWrap: true, children: [
          ListTile(title: Text(tr('Scegli il club rivale'), style: serif(19))),
          ListTile(title: Text(tr('Nessun rivale'), style: TextStyle(color: kSmorto)), onTap: () => Navigator.pop(c2, '')),
          for (final x in lista.take(30))
            ListTile(
              leading: Stemma(dati: x['stemma'] as Map?, dimensione: 32),
              title: Text(x['nome'].toString(), style: const TextStyle(color: kTesto)),
              trailing: Text('${x['punti']} pt', style: const TextStyle(color: kOroChiaro)),
              onTap: () => Navigator.pop(c2, x['nome'].toString()),
            ),
        ]),
      ),
    );
    if (r != null) await _fai('club-rivale', {'nome': r});
  }

  List<Widget> _sezioneMembri(Map<String, dynamic> c) {
    final membri = [for (final x in c['membri'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    if (_sempre) membri.sort((a, b) => (b['sempre'] as num).compareTo(a['sempre'] as num));
    const medaglie = [Color(0xFFE9C88D), Color(0xFFC9D1E0), Color(0xFFCD8B5A)];
    return [
      _titolo(tr('Il club')),
        if ((c['motto'] ?? '').toString().isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: Text('${Lingua.cita(c['motto'])}', style: const TextStyle(color: kSmorto, fontStyle: FontStyle.italic))),
        if ((c['annuncio'] ?? '').toString().isNotEmpty)
          Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: const Color(0x22E9C88D), border: Border.all(color: const Color(0x66E9C88D))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Icon(Icons.campaign_outlined, color: kOro, size: 20),
              const SizedBox(width: 8),
              Expanded(child: Text(c['annuncio'].toString(), style: const TextStyle(color: kTesto, height: 1.35))),
            ]),
          ),
        if (((c['aethra'] as Map?)?['motto'] ?? '').toString().trim().isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text.rich(TextSpan(children: [
            const TextSpan(text: 'SURREXI  ', style: TextStyle(color: kOro, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800)),
            TextSpan(text: testoDellaGuida(tr(((c['aethra'] as Map?)?['motto'] ?? '').toString()))),
          ]), style: const TextStyle(color: kCiano, fontStyle: FontStyle.italic, fontSize: 13.5)),
        ),
      _titolo(tr('Classifica interna'), destra: SegmentedButton<bool>(
        segments: [ButtonSegment(value: false, label: Text(tr('Settimana'))), ButtonSegment(value: true, label: Text(tr('Sempre')))],
        selected: {_sempre},
        showSelectedIcon: false,
        onSelectionChanged: (s) => setState(() => _sempre = s.first),
      )),
      for (final (i, m) in membri.indexed)
        InkWell(
          onTap: () => _azioniMembro(m),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            constraints: const BoxConstraints(minHeight: 48),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: m['io'] == true || i < 3
                  ? LinearGradient(colors: [
                      (m['io'] == true ? kCiano : medaglie[i]).withValues(alpha: .15),
                      Colors.transparent,
                    ])
                  : null,
            ),
            child: Row(children: [
              Semantics(
                label: '${i + 1}°',
                excludeSemantics: true,
                child: SizedBox(width: 26, child: i < 3
                    ? (medagliaPodio(i) != null ? Image.asset(medagliaPodio(i)!, width: 26, height: 26)
                        : Icon(Icons.military_tech, color: medaglie[i], size: 22))
                    : Text('${i + 1}', style: const TextStyle(color: kSmorto))),
              ),
              AvatarCornice(cornice: (m['cornice'] ?? 'nessuna').toString(),
                  ritratto: (m['ritratto'] ?? '').toString().isEmpty ? 'avatar' : m['ritratto'].toString(), dimensione: 36),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Flexible(child: Text('@${m['nick']}', overflow: TextOverflow.ellipsis, style: TextStyle(color: m['io'] == true ? kCiano : kTesto, fontWeight: FontWeight.w600))),
                    if (m['ruolo'] == 'capo') const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.workspace_premium_rounded, size: 17, color: kOroChiaro)),
                    if (m['ruolo'] == 'vice') const Padding(padding: EdgeInsets.only(left: 4), child: Icon(Icons.star_rounded, size: 17, color: kOroChiaro)),
                  ]),
                  Text(
                      [
                        if (m['ruolo'] != 'membro') m['ruolo'],
                        if ((m['grado'] ?? '').toString().isNotEmpty) m['grado'],
                        'liv. ${m['livello']}',
                        trN(m['parole'] as num, '{n} parola', '{n} parole'),
                        if (m['inattivo'] == true) tr('inattivo da 14+ giorni'),
                      ].join(' · '),
                      style: TextStyle(color: m['inattivo'] == true ? const Color(0xFFFF8A8A) : kSmorto, fontSize: 11.5)),
                ]),
              ),
              Text(Lingua.numero(((_sempre ? m['sempre'] : m['punti']) as num? ?? 0).toInt()),
                  style: TextStyle(color: m['io'] == true ? kCiano : kOroChiaro,
                      fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
            ]),
          ),
        ),
      if (_staff && (c['richieste'] as List? ?? const []).isNotEmpty) ...[
        _titolo(tr('Richieste di ingresso')),
        for (final r in c['richieste'] as List)
          Row(children: [
            Expanded(child: Text(tr('@{nick} · liv. {livello}', {'nick': r['nick'], 'livello': r['livello']}), style: const TextStyle(color: kTesto))),
            IconButton(tooltip: tr('Accetta'), onPressed: () => _fai('club-accetta', {'nick': r['nick']}), icon: const Icon(Icons.check_circle_outline, color: Color(0xFF7BE0A0))),
            IconButton(tooltip: tr('Rifiuta'), onPressed: () => _fai('club-rifiuta', {'nick': r['nick']}), icon: const Icon(Icons.cancel_outlined, color: Color(0xFFFF8A8A))),
          ]),
      ],
      if (_staff) ...[
        _titolo(tr('Reclutamento')),
        _riga(Icons.person_add_alt, tr('Invita un giocatore nel club (salta i requisiti)'), destra: tr('Invita'), onTap: () async {
          final n = await _chiediTesto(tr('Chi vuoi invitare?'), suggerimento: 'nickname', max: 16);
          if (n != null && n.isNotEmpty && await _fai('club-invita', {'nick': n}) != null && mounted) _avviso(context, tr('Invito mandato a @{n}', {'n': n}));
        }),
        Text(tr('Chi inviti, quando fa 5 partite nel club, ti fa guadagnare 50 monete.'), style: TextStyle(color: kSmorto, fontSize: 12)),
      ],
      const SizedBox(height: 18),
      Center(
        child: TextButton(
          onPressed: () async {
            final ok = await showDialog<bool>(
                context: context,
                builder: (c2) => AlertDialog(
                      backgroundColor: const Color(0xFF141832),
                      title: Text(tr('Uscire dal club?'), style: serif(20)),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(c2), child: Text(tr('Resto'), style: TextStyle(color: kSmorto))),
                        TextButton(onPressed: () => Navigator.pop(c2, true), child: Text(tr('Esci'), style: TextStyle(color: Color(0xFFFF8A8A)))),
                      ],
                    ));
            if (ok == true) await _fai('club-esci');
          },
          child: Text(tr('Esci dal club'), style: TextStyle(color: Color(0xFFFF8A8A))),
        ),
      ),
    ];
  }

  List<Widget> _sezioneInsieme(Map<String, dynamic> c) {
    final donaz = [for (final x in c['donazioni'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final mia = donaz.where((x) => x['io'] == true).firstOrNull;
    final giorni = Map<String, dynamic>.from(c['giorni'] as Map? ?? const {});
    final indov = [for (final x in c['indovinelli'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return [
      _titolo(tr('Donazioni di gettoni')),
      if (mia == null)
        _riga(Icons.volunteer_activism_outlined, tr('Bloccato? Chiedi gettoni indizio al club'), destra: tr('Chiedi'), bottino: Bottino.gettone, onTap: () => _fai('club-chiedi'))
      else
        Text(tr('Hai chiesto aiuto: ricevuti {ricevuti} gettoni su 3.', {'ricevuti': mia['ricevuti']}), style: const TextStyle(color: kSmorto)),
      for (final x in donaz.where((x) => x['io'] != true))
        _riga(Icons.redeem_outlined, tr('@{nick} chiede un gettone ({ricevuti}/3)', {'nick': x['nick'], 'ricevuti': x['ricevuti']}), bottino: Bottino.gettone, destra: (x['ricevuti'] as num) >= 3 ? 'completo' : tr('Dona 1'), onTap: (x['ricevuti'] as num) >= 3
            ? null
            : () async {
                if (g.progressi.gettoni <= 0) return _avviso(context, tr('Non hai gettoni da regalare.'));
                if (await _fai('club-dona', {'nick': x['nick']}) != null) {
                  g.progressi.gettoni--;
                  await g.progressi.salva();
                  if (mounted) _avviso(context, tr('Gettone regalato: +2 gettoni club e punti per il club'));
                }
              }),
      Text(tr('Hai {gettoni} gettoni indizio.', {'gettoni': g.progressi.gettoni}), style: const TextStyle(color: kSmorto, fontSize: 12)),
      _titolo(tr('Indovinelli tra membri'), destra: indov.isEmpty ? null : TextButton(onPressed: _nuovoIndovinello, child: Text(tr('Crea'), style: TextStyle(color: kOroChiaro)))),
      if (indov.isEmpty) StatoVuoto(arte: 'castello',
        frase: tr('Nessun indovinello: creane uno con una parola e 3 indizi.'),
        azione: tr('Crea'), onTap: _nuovoIndovinello),
      for (final x in indov.reversed)
        _riga(Icons.quiz_outlined, tr('Di @{autore}: {indizi}', {'autore': x['autore'], 'indizi': (x['indizi'] as List).join(' · ')}),
            destra: x['mio'] == true ? tr('tuo · {risolti} risolti', {'risolti': x['risolti']}) : x['risolto'] == true ? tr('risolto ✓') : (x['tentativi'] as num) >= 5 ? 'finiti' : tr('Prova'),
            onTap: x['mio'] == true || x['risolto'] == true || (x['tentativi'] as num) >= 5 ? null : () => _provaIndovinello(x)),
      _titolo(tr('Statistiche della settimana')),
      _Grafico(giorni: giorni),
      _titolo(tr('Diario del club')),
      for (final x in (c['diario'] as List? ?? const []).take(25))
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 88, child: Text(_giorno(x['t'].toString()), style: const TextStyle(color: kSmorto, fontSize: 11.5))),
            Expanded(child: Text(x['testo'].toString(), style: const TextStyle(color: kTesto, fontSize: 13.5))),
          ]),
        ),
    ];
  }

  String _giorno(String iso) {
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return '';
    final formati = MaterialLocalizations.of(context);
    final ora = formati.formatTimeOfDay(TimeOfDay.fromDateTime(d),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
    return '${formati.formatShortMonthDay(d)}\n$ora';
  }

  List<Widget> _sezioneNegozio(Map<String, dynamic> c) {
    final acquisti = c['acquisti'];
    final acq = acquisti is List ? acquisti.whereType<String>().toSet() : <String>{};
    final saldo = c['gettoni'];
    final disponibile = saldo is int && saldo >= 0 && acquisti is List;
    final oggetti = [
      ('titolo_club', tr('Titolo «Orgoglio di {nome}»', {'nome': c['nome']}), tr('Un titolo da mostrare sotto il tuo nome'), 30, Icons.badge_outlined),
      ('cornice_stemma', tr('Cornice con stemma'), tr('Lo stemma del club sul tuo avatar, nel profilo'), 60, Icons.account_circle_outlined),
      ('sigla_oro', tr('Sigla d\'oro'), tr('La sigla [{sigla}] diventa dorata', {'sigla': c['sigla']}), 40, Icons.text_fields),
      ('stemma_animato', tr('Stemma luminoso'), tr('Lo stemma del club brilla e pulsa'), 90, Icons.auto_awesome),
    ];
    return [
      _titolo(tr('Negozio del club'), destra: disponibile
          ? Text(tr('{gettoni} gettoni club', {'gettoni': saldo}), style: const TextStyle(color: kOro, fontWeight: FontWeight.w700))
          : TextButton.icon(onPressed: _occupato ? null : _carica,
              icon: const Icon(Icons.refresh), label: Text(tr('Riprova')))),
      if (!disponibile)
        Text(tr('Saldo del club non disponibile.'), style: const TextStyle(color: kSmorto)),
      Text(tr('I gettoni club si guadagnano giocando (1 a partita), con le missioni, le donazioni e gli indovinelli.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
      const SizedBox(height: 6),
      for (final (id, nome, testo, prezzo, icona) in oggetti)
        Pannello(
          margin: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Icon(icona, color: kOro, size: 28),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nome, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                Text(testo, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
              ]),
            ),
            if (acq.contains(id))
              id == 'titolo_club'
                  ? TextButton(
                      onPressed: () async {
                        g.progressi.titolo = tr('Orgoglio di {nome}', {'nome': c['nome']});
                        await g.progressi.salva();
                        if (mounted) _avviso(context, tr('Titolo in uso'));
                      },
                      child: Text(tr('Usa'), style: TextStyle(color: kOroChiaro)))
                  : const Icon(Icons.check, color: Color(0xFF7BE0A0))
            else
              TextButton(
                onPressed: disponibile && !_occupato && saldo >= prezzo
                    ? () => _fai('club-negozio', {'oggetto': id}) : null,
                child: Text('$prezzo', style: TextStyle(
                    color: disponibile && !_occupato && saldo >= prezzo ? kOroChiaro : kSmorto,
                    fontWeight: FontWeight.w700))),
          ]),
        ),
    ];
  }

  List<Widget> _sezioneGestione(Map<String, dynamic> c) {
    final req = Map<String, dynamic>.from(c['req'] as Map? ?? const {});
    final fus = c['fusione'] as Map?;
    return [
      _titolo(tr('Aspetto')),
      _riga(Icons.shield_outlined, tr('Stemma del club'), destra: tr('Modifica'), onTap: _editorStemma),
      _riga(Icons.text_fields, tr('Sigla [{sigla}]', {'sigla': c['sigla']}), destra: tr('Cambia'), onTap: () async {
        final s = await _chiediTesto(tr('Sigla (2-4 lettere)'), iniziale: c['sigla'].toString(), max: 4);
        if (s != null && s.isNotEmpty) await _fai('club-modifica', {'sigla': s});
      }),
      _riga(Icons.format_quote, tr('Motto'), destra: tr('Cambia'), onTap: () async {
        final s = await _chiediTesto(tr('Motto del club'), iniziale: c['motto'].toString());
        if (s != null) await _fai('club-modifica', {'motto': s});
      }),
      _riga(Icons.campaign_outlined, tr('Annuncio in cima alla pagina'), destra: tr('Scrivi'), onTap: () async {
        final s = await _chiediTesto(tr('Annuncio del capo'), iniziale: c['annuncio'].toString(), max: 200, righe: 3);
        if (s != null) await _fai('club-modifica', {'annuncio': s});
      }),
      _titolo(tr('Ingresso')),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: c['aperto'] != false,
        activeColor: kOro,
        title: Text(tr('Club aperto'), style: TextStyle(color: kTesto)),
        subtitle: Text(c['aperto'] != false ? tr('Chiunque rispetti i requisiti entra subito') : tr('Si entra su richiesta, approvata da capo o vice'), style: const TextStyle(color: kSmorto, fontSize: 12)),
        onChanged: (v) => _fai('club-modifica', {'aperto': v}),
      ),
      _riga(Icons.trending_up, tr('Livello minimo: {livello}', {'livello': req['livello'] ?? 0}), destra: tr('Cambia'), onTap: () async {
        final s = await _chiediTesto(tr('Livello minimo per entrare'), iniziale: '${req['livello'] ?? 0}', max: 2);
        if (s != null) await _fai('club-modifica', {'req': {...req, 'livello': int.tryParse(s) ?? 0}});
      }),
      _riga(Icons.sports_kabaddi_outlined, tr('Punti duello minimi: {duelli}', {'duelli': req['duelli'] ?? 0}), destra: tr('Cambia'), onTap: () async {
        final s = await _chiediTesto(tr('Punti duello minimi per entrare'), iniziale: '${req['duelli'] ?? 0}', max: 4);
        if (s != null) await _fai('club-modifica', {'req': {...req, 'duelli': int.tryParse(s) ?? 0}});
      }),
      _titolo(tr('Cassa del club'), destra: Text(trN(c['cassa'] as num, '{n} moneta', '{n} monete'), style: const TextStyle(color: kOro, fontWeight: FontWeight.w700))),
      Text(tr('Si riempie da sola: 1 moneta per ogni partita dei membri e 15 per ogni missione compiuta.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
      _riga(Icons.bolt, tr('Boost: punti doppi per 24 ore'), destra: '300', onTap: () => _fai('club-cassa', {'azione': 'boost'})),
      _riga(Icons.redeem_outlined, tr('Forziere: 10 monete a ogni membro'), bottino: Bottino.scrigno, destra: '${10 * (c['membri'] as List).length}', onTap: () => _fai('club-cassa', {'azione': 'forziere'})),
      _titolo(tr('Fusione')),
      if (fus != null && c['ruolo'] == 'capo') ...[
        Text(tr('Il club «{da}» propone di unirsi al vostro: i suoi membri entrerebbero qui.', {'da': fus['da']}), style: const TextStyle(color: kTesto)),
        Row(children: [
          TextButton(onPressed: () => _fai('club-fusione-rispondi', {'si': true}), child: Text(tr('Accetta'), style: TextStyle(color: Color(0xFF7BE0A0)))),
          TextButton(onPressed: () => _fai('club-fusione-rispondi', {'si': false}), child: Text(tr('Rifiuta'), style: TextStyle(color: Color(0xFFFF8A8A)))),
        ]),
      ],
      if (c['ruolo'] == 'capo')
        _riga(Icons.merge_type, tr('Proponi a un altro club di unirsi'), destra: tr('Proponi'), onTap: () async {
          final n = await _chiediTesto(tr('Nome del club da unire'), max: 24);
          if (n != null && n.isNotEmpty && await _fai('club-fusione', {'nome': n}) != null && mounted) _avviso(context, tr('Proposta mandata al capo di «{n}»', {'n': n}));
        })
      else
        Text(tr('Solo il capo può proporre o accettare una fusione.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
    ];
  }

  List<Widget> _sezioneClassifica(Map<String, dynamic>? c) {
    final lista = _risultati ?? [for (final x in _d?['classifica'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return [
      _titolo(tr('Cerca un club')),
      Row(children: [
        Expanded(
          child: TextField(
            controller: _cerca,
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: kTesto),
            decoration: InputDecoration(
                hintText: tr('Nome o sigla'), isDense: true, filled: true, fillColor: const Color(0xFF141832), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12))),
            onSubmitted: (_) => _cercaClub(),
          ),
        ),
        IconButton(tooltip: tr('Cerca'), onPressed: _cercaClub, icon: const Icon(Icons.search, color: kOro)),
      ]),
      Wrap(spacing: 6, children: [
        FilterChip(label: Text(tr('Aperti'), style: const TextStyle(fontFamily: 'AffinitySans')), selected: _filtri.contains('aperti'), onSelected: (v) => _filtro('aperti', v)),
        FilterChip(label: Text(tr('Con posti liberi'), style: const TextStyle(fontFamily: 'AffinitySans')), selected: _filtri.contains('posti'), onSelected: (v) => _filtro('posti', v)),
        FilterChip(label: Text(tr('Livello 5+'), style: const TextStyle(fontFamily: 'AffinitySans')), selected: _filtri.contains('livello'), onSelected: (v) => _filtro('livello', v)),
      ]),
      if (_inRicerca)
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Semantics(liveRegion: true, child: Text(tr('Caricamento…'), style: const TextStyle(color: kSmorto))),
          const SizedBox(height: 8),
          const ExcludeSemantics(child: Scheletro.inLinea(righe: 2)),
        ])
      else if (_erroreRicerca != null)
        ErroreCaricamento(_erroreRicerca!, riprova: _cercaClub)
      else
        _titolo(_risultati == null ? tr('Classifica dei club') : "${tr('Risultati')} (${lista.length})"),
      if (!_inRicerca && _erroreRicerca == null && _risultati != null && lista.isEmpty)
        OutlinedButton.icon(
          onPressed: () {
            FocusScope.of(context).unfocus();
            _cerca.clear();
            _filtri.clear();
            _cercaClub();
          },
          icon: const Icon(Icons.filter_alt_off_rounded, color: kOroChiaro),
          label: Text(tr('Classifica dei club'), textAlign: TextAlign.center),
        ),
      for (final (i, x) in lista.take(50).indexed)
        InkWell(
          onTap: c != null ? null : () => _fai('club-entra', {'nome': x['nome']}).then((j) {
            if (j?['richiesta'] == true && mounted) _avviso(context, tr('Richiesta mandata: aspetta che il capo ti accetti'));
          }),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(children: [
              SizedBox(width: 28, child: Text('${i + 1}', style: serif(15, color: kOroChiaro))),
              Stemma(dati: x['stemma'] as Map?, dimensione: 34),
              const SizedBox(width: 8),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${x['nome']} [${x['sigla'] ?? ''}]', style: TextStyle(color: x['nome'] == c?['nome'] ? kCiano : kTesto, fontWeight: FontWeight.w700)),
                  Text(tr('liv. {livello} · {clamp} · {membri}/30{testo}', {'livello': x['livello'] ?? 1, 'clamp': nomiLeghe[((x['lega'] as num?) ?? 0).toInt().clamp(0, 3)], 'membri': x['membri'], 'testo': x['aperto'] == false ? tr(' · su richiesta') : ''}),
                      style: const TextStyle(color: kSmorto, fontSize: 11.5)),
                ]),
              ),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .22),
                child: FittedBox(fit: BoxFit.scaleDown, child: Text('${x['punti']} pt',
                    style: const TextStyle(color: kOro, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
              ),
              if (c == null) const Icon(Icons.login, color: kOroChiaro, size: 18),
            ]),
          ),
        ),
    ];
  }

  final _filtri = <String>{};
  void _filtro(String f, bool v) {
    setState(() => v ? _filtri.add(f) : _filtri.remove(f));
    _cercaClub();
  }

  Future<void> _cercaClub() async {
    final sessione = g.account.token;
    final testo = _cerca.text.trim();
    final query = (
      sessione: sessione, testo: testo, aperti: _filtri.contains('aperti'),
      posti: _filtri.contains('posti'), livello: _filtri.contains('livello'),
    );
    if (_inRicerca && _ultimaQuery == query) return;
    _ultimaQuery = query;
    final richiesta = ++_ricerca;
    setState(() {
      _erroreRicerca = null;
      _inRicerca = testo.isNotEmpty || _filtri.isNotEmpty;
      _risultati = _inRicerca ? [] : null;
    });
    if (!_inRicerca) return;
    final (j, e) = await g.account.acc('club-cerca',
        {'testo': testo, 'aperti': query.aperti, 'posti': query.posti, if (query.livello) 'livello': 5});
    if (!mounted || richiesta != _ricerca || sessione != g.account.token) return;
    setState(() {
      _inRicerca = false;
      _erroreRicerca = e;
      _risultati = [for (final x in (j?['risultati'] as List? ?? const []).whereType<Map>()) Map<String, dynamic>.from(x)];
    });
  }

  // ---------------------------------------------------------------- senza club
  List<Widget> _senzaClub() {
    final inviti = [for (final x in _d?['inviti'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return [
      if (inviti.isNotEmpty) ...[
        _titolo(tr('Inviti')),
        for (final x in inviti)
          Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('«{club}» (da @{da})', {'club': x['club'], 'da': x['da']}), style: const TextStyle(color: kTesto)),
            Wrap(alignment: WrapAlignment.end, children: [
              TextButton(onPressed: () => _fai('club-entra', {'nome': x['club']}), child: Text(tr('Entra'), style: TextStyle(color: Color(0xFF7BE0A0)))),
              TextButton(onPressed: () => _fai('club-inviti-rifiuta', {'nome': x['club']}), child: Text(tr('Rifiuta'), style: const TextStyle(color: kSmorto))),
            ]),
          ]),
      ],
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Fonda il tuo club'), style: serif(24, color: kAvorio)),
          const SizedBox(height: 4),
          Text(
              tr('Fino a 30 giocatori: obiettivi di squadra, missioni, guerre, leghe e premi ogni settimana.{testo}', {'testo': _d?['primoIngresso'] == true ? tr(' Il primo club che fondi o in cui entri ti regala 50 monete.') : ''}),
              style: const TextStyle(color: kSmorto, height: 1.35)),
          const SizedBox(height: 10),
          TextField(
            controller: _nome,
            textInputAction: TextInputAction.next,
            maxLength: 24,
            style: const TextStyle(color: kTesto),
            decoration: InputDecoration(counterText: '', labelText: tr('Nome del club'), filled: true, fillColor: const Color(0xFF141832), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 10),
          TextField(
            controller: _sigla,
            textInputAction: TextInputAction.done,
            maxLength: 4,
            textCapitalization: TextCapitalization.characters,
            style: const TextStyle(color: kTesto),
            decoration: InputDecoration(counterText: '', labelText: tr('Sigla facoltativa (max 4)'), filled: true, fillColor: const Color(0xFF141832), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)))),
          const SizedBox(height: 8),
          PulsanteOro(tr('Fonda'), altezza: 46, dimensione: 15, onTap: () async {
            if (await _fai('club-crea', {'nome': _nome.text.trim(), 'sigla': _sigla.text.trim()}) != null) {
              _nome.clear();
              _sigla.clear();
            }
          }),
        ]),
      ),
      ..._sezioneClassifica(null),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    // i nomi restano in italiano perché decidono la sezione: si traducono solo quando si mostrano
    final sezioni = [
      ('Oggi', Icons.today_outlined),
      ('Membri', Icons.groups_outlined),
      ('Attività', Icons.diversity_3_outlined),
      ('Negozio', Icons.storefront_outlined),
      ('Classifica', Icons.leaderboard_outlined),
      if (_staff) ('Gestione', Icons.tune),
    ];
    final s = _sezione.clamp(0, sezioni.length - 1);
    return Scaffold(
      body: Cosmo(scena: 'cittadella', lettura: true,
        intensitaNebulosa: .43,
        accento: kCiano,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Club')),
            if (_occupato) const LinearProgressIndicator(minHeight: 2, color: kOro, backgroundColor: Colors.transparent),
            if (c != null)
              LinguetteCelesti(voci: [for (final (titolo, _) in sezioni) tr(titolo)], scelta: s, onScelta: (i) => setState(() => _sezione = i)),
            Expanded(
              child: widget.prova == null && !g.account.registrato
                  ? InvitoAccount(g, tr('Accedi per trovare un club, crearne uno o raggiungere i tuoi compagni.'), arte: 'castello')
                  : _d == null
                  ? (_errore != null ? ErrorePagina(_errore!, riprova: _carica) : const Scheletro())
                  : ApparizioneCosmica(
                      key: ValueKey((c != null, s)),
                      child: RefreshIndicator(
                        color: kOro,
                        backgroundColor: kInchiostro,
                        onRefresh: _carica,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(16, 8, 16, 30),
                          children: [
                            if (_errore != null) ErroreCaricamento(_errore!, riprova: _carica),
                            if (c == null)
                              ..._riquadri(_senzaClub())
                            else ...[
                              if (s == 0) _intestazioneClub(c),
                              ..._riquadri(switch (sezioni[s].$1) {
                                'Membri' => _sezioneMembri(c),
                                'Attività' => [..._sezioneAttivita(c), ..._sezioneInsieme(c)],
                                'Negozio' => _sezioneNegozio(c),
                                'Classifica' => _sezioneClassifica(c),
                                'Gestione' => _sezioneGestione(c),
                                _ => _sezioneClub(c),
                              }),
                            ],
                          ],
                        ),
                      ),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _TitoloClub extends StatelessWidget {
  final String titolo;
  final Widget? destra;
  const _TitoloClub(this.titolo, {this.destra});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 1, bottom: 7),
    child: Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
      Semantics(header: true, child: Text(titolo, style: serif(21, color: kAvorio))),
      if (destra != null) destra!,
    ]),
  );
}

/// Le parole trovate dal club questa settimana, come stelle collegate in una costellazione.
class _Costellazione extends StatelessWidget {
  final List<Map<String, dynamic>> stelle;
  const _Costellazione({required this.stelle});
  @override
  Widget build(BuildContext context) {
    if (stelle.isEmpty) {
      return Row(children: [
        const IconaAffinity(Icons.auto_awesome_rounded, colore: kCiano, lato: 32),
        const SizedBox(width: 10),
        Expanded(child: Text(tr('Ogni parola trovata dai membri questa settimana accende una stella qui.'),
          style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.4))),
      ]);
    }
    final parole = [for (final stella in stelle) stella['p'].toString()];
    final membri = {for (final stella in stelle) if ((stella['n'] ?? '').toString().isNotEmpty) stella['n'].toString().toLowerCase()};
    final recenti = parole.reversed.take(8).join(', ');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Padding(padding: const EdgeInsets.only(bottom: 8),
        child: Text(tr('{stelle} stelle accese{testo}', {'stelle': stelle.length, 'testo': membri.isEmpty ? "" : tr(" · {membri} contributori", {'membri': membri.length})}),
          style: const TextStyle(color: kOroChiaro))),
      Semantics(
        label: tr('Costellazione del club. Ultime parole trovate: {recenti}', {'recenti': recenti}),
        child: Container(
          height: 200,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            image: DecorationImage(image: AssetImage(kImgArte('cittadella')), fit: BoxFit.cover,
              colorFilter: const ColorFilter.mode(Color(0xBF15132D), BlendMode.srcATop)),
            border: Border.all(color: kViola.withValues(alpha: .7)),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: LayoutBuilder(builder: (context, box) {
              final size = Size(box.maxWidth, box.maxHeight);
              final punti = _PittoreCostellazione.posizioni(parole, size);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapUp: (gesto) {
                  var distanza = 24.0;
                  int? scelto;
                  for (var i = 0; i < punti.length; i++) {
                    final d = (punti[i] - gesto.localPosition).distance;
                    if (d <= distanza) { distanza = d; scelto = i; }
                  }
                  if (scelto != null) _dettaglio(context, stelle[scelto]);
                },
                child: CustomPaint(size: size, painter: _PittoreCostellazione(parole)),
              );
            }),
          ),
        ),
      ),
      TextButton.icon(
        icon: const Icon(Icons.list_alt),
        label: Text(tr('Contributi dei membri')),
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          useSafeArea: true,
          isScrollControlled: true,
          builder: (context) => FractionallySizedBox(
            heightFactor: .72,
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(tr('Contributi dei membri'), style: serif(21)),
                for (final stella in stelle.reversed)
                  ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.star),
                    title: Text(stella['p'].toString()),
                    subtitle: stella['n'] == null ? null : Text('@${stella['n']}'),
                    onTap: () => _dettaglio(context, stella),
                  ),
              ],
            ),
          ),
        ),
      ),
    ]);
  }

  void _dettaglio(BuildContext context, Map<String, dynamic> stella) {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(stella['p'].toString(), style: serif(22)),
        content: Text(stella['n'] == null ? tr('Autore non disponibile.') : tr('Stella accesa da @{n}', {'n': stella['n']})),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Chiudi')))],
      ),
    );
  }
}

class _PittoreCostellazione extends CustomPainter {
  final List<String> parole;
  _PittoreCostellazione(this.parole);
  static List<Offset> posizioni(List<String> parole, Size size) {
    final punti = <Offset>[];
    for (final (indice, parola) in parole.indexed) {
      var h = indice + 1;
      for (final ch in parola.codeUnits) {
        h = (h * 131 + ch) & 0x7fffffff;
      }
      punti.add(Offset(14 + (h % 1000) / 1000 * (size.width - 28), 14 + ((h ~/ 1000) % 1000) / 1000 * (size.height - 28)));
    }
    return punti;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final punti = posizioni(parole, size);
    final linea = Paint()
      ..color = const Color(0xA671E1F4)
      ..strokeWidth = 1.2;
    for (var i = 1; i < punti.length; i++) {
      if ((punti[i] - punti[i - 1]).distance < size.width * .45) canvas.drawLine(punti[i - 1], punti[i], linea);
    }
    if (punti.isNotEmpty) {
      final ultima = punti.last;
      canvas.drawCircle(ultima, 8, Paint()..style = PaintingStyle.stroke
        ..strokeWidth = .8..color = kOro.withValues(alpha: .75));
      canvas.drawLine(ultima - const Offset(0, 10), ultima + const Offset(0, 10),
        Paint()..color = kOroChiaro..strokeWidth = .9);
      canvas.drawLine(ultima - const Offset(6, 0), ultima + const Offset(6, 0),
        Paint()..color = kOroChiaro..strokeWidth = .9);
    }
    final testo = TextPainter(textDirection: TextDirection.ltr, maxLines: 1, ellipsis: '…');
    final etichette = <Rect>[];
    for (var i = punti.length - 1; i >= 0; i--) {
      final recente = i >= punti.length - 8;
      canvas.drawCircle(
        punti[i],
        recente ? 7 : 4,
        Paint()..color = recente ? const Color(0x88E9C88D) : const Color(0x3371E1F4)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
      );
      canvas.drawCircle(punti[i], recente ? 2.6 : 1.8, Paint()..color = recente ? const Color(0xFFF3DFA6) : Colors.white70);
      if (recente) {
        testo.text = TextSpan(text: parole[i], style: const TextStyle(
          color: kTesto, fontSize: 12, fontWeight: FontWeight.w700,
          shadows: [Shadow(color: kInchiostro, blurRadius: 5)],
        ));
        testo.layout(maxWidth: math.min(100.0, size.width * .42));
        final posizione = Offset(
          (punti[i].dx + 5).clamp(0, math.max(0, size.width - testo.width - 4)).toDouble(),
          (punti[i].dy - testo.height - 2).clamp(0, math.max(0, size.height - testo.height)).toDouble(),
        );
        final area = posizione & testo.size;
        if (etichette.any(area.inflate(2).overlaps)) continue;
        etichette.add(area);
        canvas.drawRRect(RRect.fromRectAndRadius(area.inflate(2), const Radius.circular(4)),
          Paint()..color = const Color(0xBC101329));
        testo.paint(canvas, posizione);
      }
    }
    testo.dispose();
  }

  @override
  bool shouldRepaint(covariant _PittoreCostellazione o) => !listEquals(o.parole, parole);
}

/// Statistiche: i punti del club giorno per giorno della settimana.
class _Grafico extends StatelessWidget {
  final Map<String, dynamic> giorni;
  const _Grafico({required this.giorni});
  @override
  Widget build(BuildContext context) {
    final oggi = DateTime.now();
    final lunedi = DateTime(oggi.year, oggi.month, oggi.day).subtract(Duration(days: oggi.weekday - 1));
    const nomi = ['L', 'M', 'M', 'G', 'V', 'S', 'D'];
    final valori = [for (var i = 0; i < 7; i++) (giorni[Progressi.giorno(lunedi.add(Duration(days: i)))] as num? ?? 0).toInt()];
    final massimo = math.max(1, valori.reduce(math.max));
    return SizedBox(
      height: 120,
      child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
              Text(valori[i] > 0 ? '${valori[i]}' : '', style: const TextStyle(color: kSmorto, fontSize: Scala.minima)),
              const SizedBox(height: 2),
              Container(
                height: 80 * valori[i] / massimo + 2,
                margin: const EdgeInsets.symmetric(horizontal: 6),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(5), color: i == oggi.weekday - 1 ? kOro : const Color(0xFF6E5DB0)),
              ),
              const SizedBox(height: 4),
              Text(nomi[i], style: const TextStyle(color: kSmorto, fontSize: 11)),
            ]),
          ),
      ]),
    );
  }
}

class _SettimanaClub extends StatelessWidget {
  final Map figura;
  const _SettimanaClub(this.figura);
  @override
  Widget build(BuildContext context) {
    final giorni=figura['giorni'] as Map? ?? {};
    final obiettivo=(figura['obiettivo'] as num?)?.toInt() ?? 5;
    final membri={for(final lista in giorni.values.whereType<List>()) ...lista.map((n)=>'@$n')};
    final nome = figura['nome'].toString();
    return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
      Text(tr('{nome} · settimana {settimana}', {'nome': nomeFiguraClub(nome), 'settimana': figura['settimana']}),style:serif(20)),
      if (AspettoRemoto.funzione('osservatorio_club') && figuraClubNota(nome) && obiettivo == 5)
        FiguraClub(nome: nome, giorni: giorni.length)
      else
        FiguraAtlante(identita:nome,accese:List.generate(obiettivo,(i)=>i<giorni.length)),
      Text(giorni.length>=obiettivo?tr('Figura completata'):tr('{giorni} di {obiettivo} giorni. Risolvete l’enigma del club in cinque giorni diversi.', {'giorni': giorni.length, 'obiettivo': obiettivo})),
      if(membri.isNotEmpty) Text(membri.join(' · '),style:const TextStyle(color:kOroChiaro)),
    ]);
  }
}

class _TondoMembro extends StatelessWidget {
  final Map membro;
  const _TondoMembro(this.membro);
  @override
  Widget build(BuildContext context) => AvatarCornice(
      cornice: (membro['cornice'] ?? '').toString(),
      ritratto: (membro['ritratto'] ?? '').toString().isEmpty ? 'avatar' : membro['ritratto'].toString(), dimensione: 34, vivo: false);
}
