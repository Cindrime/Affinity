import '../widget/fascia_studio.dart';
import '../servizi/lingua.dart' show tr;
import '../widget/scritta_stile.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'admin_studio.dart';
import 'admin_contenuti.dart';

/// Pannello admin · «Modifica aspetto» (6/12/2026): scegli un'immagine o una scritta del gioco,
/// scrivi cosa vuoi, guarda l'anteprima e, se ti piace, approvala: arriva a tutti i giocatori
/// senza una nuova versione dell'app. Si può sempre tornare all'originale.
class AspettoAdmin extends StatelessWidget {
  final Gioco gioco;
  const AspettoAdmin({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 6,
        child: Column(children: [
          const TabBar(isScrollable: true, tabs: [Tab(text: 'Studio'), Tab(text: 'Home e avvisi'), Tab(text: 'Immagini'), Tab(text: 'Scritte'), Tab(text: 'Regole'), Tab(text: 'Registro')]),
          Expanded(
            child: TabBarView(children: [
              // premi, skin dei personaggi e bundle del negozio (catalogo Studio)
              StudioAdmin(gioco: gioco),
              // avvisi in Home, pagine e ordine di Home/menu/modalità (15/12/2026)
              ContenutiAdmin(gioco: gioco),
              _ElencoImmagini(gioco: gioco),
              _ElencoScritte(gioco: gioco),
              _EditorRegole(gioco: gioco),
              _Registro(gioco: gioco),
            ]),
          ),
        ]),
      );
}

/// Le cartelle di immagini che si possono cambiare, con un nome comprensibile.
const _gruppiImmagini = <(String, String)>[
  ('assets/grafica/arte/', 'Scene, copertine e pulsanti rotondi'),
  ('assets/grafica/sfondi/', 'Sfondi delle schermate'),
  ('assets/studio/banner/', 'Strisce delle modalità'),
  ('assets/grafica/skin/', 'Orbi del negozio'),
  ('assets/grafica/coppe/', 'Coppe'),
  ('assets/grafica/emblemi/', 'Gradi'),
  ('assets/grafica/avatar/', 'Avatar'),
  ('assets/studio/profilo/', 'Sfondi del profilo'),
];

String _nomeBello(String percorso) {
  final f = percorso.split('/').last.split('.').first.replaceAll('_', ' ');
  return f.isEmpty ? percorso : f[0].toUpperCase() + f.substring(1);
}

Future<(Map<String, dynamic>?, String?)> _post(Gioco g, String rotta, Map<String, dynamic> dati, {int secondi = 60}) async {
  try {
    final r = await g.server.post('/api/gestione/$rotta', dati, intestazioni: g.account.auth, attesa: Duration(seconds: secondi));
    final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
    if (r.statusCode >= 400 || j['errore'] != null) return (null, '${j['errore'] ?? 'Errore del server (${r.statusCode}).'}');
    return (j..['_stato'] = r.statusCode, null);
  } on TimeoutException {
    return (null, 'Il server non ha risposto in tempo: riprova.');
  } catch (_) {
    return (null, 'Connessione non riuscita: controlla la rete e riprova.');
  }
}

Future<bool> _conferma(BuildContext context, String titolo, String testo, String si) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(si)),
        ],
      ),
    ) ??
    false;

void _avviso(BuildContext context, String t) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

// ------------------------------------------------------------------ immagini

class _ElencoImmagini extends StatefulWidget {
  final Gioco gioco;
  const _ElencoImmagini({required this.gioco});
  @override
  State<_ElencoImmagini> createState() => _ElencoImmaginiState();
}

class _ElencoImmaginiState extends State<_ElencoImmagini> with AutomaticKeepAliveClientMixin {
  Map<String, List<String>>? _gruppi;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    AspettoRemoto.versione.addListener(_cambiato);
    _carica();
  }

  @override
  void dispose() {
    AspettoRemoto.versione.removeListener(_cambiato);
    super.dispose();
  }

  void _cambiato() {
    if (mounted) setState(() {});
  }

  Future<void> _carica() async {
    final tutti = (await AssetManifest.loadFromAssetBundle(rootBundle)).listAssets();
    final g = <String, List<String>>{};
    for (final (cartella, nome) in _gruppiImmagini) {
      final l = tutti.where((a) => a.startsWith(cartella) && !a.substring(cartella.length).contains('/') && RegExp(r'\.(webp|png|jpe?g)$').hasMatch(a)).toList()..sort();
      if (l.isNotEmpty) g[nome] = l;
    }
    if (mounted) setState(() => _gruppi = g);
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final g = _gruppi;
    if (g == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    return ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 30), children: [
      const Text('Tocca un\'immagine, scrivi cosa vuoi e guarda l\'anteprima. Solo quando premi «Approva» la vedono tutti i giocatori, alla prossima apertura del gioco.',
          style: TextStyle(color: kSmorto, height: 1.4)),
      for (final e in g.entries) ...[
        const SizedBox(height: 16),
        Text(e.key, style: serif(19)),
        const SizedBox(height: 8),
        GridView.count(
          crossAxisCount: 3,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          children: [for (final p in e.value) _Miniatura(percorso: p, onTap: () => _apri(p))],
        ),
      ],
    ]);
  }

  void _apri(String p) => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorImmagine(gioco: widget.gioco, percorso: p)));
}

