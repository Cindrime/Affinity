part of '../../schermate/modalita.dart';

/// Riepilogo di una sessione Lampo: punti, record personale e record degli amici.
class _FineLampo extends StatelessWidget {
  final Gioco gioco;
  final int punti, trovate, giocate, migliore;
  /// Monete del bonus Lampo (tempo avanzato e serie), oltre a quelle di ogni parola: prima non si vedevano (QA 7/12).
  final int moneteLampo;
  final bool record, incompleta;
  const _FineLampo({required this.gioco, this.moneteLampo = 0, required this.punti, required this.trovate, required this.giocate,
      required this.record, required this.migliore, required this.incompleta});

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: const Color(0xFF14102C),
        icon: IconaAffinity(record ? Icons.emoji_events_rounded : Icons.bolt_rounded, lato: 46),
        title: Text(record ? tr('Nuovo record!') : tr('Sessione finita'), style: serif(22), textAlign: TextAlign.center),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(trN(punti, '{n} punto', '{n} punti'), textAlign: TextAlign.center, style: serif(34, color: kOroChiaro)),
          Text(tr('{trovate} trovate su {giocate}{testo}', {'trovate': trovate, 'giocate': giocate, 'testo': incompleta ? tr(' (sessione interrotta)') : ''}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
          if (moneteLampo > 0) ...[
            const SizedBox(height: 4),
            Text(tr('Bonus Lampo per velocità e serie: +{monete} monete', {'monete': moneteLampo}), textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
          ],
          const SizedBox(height: 6),
          Text(tr('Il tuo record: {migliore}', {'migliore': migliore}), textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
          if (gioco.account.registrato) ...[
            const SizedBox(height: 14),
            FutureBuilder<(Map<String, dynamic>?, String?)>(
              future: gioco.account.acc('lampo-amici'),
              builder: (c, snap) {
                final amici = [for (final x in snap.data?.$1?['amici'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
                if (snap.connectionState != ConnectionState.done) {
                  return const SizedBox(height: 24, width: 24, child: CircularProgressIndicator(strokeWidth: 2, color: kOro));
                }
                if (amici.isEmpty) return Text(tr('Quando i tuoi amici giocano a Lampo, qui vedi i loro record.'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5));
                final righe = [...amici, {'nick': 'Tu', 'record': migliore, 'io': true}]
                  ..sort((a, b) => (b['record'] as num).compareTo(a['record'] as num));
                return Column(mainAxisSize: MainAxisSize.min, children: [
                  Semantics(header: true, child: Text(tr('Record degli amici'), textAlign: TextAlign.center, style: const TextStyle(color: kOro, fontWeight: FontWeight.w700))),
                  const SizedBox(height: 4),
                  for (final (i, x) in righe.take(6).indexed)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                      decoration: x['io'] == true ? BoxDecoration(
                        color: kOro.withValues(alpha: .1), borderRadius: BorderRadius.circular(10)) : null,
                      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                        SizedBox(width: 24, child: Text('${i + 1}.', style: const TextStyle(color: kSmorto))),
                        Expanded(flex: 2, child: Text(x['io'] == true ? tr('Tu') : '@${x['nick']}',
                            style: TextStyle(color: x['io'] == true ? kOroChiaro : kTesto, fontWeight: x['io'] == true ? FontWeight.w800 : FontWeight.w500))),
                        const SizedBox(width: 6),
                        Flexible(child: Text('${x['record']}', textAlign: TextAlign.end,
                          style: TextStyle(color: x['io'] == true ? kOroChiaro : kTesto, fontWeight: FontWeight.w700))),
                      ]),
                    ),
                ]);
              },
            ),
          ],
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(tr('Esci'))),
          TextButton(onPressed: () => Navigator.pop(context, true), child: Text(tr('Altra sessione'))),
        ],
      );
}
