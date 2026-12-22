import '../widget/scena_musica.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import '../servizi/diagnostica.dart' show Diagnostica;
import '../servizi/segnalibro_storie.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';

import '../widget/figura_atlante.dart';
import '../widget/luce_racconto.dart';
import 'allenamento.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

export '../widget/luce_racconto.dart' show LuceRacconto;

/// Il racconto completo arriva dal server solo al proprietario o all'admin.
class SchermataAvventuraEspansione extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> pacchetto;
  final List<Enigma> enigmi;
  final bool anteprima, riprendi;
  const SchermataAvventuraEspansione(
      {super.key,
      required this.gioco,
      required this.pacchetto,
      required this.enigmi,
      this.anteprima = false, this.riprendi = false});
  @override
  State<SchermataAvventuraEspansione> createState() => _AvventuraState();
}

class _AvventuraState extends State<SchermataAvventuraEspansione> with ScenaMusica<SchermataAvventuraEspansione> {
  @override
  String get scenaMusica => 'avventura';

  final _esplorate = <String>{}, _risolte = <String>{};
  bool _premio = false, _occupato = false;
  bool get _valida {
    final storia = widget.pacchetto['avventura'];
    if (storia is! Map) return false;
    final tappe = storia['tappe'], capitoli = storia['capitoli'];
    if (tappe is! List || tappe.isEmpty || capitoli is! List || capitoli.isEmpty) return false;
    final ids = widget.enigmi.map((e) => e.id).toSet();
    final presenti = <String>{};
    for (final t in tappe) {
      if (t is! Map || !ids.contains(t['enigma'])) return false;
      if (!presenti.add(t['enigma'] as String)) return false;
    }
    return capitoli.every((c) => c is Map && c['tappe'] is List && (c['tappe'] as List).isNotEmpty &&
        (c['tappe'] as List).every(presenti.contains));
  }