class _Miniatura extends StatelessWidget {
  final String percorso;
  final VoidCallback onTap;
  const _Miniatura({required this.percorso, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final cambiata = AspettoRemoto.voceImmagine(percorso) != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0xFF141832),
          border: Border.all(color: cambiata ? kCiano : kBordoOro, width: cambiata ? 2 : 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(fit: StackFit.expand, children: [
          // passa dal bundle del gioco: mostra la versione attuale (approvata o originale)
          Image.asset(percorso, fit: BoxFit.cover, cacheWidth: 240, errorBuilder: (_, __, ___) => const Icon(Icons.broken_image_outlined, color: kSmorto)),
          Positioned(
            left: 0, right: 0, bottom: 0,
            child: Container(
              color: const Color(0xB0110D25),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Text(_nomeBello(percorso), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 11)),
            ),
          ),
          if (cambiata)
            const Positioned(top: 4, right: 4, child: Icon(Icons.auto_awesome, color: kCiano, size: 18)),
        ]),
      ),
    );
  }
}

/// Dimensioni da chiedere a FLUX: stessa forma dell'originale, lati multipli di 16 tra 256 e 1536.
@visibleForTesting
(int, int) misureFlux(int larghezza, int altezza) {
  final lungo = larghezza > altezza ? larghezza : altezza, corto = larghezza > altezza ? altezza : larghezza;
  var s = (lungo >= 900 ? 1344 : 1024) / lungo;
  if (corto * s < 256) s = 256 / corto;
  int m(double x) => ((x / 16).round() * 16).clamp(256, 1536);
  return (m(larghezza * s), m(altezza * s));
}

class EditorImmagine extends StatefulWidget {
  final Gioco gioco;
  final String percorso;
  const EditorImmagine({super.key, required this.gioco, required this.percorso});
  @override
  State<EditorImmagine> createState() => _EditorImmagineState();
}

class _EditorImmagineState extends State<EditorImmagine> {
  final _prompt = TextEditingController();
  bool _stile = true, _occupato = false;
  String? _stato, _promptUsato;
  Uint8List? _originale, _anteprima;
  ui.Image? _imgOriginale;
  bool _trasparente = false;

  @override
  void initState() {
    super.initState();
    _caricaOriginale();
  }

  @override
  void dispose() {
    _prompt.dispose();
    _imgOriginale?.dispose();
    super.dispose();
  }

  bool _originaleMancante = false;

  Future<void> _caricaOriginale() async {
    if (_originaleMancante) setState(() => _originaleMancante = false);
    ui.Image? daLiberare;
    try {
      final b = Uint8List.sublistView(await rootBundle.load(widget.percorso));
      if (!mounted) return;
      final img = await _decodifica(b);
      daLiberare = img;
      if (!mounted) return;
      final px = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (!mounted) return;
      var trasparente = false;
      if (px != null) {
        for (var i = 3; i < px.lengthInBytes; i += 4 * 7) {
          if (px.getUint8(i) < 250) { trasparente = true; break; }
        }
      }
      setState(() { _originale = b; _imgOriginale = img; _trasparente = trasparente; });
      daLiberare = null;
    } catch (_) {
      if (mounted) setState(() => _originaleMancante = true);
    } finally {
      daLiberare?.dispose();
    }
  }

  static Future<ui.Image> _decodifica(Uint8List b) async {
    final codec = await ui.instantiateImageCodec(b);
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }

