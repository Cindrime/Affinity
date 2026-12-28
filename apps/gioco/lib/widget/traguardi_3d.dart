import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'collezione.dart';
import 'collezione_3d.dart';
import 'movimento.dart';
import 'scultura_3d.dart';

/// Nel profilo il posto in primo piano appartiene al ritratto. Il tocco
/// sull'emblema lo cede al grado, inclusa Recluta che non ha una prova.
class GradoProfilo extends StatelessWidget {
  final Progressi progressi;
  const GradoProfilo({super.key, required this.progressi});

  @override
  Widget build(BuildContext context) {
    final gradi = Progressi.gradi;
    final grado = progressi.gradoIndice.clamp(0, gradi.length - 1);
    final immagine = kImgEmblema(grado);
    final disponibile = haModello3D(immagine);
    final riga = Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      ExcludeSemantics(
          child: Miniatura3D(
              percorso: immagine,
              lato: 26,
              alternativa: Image.asset(immagine, width: 26, height: 26))),
      const SizedBox(width: 7),
      Flexible(
          child: Text(
              tr('{grado} · Livello {livello}', {
                'grado': gradi[grado].$2,
                'livello': progressi.livello,
              }),
              style: const TextStyle(
                  color: Color(0xFFEAD9C4),
                  fontSize: 15,
                  fontWeight: FontWeight.w600))),
      if (disponibile)
        const Icon(Icons.chevron_right_rounded, color: kOro, size: 19),
    ]);
    if (!disponibile) return riga;
    return _Accesso(
      titolo: tr('Grado raggiunto'),
      premi: [for (var i = 0; i <= grado; i++) (kImgEmblema(i), gradi[i].$2)],
      child: riga,
    );
  }
}

/// Mostra il record accanto alla serie attuale, anche se è ripartita da zero.
/// Il numero di giorni non viene mai arrotondato alla soglia del modello.
class SerieArchivio extends StatelessWidget {
  final int serie, record;
  final bool compatto;
  const SerieArchivio(
      {super.key,
      required this.serie,
      required this.record,
      required this.compatto});

  @override
  Widget build(BuildContext context) {
    final testo = Text(
        tr('Serie attuale: {serieDaily} {testo}', {
          'serieDaily': serie,
          'testo': trN(serie, 'giorno', 'giorni'),
        }),
        style: serif(compatto ? 17 : 21, color: kOroChiaro));
    final premi = [
      for (final n in sogliaSerie)
        if (n <= record)
          if (emblemaSerie(n) case final percorso?)
            (percorso, tr('{n} giorni', {'n': n})),
    ];
    if (premi.isEmpty || !haModello3D(premi.last.$1)) return testo;
    return _Accesso(
      titolo: '${tr('Serie Daily')} · ${tr('Traguardo')}',
      premi: premi,
      child: Row(children: [
        _Emblema(percorso: premi.last.$1, lato: compatto ? 46 : 58),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          testo,
          Text('${tr('record serie')} · ${tr('{n} giorni', {'n': record})}',
              style: const TextStyle(color: kTesto, fontSize: 13)),
        ])),
        const Icon(Icons.chevron_right_rounded, color: kOro, size: 19),
      ]),
    );
  }
}

class _Emblema extends StatelessWidget {
  final String percorso;
  final double lato;
  const _Emblema({required this.percorso, required this.lato});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: SizedBox.square(
          dimension: lato,
          child: Scultura3D(
              percorso: percorso,
              stile: Stile3D.premio,
              priorita: 10,
              alternativa: Image.asset(percorso, fit: BoxFit.contain)),
        ),
      );
}

/// Si possono sfogliare solo gli emblemi raggiunti. Non c'è un secondo
/// inventario da sincronizzare: i dati provengono dai progressi del giocatore.
class _Accesso extends StatelessWidget {
  final String titolo;
  final List<(String, String)> premi;
  final Widget child;
  const _Accesso(
      {required this.titolo, required this.premi, required this.child});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        hint: titolo,
        child: SuperficieTattile(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _apri(context),
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48), child: child),
        ),
      );

  void _apri(BuildContext context) {
    var indice = premi.length - 1;
    showDialog<void>(
      context: context,
      builder: (c) => StatefulBuilder(builder: (_, cambia) {
        final (immagine, nome) = premi[indice];
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding:
              const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 350),
            child: Pannello(
                opaco: true,
                child: SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(titolo,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kOroChiaro)),
                  const SizedBox(height: 8),
                  DecoratedBox(
                    decoration: const BoxDecoration(
                        gradient: RadialGradient(
                            colors: [Color(0x525E83F3), Color(0x005E83F3)])),
                    child: _Emblema(percorso: immagine, lato: 148),
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    if (premi.length > 1)
                      IconButton(
                          tooltip: tr('Indietro'),
                          onPressed:
                              indice > 0 ? () => cambia(() => indice--) : null,
                          icon: const Icon(Icons.chevron_left_rounded)),
                    Expanded(
                        child: Semantics(
                            liveRegion: true,
                            child: Text(nome,
                                textAlign: TextAlign.center,
                                style: serif(22)))),
                    if (premi.length > 1)
                      IconButton(
                          tooltip: tr('Avanti'),
                          onPressed: indice + 1 < premi.length
                              ? () => cambia(() => indice++)
                              : null,
                          icon: const Icon(Icons.chevron_right_rounded)),
                  ]),
                  const SizedBox(height: 14),
                  Row(children: [
                    PulsanteModello3D(percorso: immagine),
                    const SizedBox(width: 8),
                    Expanded(
                        child: PulsanteScuro(
                            icona: Icons.close,
                            testo: tr('Chiudi'),
                            onTap: () => Navigator.pop(c))),
                  ]),
                ]))),
          ),
        );
      }),
    );
  }
}