  Map get _storia => widget.pacchetto['avventura'] as Map;
  List<Map> get _tappe => (_storia['tappe'] as List).cast<Map>();
  String get _chiave =>
      'avventura:${widget.gioco.account.codice}:${widget.pacchetto['id']}';
  @override
  void initState() {
    super.initState();
    if (!_valida) return;
    if (!widget.anteprima) {
      try {
        _applica(
            jsonDecode(widget.gioco.prefs.getString(_chiave) ?? '{}') as Map);
      } catch (_) { Diagnostica.recuperoLocale('Lettura del progresso locale dell’avventura non riuscita'); }
      final confermato = widget.pacchetto['progresso'] as Map? ?? {};
      _applica(confermato);
      _premio = confermato['premio'] == true;
      if (widget.gioco.account.registrato) _sincronizza();
      final riassunto = _puntataPrecedente();
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        if (riassunto != null && !await _scena(tr('Nella puntata precedente…'), riassunto)) return;
        if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
        _segnaVisita();
        if (!widget.riprendi) return;
        final i = _tappe.indexWhere((t) => !_esplorate.contains(t['enigma']));
        if (i >= 0) _gioca(i, diretta: true);
      });
    }
  }

  // Chi chiude il riepilogo senza continuare potrà rileggerlo alla riapertura.
  void _segnaVisita() => widget.gioco.prefs.setString(
      '$_chiave:visita', DateTime.now().toIso8601String());

  /// «Nella puntata precedente…» (dicembre 2026): se riapri una storia lasciata a metà da
  /// almeno 2 giorni, Surrexi ricorda dove eri arrivato con il finale dell'ultima tappa.
  String? _puntataPrecedente() {
    final prefs = widget.gioco.prefs, k = '$_chiave:visita', ora = DateTime.now();
    final prima = DateTime.tryParse(prefs.getString(k) ?? '');
    if (prima == null || ora.difference(prima).inDays < 2) return null;
    final fatte = [for (final t in _tappe) if (_esplorate.contains(t['enigma'])) t];
    if (fatte.isEmpty || fatte.length == _tappe.length) return null;
    final ultima = fatte.last;
    var dopo = (ultima['dopo'] ?? '').toString().trim();
    if (dopo.length > 420) dopo = '${dopo.substring(0, 420).trimRight()}…';
    return tr('Eri arrivato a «{titolo}» (tappa {fatte} di {tappe}).\n\n{dopo}', {'titolo': ultima['titolo'], 'fatte': fatte.length, 'tappe': _tappe.length, 'dopo': dopo});
  }

  void _applica(Map p) {
    final ids = _tappe.map((t) => t['enigma']).toSet();
    if (p['esplorate'] case final List esplorate) {
      _esplorate.addAll(esplorate.whereType<String>().where(ids.contains));
    }
    if (p['risolte'] case final List risolte) {
      _risolte.addAll(risolte.whereType<String>().where(ids.contains));
    }
    // Una ricompensa locale non sostituisce la conferma del server.
  }

  int _lettura = 0;
  Future<void> _sincronizza() async {
    final sessione = widget.gioco.account.token;
    final lettura = ++_lettura;
    await widget.gioco.account.svuotaCoda();
    if (!mounted || sessione != widget.gioco.account.token || lettura != _lettura) return;
    final (j, _) = await widget.gioco.account.acc('espansioni');
    if (!mounted || sessione != widget.gioco.account.token || lettura != _lettura) return;
    final pacchetti = j?['pacchetti'];
    if (pacchetti is! List) return;
    for (final p in pacchetti.whereType<Map>()) {
      if (p['id'] == widget.pacchetto['id'] && p['possiede'] == true) {
        final progresso = p['progresso'];
        if (progresso is! Map) return;
        setState(() {
          _applica(progresso);
          _premio = progresso['premio'] == true;
        });
      }
    }
  }

  Future<bool> _scena(String titolo, String testo, {bool finale = false}) async {
    final continua = await showDialog<bool>(
        context: context,
        animationStyle: movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
        builder: (c) => AlertDialog(
                scrollable: true,
                clipBehavior: Clip.antiAlias,
                surfaceTintColor: Colors.transparent,
                backgroundColor: const Color(0xFF141832),
                insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(color: finale ? kOro : kBordoOro),
                ),
                titlePadding: EdgeInsets.zero,
                title: Stack(children: [
                  Positioned.fill(child: Image.asset(kImgScena(_storia['scena'].toString()),
                      fit: BoxFit.cover, excludeFromSemantics: true)),
                  const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                      colors: [Color(0x4417162E), Color(0xCA17162E), Color(0xFF141832)])))),
                  Positioned.fill(child: LuceRacconto(tinta: finale ? kOroChiaro : kCiano)),
                  Padding(padding: const EdgeInsets.fromLTRB(22, 24, 22, 0),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Icon(finale ? Icons.auto_awesome : Icons.auto_stories_outlined,
                          color: kOroChiaro, size: 19),
                      const SizedBox(height: 6),
                      Semantics(header: true, child: Text(titolo, style: serif(23, color: kOroTitolo))),
                    ])),
                ]),
                contentPadding: const EdgeInsets.fromLTRB(22, 12, 22, 8),
                content: Text(testo, style: const TextStyle(color: kTesto, height: 1.55)),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c, true),
                      child: Text(tr('Continua')))
                ]));
    return continua == true;
  }

  Future<void> _gioca(int indice, {bool diretta = false}) async {
    if (_occupato) return;
    final t = _tappe[indice];
    final e = widget.enigmi.where((e) => e.id == t['enigma']).firstOrNull;
    if (e == null) return;
    setState(() => _occupato = true);
    if (!diretta && !await _scena(t['titolo'].toString(), t['prima'].toString())) {
      if (mounted) setState(() => _occupato = false);
      return;
    }
    if (!mounted) return;
    if (!widget.anteprima) {
      _segnaVisita();
      SegnalibroStorie.tocca(widget.gioco, widget.pacchetto['id'].toString());
    }
    Partita? partita;
    bool visitata = false;
    final prossimo = widget.anteprima
        ? await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (c) => Allenamento(
                gioco: widget.gioco,
                enigma: e,
                titolo: '${tr('Anteprima').toUpperCase()} · ${t['titolo']}',
                esci: () => Navigator.pop(c, false),
                azioni: (_) => PulsanteOro(tr('Continua anteprima'), onTap: () {
                      visitata = true;
                      Navigator.pop(c, true);
                    }))))
        : await Navigator.of(context).push<bool>(MaterialPageRoute(
            builder: (_) => SchermataPartita(
                gioco: widget.gioco,
                enigma: e,
                modo: Modo.classic,
                titolo: t['titolo'].toString(),
                avventura: true,
                etichettaUscita: tr('Percorso'),
                etichettaContinua: tr('Continua'),
                onFine: (p) => partita = p)));
    if (!mounted) return;
    if (partita != null || visitata) {
      setState(() {
        _esplorate.add(e.id);
        if (partita?.risolta == true) _risolte.add(e.id);
      });
      if (!widget.anteprima) {
        await widget.gioco.prefs.setString(
            _chiave,
            jsonEncode({
              'esplorate': _esplorate.toList(),
              'risolte': _risolte.toList()
            }));
        await widget.gioco.account.accInCoda('espansione-tappa', {
          'id': widget.pacchetto['id'],
          'enigma': e.id,
          'risolta': partita!.risolta,
          'parola': partita!.risolta ? e.parola : '',
          'account': widget.gioco.account.codice
        });
        await _sincronizza();
      }
      if (!mounted) return;
      final continua = await _scena(tr('La storia continua'), t['dopo'].toString());
      if (!mounted) return;
      if (!continua) {
        setState(() => _occupato = false);
        return;
      }
      if (indice == _tappe.length - 1 && _esplorate.length == _tappe.length) {
        await _scena(tr('Epilogo'), _storia['epilogo'].toString(), finale: true);
      }
    }
    if (!mounted) return;
    setState(() => _occupato = false);
    if (prossimo == true &&
        indice + 1 < _tappe.length &&
        _esplorate.contains(e.id)) await _gioca(indice + 1);
  }

  @override
  Widget build(BuildContext context) {
    if (!_valida) {
      return Scaffold(body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [
        const Align(alignment: Alignment.centerLeft, child: BackButton()),
        Text(tr("Enigma non disponibile su questo telefono: aggiorna l'app.")),
      ])));
    }
    final frazione = _esplorate.length / _tappe.length;
    final scena = _storia['scena'].toString();
    final animazione = movimentoRidotto(context)
        ? Duration.zero
        : const Duration(milliseconds: 900);
    return Scaffold(
        body: Cosmo(
            scena: scena,
            lettura: true,
            child: SafeArea(
                child: ListView(padding: const EdgeInsets.all(16), children: [
              Row(children: [
                const BackButton(),
                Expanded(
                    child: Semantics(header: true, child: Text(widget.pacchetto['titolo'].toString(),
                        style: serif(23, spacing: .025))))
              ]),
              if (widget.anteprima)
                Pannello(
                    child: Text(
                        tr('ANTEPRIMA ADMIN · Nessun premio o progresso reale.'))),
              const SizedBox(height: 12),
              Semantics(
                  label:
                      tr('{esplorate} di {tappe} tappe esplorate', {'esplorate': _esplorate.length, 'tappe': _tappe.length}),
                  child: ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox(
                          height: 210,
                          child: Stack(fit: StackFit.expand, children: [
                            Image.asset(kImgScena(scena), fit: BoxFit.cover, excludeFromSemantics: true),
                            AnimatedContainer(
                                duration: animazione,
                                color: Colors.black
                                    .withValues(alpha: .64 - .47 * frazione)),
                            const LuceRacconto(tinta: kOroChiaro),
                            AnimatedOpacity(
                                duration: animazione,
                                opacity: .3 + .7 * frazione,
                                child: FiguraAtlante(
                                    identita: widget.pacchetto['id'].toString(),
                                    prossima: _tappe.indexWhere((t) => !_esplorate.contains(t['enigma'])),
                                    accese: [
                                      for (final t in _tappe)
                                        _esplorate.contains(t['enigma'])
                                    ],
                                    altezza: 180)),
                            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                                colors: [Colors.transparent, Color(0x0011142C), Color(0xF511142C)],
                                stops: [0, .48, .98])))),
                            Positioned(
                                left: 14,
                                right: 14,
                                bottom: 12,
                                child: Text(
                                    tr('{esplorate}/{tappe} tappe · {risolte} enigmi risolti', {'esplorate': _esplorate.length, 'tappe': _tappe.length, 'risolte': _risolte.length}),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: kTesto, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()],
                                        fontWeight: FontWeight.w600))),
                          ])))),
              const SizedBox(height: 16),
              Text(_storia['prologo'].toString(),
                  style: const TextStyle(
                      color: kTesto, height: 1.55, fontSize: 15)),
              const SizedBox(height: 14),
              for (final c in (_storia['capitoli'] as List).cast<Map>()) ...[
                Pannello(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                      Semantics(header: true, child: Text(c['titolo'].toString(),
                          style: serif(19, color: kOroChiaro, spacing: .025))),
                      const SizedBox(height: 6),
                      if ((c['introduzione'] ?? '').toString().isNotEmpty)
                        Text(c['introduzione'].toString(), style: const TextStyle(color: kTesto, height: 1.5)),
                      for (final id in c['tappe'] as List)
                        Builder(builder: (_) {
                          final i = _tappe.indexWhere((t) => t['enigma'] == id);
                          final aperta = i == 0 ||
                              _esplorate.contains(_tappe[i - 1]['enigma']);
                          final risolta = _risolte.contains(id),
                              esplorata = _esplorate.contains(id);
                          final prossima = aperta && !esplorata;
                          return Material(type: MaterialType.transparency, child: ListTile(
                              tileColor: prossima ? const Color(0x1829D2FF) : null,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
                                side: prossima ? const BorderSide(color: Color(0x7029D2FF)) : BorderSide.none),
                              contentPadding:
                                  const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              leading: Icon(
                                  risolta
                                      ? Icons.star_rounded
                                      : esplorata
                                          ? Icons.auto_stories
                                          : aperta
                                              ? Icons.auto_awesome
                                              : Icons.lock_outline,
                                  color: risolta
                                      ? kOroChiaro
                                      : aperta
                                          ? kCiano
                                          : kSmorto),
                              title: Text('${i + 1}. ${_tappe[i]['titolo']}',
                                  style: const TextStyle(color: kTesto)),
                              subtitle: Text(risolta
                                  ? tr('Risolta · Rigioca')
                                  : esplorata
                                      ? tr('Esplorata · Puoi riprovare l’enigma')
                                      : aperta
                                          ? tr('La prossima scoperta')
                                          : tr('Prosegui il racconto per sbloccarla')),
                              trailing: aperta
                                  ? const Icon(Icons.chevron_right)
                                  : null,
                              onTap: aperta && !_occupato
                                  ? () => _gioca(i)
                                  : null));
                        }),
                      if ((c['tappe'] as List).every(_esplorate.contains) &&
                          (c['conclusione'] ?? '').toString().isNotEmpty)
                        Text(c['conclusione'].toString(),
                            style: const TextStyle(
                                color: kOroChiaro, height: 1.5)),
                    ])),
                const SizedBox(height: 14),
              ],
              Pannello(
                  child: Column(children: [
                Icon(_premio ? Icons.auto_awesome : Icons.stars_outlined,
                    color: kOroChiaro, size: 36),
                Text(_storia['premio'].toString(),
                    style: serif(22), textAlign: TextAlign.center),
                Text(
                    widget.anteprima
                        ? tr('Ricordo cosmetico di fine racconto.')
                        : _premio
                            ? tr('Ricordo aggiunto alla tua collezione.')
                            : frazione == 1
                                ? tr('Ricompensa in sincronizzazione. Riconnettiti per riceverla.')
                                : tr('Esplora tutte le tappe per ottenere questo ricordo. Puoi proseguire anche dopo aver rivelato una risposta.'),
                    textAlign: TextAlign.center),
                if (frazione == 1)
                  TextButton(
                      onPressed: () =>
                          _scena(tr('Epilogo'), _storia['epilogo'].toString(), finale: true),
                      child: Text(tr('Rileggi il finale'))),
                if (!widget.anteprima)
                  TextButton(
                      onPressed: _sincronizza,
                      child: Text(tr('Sincronizza percorso'))),
              ])),
            ]))));
  }
}

