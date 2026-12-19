import '../widget/fascia_studio.dart';
import 'dart:convert';
import 'dart:math' as math;

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../servizi/aspetto_remoto.dart';
import '../servizi/contenuti_server.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'admin_studio.dart';

/// Pannello admin · «Home e avvisi» (15/12/2026): cose del gioco che si cambiano dal pannello,
/// senza una nuova versione dell'app e senza passare da Apple.
/// - Avvisi: riquadri in cima alla Home (6 lingue, date, tasto che apre una parte del gioco);
/// - Pagine: schermate semplici fatte di titoli, testi, immagini e tasti;
/// - Ordine: cosa compare e in che ordine nella Home, nel menu e nelle Modalità.
/// Tutto si salva come regola del manifesto (`avviso.<id>`, `pagina.<id>`, `ordine.*`, `nascosti.*`).
class ContenutiAdmin extends StatefulWidget {
  final Gioco gioco;
  /// Solo per le prove: regole già lette (niente rete).
  final Map<String, dynamic>? regoleProva;
  const ContenutiAdmin({super.key, required this.gioco, this.regoleProva});
  @override
  State<ContenutiAdmin> createState() => _ContenutiAdminState();
}

class _ContenutiAdminState extends State<ContenutiAdmin> {
  Map<String, dynamic>? _regole;
  String? _errore;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _leggi();
  }

  Future<void> _leggi() async {
    if (widget.regoleProva != null) {
      _regole = widget.regoleProva;
      return;
    }
    if (_errore != null) setState(() => _errore = null);
    final (j, e) = await postAdmin(g, 'aspetto', {}, secondi: 20);
    if (!mounted) return;
    final m = j?['manifesto'];
    // Un fallimento di rete non equivale a un manifesto vuoto. Evitare di
    // offrire i valori di base come se fossero quelli attualmente pubblicati.
    if (e != null || m is! Map || (m['regole'] != null && m['regole'] is! Map)) {
      setState(() {
        _errore = e ?? 'Impossibile leggere le impostazioni pubblicate.';
        _regole = null;
      });
      return;
    }
    setState(() {
      _regole = Map<String, dynamic>.from(m['regole'] as Map? ?? {});
    });
    // il pannello stesso vede subito le modifiche (anteprima nella Home dell'admin)
    await AspettoRemoto.aggiorna();
  }

  Map<String, Map<String, dynamic>> _con(String prefisso) => {
        for (final e in (_regole ?? const {}).entries)
          if (e.key.startsWith(prefisso) && e.value is Map) e.key.substring(prefisso.length): Map<String, dynamic>.from(e.value as Map),
      };

  Future<void> _apri(Widget pagina) async {
    final cambiato = await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => pagina));
    if (mounted && cambiato == true) await _leggi();
  }

  @override
  Widget build(BuildContext context) {
    if (_errore != null) {
      return ListView(padding: const EdgeInsets.all(14), children: [
        ErroreCaricamento(_errore!, riprova: _leggi),
      ]);
    }
    if (_regole == null) return const Center(child: AttesaCeleste(lato: 36, colore: kOro));
    final avvisi = _con('avviso.'), pagine = _con('pagina.');
    return DefaultTabController(
      length: 4,
      child: Column(children: [
        const TabBar(isScrollable: true, tabs: [Tab(text: 'Avvisi'), Tab(text: 'Pagine'), Tab(text: 'Ordine'), Tab(text: 'Prezzi e premi')]),
        Expanded(
          child: TabBarView(children: [
            _elenco(
              spiegazione: 'Riquadri in cima alla Home di tutti i giocatori. Scrivi in italiano e tocca «Traduci da solo» '
                  'per le altre 5 lingue. Arrivano in pochi minuti, senza una nuova versione dell\'app.',
              nuovo: 'Nuovo avviso',
              voci: avvisi,
              titolo: (v) => ContenutiServer.nellaLingua((v['valore'] as Map?)?['titolo']) ?? ContenutiServer.nellaLingua((v['valore'] as Map?)?['testo']) ?? '',
              apri: (id, v) => _apri(_EditorAvviso(gioco: g, id: id, voce: v, pagine: pagine)),
            ),
            _elenco(
              spiegazione: 'Schermate semplici (guide, regole di un evento, «come si gioca»). Si aprono dal tasto di un avviso '
                  'o di un\'altra pagina.',
              nuovo: 'Nuova pagina',
              voci: pagine,
              titolo: (v) => ContenutiServer.nellaLingua((v['valore'] as Map?)?['titolo']) ?? '',
              apri: (id, v) => _apri(_EditorPagina(gioco: g, id: id, voce: v, pagine: pagine)),
            ),
            _Ordine(gioco: g, regole: _regole!, salvato: _leggi),
            _Prezzi(gioco: g, regole: _regole!, salvato: _leggi),
          ]),
        ),
      ]),
    );
  }

  Widget _elenco({required String spiegazione, required String nuovo, required Map<String, Map<String, dynamic>> voci,
          required String Function(Map<String, dynamic>) titolo, required void Function(String? id, Map<String, dynamic>? v) apri}) =>
      ListView(padding: const EdgeInsets.all(14), children: [
        Text(spiegazione, style: const TextStyle(color: kSmorto)),
        const SizedBox(height: 10),
        FilledButton.icon(onPressed: () => apri(null, null), icon: const Icon(Icons.add), label: Text(nuovo)),
        const SizedBox(height: 10),
        if (voci.isEmpty) const Text('Ancora nessuno.', style: TextStyle(color: kSmorto)),
        for (final e in voci.entries)
          Card(
            child: ListTile(
              title: Text(titolo(e.value).isEmpty ? e.key : titolo(e.value)),
              subtitle: Text(_stato(e.value)),
              trailing: const Icon(Icons.edit),
              onTap: () => apri(e.key, e.value),
            ),
          ),
      ]);

  String _stato(Map<String, dynamic> v) {
    final dal = dataAdmin(v['dal']), al = dataAdmin(v['al']), ora = DateTime.now();
    final spento = (v['valore'] as Map?)?['attivo'] == false;
    String d(DateTime x) => '${x.day}/${x.month}/${x.year}';
    final quando = [if (dal != null) 'dal ${d(dal)}', if (al != null) 'fino al ${d(al.subtract(const Duration(days: 1)))}'].join(' ');
    final visibile = !spento && (dal == null || !ora.isBefore(dal)) && (al == null || ora.isBefore(al));
    return '${spento ? 'Spento' : visibile ? 'Visibile adesso' : (al != null && !ora.isBefore(al)) ? 'Finito' : 'In arrivo'}'
        '${quando.isEmpty ? '' : ' · $quando'}';
  }
}

