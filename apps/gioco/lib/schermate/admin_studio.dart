import '../widget/fascia_studio.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart' show tr;
import '../servizi/premi.dart' show rarita, coloreDiRarita;
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/collezione.dart';
import '../widget/negozio_studio.dart' show nomeOggettoStudio;
import '../widget/sfondo_animato.dart';

/// Pannello admin · «Studio» (6/12/2026): crea emblemi, medaglie, trofei, coppe, traguardi, skin dei
/// personaggi e bundle del negozio, con le immagini di Mira (FLUX sul pod). Tutto nasce come bozza,
/// si guarda l'anteprima e solo con «Pubblica» arriva ai giocatori, senza una nuova build.
/// I titoli non si creano qui: si meritano giocando.
class StudioAdmin extends StatefulWidget {
  final Gioco gioco;
  const StudioAdmin({super.key, required this.gioco});
  @override
  State<StudioAdmin> createState() => _StudioAdminState();
}

const _tipi = <(String, String, IconData)>[
  ('emblema', 'Emblema', Icons.shield_moon_outlined),
  ('medaglia', 'Medaglia', Icons.military_tech_outlined),
  ('trofeo', 'Trofeo', Icons.emoji_events_outlined),
  ('coppa', 'Coppa', Icons.wine_bar_outlined),
  ('traguardo', 'Traguardo', Icons.flag_circle_outlined),
];
const _scena = {'sfondo', 'ritratto'};
String _nomeTipo(String t) => t == 'skin' ? 'Skin' : t == 'sfondo' ? 'Sfondo' : t == 'ritratto' ? 'Ritratto' : _tipi.firstWhere((x) => x.$1 == t, orElse: () => (t, t, Icons.star)).$2;

/// Regole di sblocco tra cui scegliere (le stesse che il gioco sa contare).
const _misure = <(String, String)>[
  ('manuale', 'La do io (regalo, tornei, eventi speciali)'),
  ('risolti', 'Enigmi risolti in tutto'),
  ('partite', 'Partite giocate in tutto'),
  ('serie', 'Daily di fila (record)'),
  ('perfetti', 'Colpi perfetti'),
  ('pochiIndizi', 'Enigmi con al massimo 2 indizi'),
  ('livello', 'Livello raggiunto'),
  ('grado', 'Grado raggiunto (1 Apprendista … 10 Infinity)'),
  ('stagioni', 'Pass stagionali completati'),
  ('accessi', 'Giorni di accesso di fila'),
  ('stelleAvventura', 'Stelle dell\'Avventura'),
  ('tema', 'Enigmi risolti di un tema'),
  ('partiteEvento', 'Partite giocate durante l\'evento (servono le date)'),
  ('vittorieEvento', 'Enigmi risolti durante l\'evento (servono le date)'),
];

const _personaggi = ['aehtra', 'atlas', 'echo', 'loki', 'nova', 'nyx'];
const _pose = ['base', 'parla', 'posa2'];
/// Com'è fatto ogni personaggio: aiuta FLUX a tenere il volto mentre cambia l'abito (img2img).
const _aspettoPers = {
  'aehtra': 'young woman with long silver-white hair, golden tiara with a blue gem, gold and blue armor',
  'atlas': 'bearded man with dark hair, navy and gold coat, holding a glowing golden orb',
  'echo': 'young person with short teal hair, big golden headphones, green hoodie',
  'loki': 'confident man with dark curly hair, black jacket with orange glowing edges, holding a tarot card, arms crossed',
  'nova': 'young woman with long curly red hair, golden armor with a cyan gem',
  'nyx': 'mysterious young woman with long wavy silver-lavender hair, violet eyes, gold circlet with a violet gem, golden halo disc behind her head',
};
String _nomePers(String p) => p[0].toUpperCase() + p.substring(1);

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

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

Future<bool> _conferma(BuildContext context, String titolo, String testo, String si) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(si)),
        ],
      ),
    ) ??
    false;

/// Chiede un'immagine a FLUX (pod di Mira) e aspetta anche se la GPU è occupata (coda).
Future<(Uint8List?, String?)> _immagineFlux(Gioco g, Map<String, dynamic> corpo, void Function(String) stato) async {
  stato('Mira sta disegnando… di solito 15-30 secondi, la prima volta anche 3 minuti.');
  var (j, e) = await _post(g, 'aspetto-genera-immagine', corpo, secondi: 200);
  final inizio = DateTime.now();
  while (e == null && j != null && j['_stato'] == 202 && DateTime.now().difference(inizio).inMinutes < 12) {
    stato('La GPU è occupata: l\'immagine è in coda (${j['davanti'] ?? 0} prima di lei) e parte appena c\'è posto.');
    await Future<void>.delayed(const Duration(seconds: 15));
    (j, e) = await _post(g, 'aspetto-genera-immagine', {'lavoro': j['lavoro']}, secondi: 200);
  }
  if (e != null || j == null || j['immagine'] is! String) return (null, e ?? 'L\'immagine non è arrivata: riprova.');
  return (base64Decode(j['immagine'] as String), null);
}

Future<ui.Image> _decodifica(Uint8List b) async {
  final codec = await ui.instantiateImageCodec(b);
  try {
    return (await codec.getNextFrame()).image;
  } finally {
    codec.dispose();
  }
}

/// Vero se l'immagine ha già parti trasparenti (il pod ha tolto lo sfondo).
Future<bool> _haTrasparenza(ui.Image img) async {
  final px = await img.toByteData(format: ui.ImageByteFormat.rawRgba);
  if (px == null) return false;
  for (var i = 3; i < px.lengthInBytes; i += 4 * 13) {
    if (px.getUint8(i) < 200) return true;
  }
  return false;
}

/// Se il pod non ha tolto lo sfondo: il premio è disegnato su nero, quindi il nero diventa trasparente
/// (con un bordo morbido) e l'immagine si riduce a [lato] pixel.
@visibleForTesting
Future<Uint8List> sfondoTrasparente(Uint8List b, {int lato = 512}) async {
  final img = await _decodifica(b);
  final gia = await _haTrasparenza(img);
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawImageRect(img, Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble()), Rect.fromLTWH(0, 0, lato.toDouble(), lato.toDouble()),
      Paint()..filterQuality = FilterQuality.high);
  var out = await rec.endRecording().toImage(lato, lato);
  if (!gia) {
    final px = (await out.toByteData(format: ui.ImageByteFormat.rawRgba))!;
    final d = px.buffer.asUint8List();
    for (var i = 0; i < d.length; i += 4) {
      final m = math.max(d[i], math.max(d[i + 1], d[i + 2]));
      final a = ((m - 14) * 7).clamp(0, 255);
      d[i + 3] = a;
    }
    final completer = Completer<ui.Image>();
    ui.decodeImageFromPixels(d, lato, lato, ui.PixelFormat.rgba8888, completer.complete);
    out.dispose();
    out = await completer.future;
  }
  final png = (await out.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  img.dispose();
  out.dispose();
  return png;
}

/// Skin: se il pod non ha tolto lo sfondo, si usa la sagoma del personaggio originale.
Future<Uint8List> _skinConSagoma(Uint8List generata, Uint8List originale) async {
  final n = await _decodifica(generata), o = await _decodifica(originale);
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  final dst = Rect.fromLTWH(0, 0, o.width.toDouble(), o.height.toDouble());
  c.drawImageRect(n, Rect.fromLTWH(0, 0, n.width.toDouble(), n.height.toDouble()), dst, Paint()..filterQuality = FilterQuality.high);
  if (!await _haTrasparenza(n)) c.drawImage(o, Offset.zero, Paint()..blendMode = BlendMode.dstIn);
  final img = await rec.endRecording().toImage(o.width, o.height);
  final png = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  n.dispose();
  o.dispose();
  img.dispose();
  return png;
}

