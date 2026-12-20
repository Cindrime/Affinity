import '../widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'dart:async' show unawaited;
import '../servizi/dati.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/daily_ieri.dart';
import '../servizi/serie.dart';
import '../tema.dart';
import 'partita.dart';
import '../servizi/parola_settimana.dart';
import '../widget/frase_giorno.dart';
import '../servizi/lingua.dart';

/// Archivio dei Daily (proposta F3, 6/12/2026): i Daily degli ultimi 30 giorni.
/// Un giorno saltato si può recuperare: conta per la serie (così non si spezza per sbaglio),
/// ma senza i premi del Daily (niente bonus di 40 monete, niente classifica del giorno).
class SchermataArchivioDaily extends StatefulWidget {
  final Gioco gioco;
  const SchermataArchivioDaily({super.key, required this.gioco});
  @override
  State<SchermataArchivioDaily> createState() => _SchermataArchivioDailyState();
}

class _SchermataArchivioDailyState extends State<SchermataArchivioDaily> {
  Gioco get g => widget.gioco;
  List<(String, Enigma)>? _giorni;
  bool _inCorso = false;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (_giorni != null) setState(() => _giorni = null);
    try {
      final x = await g.archivioDaily();
      if (mounted) setState(() => _giorni = x);
    } on StateError {
      // Senza catalogo locale non è possibile ricostruire i giorni mancanti.
      if (mounted) setState(() => _giorni = []);
    }
  }

  Future<void> _gioca(String giorno, Enigma e) async {
    if (_inCorso) return;
    _inCorso = true;
    try {
      await giocaDailyArchivio(context, g, giorno, e, tr('Archivio Daily'));
    } finally {
      _inCorso = false;
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final giorni = _giorni;
    final pr = g.progressi;
    final compatto = MediaQuery.sizeOf(context).height < 680 ||
        MediaQuery.textScalerOf(context).scale(14) > 17;
    // «saltati» solo i giorni dopo il primo Daily giocato: a un giocatore nuovo non si dice che ne ha saltati 30 (QA 7/12)
    final primo = pr.giorniDaily.keys.fold<String?>(null, (a, b) => a == null || b.compareTo(a) < 0 ? b : a);
    final mancanti = giorni == null || primo == null ? 0 : giorni.where((x) => x.$1.compareTo(primo) > 0 && !pr.dailyGiocato(x.$1)).length;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'atlante', child: SafeArea(child: Column(children: [
        TestataScena(arte: 'atlante', child: Row(children: [
          IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back_rounded, color: kOroChiaro)),
          Expanded(child: Semantics(header: true, child: Text(tr('Archivio Daily'), style: serif(23, color: kOroTitolo)))),
        ])),
        Expanded(child: CustomScrollView(slivers: [
        SliverToBoxAdapter(child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 6),
          child: Pannello(opaco: true, raggio: 20, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ContenutoDelGiorno<String>(
              carica: (lingua, _) => parolaSettimana((via) async {
                final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                return (stato: r.statusCode, dati: r.bodyBytes);
              }, lingua),
              builder: (parola) => parola == null ? const SizedBox.shrink() : Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text("${tr('Parola della settimana')} · $parola", style: serif(16, color: kOroChiaro)),
              ),
            ),
            Text(tr('Serie attuale: {serieDaily} {testo}', {'serieDaily': pr.serieDaily, 'testo': trN(pr.serieDaily, 'giorno', 'giorni')}), style: serif(compatto ? 17 : 21, color: kOroChiaro)),
            if (!compatto && giorni != null && giorni.isNotEmpty) Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: ExcludeSemantics(child: Row(children: [
                for (final (giorno, _) in giorni.reversed)
                  Expanded(child: Center(child: DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle,
                      color: pr.dailyGiocato(giorno) ? kOroChiaro : const Color(0xFF353D58),
                      border: Border.all(color: pr.dailyGiocato(giorno) ? kOro : const Color(0xFF858EB0))),
                    child: const SizedBox.square(dimension: 6),
                  ))),
              ])),
            ),
            const SizedBox(height: 4),
            Text(
              giorni == null
                  ? tr('Carico gli ultimi 30 giorni…')
                  : primo == null
                      ? tr('Qui trovi i Daily degli ultimi 30 giorni. Valgono per la serie, ma senza bonus del Daily e senza classifica.')
                  : mancanti == 0
                      ? tr('Nessun Daily saltato. Puoi giocare anche quelli dei giorni prima: valgono per la serie, ma senza bonus del Daily e senza classifica.')
                      : tr('Hai saltato {mancanti} Daily: recuperali per tenere viva la serie. Valgono per la serie, ma senza bonus del Daily e senza classifica.', {'mancanti': mancanti}),
              style: const TextStyle(color: kSmorto, fontSize: 14, height: 1.4),
            ),
          ])),
        )),
        if (giorni != null && giorni.isNotEmpty && pr.dailyGiocato(giorni.first.$1) &&
            AspettoRemoto.funzione('daily_ieri'))
          SliverToBoxAdapter(child: DailyIeri(gioco: g, giorno: giorni.first.$1, enigma: giorni.first.$2)),
        if (giorni == null)
          const SliverToBoxAdapter(child: Center(child: AttesaCeleste(lato: 36, colore: kOroChiaro)))
        else if (giorni.isEmpty)
          SliverToBoxAdapter(child: StatoVuoto(arte: 'carta_diario', frase: tr('Nessun Daily in archivio.'),
            azione: tr('Riprova'), onTap: _carica))
        else
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
            sliver: SliverList.separated(
                itemCount: giorni.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (_, i) {
                  final (giorno, e) = giorni[i];
                  final fatto = pr.dailyGiocato(giorno);
                  return Material(
                    color: fatto ? const Color(0xED14182C) : const Color(0xFF242044),
                    borderRadius: BorderRadius.circular(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: fatto ? null : () => _gioca(giorno, e),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: fatto ? const Color(0x667169A3) : kBordoOro),
                        ),
                        child: Row(children: [
                          ExcludeSemantics(child: Container(
                              width: 40, height: 44, alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: const Color(0xFF10162F), borderRadius: BorderRadius.circular(10),
                                border: Border(top: BorderSide(color: fatto ? const Color(0xFF8EE6B0) : kOro, width: 3))),
                              child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                                DateTime.parse(giorno).day.toString().padLeft(2, '0'),
                                style: serif(21, color: fatto ? const Color(0xFF8EE6B0) : kOroChiaro))),
                            )),
                          const SizedBox(width: 12),
                          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(_data(context, giorno, lunga: true), style: TextStyle(color: fatto ? kSmorto : kTesto, fontSize: 15, fontWeight: FontWeight.w700)),
                            Text(fatto ? tr('Giocato') : tr('Da recuperare'), style: TextStyle(color: fatto ? const Color(0xFF8EE6B0) : kOroChiaro, fontSize: 13)),
                          ])),
                          if (fatto) const Icon(Icons.check_circle, color: Color(0xFF8EE6B0)) else Tooltip(message: tr('Gioca'),
                            child: const Icon(Icons.play_circle_fill_rounded, color: kOroChiaro, size: 26)),
                        ]),
                      ),
                    ),
                  );
                },
              )),
        ])),
      ]))),
    );
  }
}