  /// Per le immagini con parti trasparenti (orbi, coppe, gradi) si tiene la forma dell'originale:
  /// la nuova immagine viene ritagliata con la sagoma di quella vecchia.
  Future<Uint8List> _conForma(Uint8List generata) async {
    final o = _imgOriginale;
    if (!_trasparente || o == null) return generata;
    final n = await _decodifica(generata);
    if (!mounted) {
      n.dispose();
      return generata;
    }
    final w = o.width.toDouble(), h = o.height.toDouble();
    final rec = ui.PictureRecorder();
    final c = Canvas(rec, Rect.fromLTWH(0, 0, w, h));
    // «cover»: riempie tutta l'area senza deformare
    final s = (w / n.width) > (h / n.height) ? w / n.width : h / n.height;
    final sw = w / s, sh = h / s;
    c.drawImageRect(n, Rect.fromLTWH((n.width - sw) / 2, (n.height - sh) / 2, sw, sh), Rect.fromLTWH(0, 0, w, h), Paint()..filterQuality = FilterQuality.high);
    c.drawImage(o, Offset.zero, Paint()..blendMode = BlendMode.dstIn);
    final quadro = rec.endRecording();
    ui.Image? img;
    try {
      img = await quadro.toImage(o.width, o.height);
      final png = await img.toByteData(format: ui.ImageByteFormat.png);
      return Uint8List.sublistView(png!);
    } finally {
      n.dispose();
      img?.dispose();
      quadro.dispose();
    }
  }

  Future<void> _genera() async {
    final o = _imgOriginale;
    final testo = _prompt.text.trim();
    if (o == null) return;
    if (testo.length < 3) return _avviso(context, 'Scrivi cosa vuoi nell\'immagine.');
    FocusScope.of(context).unfocus();
    final (w, h) = misureFlux(o.width, o.height);
    setState(() { _occupato = true; _stato = 'FLUX sta disegnando… di solito 15-30 secondi, la prima volta anche 3 minuti.'; });
    var (j, e) = await _post(widget.gioco, 'aspetto-genera-immagine',
        {'prompt': testo, 'larghezza': w, 'altezza': h, 'stile': _stile, 'descrizione': _nomeBello(widget.percorso)}, secondi: 200);
    final inizio = DateTime.now();
    // GPU occupata (Mira o Allusive): l'immagine resta in coda sul pod, si richiede finché è pronta
    while (e == null && j != null && j['_stato'] == 202 && DateTime.now().difference(inizio).inMinutes < 12) {
      final lavoro = j['lavoro'];
      final prompt = j['prompt'];
      if (!mounted) return;
      setState(() => _stato = 'La GPU è occupata: l\'immagine è in coda (${j!['davanti'] ?? 0} prima di lei) e parte appena c\'è posto.');
      await Future<void>.delayed(const Duration(seconds: 15));
      if (!mounted) return;
      (j, e) = await _post(widget.gioco, 'aspetto-genera-immagine', {'lavoro': lavoro}, secondi: 200);
      j?['prompt'] ??= prompt;
    }
    if (!mounted) return;
    if (e != null || j == null || j['immagine'] is! String) {
      setState(() { _occupato = false; _stato = null; });
      return _avviso(context, e ?? 'L\'immagine non è arrivata: riprova.');
    }
    Uint8List finale;
    try {
      finale = await _conForma(base64Decode(j['immagine'] as String));
    } catch (_) {
      if (!mounted) return;
      setState(() { _occupato = false; _stato = null; });
      return _avviso(context, 'Impossibile leggere l’immagine ricevuta. Riprova.');
    }
    if (!mounted) return;
    setState(() { _anteprima = finale; _promptUsato = j!['prompt']?.toString(); _occupato = false; _stato = null; });
  }

  Future<void> _approva() async {
    final a = _anteprima;
    if (a == null) return;
    if (!await _conferma(context, 'Pubblicare?', 'Tutti i giocatori vedranno questa immagine alla prossima apertura del gioco. Potrai sempre tornare all\'originale.', 'Approva')) return;
    if (!mounted) return;
    setState(() { _occupato = true; _stato = 'Pubblico…'; });
    final (j, e) = await _post(widget.gioco, 'aspetto-approva',
        {'tipo': 'immagine', 'chiave': widget.percorso, 'immagine': base64Encode(a), 'prompt': _prompt.text.trim()});
    if (j?['manifesto'] is Map) await AspettoRemoto.applica(Map<String, dynamic>.from(j!['manifesto'] as Map));
    if (!mounted) return;
    setState(() { _occupato = false; _stato = null; if (e == null) _anteprima = null; });
    _avviso(context, e ?? 'Fatto! L\'immagine nuova è pubblicata.');
  }