/// Il personaggio su sfondo scuro, da dare a FLUX come punto di partenza.
Future<Uint8List> _suFondoScuro(Uint8List png) async {
  final o = await _decodifica(png);
  final rec = ui.PictureRecorder();
  final c = Canvas(rec);
  c.drawColor(const Color(0xFF0B0A1C), BlendMode.src);
  c.drawImage(o, Offset.zero, Paint());
  final img = await rec.endRecording().toImage(o.width, o.height);
  final out = (await img.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  o.dispose();
  img.dispose();
  return out;
}

Future<(String?, String?)> _carica(Gioco g, Uint8List b) async {
  final (j, e) = await _post(g, 'studio-carica-immagine', {'immagine': base64Encode(b)});
  return (j?['impronta'] as String?, e);
}

// ------------------------------------------------------------------ elenco

class _StudioAdminState extends State<StudioAdmin> with AutomaticKeepAliveClientMixin {
  Map<String, dynamic>? _premi, _bundle;
  String? _errore;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    final (j, e) = await widget.gioco.account.gestione('aspetto');
    if (!mounted) return;
    final m = (j?['manifesto'] as Map?) ?? const {};
    setState(() {
      _errore = e;
      _premi = Map<String, dynamic>.from((m['premi'] as Map?) ?? const {});
      _bundle = Map<String, dynamic>.from((m['bundle'] as Map?) ?? const {});
    });
  }

  Future<void> _apri(Widget editor) async {
    final cambiato = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => editor));
    if (cambiato == true) {
      await _aggiorna();
      await AspettoRemoto.aggiorna();
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final g = widget.gioco;
    if (_errore != null) return ListView(padding: const EdgeInsets.all(20), children: [
      ErroreCaricamento(_errore!, riprova: _aggiorna),
    ]);
    final premi = _premi, bundle = _bundle;
    if (premi == null || bundle == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    Widget gruppo(String titolo, Iterable<MapEntry<String, dynamic>> voci, {bool isBundle = false}) {
      final l = voci.toList()..sort((a, b) => '${(b.value as Map)['modificato']}'.compareTo('${(a.value as Map)['modificato']}'));
      if (l.isEmpty) return const SizedBox.shrink();
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 14),
        Semantics(header: true, child: Text(titolo, style: serif(18))),
        for (final e in l) _RigaVoce(id: e.key, v: Map<String, dynamic>.from(e.value as Map), bundle: isBundle, onTap: () {
          final v = Map<String, dynamic>.from(e.value as Map);
          _apri(isBundle
              ? EditorBundle(gioco: g, id: e.key, voce: v)
              : v['tipo'] == 'skin'
                  ? EditorSkin(gioco: g, id: e.key, voce: v)
                  : _scena.contains(v['tipo'])
                      ? EditorScena(gioco: g, id: e.key, voce: v)
                      : EditorPremio(gioco: g, id: e.key, voce: v));
        }),
      ]);
    }

    bool stato(MapEntry<String, dynamic> e, String s) => (e.value as Map)['stato'] == s;
    final skin = premi.entries.where((e) => (e.value as Map)['tipo'] == 'skin');
    final scene = premi.entries.where((e) => _scena.contains((e.value as Map)['tipo']));
    final altri = premi.entries.where((e) => (e.value as Map)['tipo'] != 'skin' && !_scena.contains((e.value as Map)['tipo']));
    return RefreshIndicator(
      onRefresh: _aggiorna,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 12, 14, 40), children: [
        const Text('Crea premi, skin dei personaggi, sfondi (anche animati), ritratti e bundle del negozio con le immagini e i video di Mira. Tutto parte come bozza: '
            'lo vedono i giocatori solo quando premi «Pubblica». I titoli non si creano qui: si meritano giocando.',
            style: TextStyle(color: kSmorto, height: 1.4)),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          FilledButton.icon(onPressed: () => _apri(EditorPremio(gioco: g)), icon: const Icon(Icons.emoji_events_outlined), label: const Text('Nuovo premio')),
          FilledButton.icon(onPressed: () => _apri(EditorSkin(gioco: g)), icon: const Icon(Icons.face_retouching_natural), label: const Text('Nuova skin')),
          FilledButton.icon(onPressed: () => _apri(EditorBundle(gioco: g)), icon: const Icon(Icons.card_giftcard_rounded), label: const Text('Nuovo bundle')),
          FilledButton.icon(onPressed: () => _apri(EditorScena(gioco: g)), icon: const Icon(Icons.wallpaper_rounded), label: const Text('Nuovo sfondo')),
          FilledButton.icon(onPressed: () => _apri(EditorScena(gioco: g, tipo: 'ritratto')), icon: const Icon(Icons.account_circle_outlined), label: const Text('Nuovo ritratto')),
        ]),
        if (premi.isEmpty && bundle.isEmpty)
          const Padding(padding: EdgeInsets.only(top: 24), child: Text('Ancora niente: comincia con un premio!', style: TextStyle(color: kSmorto))),
        gruppo('Premi · bozze', altri.where((e) => stato(e, 'bozza'))),
        gruppo('Premi · pubblicati', altri.where((e) => stato(e, 'pubblicato'))),
        gruppo('Skin · bozze', skin.where((e) => stato(e, 'bozza'))),
        gruppo('Skin · pubblicate', skin.where((e) => stato(e, 'pubblicato'))),
        gruppo('Sfondi e ritratti · bozze', scene.where((e) => stato(e, 'bozza'))),
        gruppo('Sfondi e ritratti · pubblicati', scene.where((e) => stato(e, 'pubblicato'))),
        gruppo('Bundle · bozze', bundle.entries.where((e) => stato(e, 'bozza')), isBundle: true),
        gruppo('Bundle · in vendita', bundle.entries.where((e) => stato(e, 'pubblicato')), isBundle: true),
        gruppo('Ritirati (chi li ha vinti li tiene)', premi.entries.where((e) => stato(e, 'ritirato'))),
      ]),
    );
  }
}

class _RigaVoce extends StatelessWidget {
  final String id;
  final Map<String, dynamic> v;
  final bool bundle;
  final VoidCallback onTap;
  const _RigaVoce({required this.id, required this.v, required this.bundle, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final pose = v['pose'];
    final Object? img = v['tipo'] == 'skin' ? (pose is Map ? pose['base'] : null) : v['img'];
    final nome = '${(v['nome'] as Map?)?['it'] ?? id}';
    final sotto = bundle
        ? 'Bundle · ${v['prezzo']} monete${v['al'] != null ? ' · fino al ${_data(v['al'])}' : ''}'
        : '${_nomeTipo('${v['tipo']}')} · ${v['rarita']}${v['prezzo'] != null ? ' · ${v['prezzo']} monete' : ''}${v['evento'] == true ? ' · evento' : ''}';
    return ListTile(
      contentPadding: EdgeInsets.zero,
      onTap: onTap,
      leading: SizedBox(width: 52, height: 52, child: img is String ? _ImmagineServer(impronta: img) : const Icon(Icons.image_outlined, color: kSmorto)),
      title: Text(nome, style: const TextStyle(color: kTesto)),
      subtitle: Text(sotto, style: const TextStyle(color: kSmorto, fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, color: kSmorto),
    );
  }
}

String _data(Object? iso) {
  final d = DateTime.tryParse('${iso ?? ''}')?.toLocal();
  return d == null ? '' : '${d.day}/${d.month}/${d.year}';
}

/// Un'immagine del catalogo letta dal server (anche quelle delle bozze).
class _ImmagineServer extends StatelessWidget {
  final String impronta;
  const _ImmagineServer({required this.impronta});
  static final _cache = <String, Future<Uint8List?>>{};
  @override
  Widget build(BuildContext context) {
    final g = context.findAncestorStateOfType<_StudioAdminState>()?.widget.gioco;
    final f = _cache[impronta] ??= () async {
      try {
        final r = await (g?.server)!.get('/api/aspetto/img/$impronta', attesa: const Duration(seconds: 20));
        return r.statusCode == 200 ? r.bodyBytes : null;
      } catch (_) {
        return null;
      }
    }();
    return FutureBuilder<Uint8List?>(
      future: f,
      builder: (_, s) => s.data == null ? const Icon(Icons.image_outlined, color: kSmorto) : Image.memory(s.data!, fit: BoxFit.contain),
    );
  }
}

// ------------------------------------------------------------------ parti comuni degli editor

/// Nome (italiano + traduzioni) di una voce.
class CampoLingue extends StatefulWidget {
  final Gioco gioco;
  final String etichetta, campo;
  final Map<String, String> valori;
  final int max;
  final bool righe;
  /// Chiamato a ogni lettera (per le anteprime che cambiano mentre si scrive).
  final VoidCallback? cambiato;
  const CampoLingue({required this.gioco, required this.etichetta, required this.campo, required this.valori, this.max = 40, this.righe = false, this.cambiato});
  @override
  State<CampoLingue> createState() => _CampoLingueState();
}

class _CampoLingueState extends State<CampoLingue> {
  static const _lingue = {'en': 'Inglese', 'es': 'Spagnolo', 'pt': 'Portoghese', 'fr': 'Francese', 'de': 'Tedesco'};
  late final Map<String, TextEditingController> _c = {
    for (final l in ['it', ..._lingue.keys]) l: TextEditingController(text: widget.valori[l] ?? '')..addListener(() {
      if (widget.valori[l] == _cTesto(l)) return;
      widget.valori[l] = _cTesto(l);
      widget.cambiato?.call();
    }),
  };
  bool _traduco = false;
  String _cTesto(String l) => _c[l]?.text.trim() ?? '';

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _traduci() async {
    final it = _c['it']!.text.trim();
    if (it.isEmpty) return _avviso(context, 'Scrivi prima il testo in italiano.');
    setState(() => _traduco = true);
    final (j, e) = await _post(widget.gioco, 'studio-traduci', {widget.campo: it});
    if (!mounted) return;
    setState(() => _traduco = false);
    final t = (j?['traduzioni'] as Map?)?[widget.campo];
    if (e != null || t is! Map) return _avviso(context, e ?? 'Traduzione non riuscita.');
    for (final l in _lingue.keys) {
      if (t[l] is String) _c[l]!.text = t[l] as String;
    }
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        TextField(
          controller: _c['it'],
          maxLength: widget.max,
          maxLines: widget.righe ? 3 : 1,
          minLines: 1,
          style: const TextStyle(color: kTesto),
          decoration: InputDecoration(labelText: widget.etichetta, border: const OutlineInputBorder()),
        ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('Altre 5 lingue', style: TextStyle(color: kSmorto, fontSize: 13)),
          trailing: _traduco
              ? const SizedBox(width: 20, height: 20, child: AttesaCeleste(lato: 20, colore: kOro))
              : TextButton(onPressed: _traduci, child: const Text('Traduci da solo')),
          children: [
            for (final e in _lingue.entries)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TextField(
                  controller: _c[e.key],
                  maxLength: widget.max,
                  style: const TextStyle(color: kTesto),
                  decoration: InputDecoration(labelText: e.value, border: const OutlineInputBorder(), isDense: true),
                ),
              ),
          ],
        ),
      ]);
}