// ------------------------------------------------------------------ destinazioni dei tasti

/// Scelta di dove porta un tasto: nessuno, una parte del gioco, una pagina o un link.
class _SceltaDestinazione extends StatelessWidget {
  final String? valore;
  final Map<String, Map<String, dynamic>> pagine;
  final ValueChanged<String?> cambia;
  final bool anchenessuno;
  const _SceltaDestinazione({required this.valore, required this.pagine, required this.cambia, this.anchenessuno = true});

  @override
  Widget build(BuildContext context) {
    final voci = <String, String>{
      if (anchenessuno) '': 'Nessun tasto',
      ...ContenutiServer.destinazioni,
      for (final e in pagine.entries)
        'pagina:${e.key}': 'Pagina: ${ContenutiServer.nellaLingua((e.value['valore'] as Map?)?['titolo']) ?? e.key}',
      'link': 'Un sito (link https)',
    };
    final link = valore != null && valore!.startsWith('https://');
    final scelto = link ? 'link' : (voci.containsKey(valore ?? '') ? (valore ?? '') : '');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      DropdownButtonFormField<String>(
        initialValue: scelto,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Il tasto apre', border: OutlineInputBorder()),
        items: [for (final e in voci.entries) DropdownMenuItem(value: e.key, child: Text(e.value, overflow: TextOverflow.ellipsis))],
        onChanged: (v) => cambia(v == 'link' ? 'https://' : (v == null || v.isEmpty ? null : v)),
      ),
      if (link || scelto == 'link')
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: TextFormField(
            initialValue: valore,
            decoration: const InputDecoration(labelText: 'Link (deve iniziare con https://)', border: OutlineInputBorder()),
            onChanged: cambia,
          ),
        ),
    ]);
  }
}