  Future<void> _ripristina() async {
    if (!await _conferma(context, 'Tornare all\'originale?', 'Tutti i giocatori rivedranno l\'immagine originale del gioco.', 'Ripristina')) return;
    if (!mounted) return;
    setState(() => _occupato = true);
    final (j, e) = await _post(widget.gioco, 'aspetto-ripristina', {'tipo': 'immagine', 'chiave': widget.percorso});
    if (j?['manifesto'] is Map) await AspettoRemoto.applica(Map<String, dynamic>.from(j!['manifesto'] as Map));
    if (!mounted) return;
    setState(() => _occupato = false);
    _avviso(context, e ?? 'Ripristinata l\'immagine originale.');
  }

  Widget _riquadro(String titolo, Uint8List? b, {Color bordo = kBordoOro}) {
    final o = _imgOriginale;
    final ratio = o == null ? 1.0 : o.width / o.height;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(titolo, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
      const SizedBox(height: 6),
      ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 300),
        child: AspectRatio(
          aspectRatio: ratio,
          child: Container(
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: bordo), color: const Color(0xFF141832)),
            clipBehavior: Clip.antiAlias,
            child: b == null ? const Center(child: AttesaCeleste(lato: 36, colore: kOro)) : Image.memory(b, fit: BoxFit.contain, gaplessPlayback: true),
          ),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final voce = AspettoRemoto.voceImmagine(widget.percorso);
    final attuale = AspettoRemoto.immagine(widget.percorso);
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('carte'),backgroundColor: kInchiostro, title: Text(_nomeBello(widget.percorso), style: serif(21))),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        Text(widget.percorso, style: const TextStyle(color: kSmorto, fontSize: 11)),
        const SizedBox(height: 12),
        if (_originaleMancante)
          ErroreCaricamento('Immagine originale non disponibile.', riprova: _caricaOriginale)
        else
          _riquadro('Originale', _originale),
        if (voce != null && attuale != null) ...[
          const SizedBox(height: 14),
          _riquadro('Ora nel gioco (cambiata da @${voce['chi'] ?? '?'})', attuale, bordo: kCiano),
          if ('${voce['prompt'] ?? ''}'.isNotEmpty)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text('Richiesta: ${voce['prompt']}', style: const TextStyle(color: kSmorto, fontSize: 12))),
        ],
        if (_trasparente)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text('Questa immagine ha parti trasparenti: la nuova verrà ritagliata con la stessa forma.', style: TextStyle(color: kSmorto, fontSize: 12.5)),
          ),
        const SizedBox(height: 18),
        TextField(
          controller: _prompt,
          minLines: 2,
          maxLines: 5,
          maxLength: 800,
          enabled: !_occupato,
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(
            labelText: 'Cosa vuoi in questa immagine?',
            hintText: 'Es. una cometa dorata sopra una città di cristallo, atmosfera natalizia',
            border: OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: _stile,
          onChanged: _occupato ? null : (v) => setState(() => _stile = v),
          title: const Text('Mantieni lo stile del gioco', style: TextStyle(color: kTesto)),
          subtitle: const Text('Colori indaco, viola e oro, niente scritte nell\'immagine', style: TextStyle(color: kSmorto, fontSize: 12)),
        ),
        const SizedBox(height: 6),
        PulsanteOro(_anteprima == null ? 'Genera anteprima' : 'Rigenera', onTap: _occupato || _imgOriginale == null ? null : _genera),
        if (_stato != null) ...[
          const SizedBox(height: 14),
          Row(children: [
            const SizedBox(width: 22, height: 22, child: AttesaCeleste(lato: 22, colore: kOro)),
            const SizedBox(width: 12),
            Expanded(child: Text(_stato!, style: const TextStyle(color: kTesto))),
          ]),
        ],
        if (_anteprima != null) ...[
          const SizedBox(height: 18),
          _riquadro('Anteprima (la vedi solo tu)', _anteprima, bordo: kViola),
          if (_promptUsato != null)
            Padding(padding: const EdgeInsets.only(top: 4), child: Text('Prompt inviato a FLUX: $_promptUsato', style: const TextStyle(color: kSmorto, fontSize: 11))),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _occupato ? null : _approva,
            icon: const Icon(Icons.check_circle_rounded),
            label: const Text('Approva e pubblica a tutti'),
          ),
        ],
        if (voce != null) ...[
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: _occupato ? null : _ripristina,
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Ripristina l\'originale'),
          ),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ scritte

class _ElencoScritte extends StatefulWidget {
  final Gioco gioco;
  const _ElencoScritte({required this.gioco});
  @override
  State<_ElencoScritte> createState() => _ElencoScritteState();
}

class _ElencoScritteState extends State<_ElencoScritte> {
  @override
  void initState() {
    super.initState();
    AspettoRemoto.versione.addListener(_cambiato);
  }

