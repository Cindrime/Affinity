import 'package:flutter/material.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// Solo dai risultati pubblici, senza ricostruire mosse o tempi individuali.
/// La svolta è il round in cui la coppia ha preso il vantaggio definitivo.
/// A chi non vince mostriamo il proprio round con lo scarto più favorevole.
class SvoltaCoppia extends StatelessWidget {
  final List<Map<String, dynamic>> esiti;
  final String squadra, mioNick;
  const SvoltaCoppia(
      {super.key,
      required this.esiti,
      required this.squadra,
      required this.mioNick});

  @override
  Widget build(BuildContext context) {
    if (esiti.isEmpty || !const ['A', 'B'].contains(squadra)) {
      return const SizedBox.shrink();
    }
    final altra = squadra == 'A' ? 'B' : 'A';
    var vantaggio = 0, svolta = 0, migliore = 0;
    int? scarto;
    for (final (i, esito) in esiti.indexed) {
      final noi = esito[squadra], loro = esito[altra];
      if (esito['round'] != i ||
          noi is! int ||
          loro is! int ||
          noi < 0 ||
          loro < 0 ||
          esito['vince'] !=
              (noi == loro
                  ? '-'
                  : noi > loro
                      ? squadra
                      : altra)) {
        return const SizedBox.shrink();
      }
      if (vantaggio == 0 && noi > loro) svolta = i;
      vantaggio += noi.compareTo(loro);
      if (scarto == null || noi - loro >= scarto) {
        scarto = noi - loro;
        migliore = i;
      }
    }
    final indice = vantaggio > 0 ? svolta : migliore;
    final esito = esiti[indice];
    final righe = esito['righe'];
    if (righe is! List) return const SizedBox.shrink();
    final coppia =
        righe.whereType<Map>().where((r) => r['squadra'] == squadra).toList();
    if (coppia.length != 2) return const SizedBox.shrink();
    final io = coppia.where((r) => r['nick'] == mioNick).firstOrNull;
    final altro = coppia.where((r) => r['nick'] != mioNick).firstOrNull;
    final nick = altro?['nick'];
    final a = io?['contributo'], b = altro?['contributo'];
    if (a is! num ||
        b is! num ||
        !a.isFinite ||
        !b.isFinite ||
        a < 0 ||
        b < 0 ||
        nick is! String ||
        nick.isEmpty ||
        (a + b).round() != esito[squadra] ||
        a + b == 0) return const SizedBox.shrink();
    final loro = esito[altra] as int;
    final insieme =
        esito['vince'] == squadra && a.round() <= loro && b.round() <= loro;
    final quota = a / (a + b);
    Widget contributo(String nome, num valore, Color tinta) =>
        Column(children: [
          Text(nome,
              textAlign: TextAlign.center,
              style: TextStyle(color: tinta, fontSize: 13)),
          Text(Lingua.decimale(valore, 2),
              style:
                  const TextStyle(fontWeight: FontWeight.w700, color: kTesto)),
        ]);
    return Pannello(
      opaco: true,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 10),
      child: Column(children: [
        Semantics(
            header: true,
            child: Text(
                vantaggio > 0
                    ? tr('La svolta · enigma {n}', {'n': indice + 1})
                    : tr('La vostra intesa · enigma {n}', {'n': indice + 1}),
                textAlign: TextAlign.center,
                style: serif(17))),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: contributo(tr('TU'), a, kOroChiaro)),
          const Icon(Icons.add, size: 16, color: kSmorto),
          Expanded(child: contributo('@$nick', b, kCiano)),
        ]),
        const SizedBox(height: 6),
        ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: ColoredBox(
                color: kCiano,
                child: FractionallySizedBox(
                    widthFactor: quota,
                    alignment: Alignment.centerLeft,
                    child: const ColoredBox(
                        color: kOroChiaro, child: SizedBox(height: 5))))),
        const SizedBox(height: 6),
        Text(
            tr('Punti di squadra · {noi} a {loro}',
                {'noi': esito[squadra], 'loro': loro}),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kSmorto, fontSize: 13)),
        if (insieme)
          Text(tr('Avete vinto grazie ai punti di entrambi.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kOroChiaro, fontSize: 13)),
      ]),
    );
  }
}