String _data(BuildContext context, String giorno, {bool lunga = false}) {
  final d = DateTime.parse(giorno);
  final formato = MaterialLocalizations.of(context);
  return lunga ? formato.formatMediumDate(d) : formato.formatShortMonthDay(d);
}

/// Lo stesso recupero da archivio e da invito scaduto dopo mezzanotte.
/// Niente premio o classifica del Daily di oggi.
Future<void> giocaDailyArchivio(BuildContext context, Gioco g, String giorno, Enigma e, String uscita) async {
  if (g.progressi.dailyGiocato(giorno)) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
        tr('Daily del {giorno} giocato.', {'giorno': _data(context, giorno)}))));
    return;
  }
  Partita? finita;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (context) => SchermataPartita(unoSolo: true,
      gioco: g, enigma: e, modo: Modo.classic,
      etichettaUscita: uscita,
      titolo: 'DAILY · ${_data(context, giorno).toUpperCase()}',
      onFine: (p) => finita = p,
    ),
  ));
  if (finita == null) return;
  final prima = g.progressi.statoSerie(Progressi.giorno(g.oggiDaily)), vecchia = g.progressi.serieDaily;
  final serie = await g.progressi.recuperaDaily(giorno, g.oggiDaily);
  // salvaserie: se il recupero ha ricucito una serie interrotta lo si conta (anonimo) e il promemoria si aggiorna
  final dopo = g.progressi.statoSerie(Progressi.giorno(g.oggiDaily));
  if ((prima.tipo == TipoSerie.interrotta && dopo.tipo != TipoSerie.interrotta) || g.progressi.serieDaily > vecchia + 1) {
    unawaited(g.segnaSerie('ricucita', serie));
  }
  g.aggiornaWidget();
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(serie > 0
      ? tr('Daily del {giorno} recuperato. Serie: {serie} {testo}.', {'giorno': _data(context, giorno), 'serie': serie, 'testo': trN(serie, 'giorno', 'giorni')})
      : tr('Daily del {giorno} giocato.', {'giorno': _data(context, giorno)}))));
}
