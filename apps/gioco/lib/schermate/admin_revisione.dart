part of 'admin.dart';

// ---------------------------------------------------------------- revisione rapida degli enigmi (dicembre 2026)
// Semaforo su ogni enigma, le 6 lingue affiancate, correzione di un indizio con versioni pronte
// e la revisione «una carta alla volta» con il pollice. Il semaforo lo calcola il server (eco/semaforo.js).

const _kVerde = Color(0xFF66E9AE), _kGiallo = Color(0xFFFFC46B), _kRosso = Color(0xFFFF5C7A);
const _bandiere = {'it': '🇮🇹', 'en': '🇬🇧', 'es': '🇪🇸', 'pt': '🇧🇷', 'fr': '🇫🇷', 'de': '🇩🇪'};

/// La lingua in cui sono scritti parola e indizi in cima alla scheda: l'italiano, salvo gli enigmi che non ce l'hanno.
String _linguaBase(Map<String, dynamic> e) => _bandiere.containsKey(e['lingua']) ? e['lingua'] as String : 'it';

/// Le lingue in cui l'enigma ha soluzione e indizi (stessa regola del server, eco/lingue_enigma.js).
List<String> lingueEnigma(Map<String, dynamic> e) {
  final lingue = e['lingue'] is Map ? e['lingue'] as Map : const {};
  bool pieno(Object? x) => x is Map && (x['accettate'] as List? ?? const []).isNotEmpty && (x['indizi'] as List? ?? const []).length >= 3;
  return [for (final l in _bandiere.keys) if (l == _linguaBase(e) || pieno(lingue[l])) l];
}

Map<String, dynamic>? _semaforoDi(Map<String, dynamic> e) => e['semaforo'] is Map ? Map<String, dynamic>.from(e['semaforo'] as Map) : null;

String _colore(Map<String, dynamic> e) => (_semaforoDi(e)?['colore'] ?? '').toString();

/// Verde e approvabile in blocco: mai le proposte dei giocatori, solo gli enigmi di Surrexi ancora da decidere.
bool _verdeApprovabile(Map<String, dynamic> e) =>
    _colore(e) == 'verde' && (e['stato'] ?? 'nuovo') == 'nuovo' && e['origine'] != 'giocatore' && e['proposta'] != true && e['id'].toString().startsWith('aehtra-');

/// I motivi del semaforo in una riga, da mettere già scritti quando si rimanda l'enigma a Surrexi.
String _motiviSemaforo(Map<String, dynamic> e) {
  final motivi = [for (final m in _semaforoDi(e)?['motivi'] as List? ?? const []) m.toString()];
  return motivi.isEmpty ? '' : 'Semaforo: ${motivi.join('; ')}.';
}

/// I problemi trovati dal semaforo in un solo indizio (lingua di base), per la segnalazione di quell'indizio.
String _motiviSemaforoIndizio(Map<String, dynamic> e, int indice) {
  final p = (((_semaforoDi(e)?['perIndizio'] as Map?)?[_linguaBase(e)] as Map?)?['$indice']) as List?;
  return p == null || p.isEmpty ? '' : p.join('; ');
}

Color _tinta(String colore) => switch (colore) { 'verde' => _kVerde, 'giallo' => _kGiallo, 'rosso' => _kRosso, _ => kSmorto };

/// Pallino del semaforo (anche sulle carte coperte della revisione alla cieca: non svela la parola).
class _Pallino extends StatelessWidget {
  final String colore;
  final double lato;
  const _Pallino(this.colore, {this.lato = 12});
  @override
  Widget build(BuildContext context) => Container(
        width: lato,
        height: lato,
        decoration: BoxDecoration(shape: BoxShape.circle, color: _tinta(colore),
            boxShadow: [BoxShadow(color: _tinta(colore).withValues(alpha: .55), blurRadius: 6)]),
      );
}

/// Il semaforo con i motivi scritti, in cima alla carta.
class _SemaforoEnigma extends StatelessWidget {
  final Map<String, dynamic> e;
  const _SemaforoEnigma({required this.e});
  @override
  Widget build(BuildContext context) {
    final s = _semaforoDi(e);
    if (s == null) return const SizedBox.shrink();
    final colore = s['colore'].toString();
    final motivi = [for (final m in s['motivi'] as List? ?? const []) m.toString()];
    final titolo = switch (colore) {
      'verde' => 'Verde: ha superato tutti i controlli automatici',
      'giallo' => motivi.length == 1 ? 'Giallo: un dubbio da guardare' : 'Giallo: ${motivi.length} dubbi da guardare',
      _ => motivi.length == 1 ? 'Rosso: un errore' : 'Rosso: ${motivi.length} errori',
    };
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: _tinta(colore).withValues(alpha: .10),
        border: Border.all(color: _tinta(colore).withValues(alpha: .55)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _Pallino(colore),
          const SizedBox(width: 8),
          Expanded(child: Semantics(header: true, child: Text(titolo, style: TextStyle(color: _tinta(colore), fontWeight: FontWeight.w800, fontSize: 13.5)))),
        ]),
        for (final m in motivi)
          Padding(
            padding: const EdgeInsets.only(left: 20, top: 3),
            child: Text('• $m', style: const TextStyle(color: kTesto, fontSize: 12.5, height: 1.3)),
          ),
        if (colore == 'verde')
          const Padding(
            padding: EdgeInsets.only(left: 20, top: 3),
            child: Text('Fatti veri, genere e scala dal vago al preciso li controlli tu.', style: TextStyle(color: kSmorto, fontSize: 12)),
          ),
      ]),
    );
  }
}

