import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

/// Idea 18: prova di grado. Tre enigmi un po' sopra il livello onesto, uno dopo l'altro:
/// risolverli tutti fa salire di grado (+100 monete); se uno sfugge si riprova domani.
class SchermataProva extends StatefulWidget {
  final Gioco gioco;

  /// Solo per le foto di prova: esiti già decisi.
  final List<bool?>? esitiProva;
  const SchermataProva({super.key, required this.gioco, this.esitiProva});

  static const premio = 100;

  @override
  State<SchermataProva> createState() => _SchermataProvaState();
}

class _SchermataProvaState extends State<SchermataProva> {
  Gioco get g => widget.gioco;
  late final List<Enigma> _enigmi = g.enigmiProva();
  late final List<bool?> _esiti = widget.esitiProva ?? _esitiSalvati();
  late final String _da = g.progressi.grado, _a = g.progressi.prossimoGrado ?? g.progressi.grado;
  bool _chiusa = false, _inGioco = false;

  /// Gli esiti della prova già iniziata per questo grado (se c'è), altrimenti tre caselle vuote.
  List<bool?> _esitiSalvati() {
    final corso = g.progressi.provaInCorso;
    final ids = [for (final e in _enigmi) e.id];
    if (corso != null && corso['grado'] == g.progressi.gradoIndice + 1 && _stessi(corso['ids'], ids)) {
      final l = corso['esiti'] as List? ?? const [];
      return [for (var i = 0; i < 3; i++) i < l.length ? l[i] as bool? : null];
    }
    return List<bool?>.filled(3, null);
  }

  static bool _stessi(Object? a, List<String> b) =>
      a is List && a.length == b.length && [for (var i = 0; i < b.length; i++) a[i].toString() == b[i]].every((x) => x);

  /// Ricorda la prova a metà: uscire e rientrare riprende dallo stesso enigma.
  Future<void> _salvaCorso() async {
    if (widget.esitiProva != null || _enigmi.length < 3) return;
    g.progressi.provaInCorso = {'grado': g.progressi.gradoIndice + 1, 'ids': [for (final e in _enigmi) e.id], 'esiti': _esiti};
    await g.progressi.salva();
  }

  int get _prossimo => _esiti.indexWhere((x) => x == null);
  bool get _fallita => _esiti.contains(false);
  bool get _superata => !_esiti.contains(null) && !_fallita;

  String _titoloEnigma(int indice) {
    final difficolta = indice < _enigmi.length
        ? Enigma.nomeDifficoltaDi(g.difficoltaDi(_enigmi[indice]))
        : null;
    return tr('Enigma {i}{testo}', {
      'i': indice + 1,
      'testo': difficolta == null ? '' : ' · ${tr(difficolta)}',
    });
  }

  Future<void> _gioca() async {
    if (_inGioco || _chiusa || _fallita || _enigmi.length < 3) return;
    final i = _prossimo;
    if (i < 0 || i >= _enigmi.length) return;
    _inGioco = true;
    try {
      await _giocaEnigma(i);
    } finally {
      _inGioco = false;
    }
  }