Map<String, String> _lingue(Object? x) => {
      if (x is Map) for (final e in x.entries) if (e.value is String) '${e.key}': e.value as String,
      if (x is String) 'it': x,
    };

Map<String, String>? _pulito(Map<String, String> m) {
  final out = {for (final e in m.entries) if (e.value.trim().isNotEmpty) e.key: e.value.trim()};
  return out.isEmpty ? null : out;
}

String _nuovoId(String base) {
  final s = base.toLowerCase().replaceAll(RegExp(r'[àá]'), 'a').replaceAll(RegExp(r'[èé]'), 'e').replaceAll(RegExp(r'[ìí]'), 'i')
      .replaceAll(RegExp(r'[òó]'), 'o').replaceAll(RegExp(r'[ùú]'), 'u').replaceAll(RegExp(r'[^a-z0-9]+'), '_');
  final corto = s.replaceAll(RegExp(r'^_+|_+$'), '');
  return '${corto.isEmpty ? 'voce' : corto.substring(0, math.min(24, corto.length))}_${DateTime.now().millisecondsSinceEpoch % 100000}';
}

Future<bool> _salvaRegola(BuildContext context, Gioco g, String chiave, Object valore, DateTime? dal, DateTime? al) async {
  final (_, e) = await postAdmin(g, 'aspetto-regola', {'tipo': 'regola', 'chiave': chiave, 'valore': valore, 'dal': isoAdmin(dal), 'al': isoAdmin(al)});
  if (!context.mounted) return false;
  avvisoAdmin(context, e ?? 'Salvato: i giocatori lo vedono entro pochi minuti.');
  return e == null;
}

Future<bool> _togliRegola(BuildContext context, Gioco g, String chiave, String cosa) async {
  if (!await confermaAdmin(context, 'Eliminare $cosa?', 'Sparisce per tutti i giocatori.', 'Elimina')) return false;
  final (_, e) = await postAdmin(g, 'aspetto-ripristina', {'tipo': 'regola', 'chiave': chiave});
  if (!context.mounted) return false;
  avvisoAdmin(context, e ?? 'Eliminato.');
  return e == null;
}

// ------------------------------------------------------------------ avvisi

class _EditorAvviso extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  final Map<String, Map<String, dynamic>> pagine;
  const _EditorAvviso({required this.gioco, required this.id, required this.voce, required this.pagine});
  @override
  State<_EditorAvviso> createState() => _EditorAvvisoState();
}

class _EditorAvvisoState extends State<_EditorAvviso> {
  late final Map<String, dynamic> _v = Map<String, dynamic>.from((widget.voce?['valore'] as Map?) ?? const {});
  late final _titolo = _lingue(_v['titolo']), _testo = _lingue(_v['testo']), _tasto = _lingue(_v['tasto']);
  late String? _apri = _v['apri'] as String?;
  late String _icona = '${_v['icona'] ?? 'stella'}';
  late bool _chiudibile = _v['chiudibile'] != false, _attivo = _v['attivo'] != false;
  late DateTime? _dal = dataAdmin(widget.voce?['dal']), _al = dataAdmin(widget.voce?['al']);
  bool _salvo = false;

  static const _icone = {'stella': 'Stella', 'avviso': 'Megafono', 'novita': 'Novità', 'regalo': 'Regalo', 'torneo': 'Coppa',
    'detective': 'Lente', 'festa': 'Festa', 'info': 'Informazione'};

