// «Crea con ricerca» nel pannello admin (14/12/2026, thread «Far navigare Mira in autonomia»).
// L'admin scrive una parola: il telefono cerca e apre le pagine con la sua connessione, a ogni giro
// Mira sceglie cosa leggere (rotta /api/gestione/ricerca-enigma-passo), poi scrive l'enigma solo
// con fatti trovati nelle fonti e lo rende nelle 6 lingue (ricerca-enigma-crea). Finisce in «Da approvare».
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/naviga_web.dart';
import '../tema.dart';

/// Tasto «Crea con ricerca»; sparisce se l'interruttore del pannello è spento.
class TastoCreaConRicerca extends StatefulWidget {
  final Gioco gioco;
  /// Chiamato quando un enigma è entrato in «Da approvare», per ricaricare l'elenco.
  final VoidCallback onFatto;
  /// Nelle prove si sostituisce il navigatore (rete finta).
  final NavigatoreWeb? navigatore;
  const TastoCreaConRicerca({super.key, required this.gioco, required this.onFatto, this.navigatore});
  @override
  State<TastoCreaConRicerca> createState() => _TastoCreaConRicercaState();
}

class _TastoCreaConRicercaState extends State<TastoCreaConRicerca> {
  bool _attivo = true;

  @override
  void initState() {
    super.initState();
    widget.gioco.account.gestione('ricerca-enigmi-attiva').then((r) {
      if (mounted && r.$1 != null) setState(() => _attivo = r.$1!['attivo'] != false);
    });
  }

  Future<void> _avvia() async {
    final modulo = GlobalKey<FormState>();
    String p = '', cat = '';
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFF141832),
        title: const Text('Crea con ricerca', style: TextStyle(color: kTesto)),
        content: Form(key: modulo, child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          TextFormField(key: const Key('ricerca-parola'),
              validator: (v) => (v ?? '').trim().length < 2 ? 'Scrivi almeno due caratteri.' : null,
              onSaved: (v) => p = v!.trim(), autofocus: true, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Parola dell\'enigma (in italiano)')),
          TextFormField(onSaved: (v) => cat = (v ?? '').trim(), style: const TextStyle(color: kTesto), decoration: const InputDecoration(labelText: 'Categoria (facoltativa)')),
          const SizedBox(height: 10),
          const Text('Il telefono cerca sul web con la tua connessione, Mira sceglie da sola cosa leggere e scrive gli indizi solo con '
              'fatti trovati nelle fonti, nelle 6 lingue. Finisce in «Da approvare» con le fonti.',
              style: TextStyle(color: kSmorto, fontSize: 12)),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
          TextButton(onPressed: () {
            if (modulo.currentState!.validate()) {
              modulo.currentState!.save();
              Navigator.pop(c, true);
            }
          }, child: const Text('Cerca e crea', style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (ok != true || p.length < 2 || !mounted) return;
    final salvato = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _LavoroRicerca(gioco: widget.gioco, parola: p, categoria: cat, navigatore: widget.navigatore ?? NavigatoreWeb()),
    );
    if (mounted && salvato == true) widget.onFatto();
  }

  @override
  Widget build(BuildContext context) {
    if (!_attivo) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        onPressed: _avvia,
        avatar: const Icon(Icons.travel_explore_rounded, size: 18, color: kOroChiaro),
        label: const Text('Crea con ricerca'),
        labelStyle: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
        backgroundColor: const Color(0xFF141832),
        side: const BorderSide(color: Color(0xFF8A7049)),
      ),
    );
  }
}

/// Finestra che mostra cosa fa Mira passo per passo e alla fine l'enigma con le sue fonti.
class _LavoroRicerca extends StatefulWidget {
  final Gioco gioco;
  final String parola, categoria;
  final NavigatoreWeb navigatore;
  const _LavoroRicerca({required this.gioco, required this.parola, required this.categoria, required this.navigatore});
  @override
  State<_LavoroRicerca> createState() => _LavoroRicercaState();
}

class _LavoroRicercaState extends State<_LavoroRicerca> {
  final _passi = <String>[];
  bool _inScrittura = false, _fermato = false, _finito = false, _salvato = false;
  String? _errore;
  Map<String, dynamic>? _enigma;

  @override
  void initState() {
    super.initState();
    _lavora();
  }

