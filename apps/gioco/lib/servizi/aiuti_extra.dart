import 'package:motore_gioco/motore_gioco.dart';

import '../tema.dart' show formattaPct;
import 'lingua.dart';

/// Gli aiuti extra dopo il quinto indizio (si sbloccano con un gettone, un video o 30 monete),
/// scritti nella lingua del giocatore. Prima viene l'aiuto «direzione» (proposta F4): le due parole
/// più calde sotto il 60% di affinità, prese dai vettori del gioco, che orientano senza svelare.
/// Poi lunghezza, prima e ultima lettera.
///
/// [linguaMotore] è la lingua del motore caldo/freddo in uso: se non è quella dell'enigma (motore
/// della lingua non ancora scaricato) l'aiuto «direzione» si salta, perché le parole sarebbero
/// nella lingua sbagliata.
List<String> aiutiExtra(Partita p, {required String linguaMotore}) {
  final parola = p.enigma.parola;
  final pezzi = parola.split(' ').where((x) => x.isNotEmpty).toList();
  final direzione = linguaMotore == p.enigma.lingua ? _direzione(p) : null;
  return [
    if (direzione != null) direzione,
    pezzi.length > 1
        ? tr('Sono {parole} parole, {lettere} lettere in tutto.', {'parole': pezzi.length, 'lettere': parola.replaceAll(' ', '').length})
        : tr('La parola ha {lettere} lettere.', {'lettere': parola.length}),
    tr('Inizia con «{lettera}».', {'lettera': parola[0].toUpperCase()}),
    tr('Finisce con «{lettera}».', {'lettera': parola[parola.length - 1].toUpperCase()}),
  ];
}

String? _direzione(Partita p) {
  final List<(String, double)> d;
  try {
    d = p.sasd.direzione(p.enigma, escludi: {for (final t in p.tentativi) t.parola});
  } catch (_) {
    return null;
  }
  if (d.isEmpty) return null;
  if (d.length == 1) {
    return tr('Nella direzione giusta: «{a}» ({pa}).', {'a': d[0].$1, 'pa': formattaPct(d[0].$2)});
  }
  return tr('Nella direzione giusta: «{a}» ({pa}) e «{b}» ({pb}).',
      {'a': d[0].$1, 'pa': formattaPct(d[0].$2), 'b': d[1].$1, 'pb': formattaPct(d[1].$2)});
}
