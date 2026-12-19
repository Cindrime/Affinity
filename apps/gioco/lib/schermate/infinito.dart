import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/creazioni.dart';
import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../tema.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

/// Idea 14: Enigma infinito. Il giocatore sceglie un tema qualsiasi e Surrexi crea
/// enigmi su quello, uno dopo l'altro, finché vuole.
class SchermataInfinito extends StatefulWidget {
  final Gioco gioco;
  const SchermataInfinito({super.key, required this.gioco});
  @override
  State<SchermataInfinito> createState() => _SchermataInfinitoState();
}

class _SchermataInfinitoState extends State<SchermataInfinito> {
  Gioco get g => widget.gioco;
  final _tema = TextEditingController();
  final Set<String> _fatte = {};
  bool _crea = false;
  String? _avviso;
  bool _breve = false;
  int _giocati = 0, _trovati = 0;
  late final Modi _m = Modi(g.progressi);

  static List<String> get _idee => [tr('Il mare'), tr('La cucina italiana'), tr('Lo spazio'), tr('Il calcio'), tr('I castelli'), tr('La musica'), tr('Il bosco'), tr('I viaggi in treno')];

  @override
  void dispose() {
    _tema.dispose();
    super.dispose();
  }

  void _pulisci() {
    _breve = false;
    _avviso = null;
  }

  Future<void> _gioca() async {
    if (_crea) return;
    final tema = _tema.text.trim();
    if (RegExp(r'\p{L}', unicode: true).allMatches(tema).take(3).length < 3) {
      setState(() => _breve = true);
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _crea = true;
      _avviso = null;
    });
    final e = await Creazioni.enigmaSu(g, tema, _fatte);
    if (!mounted) return;
    if (e == null) {
      _crea = false;
      setState(() => _avviso = g.aehtra.ultimoStato == 503 || g.aehtra.ultimoStato == 0
          ? tr('Surrexi si sta svegliando: riprova tra un minuto.')
          : tr('Surrexi non è riuscita a creare un enigma buono su questo tema. Riprova o cambia tema.'));
      return;
    }
    _fatte.add(e.parola);
    await _m.ricordaTemaInfinito(tema);
    if (!mounted) return;
    bool? risolta;
    final ancora = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SchermataPartita(
          gioco: g, enigma: e, modo: Modo.aehtra, etichettaUscita: tr('Enigma infinito'),
          titolo: tr('INFINITO · {tema}', {'tema': tema.toUpperCase()}), onFine: (p) => risolta = p.risolta),
    ));
    if (!mounted) return;
    setState(() {
      _crea = false;
      if (risolta != null) _giocati++;
      if (risolta == true) _trovati++;
    });
    if (risolta == true) {
      final monete = await _m.premiaInfinito();
      if (monete > 0 && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Infinito: +{monete} monete', {'monete': monete}))));
      }
    }
    if (!mounted) return;
    if (ancora == true) _gioca();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'osservatorio', 
          accento: kViola,
          child: SafeArea(
            child: SingleChildScrollView(
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              TestataScena(arte: 'osservatorio', child: Row(children: [
                IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Enigma infinito'), style: serif(24)))),
              ])),
              const SizedBox(height: 12),
              TestataScena(arte: 'carta_infinito', child: Padding(
                padding: const EdgeInsets.all(10),
                child: Row(children: [
                  if (MediaQuery.sizeOf(context).width >= 350 && MediaQuery.textScalerOf(context).scale(15) < 19) ...[
                    Image.asset(kImgPersonaggio('aehtra', 'parla'), width: 68, height: 96, excludeFromSemantics: true),
                    const SizedBox(width: 12),
                  ],
                  Expanded(
                    child: Text(tr('Dimmi un tema, qualsiasi, e creo enigmi solo per te. Quando ne finisci uno, ne scrivo un altro.'),
                        style: TextStyle(color: kTesto, fontSize: 15, height: 1.4)),
                  ),
                ]),
              )),
              const SizedBox(height: 16),
              TextField(
                controller: _tema,
                enabled: !_crea,
                onChanged: (_) { if (_breve || _avviso != null) setState(_pulisci); },
                textInputAction: TextInputAction.go,
                onSubmitted: (_) => _gioca(),
                style: const TextStyle(color: kTesto, fontSize: 17),
                decoration: InputDecoration(
                  errorMaxLines: 4,
                  errorText: _breve ? tr('Scrivi un tema (almeno 3 lettere).') : null,
                  labelText: tr('Tema (almeno 3 lettere)'),
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  hintText: tr('Un tema, es. «Napoli»'),
                  filled: true,
                  fillColor: const Color(0xFF15122C),
                  prefixIcon: const Icon(Icons.auto_awesome, color: kOro),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _tema,
                builder: (_, valore, __) => Wrap(spacing: 8, runSpacing: 8, children: [
                for (final i in _idee)
                  ActionChip(
                    label: Text(i, style: const TextStyle(fontFamily: 'AffinitySans')),
                    labelStyle: const TextStyle(color: kTesto),
                    avatar: valore.text == i ? const Icon(Icons.check_rounded, color: kCiano, size: 17) : null,
                    backgroundColor: valore.text == i ? const Color(0xFF173650) : const Color(0xFF1B1738),
                    side: BorderSide(color: valore.text == i ? kCiano : const Color(0xFF7363A8)),
                    onPressed: _crea ? null : () => setState(() { _pulisci(); _tema.text = i; }),
                  ),
              ])),
              if (_m.temiInfinito.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(tr('I tuoi temi recenti'), style: TextStyle(color: kSmorto, fontSize: 12.5, fontWeight: FontWeight.w700)),
                const SizedBox(height: 6),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  for (final t in _m.temiInfinito)
                    ActionChip(
                      avatar: const Icon(Icons.history_rounded, size: 16, color: kOroChiaro),
                      label: Text(t, style: const TextStyle(fontFamily: 'AffinitySans')),
                      labelStyle: const TextStyle(color: kTesto),
                      backgroundColor: const Color(0xFF241C3A),
                      side: const BorderSide(color: kBordoOro),
                      onPressed: _crea ? null : () => setState(() { _pulisci(); _tema.text = t; }),
                    ),
                ]),
              ],
              const SizedBox(height: 8),
              Text(
                _m.premiInfinitoOggi >= Modi.tettoInfinito
                    ? tr('Oggi hai già preso tutte le monete di Infinito: si gioca per il piacere di farlo.')
                    : tr('+{premioInfinito} monete per ogni parola trovata, fino a {tettoInfinito} al giorno (oggi {premiInfinitoOggi}).', {'premioInfinito': Modi.premioInfinito, 'tettoInfinito': Modi.tettoInfinito, 'premiInfinitoOggi': _m.premiInfinitoOggi}),
                style: const TextStyle(color: kSmorto, fontSize: 12.5),
              ),
              const SizedBox(height: 18),
              if (_crea)
                Column(children: [
                  AttesaCeleste(lato: 36, colore: kOro),
                  SizedBox(height: 10),
                  Text(tr('Surrexi sta scrivendo il tuo enigma…'), style: TextStyle(color: kSmorto)),
                ])
              else
                PulsanteOro(_giocati == 0 ? tr('Crea un enigma') : tr('Un altro enigma'), onTap: _gioca),
              if (_avviso != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(_avviso!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 14)),
                ),
              if (_giocati > 0)
                Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: Text(tr('In questa sessione: {trovati} trovate su {giocati}', {'trovati': _trovati, 'giocati': _giocati}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
                ),
            ])),
          ),
        ),
      );
}
