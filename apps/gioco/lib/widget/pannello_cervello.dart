import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../servizi/lingua.dart';

/// Chi risponde a tutta l'IA di Allusive: Mira, che il server segue ovunque si trovi.
/// Dal 15/12/2026 non c'è più nessun altro modello da scegliere: qui si vede solo se è accesa e dove.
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

  Future<void> _aggiorna() async {
    setState(() { _occupato = true; _errore = null; });
    final (j, e) = await widget.gioco.account.gestione('cervello');
    if (!mounted) return;
    setState(() { _occupato = false; _errore = e; if (j != null) _stato = j; });
  }

  @override
  Widget build(BuildContext context) {
    final s = _stato;
    final mira = s?['mira'] as Map? ?? const {};
    final String riga;
    if (s == null) {
      riga = _errore ?? tr('Controllo chi è acceso…');
    } else if (mira['accesa'] == true) {
      riga = tr('Risponde Mira, adesso su {dove}.', {'dove': mira['dove'] ?? 'la sua macchina'});
    } else {
      riga = tr('Mira è spenta: il gioco usa le frasi già pronte.');
    }
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('Chi scrive per Allusive'), style: serif(20, color: kOroChiaro)),
      const SizedBox(height: 4),
      Text(tr('Vale per tutto il gioco: avventure, Detective, indizi, battute e chat. Mira viene seguita ovunque si sposti.'),
          style: TextStyle(color: kSmorto, fontSize: 12.5)),
      const SizedBox(height: 8),
      Row(children: [
        Expanded(child: Text(riga, style: const TextStyle(color: kTesto, fontSize: 13))),
        IconButton(tooltip: tr('Controlla di nuovo'), onPressed: _occupato ? null : () => _aggiorna(), icon: const Icon(Icons.refresh, color: kOroChiaro)),
      ]),
    ]));
  }
}
