import 'package:flutter/material.dart';
import '../tema.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';

class RevisioneCieca extends StatefulWidget {
  final Map<String, dynamic> enigma;
  final Gioco? gioco;
  const RevisioneCieca({super.key, required this.enigma, this.gioco});
  @override
  State<RevisioneCieca> createState() => _RevisioneCiecaState();
}

class _RevisioneCiecaState extends State<RevisioneCieca> {
  final ipotesi = TextEditingController();
  int visibili = 1;
  bool conclusa = false;
  final proposte = <String>[];
  final valutazioni = <String, Map>{};
  bool inAttesa = false;
  String? errore;

  Future<void> confronta() async {
    if (inAttesa) return;
    setState(() {
      conserva();
      inAttesa = true;
      errore = null;
    });
    final gioco = widget.gioco;
    if (gioco != null && proposte.isNotEmpty) {
      final (risposta, messaggio) = await gioco.account.gestione('affinita-anteprima', {
        'id': widget.enigma['id'], 'soluzione': widget.enigma['parola'],
        'forme': widget.enigma['forme'] ?? const [], 'ipotesi': proposte,
      });
      if (!mounted) return;
      if (risposta == null) {
        setState(() { inAttesa = false; errore = messaggio ?? tr('Impossibile confrontare le ipotesi. Riprova.'); });
        return;
      }
      for (final r in (risposta['risultati'] as List).whereType<Map>()) {
        valutazioni[r['parola'].toString()] = r;
      }
    }
    setState(() { conclusa = true; inAttesa = false; });
  }
  @override
  void dispose() {
    ipotesi.dispose();
    super.dispose();
  }

  void conserva() {
    final t = ipotesi.text.trim();
    if (t.isNotEmpty && !proposte.contains(t)) proposte.add(t);
    ipotesi.clear();
  }

  @override
  Widget build(BuildContext context) {
    final indizi = (widget.enigma['indizi'] as List? ?? [])
        .map((s) => s.toString())
        .toList();
    final parola = widget.enigma['parola']?.toString() ?? '';
    return Scaffold(
        body: Cosmo(
            scena: 'atlante',
            lettura: true,
            child: SafeArea(
                child: ListView(keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag, padding: const EdgeInsets.all(16), children: [
              TestataScena(arte: 'carte', child: Row(children: [
                const BackButton(),
                Expanded(child: Semantics(header: true, child: Text(tr('Prova alla cieca'), style: serif(24))))
              ])),
              const SizedBox(height: 12),
              Pannello(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                    for (var i = 0;
                        i <
                            (conclusa
                                ? indizi.length
                                : indizi.take(visibili).length);
                        i++)
                      ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Text('${i + 1}', style: serif(20)),
                          title: Text(indizi[i])),
                    if (parola.trim().isEmpty || indizi.isEmpty)
                      Text(tr('Catalogo non disponibile.'))
                    else if (!conclusa) ...[
                      TextField(
                          enabled: !inAttesa,
                          controller: ipotesi,
                          maxLength: 64,
                          decoration: InputDecoration(
                              labelText: tr('La tua ipotesi')),
                          onSubmitted: (_) => setState(conserva)),
                      if (visibili < indizi.length)
                        TextButton(
                            onPressed: inAttesa ? null : () => setState(() {
                                  conserva();
                                  visibili++;
                                }),
                            child: Text(tr('Indizio successivo'))),
                      if (errore != null) Semantics(liveRegion: true, child: Text(errore!)),
                      PulsanteOro(inAttesa ? tr('Confronto in corso…') : tr('Concludi e confronta'),
                          onTap: inAttesa ? null : confronta),
                    ] else ...[
                      Text(tr('Soluzione prevista · {parola}', {'parola': parola}), style: serif(20)),
                      if (proposte.isEmpty)
                        Text(tr('Nessuna ipotesi registrata.')),
                      for (final proposta in proposte)
                        ListTile(
                            title: Text(proposta),
                            subtitle: Text(valutazioni[proposta]?['punteggio'] is num
                                ? formattaPct((valutazioni[proposta]!['punteggio'] as num).toDouble())
                                : tr('Percentuale indisponibile')),
                            trailing: (valutazioni[proposta]?['esatta'] ?? (proposta.toLowerCase() == parola.toLowerCase())) == true
                                ? null
                                : IconButton(
                                    tooltip: tr('Segnala ambiguità'),
                                    icon: const Icon(Icons.flag_outlined),
                                    onPressed: () => Navigator.pop(context,
                                        tr('Anche «{proposta}» soddisfa gli indizi. Aggiungere un dettaglio che la distingua da «{parola}».', {'proposta': proposta, 'parola': parola})))),
                      TextButton(
                          onPressed: () => Navigator.pop(context, ''),
                          child: Text(tr('Torna alla revisione'))),
                    ],
                  ])),
            ]))));
  }
}
