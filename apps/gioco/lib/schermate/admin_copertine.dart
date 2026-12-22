import '../widget/fascia_studio.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../servizi/copertine_casi.dart';
import '../servizi/dati.dart';
import '../tema.dart';

/// Pannello admin (7/12/2026, Andrei): copertina e sfondo di ogni caso Detective.
/// «Rifai con Mira» chiede 3 proposte (con una nota facoltativa), si sceglie quella giusta;
/// la vecchia resta da parte per tornare indietro. Server: /api/gestione/casi-copertine.
class SchermataCopertineCasi extends StatefulWidget {
  final Gioco gioco;

  /// Prove: la risposta di GET casi-copertine e le immagini per chiave (caso-12:copertina:p1…).
  final Map<String, dynamic>? prova;
  final Map<String, Uint8List>? immaginiProva;
  const SchermataCopertineCasi({super.key, required this.gioco, this.prova, this.immaginiProva});
  @override
  State<SchermataCopertineCasi> createState() => _SchermataCopertineCasiState();
}

class _SchermataCopertineCasiState extends State<SchermataCopertineCasi> {
  List<Map<String, dynamic>> _casi = [];
  String? _errore;
  bool _carica = true;
  final Map<String, Uint8List?> _img = {}; // chiave versionata → byte (null = non c'è)
  final Set<String> _lavora = {};
  Timer? _ancora;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  @override
  void dispose() {
    _ancora?.cancel();
    super.dispose();
  }

  int _richiesta = 0;

  Future<void> _aggiorna() async {
    final richiesta = ++_richiesta;
    _ancora?.cancel();
    if (widget.prova != null) {
      setState(() {
        _casi = [for (final c in widget.prova!['casi'] as List) Map<String, dynamic>.from(c as Map)];
        _carica = false;
      });
      return;
    }
    final (j, e) = await g.account.gestione('casi-copertine');
    if (!mounted || richiesta != _richiesta) return;
    setState(() {
      _carica = false;
      _errore = e;
      if (j != null) _casi = [for (final c in j['casi'] as List? ?? const []) Map<String, dynamic>.from(c as Map)];
    });
    // finché Mira sta disegnando delle proposte si ricontrolla da soli
    final inAttesa = _casi.any((c) => (c['immagini'] as Map).values.any((t) {
          final p = (t as Map)['proposte'] as Map?;
          return p != null && (p['voci'] as List).any((v) => v['pronta'] != true && (v['errore'] ?? '') == '');
        }));
    if (inAttesa) _ancora = Timer(const Duration(seconds: 20), _aggiorna);
  }

  Future<Uint8List?> _scarica(String chiave, String versione) async {
    final k = '$chiave@$versione';
    if (_img.containsKey(k)) return _img[k];
    if (widget.immaginiProva != null) return _img[k] = widget.immaginiProva![chiave];
    try {
      final r = await g.server.get('/api/gestione/caso-img?chiave=${Uri.encodeQueryComponent(chiave)}',
          intestazioni: g.account.auth, attesa: const Duration(seconds: 20));
      if (r.statusCode == 200 && r.bodyBytes.isNotEmpty) _img[k] = r.bodyBytes;
    } catch (_) {
      return null;
    }
    return _img[k];
  }