/// Le 6 lingue affiancate, indizio per indizio: si vede subito se una traduzione svela la risposta.
class _LingueAffiancate extends StatefulWidget {
  final Map<String, dynamic> e;
  const _LingueAffiancate({required this.e});
  @override
  State<_LingueAffiancate> createState() => _LingueAffiancateState();
}

class _LingueAffiancateState extends State<_LingueAffiancate> {
  bool _aperto = false;

  @override
  Widget build(BuildContext context) {
    final lingue = widget.e['lingue'] is Map ? Map<String, dynamic>.from(widget.e['lingue'] as Map) : const <String, dynamic>{};
    final presenti = [for (final l in _bandiere.keys) if (lingue[l] is Map) l];
    if (presenti.length < 2) {
      final l = _linguaBase(widget.e);
      return Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('${_bandiere[l]} Solo ${Enigma.nomiLingue[l]}: le altre lingue non ci sono.', style: const TextStyle(color: kSmorto, fontSize: 12)),
      );
    }
    final problemi = (_semaforoDi(widget.e)?['perIndizio'] as Map?) ?? const {};
    List<String> indiziDi(String l) => [for (final x in (lingue[l] as Map)['indizi'] as List? ?? const []) x.toString()];
    final quanti = presenti.map((l) => indiziDi(l).length).fold<int>(0, (a, b) => b > a ? b : a);
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(
          onPressed: () => setState(() => _aperto = !_aperto),
          icon: Icon(_aperto ? Icons.expand_less_rounded : Icons.translate_rounded, color: kCiano, size: 18),
          label: Text(_aperto ? 'Nascondi le lingue' : 'Vedi le ${presenti.length} lingue affiancate',
              style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
          style: OutlinedButton.styleFrom(side: const BorderSide(color: Color(0xFF3A6E86)), padding: const EdgeInsets.symmetric(vertical: 8)),
        ),
        if (_aperto) ...[
          const SizedBox(height: 6),
          Wrap(spacing: 10, runSpacing: 2, children: [
            for (final l in presenti)
              Text('${_bandiere[l]} ${[for (final x in (lingue[l] as Map)['accettate'] as List? ?? const []) x].take(2).join(', ')}',
                  style: const TextStyle(color: kOroChiaro, fontSize: 12.5, fontWeight: FontWeight.w700)),
          ]),
          for (var i = 0; i < quanti; i++)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0x33110E26)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Indizio ${i + 1}', style: serif(14, color: kOro, spacing: 0)),
                for (final l in presenti)
                  Builder(builder: (_) {
                    final testi = indiziDi(l);
                    final p = ((problemi[l] as Map?)?['$i'] ?? (problemi[l] as Map?)?[i]) as List?;
                    final grave = p != null && p.isNotEmpty;
                    return Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        SizedBox(width: 26, child: Text(_bandiere[l]!, style: const TextStyle(fontSize: 14))),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(i < testi.length ? testi[i] : '— manca —',
                                style: TextStyle(color: grave ? _kGiallo : kTesto, fontSize: 13, height: 1.3, fontWeight: l == _linguaBase(widget.e) ? FontWeight.w700 : FontWeight.w400)),
                            if (grave) Text('⚠ ${p.join(' · ')}', style: const TextStyle(color: _kGiallo, fontSize: 11.5)),
                          ]),
                        ),
                      ]),
                    );
                  }),
              ]),
            ),
        ],
      ]),
    );
  }
}

/// Correzione con un tocco: 2-3 versioni pronte dell'indizio (scritte sul server e già controllate).
/// Ritorna l'enigma aggiornato, 'surrexi' se si preferisce mandarlo a Surrexi, null se si chiude.
Future<Object?> _correggiIndizio(BuildContext context, Gioco gioco, Map<String, dynamic> e, int indice) {
  final indizi = [for (final x in e['indizi'] as List? ?? const []) x.toString()];
  return showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (c) => _FoglioCorrezione(gioco: gioco, e: e, indice: indice, testo: indice < indizi.length ? indizi[indice] : ''),
  );
}

