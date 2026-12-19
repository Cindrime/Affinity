import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';

import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../tema.dart';
import 'minigiochi.dart' show giocaPersonale;
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import '../servizi/lingua.dart';
import '../servizi/categorie_nomi.dart';

/// Allenamento vero (dicembre 2026): enigmi del tema in cui vai peggio (o di quello che
/// scegli), un po' sotto il tuo livello, con i progressi del tema e un piccolo premio.
/// I progressi si vedono anche nel profilo, solo dal giocatore stesso.
class SchermataAllenamento extends StatefulWidget {
  final Gioco gioco;
  const SchermataAllenamento({super.key, required this.gioco});
  @override
  State<SchermataAllenamento> createState() => _SchermataAllenamentoState();
}

class _SchermataAllenamentoState extends State<SchermataAllenamento> {
  Gioco get g => widget.gioco;
  late final Modi _m = Modi(g.progressi);
  late String? _tema = _temi.contains(g.temaDebole) ? g.temaDebole : _temi.firstOrNull;
  late final bool _daDebole = g.temaDebole != null;
  bool _scegli = false;

  /// Temi con almeno 3 enigmi giocabili, dal più ricco.
  late final List<String> _temi = () {
    final n = <String, int>{};
    for (final e in g.catalogo.liberi) {
      final t = g.temaDi(e) ?? g.temi[e.parolaItaliana];
      if (t == null || t == 'Varie' || g.catalogoFermi.contains(e.id)) continue;
      n[t] = (n[t] ?? 0) + 1;
    }
    return [for (final t in n.keys) if (n[t]! >= 3) t]..sort((a, b) => n[b]!.compareTo(n[a]!));
  }();

  /// Premio di una parola trovata in allenamento: 8 monete con 1-2 indizi, 5 altrimenti.
  static int premio(Partita p) => !p.risolta ? 0 : p.indiziUsati <= 2 ? 8 : 5;

  /// Un enigma del tema, un po' sotto il livello del giocatore; prima quelli che si possono
  /// valutare anche senza rete, poi gli altri.
  (Enigma, bool) _scegliEnigma(String tema) {
    final rnd = math.Random();
    final recenti = g.progressi.recenti.toSet();
    final tutti = g.catalogo.liberi.where((e) => (g.temaDi(e) ?? g.temi[e.parolaItaliana]) == tema && !g.catalogoFermi.contains(e.id)).toList();
    final offline = tutti.where((e) => g.sasd.percentuali?.contiene(e.parola) == true).toList();
    final base = offline.isNotEmpty ? offline : tutti;
    var pool = base.where((e) => !g.progressi.risolti.contains(e.id) && !recenti.contains(e.id)).toList();
    if (pool.isEmpty) pool = base.where((e) => !recenti.contains(e.id)).toList();
    if (pool.isEmpty) pool = base;
    if (pool.isEmpty) return (g.enigmaPerTe(tema: tema, spostamento: -80), false);
    final obiettivo = g.progressi.elo - 80;
    pool.sort((a, b) => (Progressi.valoreDifficolta(g.difficoltaDi(a)) - obiettivo).abs()
        .compareTo((Progressi.valoreDifficolta(g.difficoltaDi(b)) - obiettivo).abs()));
    final vicini = pool.take(5).toList();
    return (vicini[rnd.nextInt(vicini.length)], offline.isNotEmpty);
  }