  Future<void> _azione(String id, String tipo, Map<String, dynamic> dati, String ok) async {
    final chiave = '$id:$tipo';
    setState(() => _lavora.add(chiave));
    String? err;
    if (widget.prova == null) {
      try {
        final r = await g.server.post('/api/gestione/casi-copertine', {'id': id, 'tipo': tipo, ...dati},
            intestazioni: g.account.auth, attesa: const Duration(seconds: 120));
        final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
        if (r.statusCode >= 400 || j['errore'] != null) err = '${j['errore'] ?? 'Errore del server (${r.statusCode}).'}';
      } on TimeoutException {
        err = 'Il server non ha risposto in tempo: riprova.';
      } catch (_) {
        err = 'Connessione non riuscita: controlla la rete e riprova.';
      }
    }
    if (!mounted) return;
    setState(() => _lavora.remove(chiave));
    if (err == null && dati['azione'] != 'rifai') CopertineCasi.dimentica(id, tipo);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(err ?? ok),
      backgroundColor: err == null ? const Color(0xFF141832) : const Color(0xFF5A1F2A),
    ));
    if (err == null) _aggiorna();
  }

  Future<void> _rifai(Map<String, dynamic> c, String tipo) async {
    var testo = '';
    final nota = await showDialog<String>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFF141832),
        title: Text('Nuova ${tipo == 'copertina' ? 'copertina' : 'immagine di sfondo'}', style: const TextStyle(color: kOroChiaro, fontSize: 18)),
        content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Mira disegna 3 proposte per «${c['titolo']}». Scegli tu quella da usare; quella di adesso resta finché non ne scegli una.',
              style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          const SizedBox(height: 12),
          TextField(
            onChanged: (v) => testo = v,
            maxLines: 3,
            minLines: 1,
            maxLength: 300,
            style: const TextStyle(color: kTesto, fontSize: 14),
            decoration: const InputDecoration(
                labelText: 'Cosa vuoi vedere (facoltativo)',
                hintText: 'es. un faro sotto la pioggia, colori caldi',
                labelStyle: TextStyle(color: kSmorto),
                hintStyle: TextStyle(color: Color(0x88C0BBDA))),
          ),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Annulla', style: TextStyle(color: kSmorto))),
          TextButton(
              onPressed: () => Navigator.pop(d, testo.trim()),
              child: const Text('Disegna', style: TextStyle(color: kCiano, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    if (nota == null || !mounted) return;
    await _azione(c['id'], tipo, {'azione': 'rifai', 'nota': nota}, 'Mira sta disegnando 3 proposte: arrivano qui tra qualche minuto.');
  }

  Widget _immagine(String chiave, String versione, {double larghezza = 120, String vuota = 'Manca'}) => SizedBox(
        width: larghezza,
        child: AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: kBordoOro), color: const Color(0xFF141832)),
            clipBehavior: Clip.antiAlias,
            child: FutureBuilder<Uint8List?>(
              future: _scarica(chiave, versione),
              initialData: _img['$chiave@$versione'],
              builder: (_, s) => s.data != null
                  ? Image.memory(s.data!, fit: BoxFit.cover, gaplessPlayback: true)
                  : Center(
                      child: s.connectionState == ConnectionState.done
                          ? Text(vuota, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 12))
                          : const SizedBox(width: 18, height: 18, child: AttesaCeleste(lato: 18, colore: kOro))),
            ),
          ),
        ),
      );

  Widget _tipo(Map<String, dynamic> c, String tipo) {
    final t = Map<String, dynamic>.from((c['immagini'] as Map)[tipo] as Map);
    final id = c['id'] as String, chiave = '$id:$tipo';
    final fatta = (t['fatta'] as num? ?? 0).toInt();
    final p = t['proposte'] as Map?;
    final lavora = _lavora.contains(chiave);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(tipo == 'copertina' ? 'Copertina' : 'Sfondo del racconto', style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 13.5)),
      const SizedBox(height: 6),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (fatta > 0)
          _immagine(chiave, '$fatta', larghezza: 96)
        else
          SizedBox(
              width: 96,
              child: AspectRatio(
                  aspectRatio: 3 / 4,
                  child: Container(
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0x59E1C287))),
                      child: Center(
                          child: Text(t['inCoda'] == true ? 'Mira la sta\ndisegnando' : 'Ancora\nnessuna',
                              textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 12)))))),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (lavora)
              const Padding(padding: EdgeInsets.all(10), child: SizedBox(width: 20, height: 20, child: AttesaCeleste(lato: 20, colore: kOro)))
            else
              TextButton.icon(
                onPressed: () => _rifai(c, tipo),
                icon: const Icon(Icons.auto_fix_high, color: kCiano, size: 18),
                label: const Text('Rifai con Mira', style: TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
              ),
            if (t['prima'] == true && !lavora)
              TextButton.icon(
                onPressed: () => _azione(id, tipo, {'azione': 'ripristina'}, 'Tornata quella di prima.'),
                icon: const Icon(Icons.undo_rounded, color: kSmorto, size: 18),
                label: const Text('Torna a quella di prima', style: TextStyle(color: kSmorto)),
              ),
          ]),
        ),
      ]),
      if (p != null) ...[
        const SizedBox(height: 10),
        Text((p['nota'] ?? '').toString().isEmpty ? 'Proposte di Mira: tocca quella da usare' : 'Proposte di Mira per «${p['nota']}»: tocca quella da usare',
            style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 6),
        Row(children: [
          for (final v in (p['voci'] as List).map((x) => Map<String, dynamic>.from(x as Map)))
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: GestureDetector(
                onTap: v['pronta'] == true && !lavora
                    ? () => _azione(id, tipo, {'azione': 'scegli', 'n': v['n']}, 'Fatto: i giocatori vedono la nuova ${tipo == 'copertina' ? 'copertina' : 'immagine'}.')
                    : null,
                child: v['pronta'] == true
                    ? _immagine('$chiave:${v['n']}', '${p['quando']}', larghezza: 84)
                    : SizedBox(
                        width: 84,
                        child: AspectRatio(
                          aspectRatio: 3 / 4,
                          child: Container(
                            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: const Color(0x59E1C287))),
                            child: Center(
                                child: (v['errore'] ?? '') != ''
                                    ? const Text('Non\nriuscita', textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 11.5))
                                    : const SizedBox(width: 18, height: 18, child: AttesaCeleste(lato: 18, colore: kOro))),
                          ),
                        ),
                      ),
              ),
            ),
        ]),
        TextButton(
          onPressed: lavora ? null : () => _azione(id, tipo, {'azione': 'scarta'}, 'Proposte scartate: resta quella di adesso.'),
          child: const Text('Nessuna va bene', style: TextStyle(color: kSmorto)),
        ),
      ],
    ]);
  }

  Widget _caso(Map<String, dynamic> c) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        decoration: BoxDecoration(color: const Color(0xFF141832), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x59E1C287))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Expanded(child: Text('${c['titolo']}', style: serif(19))),
            if (c['stato'] != 'ok')
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: const Color(0x33FFC46B), borderRadius: BorderRadius.circular(10)),
                child: const Text('da approvare', style: TextStyle(color: Color(0xFFFFC46B), fontSize: 11.5)),
              ),
          ]),
          const SizedBox(height: 10),
          _tipo(c, 'copertina'),
          const SizedBox(height: 12),
          _tipo(c, 'sfondo'),
        ]),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        appBar: AppBar(flexibleSpace: const FasciaStudio('carta_detective'),
          backgroundColor: const Color(0xFF141832),
          title: Text('Copertine dei casi', style: serif(21)),
          iconTheme: const IconThemeData(color: kOroChiaro),
        ),
        body: _carica
            ? const Center(child: AttesaCeleste(lato: 36, colore: kOro))
            : RefreshIndicator(
                color: kOro,
                onRefresh: _aggiorna,
                child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
                  if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
                  if (_casi.isEmpty && _errore == null)
                    const Padding(padding: EdgeInsets.only(top: 40), child: Center(child: Text('Nessun caso da mostrare. Trascina in basso per aggiornare.', style: TextStyle(color: kSmorto)))),
                  for (final c in _casi) _caso(c),
                ]),
              ),
      );
}