  Future<void> _salva() async {
    if ((_titolo['it'] ?? '').trim().isEmpty && (_testo['it'] ?? '').trim().isEmpty) {
      return avvisoAdmin(context, 'Scrivi almeno il titolo o il testo in italiano.');
    }
    if (_apri != null && _apri!.startsWith('https://') && _apri!.length < 12) return avvisoAdmin(context, 'Il link non è completo.');
    setState(() => _salvo = true);
    final id = widget.id ?? _nuovoId(_titolo['it'] ?? _testo['it'] ?? 'avviso');
    final valore = {
      if (_pulito(_titolo) case final t?) 'titolo': t,
      if (_pulito(_testo) case final t?) 'testo': t,
      if (_apri != null) 'apri': _apri,
      if (_apri != null && _pulito(_tasto) != null) 'tasto': _pulito(_tasto),
      'icona': _icona,
      'chiudibile': _chiudibile,
      'attivo': _attivo,
    };
    final ok = await _salvaRegola(context, widget.gioco, 'avviso.$id', valore, _dal, _al);
    if (!mounted) return;
    setState(() => _salvo = false);
    if (ok) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(flexibleSpace: const FasciaStudio('atlante'),title: Text(widget.id == null ? 'Nuovo avviso' : 'Modifica avviso', style: serif(20, spacing: .025)), actions: [
          if (widget.id != null)
            IconButton(
              tooltip: 'Elimina',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await _togliRegola(context, widget.gioco, 'avviso.${widget.id}', 'questo avviso') && context.mounted) Navigator.pop(context, true);
              },
            ),
        ]),
        body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
          // anteprima com'è nella Home
          Pannello(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(right: 12), child: Icon(ContenutiServer.icona(_icona), color: kOroChiaro, size: 26)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if ((_titolo['it'] ?? '').isNotEmpty) Text(_titolo['it']!, style: serif(18)),
              if ((_testo['it'] ?? '').isNotEmpty) Text(_testo['it']!, style: const TextStyle(color: kTesto, fontSize: 15)),
              if (_apri != null) Padding(padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.tonal(onPressed: () {}, child: Text((_tasto['it'] ?? '').isEmpty ? 'Apri' : _tasto['it']!))),
            ])),
            if (_chiudibile) const Icon(Icons.close, color: kSmorto),
          ])),
          const SizedBox(height: 16),
          CampoLingue(gioco: widget.gioco, etichetta: 'Titolo', campo: 'titolo', valori: _titolo, max: 60, cambiato: () => setState(() {})),
          const SizedBox(height: 8),
          CampoLingue(gioco: widget.gioco, etichetta: 'Testo', campo: 'testo', valori: _testo, max: 200, righe: true, cambiato: () => setState(() {})),
          const SizedBox(height: 8),
          _SceltaDestinazione(valore: _apri, pagine: widget.pagine, cambia: (v) => setState(() => _apri = v)),
          if (_apri != null) ...[
            const SizedBox(height: 8),
            CampoLingue(gioco: widget.gioco, etichetta: 'Scritta sul tasto (vuoto = «Apri»)', campo: 'tasto', valori: _tasto, max: 24, cambiato: () => setState(() {})),
          ],
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            initialValue: _icone.containsKey(_icona) ? _icona : 'stella',
            decoration: const InputDecoration(labelText: 'Icona', border: OutlineInputBorder()),
            items: [for (final e in _icone.entries) DropdownMenuItem(value: e.key, child: Row(children: [
              Icon(ContenutiServer.icona(e.key), size: 20), const SizedBox(width: 8), Text(e.value)]))],
            onChanged: (v) => setState(() => _icona = v ?? 'stella'),
          ),
          SwitchListTile(value: _chiudibile, onChanged: (v) => setState(() => _chiudibile = v),
              title: const Text('Il giocatore può chiuderlo (×)')),
          SwitchListTile(value: _attivo, onChanged: (v) => setState(() => _attivo = v),
              title: const Text('Acceso'), subtitle: const Text('Spento = resta salvato ma nessuno lo vede')),
          PeriodoAdmin(dal: _dal, al: _al, cambia: (d, a) => setState(() { _dal = d; _al = a; }),
              spiegazione: 'Quando si vede (facoltativo). Senza date si vede da subito e finché non lo spegni.'),
          const SizedBox(height: 16),
          FilledButton(onPressed: _salvo ? null : _salva, child: Text(_salvo ? 'Salvo…' : 'Salva e pubblica')),
        ]),
      );
}

// ------------------------------------------------------------------ pagine

class _EditorPagina extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Map<String, dynamic>? voce;
  final Map<String, Map<String, dynamic>> pagine;
  const _EditorPagina({required this.gioco, required this.id, required this.voce, required this.pagine});
  @override
  State<_EditorPagina> createState() => _EditorPaginaState();
}