  @override
  void dispose() {
    AspettoRemoto.versione.removeListener(_cambiato);
    super.dispose();
  }

  void _cambiato() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(14, 12, 14, 30), children: [
        const Text('Le scritte che puoi cambiare senza aggiornare l\'app. Per aggiungerne altre serve una nuova versione del gioco.',
            style: TextStyle(color: kSmorto, height: 1.4)),
        const SizedBox(height: 10),
        for (final v in Scritte.catalogo)
          Card(
            color: const Color(0xFF172036),
            child: ListTile(
              title: Text(Scritte.t(v.chiave, v.originale), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
              subtitle: Text(
                  AspettoRemoto.voceScritta(v.chiave) != null ? '${v.dove}\nOriginale: ${v.originale}' : v.dove,
                  style: const TextStyle(color: kSmorto, fontSize: 12)),
              isThreeLine: AspettoRemoto.voceScritta(v.chiave) != null,
              trailing: AspettoRemoto.voceScritta(v.chiave) != null
                  ? const Icon(Icons.auto_awesome, color: kCiano)
                  : const Icon(Icons.chevron_right_rounded, color: kOroChiaro),
              onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => EditorScritta(gioco: widget.gioco, voce: v))),
            ),
          ),
      ]);
}

class EditorScritta extends StatefulWidget {
  final Gioco gioco;
  final VoceScritta voce;
  const EditorScritta({super.key, required this.gioco, required this.voce});
  @override
  State<EditorScritta> createState() => _EditorScrittaState();
}

bool _stessoStile(Map<String, dynamic>? a, Map<String, dynamic>? b) => a == null || b == null ? a == b : a['nome'] == b['nome'];

class _EditorScrittaState extends State<EditorScritta> {
  final _prompt = TextEditingController();
  late final _finale = TextEditingController(text: Scritte.t(widget.voce.chiave, widget.voce.originale));
  /// Stili proposti da Mira (le parole restano: cambia lo stile) e quello scelto.
  List<Map<String, dynamic>> _stili = const [];
  late Map<String, dynamic>? _stile = (AspettoRemoto.voceScritta(widget.voce.chiave)?['stile'] as Map?)?.cast<String, dynamic>();
  bool _occupato = false;

  @override
  void dispose() {
    _prompt.dispose();
    _finale.dispose();
    super.dispose();
  }

  Future<void> _proponi() async {
    final v = widget.voce;
    if (_prompt.text.trim().length < 3) return _avviso(context, 'Scrivi come vuoi cambiarla.');
    FocusScope.of(context).unfocus();
    setState(() => _occupato = true);
    final (j, e) = await _post(widget.gioco, 'aspetto-genera-stile', {
      'testo': _finale.text.trim().isEmpty ? v.originale : _finale.text.trim(), 'prompt': _prompt.text.trim(), 'dove': v.dove,
    });
    if (!mounted) return;
    setState(() {
      _occupato = false;
      _stili = [for (final x in (j?['stili'] as List? ?? const [])) if (x is Map) x.cast<String, dynamic>()];
      if (_stili.isNotEmpty) _stile = _stili.first;
    });
    if (e != null) _avviso(context, e);
  }

  Future<void> _approva() async {
    final t = _finale.text.trim();
    if (t.isEmpty || t.length > widget.voce.max) return _avviso(context, 'La scritta deve avere da 1 a ${widget.voce.max} caratteri.');
    if (!await _conferma(context, 'Pubblicare?', '«$t»${_stile != null ? ' con lo stile «${_stile!['nome']}»' : ''} comparirà a tutti i giocatori alla prossima apertura del gioco.', 'Approva')) return;
    if (!mounted) return;
    setState(() => _occupato = true);
    final (j, e) = await _post(widget.gioco, 'aspetto-approva', {'tipo': 'scritta', 'chiave': widget.voce.chiave, 'testo': t, 'prompt': _prompt.text.trim(), if (_stile != null) 'stile': _stile});
    if (j?['manifesto'] is Map) await AspettoRemoto.applica(Map<String, dynamic>.from(j!['manifesto'] as Map));
    if (!mounted) return;
    setState(() => _occupato = false);
    _avviso(context, e ?? 'Fatto! La scritta nuova è pubblicata.');
  }

