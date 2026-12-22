import 'package:flutter/material.dart';
import '../servizi/eventi.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

class StrisciaEventi extends StatelessWidget {
  final List<EventoHome> eventi;
  final ValueChanged<EventoHome>? apri;
  const StrisciaEventi(this.eventi, {super.key, this.apri});

  @override
  Widget build(BuildContext context) {
    final date = MaterialLocalizations.of(context);
    return Column(children: [
      for (final evento in eventi)
        RigaCeleste(
          icona: Icons.flag_outlined,
          titolo: evento.titolo, righeTitolo: 2,
          testo: [if (evento.modo != null) evento.modo!, tr('Fino al {data}', {'data': date.formatMediumDate(evento.fine)})].join(' · '),
          onTap: apri == null ? null : () => apri!(evento)),
    ]);
  }
}
