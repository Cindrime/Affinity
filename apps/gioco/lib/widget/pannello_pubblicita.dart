import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/pubblicita.dart';
import '../tema.dart';

/// Pannello admin «Pubblicità» (8/12/2026): tutte le regole delle pubblicità gentili, senza nuove build.
/// Pannello per l'admin: in italiano come il resto del pannello.
/// Vale per tutti al prossimo avvio dell'app (il telefono rilegge le regole a ogni apertura).
class PannelloPubblicita extends StatefulWidget {
  final Gioco gioco;
  const PannelloPubblicita({super.key, required this.gioco});
  @override
  State<PannelloPubblicita> createState() => _PannelloPubblicitaState();
}

class _PannelloPubblicitaState extends State<PannelloPubblicita> {
  RegolePubblicita? _r;
  String? _errore;
  bool _occupato = false;
  late final _prezzo = TextEditingController();

  @override
  void initState() {
    super.initState();
    _salva();
  }

  @override
  void dispose() {
    _prezzo.dispose();
    super.dispose();
  }

  Future<void> _salva([Map<String, dynamic>? cambio]) async {
    setState(() {
      _occupato = true;
      _errore = null;
    });
    final (j, e) = await widget.gioco.account.gestione('pubblicita', cambio);
    if (!mounted) return;
    final regole = j?['regole'];
    setState(() {
      _occupato = false;
      _errore = e;
      if (regole is Map) {
        _r = RegolePubblicita.da(regole);
        _prezzo.text = _r!.prezzoSenzaPubblicita;
      }
    });
    if (regole is Map) widget.gioco.pubblicita.regole.value = RegolePubblicita.da(regole);
    if (e != null && mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
  }

  static String _giorno(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Widget _si(String titolo, String spiegazione, String chiave, bool valore) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(titolo, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600, fontSize: 14.5)),
        subtitle: Text(spiegazione, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
        value: valore,
        onChanged: _occupato ? null : (v) => _salva({chiave: v}),
      );

  Widget _numero(String titolo, String chiave, int valore, int min, int max) => Row(children: [
        Expanded(child: Text(titolo, style: const TextStyle(color: kTesto, fontSize: 14))),
        IconButton(
          tooltip: 'Meno',
          onPressed: _occupato || valore <= min ? null : () => _salva({chiave: valore - 1}),
          icon: const Icon(Icons.remove_circle_outline, color: kOroChiaro),
        ),
        SizedBox(width: 34, child: Text('$valore', textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 16, fontWeight: FontWeight.w700))),
        IconButton(
          tooltip: 'Più',
          onPressed: _occupato || valore >= max ? null : () => _salva({chiave: valore + 1}),
          icon: const Icon(Icons.add_circle_outline, color: kOroChiaro),
        ),
      ]);

  Widget _titolo(String t) => Padding(
        padding: const EdgeInsets.only(top: 14, bottom: 2),
        child: Text(t, style: serif(17, color: kOroChiaro)),
      );

  Future<void> _scegliData(RegolePubblicita r) async {
    final ora = DateTime.now();
    final inizio = DateTime.tryParse(r.interstizialiDal) ?? ora.add(const Duration(days: 7));
    final d = await showDatePicker(context: context, initialDate: inizio, firstDate: ora.subtract(const Duration(days: 1)), lastDate: ora.add(const Duration(days: 365)));
    if (d != null) await _salva({'interstizialiDal': _giorno(d)});
  }

