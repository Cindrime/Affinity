import '../widget/stato_vuoto.dart';
import '../widget/modalita/fregi_mini.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../servizi/missioni.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import '../servizi/lingua.dart';
import '../servizi/categorie_nomi.dart';

/// Filo tematico: 5 parole legate da un tema nascosto. Dopo la 2ª si può tentare di
/// indovinare il tema (una volta sola, 4 scelte): prima lo indovini, più monete prendi.
class SchermataFilo extends StatefulWidget {
  final Gioco gioco;
  final Filo? filo;
  /// Chiamata appena il filo ricevuto è finito, senza aspettare che si lasci la pagina.
  final VoidCallback? onFinito;
  const SchermataFilo({super.key, required this.gioco, this.filo, this.onFinito});
  @override
  State<SchermataFilo> createState() => _SchermataFiloState();
}

class _SchermataFiloState extends State<SchermataFilo> {
  Gioco get g => widget.gioco;
  late Filo? _f = widget.filo ?? _nuovo();
  bool _premiato = false, _giocando = false;
  PremioModo? _accredito;
  bool _doppio = false;

  Filo? _nuovo() => Filo.crea(
      g.catalogo.liberi, (e) => g.temaDi(e) ?? g.temi[e.parolaItaliana], g.progressi.risolti);

