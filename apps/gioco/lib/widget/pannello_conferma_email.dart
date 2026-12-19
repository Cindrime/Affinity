import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../servizi/dati.dart';
import '../tema.dart';

/// Pannello admin (Giocatori e regali): premio per chi conferma l'email e interruttore
/// «premi di valore solo con email confermata» (spento finché Andrei non decide). Solo italiano, come il resto dell'admin.
class PannelloConfermaEmail extends StatefulWidget {
  final Gioco gioco;
  /// Dati finti per le prove (niente server).
  final Map<String, dynamic>? prova;
  const PannelloConfermaEmail({super.key, required this.gioco, this.prova});
  @override
  State<PannelloConfermaEmail> createState() => _PannelloConfermaEmailState();
}

class _PannelloConfermaEmailState extends State<PannelloConfermaEmail> {
  Map<String, dynamic>? _dati;
  String? _errore;
  bool _occupato = false;
  final _premio = TextEditingController();

  @override
  void initState() {
    super.initState();
    _carica();
  }

  @override
  void dispose() {
    _premio.dispose();
    super.dispose();
  }

  void _metti(Map<String, dynamic> j) {
    _dati = j;
    _premio.text = '${j['premio'] ?? 100}';
  }

  Future<void> _carica() async {
    if (widget.prova != null) {
      setState(() => _metti(widget.prova!));
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('email-conferma');
    if (!mounted) return;
    setState(() {
      _errore = e;
      if (j != null) _metti(j);
    });
  }

  Future<void> _salva(Map<String, dynamic> cambio) async {
    if (widget.prova != null) {
      setState(() => _metti({..._dati!, ...cambio}));
      return;
    }
    setState(() => _occupato = true);
    final (j, e) = await widget.gioco.account.gestione('email-conferma', cambio);
    if (!mounted) return;
    setState(() {
      _occupato = false;
      _errore = e;
      if (j != null) _metti(j);
    });
    if (e == null) ScaffoldMessenger.maybeOf(context)?.showSnackBar(const SnackBar(content: Text('Salvato.')));
  }

  Future<void> _interruttore(bool acceso) async {
    if (acceso) {
      final si = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF1C1838),
          title: Text('Accendere l\'obbligo?', style: serif(20)),
          content: const Text(
              'Da subito chi ha un account con email NON confermata non potrà creare tornei pubblici né iscriversi a tornei pubblici, qualificazioni e finali finché non conferma. Apple e Google passano sempre, i tornei Party restano liberi.',
              style: TextStyle(color: kSmorto, height: 1.35)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: const Text('Annulla', style: TextStyle(color: kSmorto))),
            TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Accendi', style: TextStyle(color: kOro))),
          ],
        ),
      );
      if (si != true) return;
    }
    await _salva({'premiValore': acceso});
  }

  @override
  Widget build(BuildContext context) {
    final d = _dati;
    return Pannello(
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.mark_email_read_outlined, color: kOroChiaro),
          const SizedBox(width: 8),
          Expanded(child: Semantics(header: true, child: Text("Conferma dell'email", style: serif(19)))),
        ]),
        const SizedBox(height: 6),
        const Text('Dopo la registrazione arriva un codice di 6 cifre per email (15 minuti). Chi conferma riceve il premio una volta sola, nella Posta.',
            style: TextStyle(color: kSmorto, fontSize: 13, height: 1.35)),
        if (_errore != null) Padding(padding: const EdgeInsets.only(top: 8), child: Text(_errore!, style: const TextStyle(color: Color(0xFFFF9B9B)))),
        if (d == null && _errore == null) const Padding(padding: EdgeInsets.all(12), child: Center(child: CircularProgressIndicator(color: kOro))),
        if (d != null) ...[
          const SizedBox(height: 10),
          Text('Confermate: ${d['confermati'] ?? 0} su ${d['account'] ?? 0} account con email (Apple e Google contano già come confermati).',
              style: const TextStyle(color: kTesto, fontSize: 13.5)),
          const SizedBox(height: 12),
          Flex(direction: MediaQuery.sizeOf(context).width < 480 || MediaQuery.textScalerOf(context).scale(16) > 20
              ? Axis.vertical : Axis.horizontal, mainAxisSize: MainAxisSize.min, children: [
            Flexible(
              child: TextField(
                key: const ValueKey('admin-premio-email'),
                controller: _premio,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                style: const TextStyle(color: kTesto),
                decoration: InputDecoration(
                  labelText: 'Premio in monete (0-${d['premioMax'] ?? 500})',
                  labelStyle: const TextStyle(color: kSmorto),
                  filled: true,
                  fillColor: const Color(0xCC110E26),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            const SizedBox(width: 10, height: 10),
            SizedBox(
              width: 110,
              child: PulsanteOro('Salva', altezza: 48, dimensione: 15,
                  onTap: _occupato ? null : () => _salva({'premio': int.tryParse(_premio.text.trim()) ?? -1})),
            ),
          ]),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: kOro,
            value: d['premiValore'] == true,
            onChanged: _occupato ? null : _interruttore,
            title: const Text('Premi di valore solo con email confermata', style: TextStyle(color: kTesto, fontSize: 14.5)),
            subtitle: Text(
                d['premiValore'] == true
                    ? 'ACCESO: tornei pubblici, qualificazioni e finali solo per chi ha confermato l\'email.'
                    : 'Spento: tutti giocano tutto come prima.',
                style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          ),
        ],
      ]),
    );
  }
}