/// Periodo facoltativo (dal / al).
class _Periodo extends StatelessWidget {
  final DateTime? dal, al;
  final void Function(DateTime? dal, DateTime? al) cambia;
  final String spiegazione;
  const _Periodo({required this.dal, required this.al, required this.cambia, required this.spiegazione});

  Future<DateTime?> _scegli(BuildContext context, DateTime? x) => showDatePicker(
        context: context,
        initialDate: x ?? DateTime.now(),
        firstDate: DateTime.now().subtract(const Duration(days: 365)),
        lastDate: DateTime.now().add(const Duration(days: 730)),
      );

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(spiegazione, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 6),
        Wrap(spacing: 8, runSpacing: 6, crossAxisAlignment: WrapCrossAlignment.center, children: [
          OutlinedButton.icon(
            icon: const Icon(Icons.event),
            label: Text(dal == null ? 'Da subito' : 'Dal ${dal!.day}/${dal!.month}/${dal!.year}'),
            onPressed: () async {
              final d = await _scegli(context, dal);
              if (d != null) cambia(d, al);
            },
          ),
          OutlinedButton.icon(
            icon: const Icon(Icons.event_busy),
            label: Text(al == null ? 'Senza fine' : 'Fino al ${al!.day}/${al!.month}/${al!.year}'),
            onPressed: () async {
              final d = await _scegli(context, al?.subtract(const Duration(days: 1)));
              // «fino al 6/1» = compreso il 6: la fine vera è la mezzanotte dopo
              if (d != null) cambia(dal, DateTime(d.year, d.month, d.day).add(const Duration(days: 1)));
            },
          ),
          if (dal != null || al != null) TextButton(onPressed: () => cambia(null, null), child: const Text('Togli le date')),
        ]),
      ]);
}

DateTime? _dataDa(Object? x) => DateTime.tryParse('${x ?? ''}')?.toLocal();
String? _iso(DateTime? d) => d?.toUtc().toIso8601String();

/// Azioni in fondo a ogni editor: salva, pubblica, ritira/rimetti in bozza, elimina.
class _Azioni extends StatelessWidget {
  final String? stato;
  final bool occupato, bundle;
  final Future<void> Function(String? nuovoStato) salva;
  final VoidCallback? elimina;
  const _Azioni({required this.stato, required this.occupato, required this.salva, this.elimina, this.bundle = false});

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        OutlinedButton.icon(onPressed: occupato ? null : () => salva(null), icon: const Icon(Icons.save_outlined), label: Text(stato == null ? 'Salva come bozza' : 'Salva le modifiche')),
        const SizedBox(height: 8),
        if (stato != 'pubblicato')
          FilledButton.icon(
            onPressed: occupato ? null : () => salva('pubblicato'),
            icon: const Icon(Icons.check_circle_rounded),
            label: Text(bundle ? 'Salva e metti in vendita' : 'Salva e pubblica a tutti'),
          ),
        if (stato == 'pubblicato')
          OutlinedButton.icon(
            onPressed: occupato ? null : () => salva(bundle ? 'bozza' : 'ritirato'),
            icon: const Icon(Icons.archive_outlined),
            label: Text(bundle ? 'Togli dalla vendita' : 'Ritira (chi l\'ha vinto lo tiene)'),
          ),
        if (elimina != null) ...[
          const SizedBox(height: 8),
          TextButton.icon(onPressed: occupato ? null : elimina, icon: const Icon(Icons.delete_outline), label: const Text('Elimina la bozza')),
        ],
      ]);
}

Widget _attesa(String? stato) => stato == null
    ? const SizedBox.shrink()
    : Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          const SizedBox(width: 22, height: 22, child: AttesaCeleste(lato: 22, colore: kOro)),
          const SizedBox(width: 12),
          Expanded(child: Text(stato, style: const TextStyle(color: kTesto))),
        ]),
      );

Widget _titoletto(String t) => Padding(padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: serif(18)));

/// Base comune: salvataggio sul server e cambio di stato.
mixin _Salvataggio<T extends StatefulWidget> on State<T> {
  Gioco get g;
  String? get idVoce;
  bool get isBundle => false;
  String? statoVoce;
  bool occupato = false;
  String? attesa;

  /// La voce pronta da mandare (immagini già caricate), oppure null con un avviso.
  Future<Map<String, dynamic>?> preparaVoce();

  Future<void> salva(String? nuovoStato) async {
    if (nuovoStato == 'pubblicato' &&
        !await _conferma(context, isBundle ? 'Mettere in vendita?' : 'Pubblicare?',
            isBundle ? 'Il bundle compare nel negozio di tutti i giocatori (nel periodo che hai scelto).' : 'Tutti i giocatori lo vedranno alla prossima apertura del gioco. Dopo non si potrà più eliminare, solo ritirare.',
            isBundle ? 'Metti in vendita' : 'Pubblica')) {
      return;
    }
    if (nuovoStato == 'ritirato' && !await _conferma(context, 'Ritirare?', 'Nessuno potrà più vincerlo o comprarlo. Chi l\'ha già vinto se lo tiene.', 'Ritira')) return;
    if (!mounted) return;
    setState(() {
      occupato = true;
      attesa = 'Salvo…';
    });
    final voce = await preparaVoce();
    if (voce == null) {
      if (mounted) setState(() { occupato = false; attesa = null; });
      return;
    }
    var (j, e) = await _post(g, isBundle ? 'studio-salva-bundle' : 'studio-salva-premio', {if (idVoce != null) 'id': idVoce, 'voce': voce});
    final id = j?['id'] as String?;
    if (e == null && nuovoStato != null && id != null) {
      (j, e) = await _post(g, 'studio-stato', {'id': id, 'stato': nuovoStato, if (isBundle) 'bundle': true});
    }
    if (!mounted) return;
    setState(() { occupato = false; attesa = null; });
    if (e != null) return _avviso(context, e);
    _avviso(context, switch (nuovoStato) {
      'pubblicato' => isBundle ? 'In vendita!' : 'Pubblicato!',
      'ritirato' => 'Ritirato.',
      'bozza' => 'Tolto dalla vendita.',
      _ => 'Bozza salvata.',
    });
    Navigator.pop(context, true);
  }

  Future<void> elimina() async {
    if (!await _conferma(context, 'Eliminare la bozza?', 'Non si può annullare.', 'Elimina')) return;
    if (!mounted) return;
    setState(() => occupato = true);
    final (_, e) = await _post(g, 'studio-elimina', {'id': idVoce, if (isBundle) 'bundle': true});
    if (!mounted) return;
    setState(() => occupato = false);
    if (e != null) return _avviso(context, e);
    Navigator.pop(context, true);
  }
}

// ------------------------------------------------------------------ editor premio

class EditorPremio extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  const EditorPremio({super.key, required this.gioco, this.id, this.voce});
  @override
  State<EditorPremio> createState() => _EditorPremioState();
}

class _EditorPremioState extends State<EditorPremio> with _Salvataggio {
  @override
  Gioco get g => widget.gioco;
  @override
  String? get idVoce => widget.id;