class _Blocco {
  String tipo;
  final Map<String, String> testo;
  String? img, apri;
  final Key chiave = UniqueKey();
  _Blocco(this.tipo, this.testo, {this.img, this.apri});
}

class _EditorPaginaState extends State<_EditorPagina> {
  late final Map<String, dynamic> _v = Map<String, dynamic>.from((widget.voce?['valore'] as Map?) ?? const {});
  late final _titolo = _lingue(_v['titolo']);
  late final List<_Blocco> _blocchi = [
    for (final b in (_v['blocchi'] as List?) ?? const [])
      if (b is Map) _Blocco('${b['tipo'] ?? 'testo'}', _lingue(b['testo']), img: b['img'] as String?, apri: b['apri'] as String?),
  ];
  bool _salvo = false;

  static const _nomi = {'titolo': 'Titoletto', 'testo': 'Paragrafo', 'immagine': 'Immagine', 'tasto': 'Tasto'};

  Future<void> _immagine(_Blocco b) async {
    final r = await FilePicker.platform.pickFiles(type: FileType.image, withData: true);
    final dati = r?.files.single.bytes;
    if (dati == null) return;
    final (id, e) = await caricaImmagineAdmin(widget.gioco, dati);
    if (!mounted) return;
    if (id == null) return avvisoAdmin(context, e ?? 'Caricamento non riuscito.');
    setState(() => b.img = id);
  }

  Future<void> _salva() async {
    if ((_titolo['it'] ?? '').trim().isEmpty) return avvisoAdmin(context, 'Scrivi il titolo della pagina in italiano.');
    final valore = {
      'titolo': _pulito(_titolo),
      'blocchi': [
        for (final b in _blocchi)
          {'tipo': b.tipo, if (_pulito(b.testo) case final t?) 'testo': t, if (b.img != null) 'img': b.img, if (b.apri != null) 'apri': b.apri},
      ],
    };
    if (jsonEncode(valore).length > 12000) return avvisoAdmin(context, 'La pagina è troppo lunga: dividila in due pagine.');
    setState(() => _salvo = true);
    final ok = await _salvaRegola(context, widget.gioco, 'pagina.${widget.id ?? _nuovoId(_titolo['it']!)}', valore, null, null);
    if (!mounted) return;
    setState(() => _salvo = false);
    if (ok) Navigator.pop(context, true);
  }

  Widget _editor(int i) {
    final b = _blocchi[i];
    return Card(
      key: b.chiave,
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Text(_nomi[b.tipo] ?? b.tipo, style: const TextStyle(fontWeight: FontWeight.w700)),
            const Spacer(),
            IconButton(tooltip: 'Su', icon: const Icon(Icons.arrow_upward), onPressed: i == 0 ? null : () => setState(() => _blocchi.insert(i - 1, _blocchi.removeAt(i)))),
            IconButton(tooltip: 'Giù', icon: const Icon(Icons.arrow_downward), onPressed: i == _blocchi.length - 1 ? null : () => setState(() => _blocchi.insert(i + 1, _blocchi.removeAt(i)))),
            IconButton(tooltip: 'Togli', icon: const Icon(Icons.delete_outline), onPressed: () => setState(() => _blocchi.removeAt(i))),
          ]),
          if (b.tipo == 'immagine')
            Row(children: [
              if (b.img != null)
                SizedBox(width: 90, height: 60, child: FutureBuilder(
                  future: AspettoRemoto.immagineServer(b.img!),
                  builder: (_, s) => s.data == null ? const SizedBox.shrink() : Image.memory(s.data!, fit: BoxFit.cover))),
              const SizedBox(width: 8),
              OutlinedButton.icon(onPressed: () => _immagine(b), icon: const Icon(Icons.image), label: Text(b.img == null ? 'Scegli immagine' : 'Cambia')),
            ])
          else
            CampoLingue(gioco: widget.gioco, etichetta: b.tipo == 'tasto' ? 'Scritta sul tasto' : 'Testo', campo: 'testo',
                valori: b.testo, max: b.tipo == 'testo' ? 400 : b.tipo == 'tasto' ? 24 : 60, righe: b.tipo == 'testo'),
          if (b.tipo == 'tasto') ...[
            const SizedBox(height: 8),
            _SceltaDestinazione(valore: b.apri, anchenessuno: false,
                pagine: {for (final e in widget.pagine.entries) if (e.key != widget.id) e.key: e.value}, cambia: (v) => setState(() => b.apri = v)),
          ],
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(flexibleSpace: const FasciaStudio('atlante'),title: Text(widget.id == null ? 'Nuova pagina' : 'Modifica pagina', style: serif(20, spacing: .025)), actions: [
          if (widget.id != null)
            IconButton(
              tooltip: 'Elimina',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await _togliRegola(context, widget.gioco, 'pagina.${widget.id}', 'questa pagina') && context.mounted) Navigator.pop(context, true);
              },
            ),
        ]),
        body: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
          CampoLingue(gioco: widget.gioco, etichetta: 'Titolo della pagina', campo: 'titolo', valori: _titolo, max: 60),
          const SizedBox(height: 8),
          for (var i = 0; i < _blocchi.length; i++) _editor(i),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final e in _nomi.entries)
              OutlinedButton.icon(onPressed: () => setState(() => _blocchi.add(_Blocco(e.key, {}))), icon: const Icon(Icons.add), label: Text(e.value)),
          ]),
          const SizedBox(height: 16),
          FilledButton(onPressed: _salvo ? null : _salva, child: Text(_salvo ? 'Salvo…' : 'Salva e pubblica')),
          if (widget.id != null)
            Padding(padding: const EdgeInsets.only(top: 8), child: Text('Per farla aprire: in un avviso scegli «Pagina: …» come destinazione del tasto.',
                style: const TextStyle(color: kSmorto, fontSize: 12.5))),
        ]),
      );
}