  Future<void> _allenati() async {
    final tema = _tema;
    if (tema == null) return;
    var avanti = true, giocate = 0;
    while (avanti && mounted) {
      final (e, offline) = _scegliEnigma(tema);
      var monete = 0;
      final r = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(
          gioco: g, enigma: e, modo: Modo.classic,
          titolo: tr('ALLENAMENTO · {tema}', {'tema': nomeCategoria(tema).toUpperCase()}),
          etichettaUscita: tr('Allenamento'),
          allenamentoOffline: offline,
          onFine: (p) {
            _m.registraAllenamento(tema, trovata: p.risolta, indizi: p.indiziUsati);
            // offline la partita non dà premi: li dà l'allenamento
            if (offline) {
              monete = premio(p);
              if (monete > 0) g.progressi.guadagna('allenamento', monete);
            }
          },
        ),
      ));
      if (!mounted) return;
      giocate++;
      setState(() {});
      if (monete > 0) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Allenamento: +{monete} monete', {'monete': monete}))));
      }
      avanti = r == true && giocate < 50;
    }
  }

  Future<void> _personale() async {
    await giocaPersonale(context, g);
    if (mounted) setState(() {});
  }

  bool get _personaleFatto {
    final parti = (g.progressi.personale ?? '').split('|');
    return parti.length == 3 && parti[0] == Progressi.giorno(DateTime.now()) && parti[2] == 'fatto';
  }

  @override
  Widget build(BuildContext context) {
    final tema = _tema;
    final s = tema == null ? null : _m.allenamenti[tema];
    return Scaffold(
      body: Cosmo(scena: 'atlante', lettura: true,
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Allenamento')),
            Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
              TestataScena(arte: 'neurale', child: Padding(padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8), child: Row(children: [
                Image.asset(kImgPersonaggio('aehtra', 'parla'), width: 66, height: 84, excludeFromSemantics: true),
                const SizedBox(width: 12),
                Expanded(child: Text(
                  tema == null
                      ? tr('Gioca ancora qualche partita: poi capisco in che tema allenarti.')
                      : _daDebole && tema == g.temaDebole
                          ? tr('Ti alleni su «{tema}»: è il tema dove trovi meno parole. Enigmi un po\' più facili del solito, per prendere il ritmo.', {'tema': nomeCategoria(tema)})
                          : tr('Ti alleni su «{tema}». Enigmi un po\' più facili del solito, per prendere il ritmo.', {'tema': nomeCategoria(tema)}),
                  style: const TextStyle(color: kTesto, fontSize: 15, height: 1.4))),
              ]))),
              if (tema != null) ...[
                const SizedBox(height: 12),
                BarraAllenamento(tema: tema, stat: s),
                const SizedBox(height: 14),
                PulsanteOro(tr('Allenati su «{tema}»', {'tema': nomeCategoria(tema)}), onTap: _allenati),
                const SizedBox(height: 6),
                Text(tr('Ogni parola trovata: 8 monete con 1-2 indizi, 5 con più indizi.'),
                    textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5)),
              ],
              const SizedBox(height: 10),
              if (_temi.length > 1) TextButton.icon(
                onPressed: () => setState(() => _scegli = !_scegli),
                icon: Icon(_scegli ? Icons.expand_less : Icons.swap_horiz_rounded, color: kOroChiaro),
                label: Text(tr('Cambia tema'), style: TextStyle(color: kOroChiaro)),
              ),
              if (_scegli)
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final t in _temi)
                    ChoiceChip(
                      label: Text(nomeCategoria(t)),
                      selected: t == tema,
                      onSelected: (_) => setState(() {
                        _tema = t;
                        _scegli = false;
                      }),
                    ),
                ]),
              const SizedBox(height: 14),
              Pannello(padding: EdgeInsets.zero, child: ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                leading: Icon(_personaleFatto ? Icons.check_circle : Icons.today_rounded,
                    color: _personaleFatto ? const Color(0xFF8EE6B0) : kOro, size: 30),
                title: Text(tr('Il tuo enigma di oggi'), style: serif(18)),
                subtitle: Text(_personaleFatto ? tr('Risolto. Domani ne arriva un altro.') : tr('Scelto per te: +40 monete se lo risolvi.'),
                    style: const TextStyle(color: kSmorto)),
                trailing: _personaleFatto ? null : const Icon(Icons.chevron_right, color: kOroChiaro),
                onTap: _personaleFatto ? null : _personale,
              )),
              const SizedBox(height: 14),
              Row(children: [
                Icon(Icons.lock_outline, color: kSmorto, size: 16),
                SizedBox(width: 6),
                Expanded(child: Text(tr('I tuoi progressi di allenamento li trovi anche nel profilo. Li vedi solo tu.'),
                    style: TextStyle(color: kSmorto, fontSize: 12.5))),
              ]),
            ])),
          ]),
        ),
      ),
    );
  }
}

/// Barra dei progressi di un tema: trovate in allenamento, confrontate con prima.
class BarraAllenamento extends StatelessWidget {
  final String tema;
  final StatAllenamento? stat;
  final bool compatta;
  const BarraAllenamento({super.key, required this.tema, required this.stat, this.compatta = false});

  @override
  Widget build(BuildContext context) {
    final s = stat;
    final pct = s?.percentuale ?? 0;
    final prima = s?.inizio;
    final meglio = s != null && prima != null && s.partite >= 3 ? pct - prima : null;
    return Pannello(
      margin: compatta ? const EdgeInsets.only(bottom: 8) : EdgeInsets.zero,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(nomeCategoria(tema), style: serif(compatta ? 16 : 18))),
          if (meglio != null && meglio != 0)
            Text(meglio > 0 ? '▲ +$meglio%' : '▼ $meglio%',
                style: TextStyle(color: meglio > 0 ? const Color(0xFF8EE6B0) : const Color(0xFFFF9B9B), fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(semanticsLabel: nomeCategoria(tema), value: pct / 100, minHeight: 9, color: kCiano, backgroundColor: const Color(0x22FFFFFF)),
        ),
        const SizedBox(height: 6),
        Text(
          s == null || s.partite == 0
              ? tr('Ancora nessuna partita di allenamento su questo tema.')
              : tr('{pct}% trovate in {partite} {testo} · {mediaIndizi} indizi in media{testo2}', {'pct': pct, 'partite': s.partite, 'testo': trN(s.partite, 'partita', 'partite'), 'mediaIndizi': Lingua.decimale(s.mediaIndizi, 1), 'testo2': prima == null ? '' : tr(' · prima {prima}%', {'prima': prima})}),
          style: const TextStyle(color: kSmorto, fontSize: 13, height: 1.35),
        ),
      ]),
    );
  }
}

/// Riquadro per il profilo: i progressi di allenamento di ogni tema, visibili solo al giocatore.
class ProgressiAllenamento extends StatelessWidget {
  final Gioco gioco;
  const ProgressiAllenamento({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) {
    final a = Modi(gioco.progressi).allenamenti.entries.toList()
      ..sort((x, y) => (y.value.ultimo ?? '').compareTo(x.value.ultimo ?? ''));
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(Icons.lock_outline, color: kSmorto, size: 15),
        SizedBox(width: 6),
        Expanded(child: Text(tr('Solo tu vedi questa sezione.'), style: TextStyle(color: kSmorto, fontSize: 12.5))),
      ]),
      const SizedBox(height: 8),
      if (a.isEmpty)
        Pannello(child: Row(children: [
          Expanded(child: Text(tr('Non ti sei ancora allenato. L\'allenamento sceglie il tema dove vai peggio.'),
              style: TextStyle(color: kSmorto))),
          TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAllenamento(gioco: gioco))),
            child: Text(tr('Inizia')),
          ),
        ]))
      else
        for (final e in a.take(8)) BarraAllenamento(tema: e.key, stat: e.value, compatta: true),
    ]);
  }
}