  late final v = widget.voce ?? const <String, dynamic>{};
  late String tipo = '${v['tipo'] ?? 'medaglia'}';
  late String rar = '${v['rarita'] ?? 'Rara'}';
  late final nome = Map<String, String>.from((v['nome'] as Map?) ?? const {});
  late final come = Map<String, String>.from((v['come'] as Map?) ?? const {});
  late String misura = '${(v['regola'] as Map?)?['misura'] ?? 'risolti'}';
  late final soglia = TextEditingController(text: '${(v['regola'] as Map?)?['soglia'] ?? 10}');
  late final tema = TextEditingController(text: '${(v['regola'] as Map?)?['tema'] ?? ''}');
  late DateTime? dal = _dataDa(v['dal']), al = _dataDa(v['al']);
  late bool vendita = v['prezzo'] != null;
  late final prezzo = TextEditingController(text: '${v['prezzo'] ?? 800}');
  late final prompt = TextEditingController(text: '${v['prompt'] ?? ''}');
  late String? impronta = v['img'] as String?;
  final _proposte = <Uint8List>[];
  Uint8List? _scelta;

  @override
  void initState() {
    super.initState();
    statoVoce = v['stato'] as String?;
  }

  @override
  void dispose() {
    for (final c in [soglia, tema, prezzo, prompt]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _genera() async {
    final t = prompt.text.trim();
    if (t.length < 3) return _avviso(context, 'Scrivi cosa vuoi nell\'immagine.');
    FocusScope.of(context).unfocus();
    setState(() { occupato = true; _proposte.clear(); });
    // 4 proposte, una dopo l'altra (la GPU ne fa una alla volta)
    for (var i = 0; i < 4; i++) {
      final (b, e) = await _immagineFlux(g, {'prompt': t, 'oggetto': tipo, 'rarita': rar, 'larghezza': 1024, 'altezza': 1024},
          (s) { if (mounted) setState(() => attesa = 'Proposta ${i + 1} di 4 · $s'); });
      if (!mounted) return;
      if (b == null) {
        _avviso(context, e!);
        break;
      }
      final pulita = await sfondoTrasparente(b);
      if (!mounted) return;
      setState(() { _proposte.add(pulita); _scelta ??= pulita; });
    }
    if (mounted) setState(() { occupato = false; attesa = null; });
  }

  @override
  Future<Map<String, dynamic>?> preparaVoce() async {
    if ((nome['it'] ?? '').isEmpty) { _avviso(context, 'Scrivi il nome del premio.'); return null; }
    if (_scelta != null) {
      setState(() => attesa = 'Carico l\'immagine…');
      final (imp, e) = await _carica(g, _scelta!);
      if (imp == null) { if (mounted) _avviso(context, e ?? 'Immagine non caricata.'); return null; }
      impronta = imp;
      _scelta = null;
    }
    if (impronta == null) { if (mounted) _avviso(context, 'Fai generare a Mira l\'immagine del premio.'); return null; }
    return {
      'tipo': tipo, 'nome': nome, 'come': come, 'rarita': rar, 'img': impronta, 'prompt': prompt.text.trim(),
      'regola': {'misura': misura, if (misura != 'manuale') 'soglia': int.tryParse(soglia.text.trim()) ?? 0, if (misura == 'tema') 'tema': tema.text.trim()},
      'dal': _iso(dal), 'al': _iso(al),
      'prezzo': vendita ? int.tryParse(prezzo.text.trim()) : null,
    };
  }

  @override
  Widget build(BuildContext context) {
    final pubblicato = statoVoce == 'pubblicato' || statoVoce == 'ritirato';
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('emporio'),backgroundColor: kInchiostro, title: Text(widget.id == null ? 'Nuovo premio' : 'Modifica premio', style: serif(21))),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        if (statoVoce != null) Text('Stato: $statoVoce', style: const TextStyle(color: kCiano)),
        _titoletto('Che premio è?'),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final (id, n, icona) in _tipi)
            ChoiceChip(
              avatar: Icon(icona, size: 18),
              label: Text(n),
              selected: tipo == id,
              onSelected: pubblicato ? null : (_) => setState(() => tipo = id),
            ),
        ]),
        const SizedBox(height: 14),
        CampoLingue(gioco: g, etichetta: 'Nome (italiano)', campo: 'nome', valori: nome),
        DropdownButtonFormField<String>(
          initialValue: rar,
          decoration: const InputDecoration(labelText: 'Rarità', border: OutlineInputBorder()),
          items: [for (final r in rarita) DropdownMenuItem(value: r, child: Text(r, style: TextStyle(color: coloreDiRarita(r))))],
          onChanged: (x) => setState(() => rar = x ?? rar),
        ),
        _titoletto('Come si vince'),
        DropdownButtonFormField<String>(
          initialValue: misura,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Regola', border: OutlineInputBorder()),
          items: [for (final (id, n) in _misure) DropdownMenuItem(value: id, child: Text(n, overflow: TextOverflow.ellipsis))],
          onChanged: (x) => setState(() => misura = x ?? misura),
        ),
        if (misura != 'manuale') ...[
          const SizedBox(height: 10),
          TextField(controller: soglia, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Quanti? (numero)', border: OutlineInputBorder())),
        ],
        if (misura == 'tema') ...[
          const SizedBox(height: 10),
          TextField(controller: tema, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Tema (es. natura, scienza)', border: OutlineInputBorder())),
        ],
        const SizedBox(height: 10),
        CampoLingue(gioco: g, etichetta: 'Cosa deve fare il giocatore (facoltativo, sennò lo scrive il gioco)', campo: 'come', valori: come, max: 120, righe: true),
        _Periodo(
          dal: dal, al: al, cambia: (a, b) => setState(() { dal = a; al = b; }),
          spiegazione: 'Periodo in cui si può vincere (o comprare). Fuori dal periodo resta a chi l\'ha già vinto.',
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: vendita,
          onChanged: (x) => setState(() => vendita = x),
          title: const Text('Anche in vendita nel negozio', style: TextStyle(color: kTesto)),
          subtitle: const Text('Se è spento, si può solo vincere giocando', style: TextStyle(color: kSmorto, fontSize: 12)),
        ),
        if (vendita)
          TextField(controller: prezzo, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Prezzo in monete', border: OutlineInputBorder())),
        _titoletto('Immagine di Mira'),
        TextField(
          controller: prompt,
          minLines: 2,
          maxLines: 4,
          maxLength: 800,
          enabled: !occupato,
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(
            labelText: 'Cosa vuoi nell\'immagine?',
            hintText: 'Es. una coppa di ghiaccio con una stella cometa sopra',
            border: OutlineInputBorder(),
          ),
        ),
        const Text('Mira usa sempre lo stesso stile della collezione (forma, luce, colori della rarità) e toglie lo sfondo.',
            style: TextStyle(color: kSmorto, fontSize: 12)),
        const SizedBox(height: 8),
        PulsanteOro(_proposte.isEmpty ? 'Genera 4 proposte' : 'Rigenera', onTap: occupato ? null : _genera),
        _attesa(attesa),
        if (_proposte.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Tocca quella che preferisci:', style: TextStyle(color: kTesto)),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 4,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            children: [
              for (final p in _proposte)
                GestureDetector(
                  onTap: () => setState(() => _scelta = p),
                  child: Container(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0xFF141832),
                        border: Border.all(color: identical(_scelta, p) ? kOro : const Color(0xFF3A3268), width: identical(_scelta, p) ? 2.4 : 1)),
                    padding: const EdgeInsets.all(4),
                    child: Image.memory(p, fit: BoxFit.contain),
                  ),
                ),
            ],
          ),
        ],
        if (_scelta != null || impronta != null) ...[
          _titoletto('Anteprima nella bacheca'),
          _AnteprimaBacheca(nome: nome['it'] ?? '', rarita: rar, immagine: _scelta, impronta: _scelta == null ? impronta : null, gioco: g,
              come: (come['it'] ?? '').isNotEmpty ? come['it']! : _comeAutomatico(misura, int.tryParse(soglia.text) ?? 0, tema.text)),
        ],
        _attesa(_proposte.isEmpty ? null : null),
        const SizedBox(height: 20),
        _Azioni(stato: statoVoce, occupato: occupato, salva: salva, elimina: statoVoce == 'bozza' ? elimina : null),
      ]),
    );
  }
}

String _comeAutomatico(String m, int s, String tema) => switch (m) {
      'manuale' => 'Premio speciale di Allusive',
      'risolti' => 'Risolvi $s enigmi',
      'partite' => 'Gioca $s partite',
      'serie' => 'Daily risolto $s giorni di fila',
      'perfetti' => '$s colpi perfetti',
      'pochiIndizi' => 'Risolvi $s enigmi con al massimo 2 indizi',
      'livello' => 'Raggiungi il livello $s',
      'grado' => 'Raggiungi il grado ${Progressi.gradi[s.clamp(0, Progressi.gradi.length - 1)].$2}',
      'stagioni' => 'Completa il pass in $s stagioni',
      'accessi' => 'Entra in Allusive $s giorni di fila',
      'stelleAvventura' => 'Raccogli $s stelle nell\'Avventura',
      'tema' => 'Risolvi $s enigmi del tema $tema',
      'partiteEvento' => 'Gioca $s partite durante l\'evento',
      _ => 'Risolvi $s enigmi durante l\'evento',
    };

