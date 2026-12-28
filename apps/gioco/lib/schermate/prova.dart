import '../widget/scultura_3d.dart';
import '../widget/home/sala_celeste.dart' show DidascaliaCeleste;
import '../widget/collezione.dart' show kImgEmblema;
import '../widget/collezione_3d.dart';
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import 'partita.dart';
import '../widget/trionfo.dart';
import '../widget/regia_esito.dart';
import '../servizi/aspetto_remoto.dart';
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
  PremioModo? _premio;
  final _percorso = ScrollController();

  @override
  void dispose() {
    _percorso.dispose();
    super.dispose();
  }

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
    final sessione = (g.account.token, g.account.codice);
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
    if (!mounted || risolta == null || sessione != (g.account.token, g.account.codice)) return;
    setState(() => _esiti[i] = risolta);
    // Sul telefono piccolo l'ultimo enigma parte spesso dal fondo della
    // pagina. Al rientro la promozione deve essere già visibile.
    if (_superata && _percorso.hasClients) _percorso.jumpTo(0);
    if (_fallita || _superata) {
      await _chiudi();
    } else {
      await _salvaCorso();
    }
  }

  Future<void> _chiudi() async {
    if (_chiusa) return;
    _chiusa = true;
    final gioco = g, pr = gioco.progressi;
    final sessione = (gioco.account.token, gioco.account.codice);
    pr.provaInCorso = null;
    if (_superata) {
      pr.gradoIndice++;
      pr.provaRitento = null;
      _premio = const PremioModo(SchermataProva.premio, null);
      _premio = await PremioModo.riscuoti(gioco, 'prova', SchermataProva.premio);
      if (sessione != (gioco.account.token, gioco.account.codice)) return;
      if (mounted && ModalRoute.of(context)?.isCurrent == true) {
        Effetti.suono('grado');
        Effetti.vibra(3);
      }
    } else {
      final oggi = DateTime.now();
      pr.provaRitento = Progressi.giorno(DateTime(oggi.year, oggi.month, oggi.day + 1));
      await pr.salva();
    }
    if (sessione != (gioco.account.token, gioco.account.codice)) return;
    gioco.feedback.aggiungi({'tipo': 'prova_grado', 'grado': _a, 'superata': _superata, 'elo': pr.livelloOnesto});
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final finita = _superata || _fallita;
    final emblema = kImgEmblema(Progressi.gradi.indexWhere((x) => x.$2 == _a).clamp(0, 99));
    return Scaffold(
      body: Cosmo(scena: 'anfiteatro', 
        child: SafeArea(
          child: ListView(controller: _percorso, padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
            TestataScena(arte: 'anfiteatro', child: Row(children: [
              IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: Semantics(header: true, child: Text(tr('Prova di grado'), style: serif(24)))),
            ])),
            const SizedBox(height: 8),
            Center(child: DidascaliaCeleste(_superata ? tr('Grado raggiunto') : tr('Il prossimo grado'))),
            const SizedBox(height: 4),
            Semantics(header: true, child: Text(_a, textAlign: TextAlign.center, style: serif(36, color: kAvorio))),
            Center(child: Stack(children: [
              AstrolabioCeleste(
                lato: (MediaQuery.sizeOf(context).height * .32).clamp(170.0, 290.0),
                child: FractionallySizedBox(
                  widthFactor: .62,
                  heightFactor: .62,
                  child: Scultura3D(
                    percorso: emblema,
                    stile: _superata ? Stile3D.premio : Stile3D.oggetto,
                    impulso: _prossimo,
                    alternativa: Image.asset(emblema, fit: BoxFit.contain, excludeFromSemantics: true),
                  ),
                )),
              if (_superata && AspettoRemoto.funzione('vittorie_astrali'))
                Positioned.fill(child: RegiaEsito(child: LuceTrionfo(
                  _a == Progressi.gradi.last.$2 ? Trionfo.infinity : Trionfo.grado,
                ))),
              if (_superata) PositionedDirectional(bottom: 0, end: 0, child: PulsanteModello3D(percorso: emblema)),
            ])),
            const SizedBox(height: 6),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Flexible(child: _Grado(_da, attivo: !_superata)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10), child: Icon(Icons.arrow_forward, color: kOroVivo, size: 20)),
              Flexible(child: _Grado(_a, attivo: _superata)),
            ]),
            const SizedBox(height: 12),
            if (!finita) ...[
              Text(
                tr('Tre enigmi scelti un po\' sopra il tuo livello onesto ({livelloOnesto}). Risolvili tutti e tre per diventare {a}. Se uno ti sfugge, riprovi domani.', {'livelloOnesto': g.progressi.livelloOnesto, 'a': _a}),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFDFE3F6), fontSize: 14, height: 1.4),
              ),
              const SizedBox(height: 14),
            ],
            if (_enigmi.length >= 3 || finita)
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (var i = 0; i < 3; i++) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 3), child: TappaCeleste(
                  icona: switch (_esiti[i]) {
                    true => Icons.check_rounded,
                    false => Icons.close_rounded,
                    null => _enigmi.length >= 3 && i == _prossimo && !finita ? Icons.auto_awesome : Icons.lock_outline_rounded,
                  },
                  attiva: _esiti[i] == null && _enigmi.length >= 3 && i == _prossimo && !finita,
                  tinta: switch (_esiti[i]) { true => const Color(0xFF7BE0A0), false => const Color(0xFFFF8A8A), null => null },
                  titolo: _esiti[i] == null
                      ? _titoloEnigma(i)
                      : tr(_esiti[i]! ? '«{parola}» trovata' : '«{parola}» sfuggita', {'parola': i < _enigmi.length ? _enigmi[i].parola : '?'}),
                ))),
              ]),
            const SizedBox(height: 8),
            if (_superata)
              Pannello(
                child: Column(children: [
                  Text(tr('Ora sei {a}!', {'a': _a}), style: serif(24)),
                  const SizedBox(height: 6),
                  if (_premio?.confermato case final int n when n > 0)
                    Monete(n, dimensione: 22)
                  else if (_premio != null)
                    Text(_premio!.testo(), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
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
          border: Border.all(color: attivo ? kOroVivo : kFiletto),
        ),
        child: FittedBox(fit: BoxFit.scaleDown, child: Text(nome, textAlign: TextAlign.center, style: TextStyle(color: attivo ? kOroChiaro : kSmorto, fontSize: 15, fontWeight: FontWeight.w700))),
      );
}
