part of '../../schermate/home.dart';

/// Idea 91: le 3 missioni del giorno con il pulsante per ritirare il premio.
class _MissioniDelGiorno extends StatelessWidget {
  final List<Map<String, dynamic>> lista;
  final void Function(String id) onRitira;
  const _MissioniDelGiorno({required this.lista, required this.onRitira});
  @override
  Widget build(BuildContext context) => Pannello(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.flag_circle_outlined, color: kOro, size: 22),
            const SizedBox(width: 8),
            Text(tr('Missioni del giorno'), style: serif(17)),
            const Spacer(),
            Text('${lista.where((x) => x['ritirata'] == true).length}/${lista.length}', style: const TextStyle(color: kSmorto, fontSize: 13)),
          ]),
          const SizedBox(height: 6),
          for (final x in lista)
            Builder(builder: (_) {
              final m = Missione.per(x['id'] as String);
              final prog = x['prog'] as int;
              final fatta = prog >= m.obiettivo, ritirata = x['ritirata'] == true;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Icon(ritirata ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: ritirata ? const Color(0xFF7BE0A0) : (fatta ? kOro : kSmorto), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.testo,
                          style: TextStyle(
                              color: ritirata ? kSmorto : kTesto,
                              fontSize: 14,
                              decoration: ritirata ? TextDecoration.lineThrough : null)),
                      if (m.obiettivo > 1 && !ritirata)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                                value: prog / m.obiettivo, minHeight: 5, color: kCiano, backgroundColor: const Color(0x22FFFFFF)),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  if (fatta && !ritirata)
                    SizedBox(width: 92, child: PulsanteOro(tr('Ritira {premio}', {'premio': m.premio}), altezza: 34, dimensione: 13, onTap: () => onRitira(m.id)))
                  else
                    Opacity(opacity: ritirata ? .4 : 1, child: Monete(m.premio, dimensione: 13)),
                ]),
              );
            }),
        ]),
      );
}