  Future<void> _giocaEnigma(int i) async {
    final e = _enigmi[i];
    await _salvaCorso();
    if (!mounted || ModalRoute.isCurrentOf(context) == false) return;
    // conta solo una partita arrivata alla fine (trovata, rivelata o saltata):
    // chi esce con Indietro a metà ritrova lo stesso enigma e non perde la prova.
    // Un enigma della prova sospesa potrebbe essere stato risolto altrove.
    // Per questa manche fa fede solo la partita appena terminata.
    bool? risolta;
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, unoSolo: true,
          titolo: tr('PROVA {numero}/3', {'numero': i + 1}), onFine: (p) => risolta = p.risolta),
    ));
    if (!mounted || risolta == null) return;
    setState(() => _esiti[i] = risolta);
    if (_fallita || _superata) {
      await _chiudi();
    } else {
      await _salvaCorso();
    }
  }

  Future<void> _chiudi() async {
    if (_chiusa) return;
    _chiusa = true;
    final pr = g.progressi;
    pr.provaInCorso = null;
    if (_superata) {
      pr.gradoIndice++;
      pr.provaRitento = null;
      await pr.aggiungiMonete(SchermataProva.premio, 'prova');
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Effetti.suono('grado');
        Effetti.vibra(3);
      }
    } else {
      pr.provaRitento = Progressi.giorno(DateTime.now().add(const Duration(days: 1)));
      await pr.salva();
    }
    g.feedback.aggiungi({'tipo': 'prova_grado', 'grado': _a, 'superata': _superata, 'elo': pr.livelloOnesto});
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final finita = _superata || _fallita;
    return Scaffold(
      body: Cosmo(scena: 'anfiteatro', 
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            TestataScena(arte: 'anfiteatro', child: Row(children: [
              IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: Semantics(header: true, child: Text(tr('Prova di grado'), style: serif(24)))),
            ])),
            const SizedBox(height: 8),
            TestataScena(arte: _superata ? 'trofei' : 'arena', child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
              child: Column(children: [
                LayoutBuilder(builder: (context, spazio) {
                  final verticale = spazio.maxWidth < MediaQuery.textScalerOf(context).scale(240);
                  final prima = _Grado(_da, attivo: !_superata);
                  final dopo = _Grado(_a, attivo: _superata);
                  if (verticale) return Column(children: [
                    prima, const Icon(Icons.arrow_downward, color: kOro), dopo,
                  ]);
                  return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                    Flexible(child: prima),
                    const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.arrow_forward, color: kOro)),
                    Flexible(child: dopo),
                  ]);
                }),
                const SizedBox(height: 12),
                Text(
                  tr('Tre enigmi scelti un po\' sopra il tuo livello onesto ({livelloOnesto}). Risolvili tutti e tre per diventare {a}. Se uno ti sfugge, riprovi domani.', {'livelloOnesto': g.progressi.livelloOnesto, 'a': _a}),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTesto, fontSize: 13.5, height: 1.4),
                ),
              ]),
            )),
            const SizedBox(height: 14),
            if (_enigmi.length >= 3 || finita)
              for (var i = 0; i < 3; i++)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  gradient: LinearGradient(colors: [
                    switch (_esiti[i]) {
                      true => const Color(0xFF164043),
                      false => const Color(0xFF452136),
                      null => i == _prossimo && !finita ? const Color(0xFF42304A) : const Color(0xFF191837),
                    },
                    const Color(0xFF10122A),
                  ]),
                  border: Border.all(
                      color: switch (_esiti[i]) {
                    true => const Color(0xFF7BE0A0),
                    false => const Color(0xFFFF8A8A),
                    null => _enigmi.length >= 3 && i == _prossimo && !finita ? kOro : const Color(0xFF3F3578),
                  }),
                ),
                child: Row(children: [
                  Icon(
                    switch (_esiti[i]) {
                      true => Icons.check_circle,
                      false => Icons.cancel,
                      null => _enigmi.length >= 3 && i == _prossimo && !finita ? Icons.play_circle_outline : Icons.lock_outline,
                    },
                    color: switch (_esiti[i]) {
                      true => const Color(0xFF7BE0A0),
                      false => const Color(0xFFFF8A8A),
                      null => i == _prossimo && !finita ? kOroChiaro : kSmorto,
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                        _esiti[i] == null
                            ? _titoloEnigma(i)
                            : tr(_esiti[i]! ? '«{parola}» trovata' : '«{parola}» sfuggita', {'parola': i < _enigmi.length ? _enigmi[i].parola : '?'}),
                        style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w600)),
                  ),
                ]),
              ),
            const SizedBox(height: 8),
            if (_superata)
              Pannello(
                child: Column(children: [
                  Text(tr('Ora sei {a}!', {'a': _a}), style: serif(24)),
                  const SizedBox(height: 6),
                  const Monete(SchermataProva.premio, dimensione: 22),
                ]),
              )
            else if (_fallita)
              Pannello(
                child: Text(tr('Prova non superata. Domani puoi riprovare con tre enigmi nuovi.'),
                    textAlign: TextAlign.center, style: TextStyle(color: kOroChiaro, fontSize: 15)),
              )
            else if (_enigmi.length < 3)
              Text(tr('Non ci sono abbastanza enigmi nuovi per la prova.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto))
            else
              PulsanteOro(_prossimo == 0 ? tr('Inizia la prova') : tr('Enigma {prossimo} di 3', {'prossimo': _prossimo + 1}), onTap: _gioca),
          ]),
        ),
      ),
    );
  }
}

class _Grado extends StatelessWidget {
  final String nome;
  final bool attivo;
  const _Grado(this.nome, {required this.attivo});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(99),
          color: attivo ? const Color(0x33E9C88D) : const Color(0xFF141832),
          border: Border.all(color: attivo ? kOro : const Color(0xFF3F3578)),
        ),
        child: Text(nome, textAlign: TextAlign.center, style: TextStyle(color: attivo ? kOroChiaro : kSmorto, fontSize: 15, fontWeight: FontWeight.w700)),
      );
}