// ------------------------------------------------------------------ ordine

/// Le sezioni ordinabili: chiave della regola → nome, e per ognuna le voci (nome nel codice → nome comprensibile).
const sezioniOrdinabili = <String, (String, Map<String, String>)>{
  'home_sopra': ('Home · riquadri sopra i pulsanti grandi', {
    'avvisi': 'Avvisi del pannello', 'frase': 'Frase del giorno', 'parola': 'Parola della settimana', 'sfida': 'Sfida del giorno (anagramma)', 'consigliato': 'Enigma consigliato'}),
  'home_sotto': ('Home · riquadri sotto i pulsanti grandi', {'eventi': 'Eventi in corso'}),
  'menu': ('Menu della Home (tre righe in alto)', {
    'posta': 'Posta', 'profilo': 'Profilo', 'ruota': 'Ruota delle stelle', 'classifica': 'Classifica', 'amici': 'Amici',
    'impostazioni': 'Impostazioni', 'parere': 'Invia un parere'}),
  'principali': ('Modalità · principali', {'classica': 'Classica', 'detective': 'Detective', 'avventura': 'Avventura', 'infinito': 'Infinito'}),
  'altri': ('Modalità · altri modi di giocare', {'categorie': 'Categorie', 'nuovi_enigmi': 'Nuovi enigmi', 'lampo': 'Lampo',
    'allenamento': 'Allenamento', 'enigma_settimana': 'Enigma della settimana', 'al_contrario': 'Al contrario'}),
  'minigiochi': ('Modalità · minigiochi', {'filo': 'Filo', 'catena': 'Catena', 'intruso': 'Intruso', 'ponte': 'Ponte', 'ordina': 'Ordina', 'svela': 'Svela'}),
  'esplora': ('Modalità · esplora e collezione', {'mappa': 'Mappa', 'raccolta': 'Raccolta', 'bacheca': 'Bacheca', 'diario': 'Diario'}),
};

class _Ordine extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> regole;
  final Future<void> Function() salvato;
  const _Ordine({required this.gioco, required this.regole, required this.salvato});
  @override
  State<_Ordine> createState() => _OrdineState();
}

class _OrdineState extends State<_Ordine> {
  String _sezione = 'home_sopra';
  late List<String> _ordine;
  late Set<String> _nascosti;
  bool _salvo = false;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  List<String> _lista(String chiave) {
    final v = (widget.regole[chiave] as Map?)?['valore'];
    return [if (v is List) for (final x in v) if (x is String) x];
  }

