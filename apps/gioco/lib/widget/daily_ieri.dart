import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';

import '../servizi/aspetto_remoto.dart';
import '../servizi/daily_ieri.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

class DailyIeri extends StatefulWidget {
  final Gioco gioco;
  final String giorno;
  final Enigma enigma;
  const DailyIeri(
      {super.key,
      required this.gioco,
      required this.giorno,
      required this.enigma});

  @override
  State<DailyIeri> createState() => _StatoDailyIeri();
}

class _StatoDailyIeri extends State<DailyIeri> {
  late Future<RisultatoIeri?> _futuro = _carica();
  Future<RisultatoIeri?> _carica() async {
    final g = widget.gioco, giorno = widget.giorno, e = widget.enigma;
    if (!g.progressi.dailyGiocato(giorno) ||
        !AspettoRemoto.funzione('daily_ieri')) return null;
    final lingua = g.catalogo.lingua;
    final r = await g.server.get('/api/daily/ieri?lingua=$lingua',
        attesa: const Duration(seconds: 6));
    if (r.statusCode != 200) throw StateError('daily');
    return RisultatoIeri.leggi(
        jsonDecode(utf8.decode(r.bodyBytes)), giorno, lingua, e);
  }

  @override
  void didUpdateWidget(DailyIeri oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.gioco != oldWidget.gioco ||
        widget.giorno != oldWidget.giorno ||
        widget.enigma.id != oldWidget.enigma.id ||
        widget.enigma.parola != oldWidget.enigma.parola) {
      _futuro = _carica();
    }
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    if (!g.progressi.dailyGiocato(widget.giorno) ||
        !AspettoRemoto.funzione('daily_ieri')) return const SizedBox.shrink();
    return FutureBuilder<RisultatoIeri?>(
        future: _futuro,
        builder: (context, s) {
          if (s.connectionState != ConnectionState.done)
            return const SizedBox.shrink();
          final dati = s.data;
          if (s.hasError) {
            return Center(
                child: TextButton.icon(
                    onPressed: () => setState(() {
                          _futuro = _carica();
                        }),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(tr('Ricarica le statistiche di ieri'))));
          }
          if (dati == null) return const SizedBox.shrink();
          final mie = pisteSulTelefono(
              g.prefs, widget.giorno, g.catalogo.lingua, widget.enigma.id);
          return Padding(
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
              child: Pannello(
                  opaco: true,
                  raggio: 18,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(children: [
                          const Icon(Icons.nights_stay_rounded,
                              color: kOro, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Semantics(
                                  header: true,
                                  child: Text(tr('Il Daily di ieri'),
                                      style: serif(20, color: kOroChiaro)))),
                        ]),
                        const SizedBox(height: 6),
                        Text(widget.enigma.parola.toUpperCase(),
                            style: serif(23, spacing: .05, color: kTesto)),
                        Text(
                            tr('{n} giocatori',
                                {'n': Lingua.numero(dati.totale)}),
                            style:
                                const TextStyle(color: kSmorto, fontSize: 13)),
                        if (dati.primoColpo case final primo?) ...[
                          const SizedBox(height: 6),
                          Text(
                              tr('Il {n}% ha indovinato al primo tentativo.',
                                  {'n': primo}),
                              style:
                                  const TextStyle(color: kCiano, fontSize: 14)),
                        ],
                        if (dati.piste.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Text(tr('Le piste sbagliate più seguite'),
                              style: const TextStyle(
                                  color: kOroChiaro,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14)),
                          for (final pista in dati.piste) ...[
                            const SizedBox(height: 8),
                            Row(children: [
                              Expanded(
                                  child: Text(pista.parola,
                                      style: const TextStyle(
                                          color: kTesto, fontSize: 15))),
                              const SizedBox(width: 6),
                              Text('${pista.percentuale}%',
                                  style: const TextStyle(
                                      color: kTesto,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14)),
                            ]),
                            const SizedBox(height: 4),
                            ExcludeSemantics(
                                child: ClipRRect(
                                    borderRadius: BorderRadius.circular(4),
                                    child: LinearProgressIndicator(
                                        value: pista.percentuale / 100,
                                        minHeight: 4,
                                        backgroundColor:
                                            const Color(0xFF33314E),
                                        color: mie.contains(pista.parola)
                                            ? kCiano
                                            : kOro))),
                            if (mie.contains(pista.parola))
                              Padding(
                                  padding: const EdgeInsets.only(top: 3),
                                  child: Text(
                                      tr('Anche tu hai seguito questa pista'),
                                      style: const TextStyle(
                                          color: kCiano, fontSize: 13))),
                          ],
                          const SizedBox(height: 10),
                          Text(
                              tr('Ogni giocatore può aver provato più parole.'),
                              style: const TextStyle(
                                  color: kSmorto, fontSize: 12.5)),
                        ],
                      ])));
        });
  }
}
