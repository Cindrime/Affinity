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
    return Scaffold(
        appBar: AppBar(),
        body: SafeArea(
            child: ListView(padding: const EdgeInsets.all(20), children: [
          Text(e.titolo, style: serif(28, color: kOroChiaro)),
          const SizedBox(height: 16),
          if (e.descrizione != null) Text(e.descrizione!),
          Text(tr('Fino al {data}', {
            'data': MaterialLocalizations.of(context).formatMediumDate(e.fine)
          })),
          if (e.premio != null)
            Text(tr('Premio simbolico · {valore}', {'valore': e.premio!})),
          const SizedBox(height: 16),
          Text(minuti <= 0
              ? tr('Evento concluso')
              : tr('Tempo rimasto · {ore} h {minuti} min',
                  {'ore': minuti ~/ 60, 'minuti': minuti % 60})),
          if (minuti > 0 && e.modo != null && widget.disponibile)
            FilledButton(
                onPressed: () => Navigator.pop(context, e.modo),
                child: Text(tr('Apri {modo}', {'modo': e.modo!}))),
        ])));
  }
}