  void _carica() {
    final voci = sezioniOrdinabili[_sezione]!.$2.keys.toList();
    final salvato = [for (final x in _lista('ordine.$_sezione')) if (voci.contains(x)) x];
    _ordine = [...salvato, for (final x in voci) if (!salvato.contains(x)) x];
    _nascosti = {for (final x in _lista('nascosti.$_sezione')) if (voci.contains(x)) x};
  }

  Future<void> _salva() async {
    if (_salvo) return;
    setState(() => _salvo = true);
    final sezione = _sezione;
    final ordine = List<String>.of(_ordine);
    final nascosti = _nascosti.toList();
    final a = await _salvaRegola(context, widget.gioco, 'ordine.$sezione', ordine, null, null);
    final b = a && mounted && await _salvaRegola(context, widget.gioco, 'nascosti.$sezione', nascosti, null, null);
    if (!mounted) return;
    if (b) await widget.salvato();
    if (mounted) setState(() => _salvo = false);
  }

  @override
  Widget build(BuildContext context) {
    final nomi = sezioniOrdinabili[_sezione]!.$2;
    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
        child: DropdownButtonFormField<String>(
          initialValue: _sezione,
          isExpanded: true,
          decoration: const InputDecoration(labelText: 'Quale parte del gioco', border: OutlineInputBorder()),
          items: [for (final e in sezioniOrdinabili.entries) DropdownMenuItem(value: e.key, child: Text(e.value.$1, overflow: TextOverflow.ellipsis))],
          onChanged: _salvo ? null : (v) => setState(() {
            _sezione = v ?? _sezione;
            _carica();
          }),
        ),
      ),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14),
        child: Text('Trascina le righe per cambiare l\'ordine; togli la spunta per nascondere una voce.', style: TextStyle(color: kSmorto)),
      ),
      Expanded(
        child: ReorderableListView(
          buildDefaultDragHandles: true,
          onReorder: (da, a) => setState(() {
            if (_salvo) return;
            final x = _ordine.removeAt(da);
            _ordine.insert(a > da ? a - 1 : a, x);
          }),
          children: [
            for (final k in _ordine)
              CheckboxListTile(
                key: ValueKey(k),
                value: !_nascosti.contains(k),
                title: Text(nomi[k] ?? k),
                controlAffinity: ListTileControlAffinity.leading,
                onChanged: _salvo ? null : (v) => setState(() => v == true ? _nascosti.remove(k) : _nascosti.add(k)),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.all(14),
        child: Row(children: [
          Expanded(child: FilledButton(onPressed: _salvo ? null : _salva, child: Text(_salvo ? 'Salvo…' : 'Salva questo ordine'))),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _salvo ? null : () => setState(() {
              _ordine = nomi.keys.toList();
              _nascosti = {};
            }),
            child: const Text('Come all\'inizio'),
          ),
        ]),
      ),
    ]);
  }
}

// ------------------------------------------------------------------ prezzi e premi

/// Prezzi della scheda Aiuti e premi fissi in monete (stessi valori di base di eco/config.js).
const prezziBase = <String, (String, int)>{
  'aiuto-gettoni3': ('Shop › Aiuti: 3 gettoni', 75),
  'aiuto-gettoni10': ('Shop › Aiuti: 10 gettoni', 200),
  'aiuto-scudo': ('Shop › Aiuti: scudo della serie', 120),
  'esploratore': ('Shop: Esploratore', 250),
};
const premiBase = <String, (String, int)>{
  'tutorial': ('Fine del tutorial (una volta)', 20),
  'daily-bonus': ('Bonus del Daily', 40),
  'missione': ('Ogni missione del giorno', 20),
  'classica-serie': ('Classica: ogni 5 parole di fila', 25),
  'party-fine': ('Fine di una partita Party', 30),
  'duello-loki': ('Duello con Loki vinto', 15),
  'enigma-personale': ('Enigma personale risolto', 40),
  'avventura-forziere': ('Avventura: 30 stelle di un mondo', 100),
  'avventura-boss': ('Avventura: primo boss battuto', 50),
  'categoria-medaglia': ('Categoria completata', 30),
  'costellazione': ('Costellazione completa (Raccolta)', 50),
};