class _FoglioCorrezione extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> e;
  final int indice;
  final String testo;
  const _FoglioCorrezione({required this.gioco, required this.e, required this.indice, required this.testo});
  @override
  State<_FoglioCorrezione> createState() => _FoglioCorrezioneState();
}

class _FoglioCorrezioneState extends State<_FoglioCorrezione> {
  List<String>? _versioni;
  String? _errore;
  bool _salva = false;

  @override
  void initState() {
    super.initState();
    _chiedi();
  }

  Future<void> _chiedi() async {
    setState(() {
      _versioni = null;
      _errore = null;
    });
    final motivi = ((_semaforoDi(widget.e)?['perIndizio'] as Map?)?[_linguaBase(widget.e)] as Map?)?['${widget.indice}'];
    final (j, err) = await widget.gioco.account.gestione('indizio-alternative', {
      'id': widget.e['id'],
      'indice': widget.indice,
      if (motivi is List && motivi.isNotEmpty) 'motivo': motivi.join('; '),
    });
    if (!mounted) return;
    setState(() {
      _errore = err;
      _versioni = [for (final x in j?['alternative'] as List? ?? const []) x.toString()];
      if (err == null && _versioni!.isEmpty) _errore = 'Nessuna versione ha passato i controlli. Chiedine altre o manda a Surrexi.';
    });
  }

  Future<void> _scegli(String testo) async {
    setState(() => _salva = true);
    final (j, err) = await widget.gioco.account.gestione('indizio-sostituisci', {'id': widget.e['id'], 'indice': widget.indice, 'testo': testo});
    if (!mounted) return;
    if (err != null || j?['enigma'] is! Map) {
      setState(() {
        _salva = false;
        _errore = err ?? 'Non salvato: riprova.';
      });
      return;
    }
    HapticFeedback.lightImpact();
    Navigator.pop(context, Map<String, dynamic>.from(j!['enigma'] as Map));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(10, 10, 10, 10 + MediaQuery.of(context).viewInsets.bottom),
        child: Pannello(
          raggio: 22,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text('Correggi l\'indizio ${widget.indice + 1}', style: serif(21)),
            const SizedBox(height: 6),
            Text('«${widget.testo}»',
                style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 14, fontStyle: FontStyle.italic, decoration: TextDecoration.lineThrough, height: 1.35)),
            const SizedBox(height: 12),
            const Text('Tocca la versione che preferisci: prende subito il posto di quella vecchia.', style: TextStyle(color: kSmorto, fontSize: 13)),
            const SizedBox(height: 8),
            if (_versioni == null)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 22),
                child: Center(child: AttesaCeleste(lato: 36, colore: kOro)),
              )
            else
              for (final v in _versioni!)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: const Color(0xFF1E2A3A),
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: _salva ? null : () => _scegli(v),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Row(children: [
                          const Icon(Icons.check_circle_outline_rounded, color: _kVerde, size: 20),
                          const SizedBox(width: 10),
                          Expanded(child: Text(v, style: const TextStyle(color: kTesto, fontSize: 15, height: 1.3))),
                        ]),
                      ),
                    ),
                  ),
                ),
            if (_errore != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(_errore!, style: const TextStyle(color: _kGiallo, fontSize: 13)),
              ),
            Row(children: [
              Expanded(
                child: TextButton.icon(
                  onPressed: _versioni == null || _salva ? null : _chiedi,
                  icon: const Icon(Icons.refresh_rounded, color: kCiano),
                  label: const Text('Altre versioni', style: TextStyle(color: kCiano)),
                ),
              ),
              Expanded(
                child: TextButton.icon(
                  onPressed: _salva ? null : () => Navigator.pop(context, 'surrexi'),
                  icon: const Icon(Icons.flag_outlined, color: _kGiallo),
                  label: const Text('Manda a Surrexi', style: TextStyle(color: _kGiallo)),
                ),
              ),
            ]),
          ]),
        ),
      );
}

/// Un'azione già fatta sullo schermo ma non ancora mandata al server: per qualche secondo si può annullare.
class _Sospeso {
  final Map<String, dynamic> e;
  final Future<String?> Function() invia;
  /// Stato dell'enigma prima della decisione: «Annulla» lo rimette.
  final String? prima;
  late final Timer timer;
  _Sospeso(this.e, this.invia, [this.prima]);
}

