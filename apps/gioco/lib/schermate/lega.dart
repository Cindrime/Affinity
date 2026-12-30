import '../widget/scultura_3d.dart';
import '../widget/lustro_premi.dart';
import 'ripresa_lettura.dart';
import 'benvenuto.dart' show InvitoAccount;
import '../widget/scena_destinazione.dart';
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/scheletro.dart';
import '../widget/avatar.dart';
import '../servizi/lingua.dart';
import '../servizi/posizione_lingua.dart';

/// Idea 33: lega settimanale da 30 giocatori di livello simile. Ogni partita dà punti
/// (meno indizi = più punti, il Daily vale di più); a fine settimana i primi 3 vincono monete.
class SchermataLega extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const SchermataLega({super.key, required this.gioco, this.prova});
  @override
  State<SchermataLega> createState() => _SchermataLegaState();
}

class _SchermataLegaState extends State<SchermataLega> with RipresaLettura<SchermataLega> {
  Gioco get g => widget.gioco;
  Map<String, dynamic>? _d;
  String? _errore;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() => leggi(() async {
    if (widget.prova != null) {
      setState(() => _d = widget.prova);
      return null;
    }
    if (!g.account.registrato) return null;
    final (j, e) = await g.account.acc('lega');
    if (!mounted) return null;
    setState(() {
      _d = j ?? _d;
      _errore = e ?? (j == null ? tr('Errore del server.') : null);
    });
    return e;
  });

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final membri = [for (final x in d?['membri'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final premi = [for (final x in d?['premi'] as List? ?? const []) (x as num).toInt()];
    final fine = DateTime.tryParse('${d?['fine']}T00:00:00Z')?.add(const Duration(days: 1));
    final residuo = fine?.difference(DateTime.now());
    final giorni = residuo == null || residuo <= Duration.zero ? null : (residuo.inMilliseconds / Duration.millisecondsPerDay).ceil();
    final divisione = tr('${d?['divisione'] ?? 'Bronzo'}');
    final metallo = switch (d?['divisione'] ?? 'Bronzo') {
      'Bronzo' => 'bronzo',
      'Argento' => 'argento',
      'Oro' => 'oro',
      _ => 'leggendaria',
    };
    final salgono = (d?['salgono'] as num?)?.toInt() ?? 0, scendono = (d?['scendono'] as num?)?.toInt() ?? 0;
    final attivi = membri.where((m) => ((m['punti'] as num?) ?? 0) > 0).length;
    return Scaffold(
      body: Cosmo(scena: 'lega',
        child: SafeArea(
          child: RefreshIndicator(
            color: kOro,
            backgroundColor: kInchiostro,
            onRefresh: _aggiorna,
            child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(14, 4, 14, 24), children: [
              TestataScena(arte: 'anfiteatro', child: Row(children: [
                IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Lega della settimana'), style: serif(23)))),
              ])),
              if (!g.account.registrato && widget.prova == null)
                InvitoAccount(g, tr('Accedi e gioca una partita per entrare nella tua lega settimanale.'))
              else if (d == null)
                _errore != null
                    ? ErroreCaricamento(_errore!, riprova: () {
                        setState(() => _errore = null);
                        _aggiorna();
                      })
                    : const Scheletro.inLinea(righe: 6)
              else ...[
                if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
                const SizedBox(height: 14),
                ScenaDestinazione(arte: kImgArte('trofei'), accento: kCiano,
                  altezzaArte: 132,
                  simbolo: LustroPremio(
                    colore: switch (metallo) {
                      'bronzo' => LustroPremio.metallo(3),
                      'argento' => LustroPremio.metallo(2),
                      'oro' => kOro,
                      _ => kViola,
                    },
                    child: SizedBox.square(dimension: 84, child: Scultura3D(
                      percorso: 'assets/grafica/coppe/coppa_lega_$metallo.webp',
                      alternativa: Image.asset('assets/grafica/coppe/coppa_lega_$metallo.webp',
                        width: 84, height: 84, excludeFromSemantics: true),
                    ))),

                  child: Column(children: [
                    Text(tr('Divisione {divisione}', {'divisione': divisione}), style: serif(28, color: kAvorio), textAlign: TextAlign.center),
                    if (membri.isEmpty || ((d['posizione'] as num?) ?? 0) > 0)
                      Text(membri.isEmpty ? tr('Gioca una partita per entrare in una lega') : tr('Lega {lega} · sei {posizione}° su {membri}', {'lega': d['lega'], 'posizione': d['posizione'], 'membri': membri.length}),
                        style: serif(18), textAlign: TextAlign.center),
                    const SizedBox(height: 4),
                    Text(
                        salgono + scendono == 0
                            ? tr('Promozioni e retrocessioni partono quando la lega ha almeno 10 giocatori attivi.')
                            : [
                                if (salgono > 0) tr('I primi {salgono} salgono di divisione', {'salgono': salgono}),
                                if (scendono > 0) tr('gli ultimi {scendono} scendono', {'scendono': scendono}),
                              ].join(', ') + '.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kTesto, fontSize: 12.5)),
                    const SizedBox(height: 6),
                    Text(
                        [
                          tr('Fino a 30 giocatori. Da 20 a 60 punti in base agli indizi, fino a 8 per i tentativi e 12 per la difficoltà. Daily +20.'),
                          if (giorni != null) tr('Finisce tra {giorni} {testo}.', {'giorni': giorni, 'testo': trN(giorni, 'giorno', 'giorni')}),
                        ].join(' '),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.35)),
                    TextButton.icon(
                      icon: const Icon(Icons.info_outline_rounded, size: 16),
                      label: Text(tr('Come si ottengono i punti?'), textAlign: TextAlign.center),
                      onPressed: () => showDialog<void>(
                        context: context,
                        builder: (c) => AlertDialog(
                          scrollable: true, backgroundColor: const Color(0xFF141832),
                          title: Text(tr('Punti di Lega'), style: serif(21)),
                          content: Text([
                            tr('Un indizio vale 60 punti. Ogni indizio in più ne toglie 10.'),
                            tr('Al primo tentativo ottieni 8 punti extra, al secondo o terzo 5, dal quarto al decimo 2.'),
                            tr('La difficoltà vale da 0 a 12 punti extra. Il Daily risolto ne aggiunge 20.'),
                            tr('Se perdi dopo almeno un tentativo e 3 secondi ottieni 2 punti. Una resa immediata non conta.'),
                            tr('Contano fino a 40 partite al giorno. La stessa soluzione vale una volta alla settimana.'),
                          ].join('\n\n'), style: const TextStyle(color: kTesto, height: 1.3, fontSize: 14)),
                          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Chiudi')))],
                        ),
                      ),
                    ),
                    if (premi.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(tr('Premi'), style: serif(16, color: kOroChiaro)),
                      Wrap(alignment: WrapAlignment.spaceEvenly, spacing: 12, runSpacing: 8, children: [
                        for (var i = 0; i < premi.length; i++)
                          Column(mainAxisSize: MainAxisSize.min, children: [
                            if (i < 3) LustroPremio(colore: LustroPremio.metallo(i + 1), child: MedagliaPodio(i + 1, lato: 32))
                            else Text(etichettaPosizione(i + 1, Lingua.codice.value), style: serif(16)),
                            const SizedBox(height: 4),
                            Monete(premi[i], dimensione: 15),
                          ]),
                      ]),
                    ],
                  ]),
                ),
                if (membri.length > 1)
                  ExcludeSemantics(child: SizedBox(height: 12, child: Row(children: [
                    for (var i = 0; i < membri.length; i++)
                      Expanded(child: Center(child: Container(
                        height: membri[i]['io'] == true ? 6 : 2,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: membri[i]['io'] == true ? kCiano : i < salgono
                              ? const Color(0xFF7BE0A0)
                              : i >= attivi - scendono && i < attivi ? const Color(0xFFFF8A8A)
                              : const Color(0xFF695E91),
                        ),
                      ))),
                  ])))
                else const SizedBox(height: 12),
                for (var i = 0; i < membri.length; i++)
                  Container(
                    margin: const EdgeInsets.only(bottom: 6),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [
                        membri[i]['io'] == true ? const Color(0xFF1E4151)
                          : i < 3 ? const [Color(0xFF44344C), Color(0xFF283952), Color(0xFF412B40)][i]
                          : const Color(0xFF141832),
                        const Color(0xFF11152C),
                      ]),
                      borderRadius: BorderRadius.circular(17),
                      boxShadow: membri[i]['io'] == true ? const [BoxShadow(color: Color(0x4071E1F4), blurRadius: 12)] : null,
                      border: Border.all(color: membri[i]['io'] == true ? kCiano
                          : i < 3 ? const [Color(0xADE9C88D), Color(0xADCEE0FD), Color(0xADF2A87E)][i]
                          : kFiletto),
                    ),
                    child: Semantics(selected: membri[i]['io'] == true, child: Row(children: [
                      if (i < salgono)
                        Tooltip(message: tr('Zona promozione'), child: Icon(Icons.arrow_upward_rounded, size: 16, color: Color(0xFF7BE0A0)))
                      else if (scendono > 0 && i >= attivi - scendono && i < attivi)
                        Tooltip(message: tr('Zona retrocessione'), child: Icon(Icons.arrow_downward_rounded, size: 16, color: Color(0xFFFF8A8A)))
                      else
                        const SizedBox(width: 16),
                      SizedBox(width: 34, child: i < 3
                          ? MedagliaPodio(i + 1, lato: 30)
                          : Text('${i + 1}', semanticsLabel: etichettaPosizione(i + 1, Lingua.codice.value),
                              textAlign: TextAlign.center, style: serif(17, spacing: 0))),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text('@${membri[i]['nick']}',
                              style: TextStyle(color: kTesto, fontWeight: membri[i]['io'] == true ? FontWeight.w800 : FontWeight.w600)),
                          Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                            if (membri[i]['partite'] is num)
                              Text(trN(membri[i]['partite'] as num, '{n} partita', '{n} partite'),
                                  style: const TextStyle(color: kSmorto, fontSize: 12)),
                            Text(Lingua.numero((membri[i]['punti'] as num?) ?? 0), style: const TextStyle(color: kOroChiaro, fontSize: 15, fontWeight: FontWeight.w800, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                          ]),
                        ]),
                      ),
                    ])),
                  ),
              ],
            ]),
          ),
        ),
      ),
    );
  }
}