/// Come apparirà il premio: tessera della bacheca (vinto e ancora da vincere) e banner dello sblocco.
class _AnteprimaBacheca extends StatelessWidget {
  final String nome, rarita, come;
  final Uint8List? immagine;
  final String? impronta;
  final Gioco gioco;
  const _AnteprimaBacheca({required this.nome, required this.rarita, required this.come, required this.immagine, required this.impronta, required this.gioco});

  Widget _img(double lato, {bool ombra = false}) {
    Widget i = immagine != null
        ? Image.memory(immagine!, width: lato, height: lato, fit: BoxFit.contain)
        : impronta != null
            ? SizedBox(width: lato, height: lato, child: _ImmagineServerDiretta(gioco: gioco, impronta: impronta!))
            : SizedBox(width: lato, height: lato);
    if (ombra) {
      i = Opacity(
        opacity: .35,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix([.3, .5, .1, 0, 0, .3, .5, .1, 0, 0, .3, .5, .1, 0, 0, 0, 0, 0, 1, 0]),
          child: i,
        ),
      );
    }
    return i;
  }

  Widget _tessera(bool vinto) {
    final c = coloreDiRarita(rarita);
    return Container(
      width: 110,
      height: 148,
      padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: const Color(0xFF141832),
        border: Border.all(color: vinto ? c.withValues(alpha: .7) : const Color(0xFF3A3268)),
      ),
      child: Column(children: [
        Expanded(child: Stack(alignment: Alignment.center, children: [_img(86, ombra: !vinto), if (!vinto) const Icon(Icons.lock_outline, color: kSmorto, size: 20)])),
        Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: vinto ? kTesto : kSmorto, fontSize: 12.5)),
        Text(rarita, style: TextStyle(color: c, fontSize: 11)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _tessera(true),
          const SizedBox(width: 10),
          _tessera(false),
          const SizedBox(width: 10),
          Expanded(child: Text('A sinistra: vinto.\nA destra: ancora da vincere.\n\n«$come»', style: const TextStyle(color: kSmorto, fontSize: 12.5))),
        ]),
        const SizedBox(height: 10),
        // banner dello sblocco, come lo vede il giocatore
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(colors: [Color(0xFF2B1F5C), Color(0xFF141832)]),
            border: Border.all(color: coloreDiRarita(rarita)),
          ),
          child: Row(children: [
            _img(54),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Nuovo premio!', style: TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                Text('$nome · $rarita', style: const TextStyle(color: kTesto)),
              ]),
            ),
          ]),
        ),
      ]);
}

class _ImmagineServerDiretta extends StatelessWidget {
  final Gioco gioco;
  final String impronta;
  const _ImmagineServerDiretta({required this.gioco, required this.impronta});
  static final _cache = <String, Future<Uint8List?>>{};
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
        future: _cache[impronta] ??= () async {
          try {
            final r = await gioco.server.get('/api/aspetto/img/$impronta', attesa: const Duration(seconds: 20));
            return r.statusCode == 200 ? r.bodyBytes : null;
          } catch (_) {
            return null;
          }
        }(),
        builder: (_, s) => s.data == null ? const Center(child: Icon(Icons.image_outlined, color: kSmorto)) : Image.memory(s.data!, fit: BoxFit.contain),
      );
}

// ------------------------------------------------------------------ editor skin

class EditorSkin extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  const EditorSkin({super.key, required this.gioco, this.id, this.voce});
  @override
  State<EditorSkin> createState() => _EditorSkinState();
}

class _EditorSkinState extends State<EditorSkin> with _Salvataggio {
  @override
  Gioco get g => widget.gioco;
  @override
  String? get idVoce => widget.id;

  late final v = widget.voce ?? const <String, dynamic>{};
  late String pers = '${v['personaggio'] ?? 'nyx'}';
  late String rar = '${v['rarita'] ?? 'Leggendaria'}';
  late final nome = Map<String, String>.from((v['nome'] as Map?) ?? const {});
  late bool evento = v['evento'] == true;
  late DateTime? dal = _dataDa(v['dal']), al = _dataDa(v['al']);
  late String modo = v['prezzo'] != null ? 'vendita' : ((v['regola'] as Map?)?['misura'] ?? 'manuale') == 'manuale' ? 'nessuno' : 'regola';
  late String misura = '${(v['regola'] as Map?)?['misura'] ?? 'vittorieEvento'}';
  late final soglia = TextEditingController(text: '${(v['regola'] as Map?)?['soglia'] ?? 10}');
  late final prezzo = TextEditingController(text: '${v['prezzo'] ?? 1200}');
  late final prompt = TextEditingController(text: '${v['prompt'] ?? ''}');
  // prove sulla A100 (7/12): a 0,75 l'abito cambia poco, a 0,85 il volto si perde; 0,8 con la
  // descrizione del personaggio tiene il volto e cambia l'abito
  double forza = .8;
  late final Map<String, String> impronte = Map<String, String>.from((v['pose'] as Map?) ?? const {});
  final Map<String, Uint8List> nuove = {}, originali = {};

  @override
  void initState() {
    super.initState();
    statoVoce = v['stato'] as String?;
    _caricaOriginali();
  }