  Future<void> _ripristina() async {
    if (!await _conferma(context, 'Tornare all\'originale?', 'Tutti i giocatori rivedranno «${widget.voce.originale}».', 'Ripristina')) return;
    if (!mounted) return;
    setState(() => _occupato = true);
    final (j, e) = await _post(widget.gioco, 'aspetto-ripristina', {'tipo': 'scritta', 'chiave': widget.voce.chiave});
    if (j?['manifesto'] is Map) await AspettoRemoto.applica(Map<String, dynamic>.from(j!['manifesto'] as Map));
    if (!mounted) return;
    setState(() { _occupato = false; if (e == null) { _finale.text = widget.voce.originale; _stile = null; } });
    _avviso(context, e ?? 'Ripristinata la scritta originale.');
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.voce;
    final cambiata = AspettoRemoto.voceScritta(v.chiave);
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('carte'),backgroundColor: kInchiostro, title: Text('Scritta', style: serif(21))),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        Text(v.dove, style: const TextStyle(color: kSmorto)),
        const SizedBox(height: 10),
        Text('Originale: ${v.originale}', style: const TextStyle(color: kTesto)),
        if (cambiata != null)
          Text('Ora nel gioco: ${cambiata['testo']} (da @${cambiata['chi'] ?? '?'})', style: const TextStyle(color: kCiano)),
        const SizedBox(height: 18),
        TextField(
          controller: _prompt,
          minLines: 1,
          maxLines: 3,
          maxLength: 500,
          enabled: !_occupato,
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(labelText: 'Che stile vuoi?', hintText: 'Es. tema natalizio, dorata e brillante', border: OutlineInputBorder()),
        ),
        const Text('Le parole restano uguali: Mira cambia colori, bagliore, carattere ed effetti (neve, brillii, stelle…).',
            style: TextStyle(color: kSmorto, fontSize: 12)),
        const SizedBox(height: 8),
        PulsanteOro('Proponimi 3 stili', onTap: _occupato ? null : _proponi),
        if (_occupato) const Padding(padding: EdgeInsets.only(top: 14), child: LinearProgressIndicator()),
        if (_stili.isNotEmpty) ...[
          const SizedBox(height: 16),
          const Text('Tocca lo stile che preferisci:', style: TextStyle(color: kOroChiaro)),
          const SizedBox(height: 6),
          for (final st in [..._stili, null])
            GestureDetector(
              onTap: _occupato ? null : () => setState(() => _stile = st),
              child: Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
                decoration: BoxDecoration(
                  color: const Color(0xFF110D25),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _stessoStile(_stile, st) ? kOro : const Color(0xFF3A3268), width: _stessoStile(_stile, st) ? 2.4 : 1),
                ),
                child: Column(children: [
                  FittedBox(fit: BoxFit.scaleDown, child: ScrittaStile(_finale.text.trim().isEmpty ? v.originale : _finale.text.trim(),
                      maxLines: 1, stile: StileScritta.da(st), style: serif(30, spacing: .02))),
                  const SizedBox(height: 4),
                  Text(st == null ? 'Senza stile (come prima)' : '${st['nome']}', style: const TextStyle(color: kSmorto, fontSize: 12)),
                ]),
              ),
            ),
        ] else if (_stile != null) ...[
          const SizedBox(height: 14),
          Text('Stile attuale: ${_stile!['nome']}', style: const TextStyle(color: kCiano)),
        ],
        const SizedBox(height: 20),
        TextField(
          controller: _finale,
          maxLength: v.max,
          enabled: !_occupato,
          style: serif(20, spacing: 0),
          onChanged: (_) => setState(() {}),
          decoration: const InputDecoration(labelText: 'Testo (resta uguale; se vuoi lo cambi tu)', border: OutlineInputBorder()),
        ),
        FilledButton.icon(
          onPressed: _occupato ? null : _approva,
          icon: const Icon(Icons.check_circle_rounded),
          label: const Text('Approva e pubblica a tutti'),
        ),
        if (cambiata != null) ...[
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: _occupato ? null : _ripristina,
            icon: const Icon(Icons.restore_rounded),
            label: const Text('Ripristina l\'originale'),
          ),
        ],
      ]),
    );
  }
}

// ------------------------------------------------------------------ registro

class _Registro extends StatefulWidget {
  final Gioco gioco;
  const _Registro({required this.gioco});
  @override
  State<_Registro> createState() => _RegistroState();
}