  @override
  Widget build(BuildContext context) {
    final r = _r;
    return Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Text('Pubblicità', style: serif(20, color: kOroChiaro)),
      const SizedBox(height: 4),
      Text('Impostazione gentile. Vale per tutti al prossimo avvio dell’app, senza aggiornarla. Niente banner, mai annunci durante una partita.',
          style: const TextStyle(color: kSmorto, fontSize: 12.5)),
      if (r == null)
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(_errore ?? 'Leggo le impostazioni…', style: const TextStyle(color: kTesto, fontSize: 13)),
        )
      else ...[
        Container(
          margin: const EdgeInsets.only(top: 12),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: r.guadagni ? const Color(0x2233D17A) : const Color(0x22FF8A8A),
            border: Border.all(color: r.guadagni ? const Color(0xFF33D17A) : const Color(0xFFFF8A8A)),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(r.guadagni ? 'Guadagni ACCESI' : 'Guadagni SPENTI',
                  style: const TextStyle(color: kTesto, fontWeight: FontWeight.w800, fontSize: 16)),
              subtitle: Text(
                  r.guadagni
                      ? 'Pubblicità e acquisti con soldi veri attivi, con le regole qui sotto.'
                      : 'Niente pubblicità e niente acquisti con soldi veri: i giocatori non vedono tasti, prezzi o offerte. Il gioco resta completo con le monete guadagnate giocando. Accendi per far ricomparire tutto, senza nuove build.',
                  style: const TextStyle(color: kSmorto, fontSize: 12.5)),
              value: r.guadagni,
              onChanged: _occupato ? null : (v) => _salva({'guadagni': v}),
            ),
          ),
        ),
        _titolo('Video con premio (li sceglie il giocatore)'),
        _si('Video con premio', 'Spenti: nessun video in tutto il gioco.', 'video', r.video),
        _numero('Video al giorno (tutti i premi insieme)', 'videoAlGiorno', r.videoAlGiorno, 0, 20),
        _numero('Monete per un video nel negozio', 'videoMonete', r.videoMonete, 0, 200),
        _si('Indizio extra', 'In partita, oltre al quinto indizio. Mai nel Daily.', 'premioIndizio', r.premioIndizio),
        _si('Scudo serie', 'Uno al giorno nel negozio: salva la serie Daily.', 'premioScudo', r.premioScudo),
        _si('Doppio premio del Daily', 'Dopo il Daily vinto: le stesse monete ancora una volta.', 'premioDoppioDaily', r.premioDoppioDaily),
        _si('Giro della Ruota', 'Il giro gratis del giorno con un video.', 'premioRuota', r.premioRuota),
        _titolo('Annunci tra una partita e l’altra'),
        _si('Annunci tra le partite', 'Mai nel Daily, in Classificata, nei duelli, nelle sfide o nei tornei. Mai a chi ha comprato «Togli pubblicità» o ha Plus.', 'interstiziali', r.interstiziali),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('Partono dal giorno', style: const TextStyle(color: kTesto, fontSize: 14)),
          subtitle: Text(r.interstizialiDal.isEmpty ? 'Nessun giorno scelto: per ora niente annunci tra le partite.' : r.interstizialiDal,
              style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          trailing: const Icon(Icons.edit_calendar_outlined, color: kOroChiaro),
          onTap: _occupato ? null : () => _scegliData(r),
        ),
        Wrap(spacing: 8, children: [
          OutlinedButton(
            onPressed: _occupato ? null : () => _salva({'interstiziali': true, 'interstizialiDal': _giorno(DateTime.now().add(const Duration(days: 7)))}),
            child: Text('Lancio oggi: partono tra 7 giorni'),
          ),
        ]),
        _numero('Al massimo 1 ogni … partite', 'ogniPartite', r.ogniPartite, 2, 30),
        _numero('Minuti minimi tra due annunci', 'minutiTra', r.minutiTra, 1, 120),
        _numero('Giorni senza annunci per i nuovi', 'giorniNuovo', r.giorniNuovo, 0, 30),
        _numero('Annunci al massimo al giorno', 'maxGiorno', r.maxGiorno, 0, 20),
        _si('Salta dopo un video con premio', 'Se ha appena guardato un video, il prossimo annuncio non c’è.', 'saltaDopoVideo', r.saltaDopoVideo),
        _titolo('«Togli pubblicità»'),
        _si('Offerta nel negozio', 'Acquisto unico: niente annunci tra le partite. I video con premio restano.', 'senzaPubblicita', r.senzaPubblicita),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _prezzo,
              style: const TextStyle(color: kTesto),
              decoration: InputDecoration(labelText: 'Prezzo mostrato se l’App Store non risponde'),
            ),
          ),
          TextButton(onPressed: _occupato ? null : () => _salva({'prezzoSenzaPubblicita': _prezzo.text}), child: Text('Salva')),
        ]),
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text('Il prezzo vero si cambia in App Store Connect (anche lì senza nuove build): l’app mostra quello dell’App Store nella valuta del giocatore.',
              style: const TextStyle(color: kSmorto, fontSize: 12)),
        ),
      ],
    ]));
  }
}