  @override
  void dispose() {
    for (final c in [soglia, prezzo, prompt]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _caricaOriginali() async {
    originali.clear();
    for (final p in _pose) {
      try {
        // dal bundle dell'app, non da quello con le skin: serve il personaggio originale
        originali[p] = (await rootBundle.load('assets/grafica/personaggi/${pers}_$p.png')).buffer.asUint8List();
      } catch (_) { /* Ogni anteprima può usare solo le risorse disponibili. */ }
    }
    if (mounted) setState(() {});
  }

  Future<void> _genera() async {
    final t = prompt.text.trim();
    if (t.length < 3) return _avviso(context, 'Scrivi come vuoi vestire il personaggio.');
    FocusScope.of(context).unfocus();
    setState(() { occupato = true; nuove.clear(); });
    for (final p in _pose) {
      final o = originali[p];
      if (o == null) continue;
      final base = await _suFondoScuro(o);
      final (b, e) = await _immagineFlux(g, {
        'prompt': '${_nomePers(pers)}, ${_aspettoPers[pers] ?? 'the same character'}, same face, hair and pose, now: $t',
        'stile': false, 'trasparente': true, 'base': base64Encode(base), 'forza': forza, 'larghezza': 1024, 'altezza': 1024,
      }, (s) { if (mounted) setState(() => attesa = 'Posa ${_pose.indexOf(p) + 1} di 3 · $s'); });
      if (!mounted) return;
      if (b == null) {
        _avviso(context, e!);
        break;
      }
      final finale = await _skinConSagoma(b, o);
      if (!mounted) return;
      setState(() => nuove[p] = finale);
    }
    if (mounted) setState(() { occupato = false; attesa = null; });
  }

  @override
  Future<Map<String, dynamic>?> preparaVoce() async {
    if ((nome['it'] ?? '').isEmpty) { _avviso(context, 'Scrivi il nome della skin.'); return null; }
    for (final e in nuove.entries.toList()) {
      setState(() => attesa = 'Carico la posa ${e.key}…');
      final (imp, err) = await _carica(g, e.value);
      if (imp == null) { if (mounted) _avviso(context, err ?? 'Immagine non caricata.'); return null; }
      impronte[e.key] = imp;
      nuove.remove(e.key);
    }
    if (impronte['base'] == null) { if (mounted) _avviso(context, 'Fai disegnare a Mira la skin.'); return null; }
    return {
      'tipo': 'skin', 'personaggio': pers, 'nome': nome, 'rarita': rar, 'pose': impronte, 'evento': evento, 'prompt': prompt.text.trim(),
      'dal': _iso(dal), 'al': _iso(al),
      'regola': modo == 'regola' ? {'misura': misura, 'soglia': int.tryParse(soglia.text.trim()) ?? 0} : {'misura': 'manuale'},
      'prezzo': modo == 'vendita' ? int.tryParse(prezzo.text.trim()) : null,
    };
  }

  Widget _posa(String p) {
    final o = originali[p], n = nuove[p];
    Widget box(Widget c, String t) => Expanded(
          child: Column(children: [
            AspectRatio(aspectRatio: 1, child: Container(decoration: BoxDecoration(borderRadius: BorderRadius.circular(10), color: const Color(0xFF141832)), child: c)),
            Text(t, style: const TextStyle(color: kSmorto, fontSize: 11)),
          ]),
        );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(children: [
        box(o == null ? const SizedBox() : Image.memory(o), 'Originale · $p'),
        const SizedBox(width: 8),
        box(n != null ? Image.memory(n) : impronte[p] != null ? _ImmagineServerDiretta(gioco: g, impronta: impronte[p]!) : const Icon(Icons.auto_awesome, color: kSmorto), 'Skin · $p'),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pubblicato = statoVoce == 'pubblicato' || statoVoce == 'ritirato';
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('emporio'),backgroundColor: kInchiostro, title: Text(widget.id == null ? 'Nuova skin' : 'Modifica skin', style: serif(21))),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        if (statoVoce != null) Text('Stato: $statoVoce', style: const TextStyle(color: kCiano)),
        _titoletto('Personaggio'),
        Wrap(spacing: 8, runSpacing: 6, children: [
          for (final p in _personaggi)
            ChoiceChip(label: Text(p == 'aehtra' ? 'Surrexi' : _nomePers(p)), selected: pers == p, onSelected: pubblicato || occupato ? null : (_) {
              setState(() { pers = p; nuove.clear(); impronte.clear(); });
              _caricaOriginali();
            }),
        ]),
        const SizedBox(height: 14),
        CampoLingue(gioco: g, etichetta: 'Nome della skin (es. Nyx delle nevi)', campo: 'nome', valori: nome),
        DropdownButtonFormField<String>(
          initialValue: rar,
          decoration: const InputDecoration(labelText: 'Rarità', border: OutlineInputBorder()),
          items: [for (final r in rarita) DropdownMenuItem(value: r, child: Text(r, style: TextStyle(color: coloreDiRarita(r))))],
          onChanged: (x) => setState(() => rar = x ?? rar),
        ),
        _titoletto('Come la disegna Mira'),
        TextField(
          controller: prompt,
          minLines: 2,
          maxLines: 4,
          maxLength: 600,
          enabled: !occupato,
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(labelText: 'Cosa cambia?', hintText: 'Es. cappuccio rosso con bordo di pelliccia bianca e fiocchi di neve', border: OutlineInputBorder()),
        ),
        Row(children: [
          const Text('Quanto cambiare', style: TextStyle(color: kTesto)),
          Expanded(
            child: Slider(value: forza, min: .7, max: .85, divisions: 3, label: forza <= .7 ? 'Poco' : forza >= .85 ? 'Tanto (il volto può cambiare)' : 'Medio', onChanged: occupato ? null : (x) => setState(() => forza = x)),
          ),
        ]),
        const Text('Mira parte dal personaggio originale, così la faccia resta riconoscibile. Più cambi, più la skin è diversa (e rischia di somigliare meno).',
            style: TextStyle(color: kSmorto, fontSize: 12)),
        const SizedBox(height: 8),
        PulsanteOro(nuove.isEmpty && impronte.isEmpty ? 'Disegna le 3 pose' : 'Ridisegna', onTap: occupato || originali.isEmpty ? null : _genera),
        _attesa(attesa),
        const SizedBox(height: 8),
        for (final p in _pose) _posa(p),
        _titoletto('Quando si vede'),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: evento,
          onChanged: (x) => setState(() => evento = x),
          title: const Text('Skin dell\'evento: la vedono tutti', style: TextStyle(color: kTesto)),
          subtitle: const Text('Nel periodo scelto il personaggio appare così a tutti i giocatori, poi torna normale da solo.',
              style: TextStyle(color: kSmorto, fontSize: 12)),
        ),
        _Periodo(dal: dal, al: al, cambia: (a, b) => setState(() { dal = a; al = b; }),
            spiegazione: evento ? 'Periodo dell\'evento (obbligatorio).' : 'Periodo in cui si può vincere o comprare (facoltativo).'),
        _titoletto('Da tenere per sempre'),
        DropdownButtonFormField<String>(
          initialValue: modo,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Il giocatore può tenerla e indossarla', border: OutlineInputBorder()),
          items: const [
            DropdownMenuItem(value: 'nessuno', child: Text('Solo se gliela regalo io')),
            DropdownMenuItem(value: 'regola', child: Text('Vincendola con una regola')),
            DropdownMenuItem(value: 'vendita', child: Text('Comprandola nel negozio')),
          ],
          onChanged: (x) => setState(() => modo = x ?? modo),
        ),
        if (modo == 'regola') ...[
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: misura,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Regola', border: OutlineInputBorder()),
            items: [for (final (id, n) in _misure.skip(1)) DropdownMenuItem(value: id, child: Text(n, overflow: TextOverflow.ellipsis))],
            onChanged: (x) => setState(() => misura = x ?? misura),
          ),
          const SizedBox(height: 10),
          TextField(controller: soglia, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Quanti? (numero)', border: OutlineInputBorder())),
        ],
        if (modo == 'vendita') ...[
          const SizedBox(height: 10),
          TextField(controller: prezzo, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Prezzo in monete', border: OutlineInputBorder())),
        ],
        const SizedBox(height: 20),
        _Azioni(stato: statoVoce, occupato: occupato, salva: salva, elimina: statoVoce == 'bozza' ? elimina : null),
      ]),
    );
  }
}

// ------------------------------------------------------------------ editor bundle

/// Gli oggetti che si possono mettere in un bundle (mai i titoli).
List<(String, String)> _oggettiBundle() => [
      for (final s in SkinOrbe.tutte) if (s.prezzo > 0) (s.id, 'Orbe ${s.nome}'),
      for (final s in SfondoGioco.tutti) if (s.prezzo > 0) (s.id, 'Sfondo ${s.nome}'),
      for (final c in Cornice.tutte) if (c.prezzo > 0) (c.id, 'Cornice ${c.nome}'),
      for (final r in Ritratto.tutti) if (r.prezzo > 0) (r.id, 'Ritratto ${r.nome}'),
      for (final e in AspettoRemoto.premi.entries)
        if (e.value['stato'] == 'pubblicato') (e.key, nomeOggettoStudio(e.key)),
    ];

class EditorBundle extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  const EditorBundle({super.key, required this.gioco, this.id, this.voce});
  @override
  State<EditorBundle> createState() => _EditorBundleState();
}

class _EditorBundleState extends State<EditorBundle> with _Salvataggio {
  @override
  Gioco get g => widget.gioco;
  @override
  String? get idVoce => widget.id;
  @override
  bool get isBundle => true;

  late final v = widget.voce ?? const <String, dynamic>{};
  late final nome = Map<String, String>.from((v['nome'] as Map?) ?? const {});
  late final descr = Map<String, String>.from((v['descrizione'] as Map?) ?? const {});
  late final contenuto = [for (final c in (v['contenuto'] as List? ?? const [])) Map<String, dynamic>.from(c as Map)];
  late final prezzo = TextEditingController(text: '${v['prezzo'] ?? 1000}');
  late final valore = TextEditingController(text: v['valore'] == null ? '' : '${v['valore']}');
  late final prompt = TextEditingController(text: '${v['prompt'] ?? ''}');
  late DateTime? dal = _dataDa(v['dal']), al = _dataDa(v['al']);
  late bool unaVolta = v['limite'] == 1;
  late String? impronta = v['img'] as String?;
  Uint8List? _img;
  final _oggetti = _oggettiBundle();

  @override
  void initState() {
    super.initState();
    statoVoce = v['stato'] as String?;
  }