/// Revisione «una carta alla volta»: scorri a destra per approvare, a sinistra per rimandare a Surrexi.
class _UnaAllaVolta extends StatefulWidget {
  final List<Map<String, dynamic>> enigmi;
  final Map<String, String> nomiEsp;
  final Future<bool> Function(Map<String, dynamic> e) approva, rimanda, elimina;
  final bool Function() annulla;
  final Future<void> Function(Map<String, dynamic> e, int indice) correggi;
  const _UnaAllaVolta({required this.enigmi, required this.nomiEsp, required this.approva, required this.rimanda, required this.elimina, required this.annulla, required this.correggi});
  @override
  State<_UnaAllaVolta> createState() => _UnaAllaVoltaState();
}

class _UnaAllaVoltaState extends State<_UnaAllaVolta> {
  late final List<Map<String, dynamic>> _coda = [...widget.enigmi];
  final List<(Map<String, dynamic>, String)> _fatti = [];
  int _approvati = 0, _rimandati = 0;

  Future<void> _azione(String cosa) async {
    if (_coda.isEmpty) return;
    final e = _coda.first;
    final ok = switch (cosa) {
      'ok' => await widget.approva(e),
      'elimina' => await widget.elimina(e),
      _ => await widget.rimanda(e),
    };
    if (!ok || !mounted) {
      setState(() {}); // la carta torna al suo posto
      return;
    }
    HapticFeedback.mediumImpact();
    setState(() {
      _coda.remove(e);
      _fatti.add((e, cosa));
      if (cosa == 'ok') {
        _approvati++;
      } else {
        _rimandati++;
      }
    });
  }

  void _annulla() {
    if (_fatti.isEmpty) return;
    if (!widget.annulla()) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Troppo tardi: quella decisione è già salvata.')));
      return;
    }
    HapticFeedback.selectionClick();
    final (e, cosa) = _fatti.removeLast();
    setState(() {
      _coda.insert(0, e);
      if (cosa == 'ok') {
        _approvati--;
      } else {
        _rimandati--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final e = _coda.isEmpty ? null : _coda.first;
    final totale = widget.enigmi.length, fatti = totale - _coda.length;
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('osservatorio'),
        backgroundColor: kInchiostro,
        foregroundColor: kOroChiaro,
        title: Text(e == null ? 'Finito' : 'Enigma ${fatti + 1} di $totale', style: serif(19)),
        actions: [
          if (e != null) Padding(padding: const EdgeInsets.only(right: 16), child: Center(child: _Pallino(_colore(e), lato: 14))),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          LinearProgressIndicator(value: totale == 0 ? 1 : fatti / totale, color: kOro, backgroundColor: const Color(0xFF141832)),
          Expanded(
            child: e == null
                ? _Messaggio(
                    icona: Icons.task_alt,
                    testo: 'Hai finito la coda.\n$_approvati approvati · $_rimandati rimandati o eliminati.',
                    onRiprova: () => Navigator.pop(context))
                : Dismissible(
                    key: ValueKey('una-${e['id']}-${_fatti.length}'),
                    background: const _Sfondo(destra: false),
                    secondaryBackground: const _SfondoRimanda(),
                    confirmDismiss: (d) async {
                      await _azione(d == DismissDirection.startToEnd ? 'ok' : 'rifai');
                      return false; // la carta la toglie _azione, così «Annulla» la rimette
                    },
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                      child: _CartaEnigma(
                        e: e,
                        onTieni: () => _azione('ok'),
                        onScarta: () => _azione('rifai'),
                        onElimina: () => _azione('elimina'),
                        onSegnala: (k) async {
                          await widget.correggi(e, k);
                          if (mounted) setState(() {});
                        },
                        nomeEspansione: widget.nomiEsp[e['perEspansione']],
                      ),
                    ),
                  ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
            child: Row(children: [
              Expanded(
                child: _Bottone(testo: 'Rimanda', icona: Icons.arrow_back_rounded, colore: _kGiallo, attivo: e != null, onTap: () => _azione('rifai')),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Bottone(testo: 'Annulla', icona: Icons.undo_rounded, colore: kCiano, attivo: _fatti.isNotEmpty, onTap: _annulla),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _Bottone(testo: 'Approva', icona: Icons.arrow_forward_rounded, colore: _kVerde, attivo: e != null, onTap: () => _azione('ok')),
              ),
            ]),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 6),
            child: Text('Scorri a destra per approvare, a sinistra per rimandare a Surrexi.', style: TextStyle(color: kSmorto, fontSize: 12)),
          ),
        ]),
      ),
    );
  }
}

class _SfondoRimanda extends StatelessWidget {
  const _SfondoRimanda();
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.all(14),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), color: const Color(0x665A4A1F)),
        child: const Row(mainAxisSize: MainAxisSize.min, children: [
          Text('Rimanda', style: TextStyle(color: _kGiallo, fontSize: 16, fontWeight: FontWeight.w700)),
          SizedBox(width: 8),
          Icon(Icons.autorenew_rounded, color: _kGiallo, size: 30),
        ]),
      );
}
