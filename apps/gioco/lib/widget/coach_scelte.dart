import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../servizi/coach.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// Impostazioni › «Tono di Loki» (Andrei, 13/12/2026): Loki può essere aggressivo, ma il giocatore lo può
/// ammorbidire. Se non sceglie, vale il tono della sua fascia d'età (minorenni: scherzoso; non detta: deciso).
class SceltaTonoLoki extends StatefulWidget {
  final SharedPreferences prefs;
  const SceltaTonoLoki({super.key, required this.prefs});
  @override
  State<SceltaTonoLoki> createState() => _SceltaTonoLokiState();
}

class _SceltaTonoLokiState extends State<SceltaTonoLoki> {
  @override
  void initState() {
    super.initState();
    CoachGioco.carica().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.prefs, attuale = CoachGioco.tono(p), aMano = CoachGioco.tonoAMano(p);
    final esempio = CoachGioco.esempioLoki(attuale);
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
          color: const Color(0xFF141832), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x59E1C287))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ClipOval(child: SizedBox(width: 26, height: 26, child: Image.asset(kImgPersonaggio('loki', 'base'), fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const Icon(Icons.sports_kabaddi, color: kOro)))),
          const SizedBox(width: 12),
          Expanded(child: Text(CoachGioco.testo('loki.titolo', 'Tono di Loki'),
              style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600, fontSize: 16))),
        ]),
        Padding(
          padding: const EdgeInsets.only(left: 38, top: 2, bottom: 8),
          child: Text(CoachGioco.testo('loki.spiega', 'Loki è il rivale: quanto può provocarti?'),
              style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        ),
        Padding(
          padding: const EdgeInsets.only(left: 38),
          child: Wrap(spacing: 8, runSpacing: 4, children: [
            for (final t in TonoLoki.values)
              ChoiceChip(
                label: Text(CoachGioco.nomeTono(t), style: const TextStyle(fontFamily: 'AffinitySans')),
                selected: attuale == t,
                selectedColor: kOro,
                showCheckmark: false,
                backgroundColor: const Color(0xFF141832),
                labelStyle: TextStyle(color: attuale == t ? const Color(0xFF21132A) : kTesto),
                onSelected: (_) async {
                  // scegliere il tono già predefinito per la propria età lo lascia «automatico»
                  await CoachGioco.scegliTono(p, t == CoachGioco.tonoPredefinito(p) ? null : t);
                  if (mounted) setState(() {});
                },
              ),
          ]),
        ),
        if (esempio != null)
          Padding(
            padding: const EdgeInsets.only(left: 38, top: 8),
            child: Text('${CoachGioco.testo('loki.esempio', 'Esempio')}: ${Lingua.cita(esempio)}',
                style: const TextStyle(color: kOroChiaro, fontSize: 12.5, fontStyle: FontStyle.italic)),
          ),
        if (!aMano)
          Padding(
            padding: const EdgeInsets.only(left: 38, top: 6),
            child: Text(CoachGioco.testo('loki.predefinito', 'Se non scegli tu: {tono}, in base alla tua età.',
                {'tono': CoachGioco.nomeTono(CoachGioco.tonoPredefinito(p))}),
                style: const TextStyle(color: kSmorto, fontSize: 12)),
          ),
      ]),
    );
  }
}

/// Profilo › «Il tuo coach»: automatico (parla chi è adatto al momento) o uno dei personaggi sbloccati.
class SceltaCoach extends StatefulWidget {
  final SharedPreferences prefs;
  final int risolti;
  const SceltaCoach({super.key, required this.prefs, required this.risolti});
  @override
  State<SceltaCoach> createState() => _SceltaCoachState();
}

class _SceltaCoachState extends State<SceltaCoach> {
  @override
  void initState() {
    super.initState();
    CoachGioco.carica().then((_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> _scegli(String? id) async {
    await CoachGioco.scegli(widget.prefs, id);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final scelto = CoachGioco.scelto(widget.prefs);
    final scalaTesto = MediaQuery.textScalerOf(context);
    final rapporto = (scalaTesto.scale(Scala.minima) / Scala.minima)
        .clamp(1.0, double.infinity)
        .toDouble();
    final larghezzaCarta = 12.0 + 84.0 * rapporto;
    final altezzaLista = 74.0 + 66.0 * rapporto;
    Widget carta({required String? id, required String nome, required String sotto, required Widget immagine, bool bloccato = false}) {
      final attivo = scelto == id;
      return Padding(
        padding: const EdgeInsets.only(right: 10),
        child: Semantics(
          button: true, selected: attivo, label: nome,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: bloccato ? null : () => _scegli(id),
            child: Container(
              width: larghezzaCarta,
              padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
              decoration: BoxDecoration(
                color: attivo ? const Color(0xFF2A2152) : const Color(0xFF141832),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: attivo ? kOro : bloccato ? const Color(0xFF2E2860) : kBordoOro, width: attivo ? 2 : 1),
              ),
              child: Column(children: [
                Expanded(child: Stack(alignment: Alignment.center, children: [
                  Opacity(opacity: bloccato ? .25 : 1, child: immagine),
                  if (bloccato) const Icon(Icons.lock_outline, color: kSmorto),
                  if (attivo) const Positioned(top: 0, right: 0, child: Icon(Icons.check_circle_rounded, color: kOro, size: 18)),
                ])),
                Text(nome, textAlign: TextAlign.center, style: serif(13, color: bloccato ? kSmorto : kOro, spacing: .1)),
                Text(sotto, maxLines: 3, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: kSmorto, fontSize: Scala.minima, height: 1.1)),
              ]),
            ),
          ),
        ),
      );
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(CoachGioco.testo('coach.spiega', 'Chi ti segue a inizio e fine partita. Nel suo campo parla sempre lo specialista.'),
          style: const TextStyle(color: kSmorto, fontSize: 12.5)),
      const SizedBox(height: 8),
      SizedBox(
        height: altezzaLista,
        child: ListView(scrollDirection: Axis.horizontal, children: [
          carta(
            id: null,
            nome: CoachGioco.testo('coach.automatico', 'Automatico'),
            sotto: CoachGioco.testo('coach.automaticoSpiega', 'chi serve al momento'),
            immagine: const Icon(Icons.auto_awesome_rounded, color: kOro, size: 38),
          ),
          for (final p in Personaggio.tutti)
            carta(
              id: p.id,
              nome: p.nome,
              sotto: widget.risolti >= p.sblocco ? tr(p.campo) : tr('a {sblocco} parole', {'sblocco': p.sblocco}),
              immagine: Image.asset(kImgPersonaggio(p.id, 'base'), fit: BoxFit.contain),
              bloccato: widget.risolti < p.sblocco,
            ),
        ]),
      ),
    ]);
  }
}