class _Prezzi extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> regole;
  final Future<void> Function() salvato;
  const _Prezzi({required this.gioco, required this.regole, required this.salvato});
  @override
  State<_Prezzi> createState() => _PrezziState();
}

class _PrezziState extends State<_Prezzi> {
  late final Map<String, TextEditingController> _c;
  bool _salvo = false;

  @override
  void initState() {
    super.initState();
    final l = (widget.regole['listino'] as Map?)?['valore'];
    int? ora(String g, String k) => l is Map && l[g] is Map && (l[g] as Map)[k] is int ? (l[g] as Map)[k] as int : null;
    _c = {
      for (final e in prezziBase.entries) 'prezzi|${e.key}': TextEditingController(text: '${ora('prezzi', e.key) ?? e.value.$2}'),
      for (final e in premiBase.entries) 'premi|${e.key}': TextEditingController(text: '${ora('premi', e.key) ?? e.value.$2}'),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _salva() async {
    final listino = <String, Map<String, int>>{'prezzi': {}, 'premi': {}};
    final cambi = <String>[];
    for (final e in _c.entries) {
      final [g, k] = e.key.split('|');
      final base = (g == 'prezzi' ? prezziBase : premiBase)[k]!;
      final n = int.tryParse(e.value.text.trim());
      final (min, max) = g == 'prezzi' ? (1, 5000) : (0, 1000);
      if (n == null || n < min || n > max) return avvisoAdmin(context, '«${base.$1}»: scrivi un numero da $min a $max.');
      if (n != base.$2) {
        listino[g]![k] = n;
        cambi.add('${base.$1}: ${base.$2} → $n');
      }
    }
    if (!await confermaAdmin(context, 'Cambiare prezzi e premi?',
        cambi.isEmpty ? 'Tutto torna ai valori di base.' : 'Vale per tutti i giocatori entro pochi minuti:\n\n${cambi.join('\n')}', 'Salva')) {
      return;
    }
    if (!mounted) return;
    setState(() => _salvo = true);
    final ok = await _salvaRegola(context, widget.gioco, 'listino', listino, null, null);
    if (!mounted) return;
    if (ok) await widget.salvato();
    if (mounted) setState(() => _salvo = false);
  }

  Widget _riga(String chiave, String nome, int base) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nome, style: const TextStyle(color: kTesto)),
            Text('di base $base', style: const TextStyle(color: kSmorto, fontSize: 12)),
          ])),
          SizedBox(
            width: 84,
            child: TextField(
              controller: _c[chiave],
              enabled: !_salvo,
              keyboardType: TextInputType.number,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 17),
              decoration: const InputDecoration(isDense: true, contentPadding: EdgeInsets.symmetric(horizontal: 8, vertical: 10), border: OutlineInputBorder()),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const SizedBox(width: 6),
          const Text('monete', style: TextStyle(color: kSmorto, fontSize: 13)),
        ]),
      );

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(14), children: [
        const Text('Prezzi e premi in monete. Il server delle monete usa gli stessi numeri, quindi i conti tornano sempre. '
            'Arrivano ai giocatori entro pochi minuti, senza una nuova versione dell\'app.', style: TextStyle(color: kSmorto)),
        const SizedBox(height: 12),
        Text('Prezzi', style: serif(20)),
        const SizedBox(height: 8),
        for (final e in prezziBase.entries) _riga('prezzi|${e.key}', e.value.$1, e.value.$2),
        const SizedBox(height: 12),
        Text('Premi', style: serif(20)),
        const SizedBox(height: 8),
        for (final e in premiBase.entries) _riga('premi|${e.key}', e.value.$1, e.value.$2),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton(onPressed: _salvo ? null : _salva, child: Text(_salvo ? 'Salvo…' : 'Salva prezzi e premi'))),
          const SizedBox(width: 8),
          OutlinedButton(
            onPressed: _salvo ? null : () => setState(() {
              for (final e in prezziBase.entries) {
                _c['prezzi|${e.key}']!.text = '${e.value.$2}';
              }
              for (final e in premiBase.entries) {
                _c['premi|${e.key}']!.text = '${e.value.$2}';
              }
            }),
            child: const Text('Valori di base'),
          ),
        ]),
      ]);
}
