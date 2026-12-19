import 'dart:async';
import 'package:flutter/material.dart';
import '../servizi/eventi.dart';
import '../servizi/frase_giorno.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

// Il calendario include l'intero giorno finale a Roma, anche al cambio d'ora.
Duration tempoEvento(EventoHome evento, DateTime ora) =>
    prossimaMezzanotte(evento.fine).difference(ora);

class SchermataEvento extends StatefulWidget {
  final EventoHome evento;
  final bool disponibile;
  const SchermataEvento(this.evento, {super.key, this.disponibile = true});
  @override
  State<SchermataEvento> createState() => _StatoEvento();
}

class _StatoEvento extends State<SchermataEvento> {
  Timer? _timer;
  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  void _aggiorna() {
    final ms = tempoEvento(widget.evento, DateTime.now()).inMilliseconds;
    if (ms > 0)
      _timer = Timer(Duration(milliseconds: (ms - 1) % 60000 + 1), () {
        if (mounted) setState(_aggiorna);
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.evento;
    final minuti =
        (tempoEvento(e, DateTime.now()).inMilliseconds / 60000).ceil();
    final attivo = minuti > 0;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'lanterne', sfondoAnimato: false,
        child: SafeArea(child: Center(child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(padding: const EdgeInsets.all(16), children: [
            const Align(alignment: Alignment.centerLeft, child: BackButton(color: kOroChiaro)),
            const SizedBox(height: 28),
            Pannello(opaco: true, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Icon(attivo ? Icons.auto_awesome : Icons.event_available_rounded,
                  size: 36, color: kOroChiaro),
              const SizedBox(height: 12),
              Semantics(header: true, child: Text(e.titolo, textAlign: TextAlign.center, style: serif(28, color: kOroChiaro))),
              const SizedBox(height: 10),
              Text(tr('Fino al {data}', {
                'data': MaterialLocalizations.of(context).formatMediumDate(e.fine)
              }), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
              const Divider(height: 30, color: kBordoOro),
              if (e.descrizione != null) Text(e.descrizione!, style: const TextStyle(color: kTesto, height: 1.5)),
              if (e.premio != null) Padding(padding: const EdgeInsets.only(top: 16),
                child: Row(children: [
                  const Icon(Icons.card_giftcard_rounded, color: kOro),
                  const SizedBox(width: 10),
                  Expanded(child: Text(tr('Premio simbolico · {valore}', {'valore': e.premio!}),
                    style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700))),
                ])),
              const SizedBox(height: 20),
              Text(!attivo ? tr('Evento concluso') : tr('Tempo rimasto · {ore} h {minuti} min',
                {'ore': minuti ~/ 60, 'minuti': minuti % 60}),
                textAlign: TextAlign.center, style: TextStyle(color: attivo ? kCiano : kSmorto)),
              if (attivo && e.modo != null && widget.disponibile) ...[
                const SizedBox(height: 16),
                FilledButton(
                  style: FilledButton.styleFrom(backgroundColor: kOroChiaro, foregroundColor: kInchiostro,
                    minimumSize: const Size(0, 50)),
                  onPressed: () => Navigator.pop(context, e.modo),
                  child: Text(tr('Apri {modo}', {'modo': e.modo!}), textAlign: TextAlign.center)),
              ],
            ])),
          ]),
        ))),
      ),
    );
  }
}
