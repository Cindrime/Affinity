import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../servizi/lingua.dart';

/// Chi risponde a tutta l'IA di Allusive (dicembre 2026): Mira, che il server segue ovunque si trovi,
/// oppure la vecchia Surrexi quando è collegata. Se il cervello scelto è spento, il server usa l'altro.
class PannelloCervello extends StatefulWidget {
  final Gioco gioco;
  const PannelloCervello({super.key, required this.gioco});
  @override
  State<PannelloCervello> createState() => _PannelloCervelloState();
}

class _PannelloCervelloState extends State<PannelloCervello> {
  Map<String, dynamic>? _stato;
  String? _errore;
  bool _occupato = false;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna([String? scelta]) async {
    setState(() { _occupato = true; _errore = null; });
    final (j, e) = await widget.gioco.account.gestione('cervello', scelta == null ? null : {'scelta': scelta});
    if (!mounted) return;
    setState(() { _occupato = false; _errore = e; if (j != null) _stato = j; });
  }

  @override
  Widget build(BuildContext context) {
    final s = _stato;
    final scelta = s?['scelta']?.toString() ?? 'mira', attivo = s?['attivo']?.toString();
    final mira = s?['mira'] as Map? ?? const {}, surrexi = s?['surrexi'] as Map? ?? const {};
    final miraAccesa = mira['accesa'] == true, surrexiCollegata = surrexi['collegata'] == true;
    String riga;
    if (s == null) {
      riga = _errore ?? tr('Controllo chi è acceso…');
    } else if (attivo == null) {
      riga = tr('Adesso sono spenti tutti e due: il gioco usa le frasi già pronte.');
    } else if (attivo != scelta) {
      riga = attivo == 'mira'
          ? tr('Surrexi non è collegata: intanto risponde Mira ({dove}).', {'dove': mira['dove'] ?? ''})
          : tr('Mira è spenta: intanto risponde Surrexi.');
    } else {
      riga = attivo == 'mira' ? tr('Risponde Mira, adesso su {dove}.', {'dove': mira['dove'] ?? 'la sua macchina'}) : tr('Risponde Surrexi, la vecchia intelligenza.');
    }
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('Chi scrive per Allusive'), style: serif(20, color: kOroChiaro)),
      const SizedBox(height: 4),
      Text(tr('Vale per tutto il gioco: avventure, Detective, indizi, battute e chat. Mira viene seguita ovunque si sposti.'),
          style: TextStyle(color: kSmorto, fontSize: 12.5)),
      const SizedBox(height: 10),
      SegmentedButton<String>(
        segments: [
          ButtonSegment(value: 'mira', label: Text(miraAccesa ? tr('Mira') : tr('Mira · spenta'))),
          ButtonSegment(value: 'surrexi', enabled: surrexiCollegata || scelta == 'surrexi',
              label: Text(surrexiCollegata ? tr('Surrexi') : tr('Surrexi · non collegata'))),
        ],
        selected: {scelta},
        onSelectionChanged: _occupato || s == null ? null : (v) => _aggiorna(v.first),
      ),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text(riga, style: const TextStyle(color: kTesto, fontSize: 13))),
        IconButton(tooltip: tr('Controlla di nuovo'), onPressed: _occupato ? null : () => _aggiorna(), icon: const Icon(Icons.refresh, color: kOroChiaro)),
      ]),
    ]));
  }
}