class _RegistroState extends State<_Registro> {
  List<Map<String, dynamic>>? _voci;
  String? _errore;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    final (j, e) = await widget.gioco.account.gestione('aspetto');
    if (!mounted) return;
    setState(() {
      _errore = e;
      _voci = [for (final x in (j?['registro'] as List? ?? const [])) Map<String, dynamic>.from(x as Map)];
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_errore != null) return ListView(padding: const EdgeInsets.all(14), children: [
      ErroreCaricamento(_errore!, riprova: _carica),
    ]);
    final v = _voci;
    if (v == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    return RefreshIndicator(
      onRefresh: _carica,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.all(14), children: [
        if (v.isEmpty) const Text('Ancora nessuna modifica.', style: TextStyle(color: kSmorto)),
        for (final x in v)
          ListTile(
            title: Text('${x['azione']}', style: const TextStyle(color: kTesto)),
            subtitle: Text('@${x['chi']} · ${'${x['quando']}'.replaceFirst('T', ' ').split('.').first}', style: const TextStyle(color: kSmorto, fontSize: 12)),
          ),
      ]),
    );
  }
}


/// «Regole»: numeri, interruttori e frasi tradotte che il gioco legge dal server (senza build).
/// Chiave `tornei.secondiEnigma` = 120, `funzioni.lampo` = false (spegne la carta Lampo),
/// oppure una frase: lingua `en` + frase italiana + testo corretto. Il valore è JSON (120, true, "testo").
class _EditorRegole extends StatefulWidget {
  final Gioco gioco;
  const _EditorRegole({required this.gioco});
  @override
  State<_EditorRegole> createState() => _EditorRegoleState();
}

/// Regole già lette dal gioco, con il valore dell'app: si toccano per riempire chiave e valore
/// (13/12/2026: salvaserie e primi 3 minuti; si aggiungono qui le prossime).
const regolePronte = <(String, String, String)>[
  ('funzioni.salvaserie', 'true', 'Salvaserie: avviso nella Home e frase a fine Daily'),
  ('serie.oraAvviso', '17', 'Da che ora compare «gioca oggi per la serie»'),
  ('serie.minima', '2', 'Serie minima di cui si parla (più bassa = più avvisi)'),
  ('serie.notifiche', 'true', 'Il promemoria serale dice a che punto è la serie'),
  ('funzioni.primi_guidati', 'true', 'Prima partita guidata per chi installa'),
  ('primi.enigma', '"spiaggia"', 'Enigma della prima partita: "spiaggia" (facilissimo), "solo" o id del catalogo'),
  ('primi.indiziFacili', '2', 'Prima partita: quanti indizi, dai più chiari (0 = tutti)'),
  ('primi.aiutoDopo', '3', 'Prima partita: aiuto automatico ogni N tentativi (0 = mai)'),
  ('primi.consigli', 'true', 'Prima partita: frasi brevi di Surrexi su cosa fare'),
  ('enigmi.tetto_coda', '300', 'Produzione automatica di Mira: si ferma con tanti enigmi in «Da approvare»'),
  ('grafica.fps_ambiente', '20', 'Telefono che scalda: animazioni di sfondo, ridisegni al secondo (5-60; vale con «Animazioni leggere» acceso)'),
  ('grafica.riposo_secondi', '10', 'Telefono che scalda: secondi senza tocchi prima che le animazioni si fermino (3-600)'),
  ('musica.pausa_riposo_secondi', '180', 'Telefono che scalda: la musica si ferma dopo tanti secondi senza tocchi e riparte al tocco (0 = mai)'),
  ('rete.secondi_ricerca', '2', 'Ricerca avversario online: ogni quanti secondi chiede al server (1-10)'),
  ('rete.secondi_inviti', '30', 'Ogni quanti secondi la Home chiede inviti e tornei al server (15-600; il doppio col telefono caldo)'),
];

class _EditorRegoleState extends State<_EditorRegole> {
  final _chiave = TextEditingController(), _valore = TextEditingController();
  bool _frase = false;
  String _lingua = 'en';
  String? _esito, _erroreLettura;
  bool _caricando = true, _salvando = false;
  Map<String, dynamic> _regole = {}, _testi = {};

  @override
  void initState() {
    super.initState();
    _leggi();
  }

  @override
  void dispose() {
    _chiave.dispose();
    _valore.dispose();
    super.dispose();
  }

  Future<void> _leggi() async {
    if (!_caricando) setState(() => _caricando = true);
    final (j, e) = await _post(widget.gioco, 'aspetto', {}, secondi: 20);
    if (!mounted) return;
    final m = j?['manifesto'];
    setState(() {
      _caricando = false;
      if (e != null || m is! Map ||
          (m['regole'] != null && m['regole'] is! Map) ||
          (m['testi'] != null && m['testi'] is! Map)) {
        _erroreLettura = e ?? 'Impossibile leggere le impostazioni pubblicate.';
        return;
      }
      _erroreLettura = null;
      _regole = Map<String, dynamic>.from(m['regole'] as Map? ?? {});
      _testi = Map<String, dynamic>.from(m['testi'] as Map? ?? {});
    });
  }