  @override
  void dispose() {
    for (final c in [prezzo, valore, prompt]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _genera() async {
    final t = prompt.text.trim();
    if (t.length < 3) return _avviso(context, 'Scrivi cosa vuoi nell\'immagine del bundle.');
    FocusScope.of(context).unfocus();
    setState(() => occupato = true);
    final (b, e) = await _immagineFlux(g, {'prompt': t, 'oggetto': 'bundle', 'larghezza': 1024, 'altezza': 1024},
        (s) { if (mounted) setState(() => attesa = s); });
    if (!mounted) return;
    if (b != null) {
      final pulita = await sfondoTrasparente(b);
      if (!mounted) return;
      setState(() => _img = pulita);
    } else {
      _avviso(context, e!);
    }
    setState(() { occupato = false; attesa = null; });
  }

  Future<void> _aggiungi() async {
    final scelta = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      backgroundColor: kInchiostro,
      builder: (c) => ListView(children: [
        ListTile(leading: const MedaglioneCeleste(icona: Icons.confirmation_number_outlined), title: const Text('Gettoni indizio'), onTap: () => Navigator.pop(c, {'tipo': 'gettoni', 'n': 5})),
        ListTile(leading: const MedaglioneCeleste(icona: Icons.shield_outlined), title: const Text('Scudi serie (massimo 3 a testa)'), onTap: () => Navigator.pop(c, {'tipo': 'scudi', 'n': 1})),
        const Divider(),
        for (final (id, n) in _oggetti)
          if (!contenuto.any((x) => x['id'] == id)) ListTile(title: Text(n), onTap: () => Navigator.pop(c, {'tipo': 'oggetto', 'id': id})),
      ]),
    );
    if (scelta != null) setState(() => contenuto.add(scelta));
  }

  @override
  Future<Map<String, dynamic>?> preparaVoce() async {
    if ((nome['it'] ?? '').isEmpty) { _avviso(context, 'Scrivi il nome del bundle.'); return null; }
    if (contenuto.isEmpty) { _avviso(context, 'Aggiungi almeno una cosa nel bundle.'); return null; }
    if (_img != null) {
      setState(() => attesa = 'Carico l\'immagine…');
      final (imp, e) = await _carica(g, _img!);
      if (imp == null) { if (mounted) _avviso(context, e ?? 'Immagine non caricata.'); return null; }
      impronta = imp;
      _img = null;
    }
    if (impronta == null) { if (mounted) _avviso(context, 'Fai generare a Mira l\'immagine del bundle.'); return null; }
    return {
      'nome': nome, 'descrizione': descr, 'img': impronta, 'contenuto': contenuto, 'prompt': prompt.text.trim(),
      'prezzo': int.tryParse(prezzo.text.trim()), 'valore': int.tryParse(valore.text.trim()),
      'dal': _iso(dal), 'al': _iso(al), 'limite': unaVolta ? 1 : null,
    };
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        appBar: AppBar(flexibleSpace: const FasciaStudio('emporio'),backgroundColor: kInchiostro, title: Text(widget.id == null ? 'Nuovo bundle' : 'Modifica bundle', style: serif(21))),
        body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
          if (statoVoce != null) Text('Stato: ${statoVoce == 'pubblicato' ? 'in vendita' : statoVoce}', style: const TextStyle(color: kCiano)),
          const SizedBox(height: 8),
          CampoLingue(gioco: g, etichetta: 'Nome del bundle (es. Scrigno di Natale)', campo: 'nome', valori: nome),
          CampoLingue(gioco: g, etichetta: 'Descrizione breve (facoltativa)', campo: 'descrizione', valori: descr, max: 160, righe: true),
          _titoletto('Cosa c\'è dentro'),
          for (final (i, c) in contenuto.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(c['tipo'] == 'oggetto' ? nomeOggettoStudio('${c['id']}') : c['tipo'] == 'gettoni' ? 'Gettoni indizio' : 'Scudi serie',
                  style: const TextStyle(color: kTesto)),
              subtitle: c['tipo'] == 'oggetto'
                  ? null
                  : Row(children: [
                      IconButton(tooltip: '−1', onPressed: () => setState(() => c['n'] = math.max(1, (c['n'] as int) - 1)), icon: const Icon(Icons.remove_circle_outline)),
                      Text('${c['n']}', style: const TextStyle(color: kTesto, fontSize: 16)),
                      IconButton(tooltip: '+1', onPressed: () => setState(() => c['n'] = (c['n'] as int) + 1), icon: const Icon(Icons.add_circle_outline)),
                    ]),
              trailing: IconButton(tooltip: tr('Rimuovi'), onPressed: () => setState(() => contenuto.removeAt(i)), icon: const Icon(Icons.close, color: kSmorto)),
            ),
          OutlinedButton.icon(onPressed: _aggiungi, icon: const Icon(Icons.add), label: const Text('Aggiungi')),
          const Text('I titoli non si possono mettere nei bundle: si meritano giocando.', style: TextStyle(color: kSmorto, fontSize: 12)),
          _titoletto('Prezzo'),
          Row(children: [
            Expanded(child: TextField(controller: prezzo, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
                decoration: const InputDecoration(labelText: 'Prezzo in monete', border: OutlineInputBorder()))),
            const SizedBox(width: 10),
            Expanded(child: TextField(controller: valore, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
                decoration: const InputDecoration(labelText: 'Prezzo pieno (facoltativo)', helperText: 'Per mostrare lo sconto', border: OutlineInputBorder()))),
          ]),
          const SizedBox(height: 10),
          _Periodo(dal: dal, al: al, cambia: (a, b) => setState(() { dal = a; al = b; }), spiegazione: 'Periodo di vendita (es. solo a Natale).'),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: unaVolta,
            onChanged: (x) => setState(() => unaVolta = x),
            title: const Text('Una volta sola per giocatore', style: TextStyle(color: kTesto)),
          ),
          _titoletto('Immagine di Mira'),
          TextField(
            controller: prompt,
            minLines: 2,
            maxLines: 4,
            maxLength: 800,
            enabled: !occupato,
            style: const TextStyle(color: kTesto),
            decoration: const InputDecoration(labelText: 'Cosa vuoi nell\'immagine?', hintText: 'Es. uno scrigno dorato aperto con una cornice e gettoni luminosi', border: OutlineInputBorder()),
          ),
          PulsanteOro(_img == null && impronta == null ? 'Genera immagine' : 'Rigenera', onTap: occupato ? null : _genera),
          _attesa(attesa),
          if (_img != null || impronta != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Center(
                child: SizedBox(
                  width: 180,
                  height: 180,
                  child: _img != null ? Image.memory(_img!) : _ImmagineServerDiretta(gioco: g, impronta: impronta!),
                ),
              ),
            ),
          const SizedBox(height: 20),
          _Azioni(stato: statoVoce, occupato: occupato, salva: salva, elimina: statoVoce == 'bozza' ? elimina : null, bundle: true),
        ]),
      );
}

// ------------------------------------------------------------------ sfondi e ritratti (fase 2)

/// Fase 2 dello Studio (7/12/2026): sfondi del profilo (anche animati con un video LTX sulla A100) e
/// ritratti creati con l'IA, da vendere nel negozio a monete del gioco (o da far vincere).
class EditorScena extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  final String tipo; // sfondo | ritratto
  const EditorScena({super.key, required this.gioco, this.id, this.voce, this.tipo = 'sfondo'});
  @override
  State<EditorScena> createState() => _EditorScenaState();
}

class _EditorScenaState extends State<EditorScena> with _Salvataggio {
  @override
  Gioco get g => widget.gioco;
  @override
  String? get idVoce => widget.id;

  late final v = widget.voce ?? const <String, dynamic>{};
  late final String tipo = '${v['tipo'] ?? widget.tipo}';
  bool get sfondo => tipo == 'sfondo';
  late String rar = '${v['rarita'] ?? 'Epica'}';
  late final nome = Map<String, String>.from((v['nome'] as Map?) ?? const {});
  late DateTime? dal = _dataDa(v['dal']), al = _dataDa(v['al']);
  late bool vendita = v['prezzo'] != null || v.isEmpty;
  late final prezzo = TextEditingController(text: '${v['prezzo'] ?? (tipo == 'sfondo' ? 1500 : 800)}');
  late final prompt = TextEditingController(text: '${v['prompt'] ?? ''}');
  final movimento = TextEditingController();
  late String? impronta = v['img'] as String?;
  late String? improntaVideo = v['video'] as String?;
  final _proposte = <Uint8List>[];
  Uint8List? _scelta, _video;
  File? _fileVideo;

  @override
  void initState() {
    super.initState();
    statoVoce = v['stato'] as String?;
  }