class MemorieEspansioni extends StatefulWidget {
  final Gioco gioco;
  const MemorieEspansioni({super.key, required this.gioco});
  @override
  State<MemorieEspansioni> createState() => _MemorieState();
}

class _MemorieState extends State<MemorieEspansioni> {
  late final _dati = widget.gioco.account.acc('espansioni');
  @override
  Widget build(BuildContext context) {
    if (!widget.gioco.account.registrato) return const SizedBox.shrink();
    return FutureBuilder(
        builder: (context, snapshot) {
          final lista = snapshot.data?.$1?['pacchetti'] as List? ?? [];
          final memorie = lista.where((p) =>
              p['possiede'] == true && p['progresso']?['premio'] == true);
          if (memorie.isEmpty) return const SizedBox.shrink();
          return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(tr('Ricordi delle avventure'), style: serif(22)),
                for (final p in memorie)
                  Card(
                      child: ListTile(
                          leading: const MedaglioneCeleste(icona: Icons.auto_awesome),
                          title: Text(
                              p['progresso']['memoria']['nome'].toString()),
                          subtitle: Text(p['titolo'].toString()),
                          onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                  builder: (_) =>
                                      SchermataAvventuraEspansione(
                                          gioco: widget.gioco,
                                          pacchetto:
                                              Map<String, dynamic>.from(p),
                                          enigmi: [
                                            for (final e in p['enigmi'] as List)
                                              if (Enigma.daJson(Map<String, dynamic>.from(e)).inLingua(Lingua.codice.value)
                                                  case final x when x.disponibileIn(Lingua.codice.value))
                                                x
                                          ]))))),
              ]);
        },
        future: _dati);
  }
}