  void _passo(String t) {
    if (mounted) setState(() => _passi.add(t));
  }

  Future<void> _lavora() async {
    final g = widget.gioco.account;
    final esito = await EsploraWeb(widget.navigatore, (diario, giri) async {
      final (j, e) = await g.gestione('ricerca-enigma-passo',
          {'parola': widget.parola, if (widget.categoria.isNotEmpty) 'categoria': widget.categoria, 'diario': diario, 'giriRimasti': giri},
          const Duration(seconds: 30));
      if (j == null) throw e ?? 'passo non riuscito';
      return j;
    }, maxGiri: 6, maxPagine: 6, tempo: const Duration(seconds: 90))
        .esplora('${widget.parola} ${widget.categoria}'.trim(), stato: _passo, fermata: () => _fermato || !mounted);
    if (!mounted) return;
    final lette = esito.pagine.where((p) => p.aperta).toList();
    if (_fermato) return _fine(errore: 'Fermato.');
    if (lette.isEmpty) return _fine(errore: 'Nessuna pagina letta: il telefono non ha trovato risultati o non riesce ad aprirli. Controlla la connessione e riprova.');
    _inScrittura = true;
    _passo('Mira scrive l\'enigma dalle ${lette.length} fonti e lo rende nelle 6 lingue…');
    final (j, e) = await g.gestione('ricerca-enigma-crea', {
      'parola': widget.parola,
      if (widget.categoria.isNotEmpty) 'categoria': widget.categoria,
      'pagine': [for (final p in lette) p.toJson()],
    }, const Duration(seconds: 240));
    if (!mounted) return;
    if (j == null) return _fine(errore: e ?? 'Mira non ha risposto.');
    _enigma = (j['enigma'] as Map?)?.cast<String, dynamic>();
    final scartato = (j['scartato'] as Map?)?['motivo'];
    _fine(salvato: j['salvato'] == true, errore: j['salvato'] == true ? null : 'Non salvato: ${scartato ?? 'il server non l\'ha accettato'}.');
  }

  void _fine({bool salvato = false, String? errore}) => setState(() {
        _finito = true;
        _salvato = salvato;
        _errore = errore;
      });

  @override
  Widget build(BuildContext context) {
    final e = _enigma;
    final indizi = [for (final x in (e?['indizi'] as List? ?? const [])) '$x'];
    final fonti = [for (final x in (e?['fonti'] as List? ?? const [])) (x as Map).cast<String, dynamic>()];
    final perIndizio = RegExp(r'(\d)→\[(\d+)\]').allMatches('${e?['motivo'] ?? ''}').map((m) => m[2]).toList();
    return AlertDialog(
      backgroundColor: const Color(0xFF141832),
      title: Text(_finito ? (_salvato ? '«${widget.parola}» è in Da approvare' : 'Enigma non creato') : 'Mira cerca: «${widget.parola}»',
          style: const TextStyle(color: kTesto)),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(shrinkWrap: true, children: [
          for (final t in _passi) Padding(padding: const EdgeInsets.only(bottom: 4), child: Text('• $t', style: const TextStyle(color: kSmorto, fontSize: 13))),
          if (!_finito) const Padding(padding: EdgeInsets.all(12), child: Center(child: AttesaCeleste(lato: 36, colore: kOroChiaro))),
          if (_errore != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errore!, style: const TextStyle(color: Color(0xFFFFC46B)))),
          if (indizi.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (var i = 0; i < indizi.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text('${i + 1}. ${indizi[i]}${i < perIndizio.length ? '  [${perIndizio[i]}]' : ''}', style: const TextStyle(color: kTesto)),
              ),
          ],
          if (fonti.isNotEmpty) ...[
            const SizedBox(height: 8),
            const Text('Fonti', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w600)),
            for (final f in fonti) Text('[${f['n']}] ${f['titolo']} — ${f['url']}', style: const TextStyle(color: kSmorto, fontSize: 12)),
          ],
        ]),
      ),
      actions: [
        if (!_finito && !_inScrittura) TextButton(onPressed: _fermato ? null : () => setState(() => _fermato = true), child: Text(_fermato ? 'Arresto…' : 'Ferma')),
        if (_finito) TextButton(onPressed: () => Navigator.pop(context, _salvato), child: const Text('Ok', style: TextStyle(color: kOroChiaro))),
      ],
    );
  }
}
