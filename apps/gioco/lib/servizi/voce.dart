import 'dart:async';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';
import '../tema.dart';
import 'lingua.dart';

/// Dettatura: il riconoscimento vocale di iOS (sul telefono quando possibile) trasforma
/// la voce in testo. Il gioco tiene solo la prima parola, in minuscolo.
class Voce {
  static final SpeechToText _stt = SpeechToText();
  static bool? _pronta;

  static Future<bool> prepara() async {
    if (_pronta == true) return true;
    try {
      _pronta = await _stt.initialize(onError: (_) {}, onStatus: (_) {});
    } catch (_) {
      _pronta = false;
    }
    return _pronta!;
  }

  /// Come il gioco chiama una parola composta, se la conosce (Sasd.forma). La mette dati.dart.
  static String? Function(String testo)? composta;

  /// Ciò che si è dettato: la parola composta intera («libero professionista»), sennò la prima parola utile.
  static String? daInviare(String testo) {
    final parole = testo.toLowerCase().replaceAll(RegExp(r"[^\p{L}'’ -]", unicode: true), ' ').trim().split(RegExp(r'\s+'));
    // «una luna di miele»: si prova anche senza l'articolo
    for (var i = 0; i < 2 && parole.length - i > 1; i++) {
      final c = composta?.call(parole.sublist(i).join(' '));
      if (c != null && c.contains(RegExp('[ -]'))) return c;
    }
    return primaParola(testo);
  }

  /// Prima parola utile del testo dettato («La candela.» → «candela»), senza articoli.
  static String? primaParola(String testo) {
    const articoli = {'il', 'lo', 'la', 'i', 'gli', 'le', 'un', 'uno', 'una', "l'", "un'"};
    final parole = testo
        .toLowerCase()
        .replaceAll(RegExp(r"[^a-zàèéìòóù' ]"), ' ')
        .replaceAll("l'", "l' ")
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !articoli.contains(w))
        .toList();
    return parole.isEmpty ? null : parole.first.replaceAll("'", '');
  }

  static Future<void> ascolta(void Function(String testo, bool finito) onTesto) async {
    await _stt.listen(
      onResult: (SpeechRecognitionResult r) => onTesto(r.recognizedWords, r.finalResult),
      localeId: 'it_IT',
      listenFor: const Duration(seconds: 8),
      pauseFor: const Duration(seconds: 2),
      listenOptions: SpeechListenOptions(partialResults: true, cancelOnError: true),
    );
  }

  static Future<void> ferma() async {
    try {
      await _stt.stop();
    } catch (_) { /* Il riconoscimento potrebbe essere già terminato. */ }
  }
}

/// Dettatura continua: il pannello resta aperto e ogni parola detta va a [onParola] (che la invia).
/// Se [onParola] restituisce false (per esempio la partita è finita) l'ascolto si ferma.
Future<void> dettaParole(BuildContext context, bool Function(String parola) onParola) async {
  if (!await Voce.prepara()) {
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(tr('Per dettare le parole consenti microfono e riconoscimento vocale ad Allusive in Impostazioni › Allusive.'))));
    }
    return;
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    barrierColor: Colors.transparent,
    backgroundColor: const Color(0xF21C1838),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
    builder: (_) => _Ascolto(onParola: onParola),
  );
}

class _Ascolto extends StatefulWidget {
  final bool Function(String) onParola;
  const _Ascolto({required this.onParola});
  @override
  State<_Ascolto> createState() => _AscoltoState();
}

class _AscoltoState extends State<_Ascolto> {
  String _testo = '';
  bool _chiuso = false;
  final List<String> _inviate = [];

  @override
  void initState() {
    super.initState();
    _ascolta();
  }

  void _ascolta() {
    if (_chiuso) return;
    _testo = '';
    Voce.ascolta((t, finito) {
      if (!mounted || _chiuso) return;
      setState(() => _testo = t);
      if (finito) _parola();
    });
  }

  Future<void> _parola() async {
    final w = Voce.daInviare(_testo);
    await Voce.ferma();
    if (!mounted || _chiuso) return;
    var avanti = true;
    if (w != null) {
      setState(() => _inviate.insert(0, w));
      avanti = widget.onParola(w);
    }
    if (!avanti) {
      _chiudi();
      return;
    }
    // un attimo di pausa, poi si ascolta la parola successiva
    await Future<void>.delayed(const Duration(milliseconds: 350));
    if (mounted && !_chiuso) setState(_ascolta);
  }

  void _chiudi() {
    if (_chiuso) return;
    _chiuso = true;
    Voce.ferma();
    if (mounted) Navigator.of(context).pop();
  }

  @override
  void dispose() {
    _chiuso = true;
    Voce.ferma();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Row(children: [
              const Icon(Icons.mic, color: kOro, size: 30),
              const SizedBox(width: 10),
              Expanded(child: Text(_testo.isEmpty ? tr('Ti ascolto… dì una parola') : _testo, style: serif(20))),
            ]),
            if (_inviate.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(tr('Inviate: {take}', {'take': _inviate.take(6).join(' · ')}), style: const TextStyle(color: kSmorto, fontSize: 13)),
              ),
            const SizedBox(height: 12),
            PulsanteOro(tr('Basta'), altezza: 44, dimensione: 15, onTap: _chiudi),
          ]),
        ),
      );
}