  Future<void> _salva({bool togli = false}) async {
    if (_salvando || _caricando || _erroreLettura != null) return;
    if (_chiave.text.trim().isEmpty) {
      setState(() => _esito = _frase ? 'Inserisci la frase in italiano.' : 'Inserisci la chiave della regola.');
      return;
    }
    final chiave = _frase ? '$_lingua|${_chiave.text.trim()}' : _chiave.text.trim();
    final tipo = _frase ? 'testo' : 'regola';
    Object? valore;
    if (!togli) {
      try {
        valore = _frase ? _valore.text.trim() : jsonDecode(_valore.text.trim());
      } catch (_) {
        setState(() => _esito = 'Il valore non è valido: usa un numero (120), true/false o un testo tra virgolette.');
        return;
      }
    }
    setState(() => _salvando = true);
    final (j, e) = togli
        ? await _post(widget.gioco, 'aspetto-ripristina', {'tipo': tipo, 'chiave': chiave})
        : await _post(widget.gioco, 'aspetto-regola', {'tipo': tipo, 'chiave': chiave, 'valore': valore});
    if (!mounted) return;
    _salvando = false;
    setState(() => _esito = e ?? (togli ? 'Tolta: torna il valore dell\'app.' : 'Salvata: i giocatori la vedono entro pochi minuti.'));
    if (j != null) _leggi();
  }

  @override
  Widget build(BuildContext context) {
    if (_caricando) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    if (_erroreLettura != null) return ListView(padding: const EdgeInsets.all(14), children: [
      ErroreCaricamento(_erroreLettura!, riprova: _leggi),
    ]);
    return ListView(padding: const EdgeInsets.all(14), children: [
        Wrap(spacing: 8, runSpacing: 4, children: [
          ChoiceChip(label: const Text('Regola / interruttore'), selected: !_frase, onSelected: (_) => setState(() => _frase = false)),
          ChoiceChip(label: const Text('Frase tradotta'), selected: _frase, onSelected: (_) => setState(() => _frase = true)),
        ]),
        if (!_frase) ...[
          const SizedBox(height: 8),
          const Text('Regole pronte (tocca per modificarne una)', style: TextStyle(fontWeight: FontWeight.w700)),
          for (final (chiave, valore, cosa) in regolePronte)
            ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              title: Text(cosa),
              subtitle: Text('$chiave · ${_regole[chiave] is Map ? 'ora ${jsonEncode((_regole[chiave] as Map)['valore'])}' : 'valore dell\'app $valore'}'),
              onTap: () => setState(() {
                _chiave.text = chiave;
                _valore.text = _regole[chiave] is Map ? jsonEncode((_regole[chiave] as Map)['valore']) : valore;
              }),
            ),
        ],
        if (_frase)
          DropdownButton<String>(
            value: _lingua,
            items: [for (final l in const ['it', 'en', 'es', 'pt', 'fr', 'de']) DropdownMenuItem(value: l, child: Text(l))],
            onChanged: (v) => setState(() => _lingua = v ?? 'en'),
          ),
        TextField(controller: _chiave, decoration: InputDecoration(labelText: _frase ? 'Frase in italiano (com\'è nell\'app)' : 'Chiave (es. tornei.secondiEnigma, funzioni.lampo)')),
        TextField(controller: _valore, decoration: InputDecoration(labelText: _frase ? 'Come deve comparire' : 'Valore (120, true, false, "testo")')),
        const SizedBox(height: 8),
        Row(children: [
          FilledButton(onPressed: _salvando ? null : _salva, child: Text(_salvando ? 'Salvo…' : tr('Salva'))),
          const SizedBox(width: 8),
          OutlinedButton(onPressed: _salvando ? null : () => _salva(togli: true), child: const Text('Togli')),
        ]),
        if (_esito != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_esito!)),
        const Divider(height: 28),
        const Text('Attive adesso', style: TextStyle(fontWeight: FontWeight.w700)),
        for (final e in _regole.entries) ListTile(dense: true, title: Text(e.key), subtitle: Text('${(e.value as Map)['valore']}')),
        for (final e in _testi.entries) ListTile(dense: true, title: Text(e.key), subtitle: Text('${(e.value as Map)['valore']}')),
        if (_regole.isEmpty && _testi.isEmpty) const Text('Nessuna: il gioco usa i valori dell\'app.'),
      ]);
  }
}