  @override
  void dispose() {
    for (final c in [prezzo, prompt, movimento]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _genera() async {
    final t = prompt.text.trim();
    if (t.length < 3) return _avviso(context, 'Scrivi cosa vuoi nell\'immagine.');
    FocusScope.of(context).unfocus();
    setState(() { occupato = true; _proposte.clear(); });
    for (var i = 0; i < 3; i++) {
      final (b, e) = await _immagineFlux(g, {'prompt': t, 'oggetto': tipo, 'rarita': rar, 'larghezza': sfondo ? 720 : 1024, 'altezza': sfondo ? 1280 : 1024},
          (s) { if (mounted) setState(() => attesa = 'Proposta ${i + 1} di 3 · $s'); });
      if (!mounted) return;
      if (b == null) {
        _avviso(context, e!);
        break;
      }
      setState(() { _proposte.add(b); _scelta ??= b; });
    }
    if (mounted) setState(() { occupato = false; attesa = null; });
  }

  /// L'immagine scelta (o quella già salvata) come base per il video.
  Future<Uint8List?> _immagineScelta() async {
    if (_scelta != null) return _scelta;
    if (impronta == null) return null;
    try {
      final r = await g.server.get('/api/aspetto/img/$impronta', attesa: const Duration(seconds: 20));
      return r.statusCode == 200 ? r.bodyBytes : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> _anima() async {
    final base = await _immagineScelta();
    if (base == null) return _avviso(context, 'Prima scegli l\'immagine dello sfondo.');
    FocusScope.of(context).unfocus();
    setState(() { occupato = true; attesa = 'Mando l\'immagine a Mira per il video…'; });
    var (j, e) = await _post(g, 'studio-genera-video', {'immagine': base64Encode(base), 'prompt': movimento.text.trim(), 'secondi': 4}, secondi: 200);
    final inizio = DateTime.now();
    while (e == null && j != null && j['_stato'] == 202 && DateTime.now().difference(inizio).inMinutes < 25) {
      final davanti = (j['davanti'] as num?)?.toInt() ?? 0;
      if (mounted) {
        setState(() => attesa = davanti > 0
            ? 'Il video è in coda ($davanti prima di lui): parte quando la macchina è libera.'
            : 'Mira sta animando lo sfondo… di solito 1-2 minuti, la prima volta anche 5.');
      }
      await Future<void>.delayed(const Duration(seconds: 20));
      (j, e) = await _post(g, 'studio-genera-video', {'lavoro': j['lavoro']}, secondi: 200);
    }
    if (!mounted) return;
    if (e != null || j == null || j['video'] is! String) {
      setState(() { occupato = false; attesa = null; });
      return _avviso(context, e ?? 'Il video non è arrivato: riprova.');
    }
    final b = base64Decode(j['video'] as String);
    File? f;
    try {
      f = File('${(await getTemporaryDirectory()).path}/studio_${DateTime.now().millisecondsSinceEpoch}.mp4');
      await f.writeAsBytes(b);
    } catch (_) {
      f = null;
    }
    if (!mounted) return;
    setState(() { _video = b; _fileVideo = f; improntaVideo = null; occupato = false; attesa = null; });
  }

  @override
  Future<Map<String, dynamic>?> preparaVoce() async {
    if ((nome['it'] ?? '').isEmpty) { _avviso(context, 'Scrivi il nome.'); return null; }
    if (_scelta != null) {
      setState(() => attesa = 'Carico l\'immagine…');
      final (imp, e) = await _carica(g, _scelta!);
      if (imp == null) { if (mounted) _avviso(context, e ?? 'Immagine non caricata.'); return null; }
      impronta = imp;
      _scelta = null;
    }
    if (impronta == null) { if (mounted) _avviso(context, 'Fai generare a Mira l\'immagine.'); return null; }
    if (_video != null) {
      setState(() => attesa = 'Carico il video…');
      final (j, e) = await _post(g, 'studio-carica-immagine', {'video': base64Encode(_video!)});
      if (j?['impronta'] is! String) { if (mounted) _avviso(context, e ?? 'Video non caricato.'); return null; }
      improntaVideo = j!['impronta'] as String;
      _video = null;
    }
    return {
      'tipo': tipo, 'nome': nome, 'rarita': rar, 'img': impronta, if (sfondo && improntaVideo != null) 'video': improntaVideo,
      'prompt': prompt.text.trim(), 'regola': {'misura': 'manuale'},
      'dal': _iso(dal), 'al': _iso(al),
      'prezzo': vendita ? int.tryParse(prezzo.text.trim()) : null,
    };
  }

  Widget _immagine(Uint8List? b, {BoxFit fit = BoxFit.cover}) =>
      b != null ? Image.memory(b, fit: fit) : impronta != null ? _ImmagineServerDiretta(gioco: g, impronta: impronta!) : const SizedBox.shrink();

  @override
  Widget build(BuildContext context) {
    final ratio = sfondo ? 9 / 16 : 1.0;
    final haVideo = _fileVideo != null || improntaVideo != null;
    return Scaffold(
      backgroundColor: kInchiostro,
      appBar: AppBar(flexibleSpace: const FasciaStudio('emporio'),backgroundColor: kInchiostro, title: Text('${widget.id == null ? 'Nuovo' : 'Modifica'} ${sfondo ? 'sfondo' : 'ritratto'}', style: serif(21))),
      body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.fromLTRB(16, 8, 16, 40), children: [
        if (statoVoce != null) Text('Stato: $statoVoce', style: const TextStyle(color: kCiano)),
        Text(sfondo
            ? 'Sfondo del profilo: un\'immagine verticale, e se vuoi Mira la anima con un video breve (solo sulla A100, quando è libera).'
            : 'Ritratto: l\'avatar che il giocatore mostra nel profilo e nelle partite.',
            style: const TextStyle(color: kSmorto, height: 1.4)),
        const SizedBox(height: 12),
        CampoLingue(gioco: g, etichetta: 'Nome (italiano)', campo: 'nome', valori: nome),
        DropdownButtonFormField<String>(
          initialValue: rar,
          decoration: const InputDecoration(labelText: 'Rarità', border: OutlineInputBorder()),
          items: [for (final r in rarita) DropdownMenuItem(value: r, child: Text(r, style: TextStyle(color: coloreDiRarita(r))))],
          onChanged: (x) => setState(() => rar = x ?? rar),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: vendita,
          onChanged: (x) => setState(() => vendita = x),
          title: const Text('In vendita nel negozio', style: TextStyle(color: kTesto)),
          subtitle: const Text('Se è spento, lo dai tu (regalo, tornei, eventi)', style: TextStyle(color: kSmorto, fontSize: 12)),
        ),
        if (vendita)
          TextField(controller: prezzo, keyboardType: TextInputType.number, style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(labelText: 'Prezzo in monete del gioco', border: OutlineInputBorder())),
        _Periodo(
          dal: dal, al: al, cambia: (a, b) => setState(() { dal = a; al = b; }),
          spiegazione: 'Periodo in cui si può comprare. Dopo resta a chi l\'ha già preso.',
        ),
        _titoletto('Immagine di Mira'),
        TextField(
          controller: prompt,
          minLines: 2,
          maxLines: 4,
          maxLength: 800,
          enabled: !occupato,
          style: const TextStyle(color: kTesto),
          decoration: InputDecoration(
            labelText: 'Cosa vuoi nell\'immagine?',
            hintText: sfondo ? 'Es. un lago ghiacciato sotto una nebulosa a forma di stella, neve che cade' : 'Es. una volpe di luce con un cappello da mago',
            border: const OutlineInputBorder(),
          ),
        ),
        PulsanteOro(_proposte.isEmpty ? 'Genera 3 proposte' : 'Rigenera', onTap: occupato ? null : _genera),
        _attesa(attesa),
        if (_proposte.isNotEmpty) ...[
          const SizedBox(height: 10),
          const Text('Tocca quella che preferisci:', style: TextStyle(color: kTesto)),
          const SizedBox(height: 6),
          Row(children: [
            for (final p in _proposte)
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() { _scelta = p; _video = null; _fileVideo = null; improntaVideo = null; }),
                  child: Container(
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: identical(_scelta, p) ? kOro : const Color(0xFF3A3268), width: identical(_scelta, p) ? 2.4 : 1)),
                    child: AspectRatio(aspectRatio: ratio, child: Image.memory(p, fit: BoxFit.cover)),
                  ),
                ),
              ),
          ]),
        ],
        if (_scelta != null || impronta != null) ...[
          _titoletto('Anteprima'),
          Center(
            child: SizedBox(
              width: sfondo ? 200 : 160,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: AspectRatio(
                  aspectRatio: ratio,
                  child: haVideo
                      ? SfondoAnimato(file: _fileVideo, impronta: _fileVideo == null ? improntaVideo : null, immagine: _immagine(_scelta))
                      : _immagine(_scelta),
                ),
              ),
            ),
          ),
          if (sfondo) ...[
            const SizedBox(height: 14),
            TextField(
              controller: movimento,
              enabled: !occupato,
              style: const TextStyle(color: kTesto),
              decoration: const InputDecoration(
                labelText: 'Come si muove? (facoltativo)',
                hintText: 'Es. la neve cade piano e la nebulosa pulsa',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: occupato ? null : _anima,
              icon: const Icon(Icons.movie_filter_outlined),
              label: Text(haVideo ? 'Rifai l\'animazione' : 'Anima con Mira (video di 4 secondi)'),
            ),
            if (haVideo)
              TextButton(
                onPressed: occupato ? null : () => setState(() { _video = null; _fileVideo = null; improntaVideo = null; }),
                child: const Text('Togli l\'animazione (resta l\'immagine ferma)'),
              ),
            const Text('Nel gioco l\'animazione ha sempre la scritta «Animazione creata con IA» (lo chiede la licenza di LTX). '
                'Con la grafica Eco o il telefono caldo resta l\'immagine ferma.',
                style: TextStyle(color: kSmorto, fontSize: 12)),
          ],
        ],
        const SizedBox(height: 20),
        _Azioni(stato: statoVoce, occupato: occupato, salva: salva, elimina: statoVoce == 'bozza' ? elimina : null),
      ]),
    );
  }
}

// ---- usati anche da «Home, avvisi e pagine» (admin_contenuti.dart)
typedef PeriodoAdmin = _Periodo;
Future<(Map<String, dynamic>?, String?)> postAdmin(Gioco g, String rotta, Map<String, dynamic> dati, {int secondi = 60}) =>
    _post(g, rotta, dati, secondi: secondi);
Future<(String?, String?)> caricaImmagineAdmin(Gioco g, Uint8List b) => _carica(g, b);
DateTime? dataAdmin(Object? x) => _dataDa(x);
String? isoAdmin(DateTime? d) => _iso(d);
void avvisoAdmin(BuildContext context, String t) => _avviso(context, t);
Future<bool> confermaAdmin(BuildContext context, String titolo, String testo, String si) => _conferma(context, titolo, testo, si);