  Future<void> _gioca() async {
    final f = _f;
    final e = f?.prossimo;
    if (_giocando || f == null || e == null) return;
    _giocando = true;
    final sessione = (g.account.token, g.account.codice);
    try {
      // Un enigma può essere già stato risolto in un altro modo di gioco.
      // Solo l'esito di questa tappa conta. Indietro conserva la parola.
      bool? esito;
      await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(
          gioco: g,
          enigma: e,
          modo: Modo.filo,
          titolo: '${tr('Filo').toUpperCase()} · ${f.fatti + 1}/${f.enigmi.length}',
          unoSolo: true,
          etichettaUscita: tr('Continua il filo'),
          onFine: (p) => esito = p.risolta,
        ),
      ));
      if (!mounted || esito == null || sessione != (g.account.token, g.account.codice)) return;
      setState(() => f.registra(esito!));
      if (f.finito) await _premia();
      // Con onFine la gestione dopo partita è delegata al chiamante.
      if (mounted) await g.pubblicita.dopoPartita();
    } finally {
      _giocando = false;
    }
  }

  Future<void> _premia() async {
    final f = _f;
    if (f == null || _premiato) return;
    _premiato = true;
    if (identical(f, widget.filo)) widget.onFinito?.call();
    final gioco = g, sessione = (g.account.token, g.account.codice);
    if (f.bonus > 0) {
      _doppio = MinigiocoDelGiorno.e('filo');
      final previsto = f.bonus * (_doppio ? 2 : 1);
      _accredito = PremioModo(previsto, null);
      final ricevuta = await PremioModo.riscuoti(gioco, 'filo', previsto);
      if (sessione != (gioco.account.token, gioco.account.codice)) return;
      if (mounted && _f == f) {
        _accredito = ricevuta;
        if ((ricevuta.confermato ?? 0) > 0) Effetti.vibra(2);
      }
    }
    await Obiettivi.evento(gioco.progressi, 'filo');
    if (sessione != (gioco.account.token, gioco.account.codice)) return;
    gioco.feedback.aggiungi({'tipo': 'filo', 'tema': f.tema, 'trovate': f.trovate, 'ipotesi': f.ipotesi, 'dopo': f.ipotesiDopo});
    if (mounted) setState(() {});
  }

  /// Perché le 5 parole stavano insieme (dicembre 2026): il tema che le lega e la coppia
  /// più vicina tra loro, con la percentuale di affinità del gioco.
  String? _spiegazione(Filo f) {
    final parole = [for (final e in f.enigmi) e.parola];
    String? a, b;
    var meglio = -1.0;
    for (var i = 0; i < parole.length; i++) {
      for (var j = i + 1; j < parole.length; j++) {
        if (!(g.sasd.percentuali?.contiene(parole[i]) ?? g.sasd.conosce(parole[i]))) continue;
        final v = g.sasd.valuta(g.perParola(parole[i]), parole[j]).percentuale ?? 0;
        if (v > meglio) {
          meglio = v;
          a = parole[i];
          b = parole[j];
        }
      }
    }
    final tema = tr('Il filo era «{tema}»: {parole} sono tutte parole di questo tema.', {'tema': nomeCategoria(f.tema), 'parole': parole.join(', ')});
    if (a == null || meglio <= 0) return tema;
    return tr('{tema} Le più legate tra loro sono «{a}» e «{b}», con {meglio} di affinità.', {'tema': tema, 'a': a, 'b': b, 'meglio': formattaPct(meglio)});
  }

  Future<void> _indovina() async {
    final f = _f;
    if (f == null || !f.puoIndovinare) return;
    final bonus = (Filo.bonusIpotesi[f.fatti] ?? 0) * MinigiocoDelGiorno.moltiplicatore('filo');
    final scelta = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      sheetAnimationStyle: movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 22,
          child: ColonnaFinestra(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Row(children: [
              Expanded(child: Text(tr('Qual è il filo?'), style: serif(22))),
              TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'))),
            ]),
            const SizedBox(height: 4),
            Text(tr('Una sola possibilità · se è giusto: +{fatti} monete', {'fatti': bonus}),
                style: const TextStyle(color: kSmorto, fontSize: 13)),
            const SizedBox(height: 12),
            for (final s in f.scelte)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => Navigator.pop(c, s),
                    child: Ink(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        color: const Color(0xFF2A2260),
                        border: Border.all(color: const Color(0x59E1C287)),
                      ),
                      child: Text(nomeCategoria(s), style: const TextStyle(color: kTesto, fontSize: 16, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ),
              ),
          ]),
        ),
      ),
    );
    if (scelta == null || !mounted) return;
    final giusto = f.indovina(scelta);
    giusto ? Effetti.vibra(3) : Effetti.vibra(1);
    setState(() {});
    final messaggio = giusto
        ? tr('Esatto! Il filo è «{tema}»: +{ipotesiDopo} monete a fine filo.', {'tema': nomeCategoria(f.tema), 'ipotesiDopo': bonus})
        : tr('Non è quello. Scoprirai il filo alla fine.');
    annuncia(context, messaggio);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: giusto ? const Color(0xFF1E3A2C) : const Color(0xFF3A2440),
      content: Text(messaggio),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final f = _f;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'osservatorio', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Filo tematico')),
            Expanded(
              child: f == null
                  ? ListView(padding: const EdgeInsets.all(16), children: [
                      StatoVuoto.informativo(arte: 'carta_filo', frase: tr('Non ci sono abbastanza enigmi per un filo.')),
                    ])
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                      RiquadroIllustrato(arte: 'carta_filo', cielo: 130, child: Center(
                        child: Column(children: [
                          Text(f.finito ? tr('Il filo era') : tr('Un filo nascosto'), textAlign: TextAlign.center, style: serif(27, color: kAvorio)),
                          const SizedBox(height: 4),
                          Semantics(label: f.finito || f.indovinato ? null : tr('Tema nascosto'), excludeSemantics: !(f.finito || f.indovinato),
                            child: Text(f.finito || f.indovinato ? nomeCategoria(f.tema) : '? ? ?', textAlign: TextAlign.center, style: serif(24, color: kOroVivo))),
                          const SizedBox(height: 6),
                          Text(
                              f.finito
                                  ? tr('Hai trovato {trovate} parole su {enigmi}.', {'trovate': f.trovate, 'enigmi': f.enigmi.length})
                                  : tr('5 parole legate da un tema segreto. Dalla 2ª puoi provare a indovinarlo: prima ci arrivi, più monete prendi.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: kTesto, fontSize: 14, height: 1.4)),
                        ]),
                      )),
                      const SizedBox(height: 14),
                      for (var i = 0; i < f.enigmi.length; i++) _Perla(i: i, f: f),
                      const SizedBox(height: 14),
                      if (f.finito) ...[
                        if (_spiegazione(f) case final testo?)
                          Pannello(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Icon(Icons.lightbulb_outline_rounded, color: kOro, size: 22),
                            const SizedBox(width: 10),
                            Expanded(child: Text(testo, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.4))),
                          ])),
                        const SizedBox(height: 14),
                        if (f.bonus > 0)
                          Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(99),
                                color: const Color(0x33E9C88D),
                                border: Border.all(color: kBordoOro),
                              ),
                              child: Wrap(
                                alignment: WrapAlignment.center,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 5,
                                runSpacing: 3,
                                children: [
                                  if (_accredito?.confermato case final int n when n > 0)
                                    Monete(n, dimensione: 17)
                                  else if (_accredito != null)
                                    Text(_accredito!.testo(), style: const TextStyle(color: kOroChiaro)),
                                  Text(
                                    (_doppio && _accredito?.confermato == _accredito?.previsto
                                            ? tr('  bonus del filo · ×2 oggi')
                                            : tr('  bonus del filo'))
                                        .trimLeft(),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: kOroChiaro, fontSize: 13),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        const SizedBox(height: 14),
                        PulsanteOro(tr('Nuovo filo'), onTap: () => setState(() {
                              _f = _nuovo();
                              _premiato = false;
                              _accredito = null;
                              _doppio = false;
                            })),
                      ] else ...[
                        PulsanteOro(f.fatti == 0 ? tr('Inizia il filo') : tr('Parola {fatti} di {enigmi}', {'fatti': f.fatti + 1, 'enigmi': f.enigmi.length}), onTap: _gioca),
                        const SizedBox(height: 10),
                        if (f.puoIndovinare)
                          PulsanteScuro(icona: Icons.psychology_alt_outlined, testo: tr('Indovina il filo'), evidenziato: true, onTap: _indovina)
                        else if (f.ipotesi != null)
                          Center(
                            child: Text(f.indovinato ? tr('✓ Filo indovinato') : tr('Ipotesi usata: «{ipotesi}»', {'ipotesi': nomeCategoria(f.ipotesi!)}),
                                style: TextStyle(color: f.indovinato ? const Color(0xFF7BE0A0) : kSmorto, fontSize: 14)),
                          )
                        else
                          Center(
                              child: Text(tr('Potrai indovinare il filo dopo la 2ª parola'), style: TextStyle(color: kSmorto, fontSize: 13))),
                      ],
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _Perla extends StatelessWidget {
  final int i;
  final Filo f;
  const _Perla({required this.i, required this.f});
  @override
  Widget build(BuildContext context) {
    final fatto = i < f.fatti;
    final ok = fatto && f.esiti[i];
    final attiva = i == f.fatti && !f.finito;
    final e = f.enigmi[i];
    // VoiceOver: niente «trattino basso» ripetuto, ma lo stato della parola
    final etichetta = fatto || f.finito
        ? '${tr('Parola {n}', {'n': i + 1})}: ${e.parola}, ${!fatto ? tr('non giocata') : ok ? tr('trovata') : tr('sfuggita')}'
        : '${tr('Parola {n}', {'n': i + 1})}: ${trN(e.parola.length, 'da trovare, {n} lettera', 'da trovare, {n} lettere')}';
    return Semantics(label: etichetta, excludeSemantics: true, child: CustomPaint(
      foregroundPainter: IncisioneMini(FregioMini.filo, indice: i, ultimo: i == f.enigmi.length - 1, acceso: fatto || attiva),
      child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [
          attiva ? const Color(0xFF4A3A46) : const Color(0xED1A1E3A),
          const Color(0xED141832),
        ]),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: attiva ? kOro : (ok ? const Color(0x997BE0A0) : kFiletto)),
      ),
      child: Row(children: [
        Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle,
              border: Border.all(color: attiva ? kOroChiaro : ok ? const Color(0xFF7BE0A0) : kBordoOro),
              gradient: RadialGradient(center: Alignment.topLeft, radius: 1.15,
                colors: [attiva ? kOroChiaro : const Color(0xFF39305A), attiva ? kOro : kInchiostro]),
              boxShadow: attiva ? const [BoxShadow(color: Color(0x66FDD285), blurRadius: 12)] : null),
          child: Text('${i + 1}', style: serif(15, color: attiva ? kInchiostro : ok ? const Color(0xFF7BE0A0) : kOro, spacing: 0)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: !fatto && !f.finito ? Wrap(spacing: 4, runSpacing: 7, children: [
            for (var j = 0; j < e.parola.length; j++)
              Container(width: 11, height: 3, decoration: BoxDecoration(
                color: attiva ? kOroChiaro : const Color(0xFF8887AF), borderRadius: BorderRadius.circular(3))),
          ]) : Text(
            e.parola.toUpperCase(),
            style: serif(17, color: fatto ? (ok ? kOroTitolo : kSmorto) : const Color(0xFFA39DC6), spacing: .08),
          ),
        ),
        if (fatto) Icon(ok ? Icons.check_circle : Icons.cancel_outlined, color: ok ? const Color(0xFF7BE0A0) : const Color(0xFFFF9B9B)),
      ]),
    )));
  }
}
