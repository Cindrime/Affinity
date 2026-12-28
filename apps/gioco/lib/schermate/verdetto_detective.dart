part of 'detective.dart';

/// Solo ciò che il giocatore ha già letto e deciso, senza consultare
/// il verdetto. Vale anche per i salvataggi precedenti al taccuino.
class _RipresaIndagine extends StatelessWidget {
  final List<CapitoloCaso> capitoli;
  final List<List<int>> ordine;
  final Map<String, bool> scelte;
  final Set<String> scartati;
  final bool compatto;
  const _RipresaIndagine({
    required this.capitoli,
    required this.ordine,
    required this.scelte,
    required this.scartati,
    required this.compatto,
  });

  @override
  Widget build(BuildContext context) {
    final tenuti = [
      for (final (c, cap) in capitoli.indexed)
        for (final i in ordine[c])
          if (scelte['$c-$i'] == true) cap.indizi[i].testo,
    ];
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: const Color(0xDB281D32),
        borderRadius: BorderRadius.circular(14),
        child: ExpansionTile(
          initiallyExpanded: !compatto,
          tilePadding: const EdgeInsets.symmetric(horizontal: 12),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          shape: const RoundedRectangleBorder(),
          iconColor: kOroChiaro,
          collapsedIconColor: kOroChiaro,
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          expansionAnimationStyle:
              movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
          title: Text(tr('Dove eravamo'), style: serif(17, color: kOroTitolo)),
          children: [
            if (capitoli.isNotEmpty)
              Text(capitoli.last.svelato,
                  style: const TextStyle(
                      color: kTesto, fontSize: 14, height: 1.4)),
            if (tenuti.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(tr('Tra gli indizi che hai tenuto'),
                  style: const TextStyle(color: kOroChiaro, fontSize: 13)),
              Text(tenuti.last,
                  style: const TextStyle(
                      color: kTesto, fontSize: 14, height: 1.4)),
            ],
            if (scartati.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(tr('Hai escluso {nomi}', {'nomi': scartati.join(', ')}),
                  style: const TextStyle(color: kSmorto, fontSize: 14)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Mostra esclusivamente l'ipotesi selezionata. Indietro, tocco fuori
/// dal foglio e Annulla non assegnano premi e non chiudono il fascicolo.
class _ConfermaIndagine extends StatelessWidget {
  final String ipotesi;
  final String? movente;
  final bool mistero, escluso;
  const _ConfermaIndagine({
    required this.ipotesi,
    required this.movente,
    required this.mistero,
    required this.escluso,
  });

  @override
  Widget build(BuildContext context) {
    void chiudi(bool conferma) {
      if (ModalRoute.isCurrentOf(context) == true)
        Navigator.pop(context, conferma);
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      backgroundColor: Colors.transparent,
      child: Pannello(
        opaco: true,
        child: ColonnaFinestra(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
                header: true,
                child: Text(
                    mistero
                        ? tr('Confermi la spiegazione?')
                        : tr('Confermi l’accusa?'),
                    style: serif(21, color: kOroTitolo))),
            const SizedBox(height: 12),
            Text(ipotesi,
                style: const TextStyle(
                    color: kTesto,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    height: 1.35)),
            if (escluso)
              Text(tr('Avevi escluso questa persona.'),
                  style:
                      const TextStyle(color: Color(0xFFFFCB98), fontSize: 14)),
            if (movente != null) ...[
              const SizedBox(height: 6),
              Text(tr('Movente: {movente}', {'movente': movente}),
                  style: const TextStyle(
                      color: kTesto, fontSize: 14, height: 1.4)),
            ],
            const SizedBox(height: 12),
            Text(tr('Dopo la conferma il caso si chiude.'),
                style: const TextStyle(color: kSmorto, fontSize: 14)),
            const SizedBox(height: 14),
            PulsanteOro(tr('Conferma'), onTap: () => chiudi(true)),
            TextButton(
                onPressed: () => chiudi(false), child: Text(tr('Annulla'))),
          ],
        ),
      ),
    );
  }
}

/// La scheda non specifica chi scagiona ogni indizio. Il confronto
/// si limita quindi a capitolo, testo e decisione realmente registrati.
class _BilancioCapitolo extends StatelessWidget {
  final int numero;
  final List<IndizioGiallo> indizi;
  final List<int> ordine;
  final Map<String, bool> scelte;
  const _BilancioCapitolo(
      {required this.numero, required this.ordine, required this.indizi, required this.scelte});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Capitolo {n}', {'n': numero + 1}),
              style: const TextStyle(
                  color: kOroChiaro,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          for (final i in ordine)
            _riscontro(indizi[i], scelte['$numero-$i']),
        ]),
      );

  Widget _riscontro(IndizioGiallo prova, bool? scelta) {
    final esatta = scelta == prova.vero;
    final colore = scelta == null
        ? kSmorto
        : esatta
            ? const Color(0xFF8EE6B0)
            : const Color(0xFFFFBDBD);
    final etichetta = switch ((scelta, prova.vero)) {
      (null, true) => tr('Vero'),
      (null, false) => tr('Pista falsa'),
      (true, true) => tr('Hai tenuto un indizio utile'),
      (true, false) => tr('Hai tenuto una pista falsa'),
      (false, true) => tr('Hai scartato un indizio utile'),
      (false, false) => tr('Hai scartato una pista falsa'),
    };
    return Padding(
      padding: const EdgeInsets.only(top: 7),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(
                scelta == null
                    ? Icons.help_outline
                    : esatta
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                color: colore,
                size: 17)),
        const SizedBox(width: 8),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(etichetta,
              style: TextStyle(
                  color: colore, fontSize: 13, fontWeight: FontWeight.w600)),
          Text(prova.testo,
              style: const TextStyle(color: kTesto, fontSize: 14, height: 1.4)),
        ])),
      ]),
    );
  }
}
