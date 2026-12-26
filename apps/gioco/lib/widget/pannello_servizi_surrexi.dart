import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/disponibilita_aethra.dart';
import '../tema.dart';
import '../servizi/lingua.dart';

/// L'admin decide, senza nuove build, come i giocatori trovano Mira:
/// la chat (con «Chiedi a Mira» in partita) e «Monete e Plus» del negozio.
/// Spenta = «Mira è in viaggio»; Monete = si paga con le monete; Soldi veri = App Store.
class PannelloServiziSurrexi extends StatefulWidget {
  final Gioco gioco;
  const PannelloServiziSurrexi({super.key, required this.gioco});
  @override
  State<PannelloServiziSurrexi> createState() => _PannelloServiziSurrexiState();
}

class _PannelloServiziSurrexiState extends State<PannelloServiziSurrexi> {
  ServiziSurrexi? _stato;
  String? _errore;
  bool _occupato = false;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna([Map<String, dynamic>? scelta]) async {
    setState(() {
      _occupato = true;
      _errore = null;
    });
    final (j, e) = await widget.gioco.account.gestione('surrexi-giocatori', scelta);
    if (!mounted) return;
    setState(() {
      _occupato = false;
      _errore = e;
      if (j != null) _stato = ServiziSurrexi.da(j);
    });
    if (j != null) serviziSurrexi.value = ServiziSurrexi.da(j);
    if (e != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
  }

  Widget _scelta(String titolo, String spiegazione, String chiave, String valore, bool soldiPronti) =>
      Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        const SizedBox(height: 12),
        Text(titolo, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 2),
        Text(spiegazione, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        const SizedBox(height: 8),
        SegmentedButton<String>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(value: 'spenta', label: Text(tr('Spenta'))),
            ButtonSegment(value: 'monete', label: Text(tr('Monete'))),
            ButtonSegment(value: 'soldi', enabled: soldiPronti || valore == 'soldi', label: Text(tr('Soldi veri'))),
          ],
          selected: {valore},
          onSelectionChanged: _occupato || _stato == null ? null : (v) => _aggiorna({chiave: v.first}),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    final s = _stato;
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text(tr('Mira per i giocatori'), style: serif(20, color: kOroChiaro)),
      const SizedBox(height: 4),
      Text(tr('Vale subito per tutti, senza aggiornare l’app. Spenta: il tasto Mira sparisce dalla barra in basso per i giocatori (tu, da admin, lo vedi sempre).'),
          style: TextStyle(color: kSmorto, fontSize: 12.5)),
      if (s == null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(_errore ?? tr('Leggo le impostazioni…'), style: const TextStyle(color: kTesto, fontSize: 13)),
        )
      else ...[
        _scelta(tr('Chat con Mira e «Chiedi a Mira»'), tr('Il pulsante al centro della barra in basso e l’aiuto in partita. Con le monete o con i soldi veri si comprano pass e messaggi.'), 'chat', s.chat, s.soldiPronti),
        _scelta(tr('Monete e Plus'), tr('L’abbonamento Allusive Plus nel negozio (Mira inclusa, 100 messaggi al giorno). Con le monete costa {plusMonetePrezzo} monete per 30 giorni.', {'plusMonetePrezzo': plusMonetePrezzo}), 'plus', s.plus, s.soldiPronti),
        const SizedBox(height: 12),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Enigma infinito e «Fai scrivere un caso»'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700, fontSize: 15)),
          subtitle: Text(tr('Mira li crea al momento: vanno accesi solo quando è attiva dietro le quinte. Spenti, i giocatori non li vedono e ricompaiono da soli appena li accendi, senza aggiornare l’app.'),
              style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          value: s.creazioni,
          onChanged: _occupato ? null : (v) => _aggiorna({'creazioni': v}),
        ),
        if (!s.soldiPronti)
          Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(tr('«Soldi veri» non è disponibile finché l’App Store non è pronto (prodotti in App Store Connect e pagamenti attivi).'),
                style: TextStyle(color: kOroChiaro, fontSize: 12.5)),
          ),
      ],
    ]));
  }
}
