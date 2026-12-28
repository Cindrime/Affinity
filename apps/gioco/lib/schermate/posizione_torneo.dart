part of 'tornei_online.dart';

// La distanza è dal posto immediatamente superiore, oppure dal secondo.
// Punteggio e spareggio arrivano insieme nella stessa fotografia del server.
Iterable<Widget> _distaccoTorneo(Map p) sync* {
  const stile = TextStyle(color: kTesto, fontSize: 14, height: 1.4);
  if (p['pari'] == true) {
    yield Text(tr('A pari merito'), style: stile);
  }
  if (p['criterio'] == 'ordine') {
    yield Text(
        tr('Stessi punti, soluzioni e tempo. Decide l’ordine di iscrizione.'),
        style: stile);
    return;
  }
  final n = p['distacco'];
  if (n is! num || n <= 0) return;
  final valore = switch (p['criterio']) {
    'punti' => trN(n, '{n} punto', '{n} punti'),
    'risolti' => trN(n, '{n} enigma risolto', '{n} enigmi risolti'),
    'tempo' => '$n s',
    _ => '',
  };
  if (valore.isEmpty) return;
  final motivo = switch (p['criterio']) {
    'risolti' => tr('Punti pari'),
    'tempo' => tr('Punti e soluzioni pari'),
    _ => '',
  };
  yield Text(
      [
        if (motivo.isNotEmpty) motivo,
        if (p['posizione'] == 1)
          tr('Vantaggio sul secondo · {valore}', {'valore': valore})
        else
          tr('Distacco da chi ti precede · {valore}', {'valore': valore}),
      ].join(' · '),
      style: stile);
}

class _ProiezioneTorneo extends StatelessWidget {
  final Map dati;
  const _ProiezioneTorneo(this.dati);

  @override
  Widget build(BuildContext context) {
    final monete = dati['monete'];
    final premi = [
      if (monete is num) trN(monete, '{n} moneta', '{n} monete'),
      if (dati['ticket'] == 'weekend')
        tr('Ticket e prossimo ingresso gratuito'),
      if (dati['ticket'] == 'mondiale') tr('Ticket mondiale'),
      if (Pubblicita.guadagniAccesi && dati['giorni'] is num)
        tr('{n} giorni senza video', {'n': dati['giorni']}),
    ];
    return Pannello(
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Semantics(
          header: true,
          child: Text(
            tr('Posizione provvisoria · {posto}', {'posto': dati['posizione']}),
            style: serif(19, color: kOroChiaro),
          )),
      ..._distaccoTorneo(dati),
      if (dati['massimo'] case final num n)
        Text(
            tr('Massimo teorico · {punti}',
                {'punti': trN(n, '{n} punto', '{n} punti')}),
            style: const TextStyle(color: kSmorto, fontSize: 14, height: 1.4)),
      if (premi.isNotEmpty)
        Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
                tr('Premio stimato · {premio}', {'premio': premi.join(' · ')}),
                style: const TextStyle(
                    color: kCiano, fontSize: 14, fontWeight: FontWeight.w600))),
    ]));
  }
}

// Soluzioni e tempo servono per capire gli spareggi. Li esponiamo solo
// per i punteggi ripetuti e solo se presenti nella classifica pubblicata.
Iterable<Widget> _righeFinali(Iterable<Map> righe, String io) sync* {
  final visti = <num>{}, pari = <num>{};
  for (final r in righe) {
    final punti = r['punti'];
    if (punti is num && !visti.add(punti)) pari.add(punti);
  }
  for (final r in righe) {
    final punti = r['punti'], premio = r['premio'];
    final mia = r['nick'] == io;
    yield Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Text(
        tr('{posizione}° @{nick}{testo}{testo2}{testo3}', {
          'posizione': r['posizione'],
          'nick': r['nick'],
          'testo':
              punti is num ? ' · ${trN(punti, '{n} punto', '{n} punti')}' : '',
          'testo2': _premioCircuito(r['premioCircuito']),
          'testo3': premio is num && premio > 0
              ? ' · +${trN(premio, '{n} moneta', '{n} monete')}'
              : '',
        }),
        style: TextStyle(
            color: mia ? kOroChiaro : kTesto,
            fontWeight: mia ? FontWeight.w700 : FontWeight.w400),
      ),
    );
    final risolti = r['risolti'], tempo = r['tempo'];
    if (pari.contains(punti) && risolti is num && tempo is num) {
      yield Text(
          "${trN(risolti, '{n} enigma risolto', '{n} enigmi risolti')} · $tempo s",
          style: const TextStyle(color: kSmorto, fontSize: 13));
    }
  }
}
