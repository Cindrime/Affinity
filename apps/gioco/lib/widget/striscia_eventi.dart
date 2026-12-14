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
    if (eventi.isEmpty) return const SizedBox.shrink();
    final date = MaterialLocalizations.of(context);
    return LayoutBuilder(
        builder: (context, vincoli) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.only(bottom: 12),
              child:
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                for (final evento in eventi)
                  Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: SizedBox(
                          width: (vincoli.maxWidth * .86)
                              .clamp(120, 300)
                              .toDouble(),
                          child: InkWell(
                            onTap: apri == null ? null : () => apri!(evento),
                            child: Pannello(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    if (evento.modo != null)
                                      Text(evento.modo!,
                                          style: const TextStyle(
                                              color: kTesto, fontSize: 15)),
                                    Text(evento.titolo,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: serif(18, color: kOroChiaro)),
                                    const SizedBox(height: 4),
                                    Text(
                                        tr('Fino al {data}', {
                                          'data':
                                              date.formatMediumDate(evento.fine)
                                        }),
                                        style: const TextStyle(
                                            color: kTesto, fontSize: 15)),
                                  ],
                                )),
                          ))),
              ]),
            ));
  }
}
