import 'package:flutter/material.dart';
import '../../tema.dart';

/// Testo composto con la tastiera di gioco. Le parole lunghe scorrono fino
/// all'ultima lettera, mentre i messaggi vanno a capo senza perdere contenuto.
class CampoParola extends StatelessWidget {
  final String parola, invito;
  final String? errore;

  const CampoParola(
      {super.key, required this.parola, required this.invito, this.errore});

  @override
  Widget build(BuildContext context) {
    final scrive = parola.isNotEmpty && errore == null;
    final colore = errore != null
        ? kArancio
        : scrive
            ? kOro
            : kBordoOro;
    return Container(
      constraints: const BoxConstraints(minHeight: 50),
      width: double.infinity,
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF100F25),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colore, width: 1.2),
      ),
      child: scrive
          ? SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Text(parola,
                  style: const TextStyle(
                      color: kTesto,
                      fontSize: 18,
                      fontWeight: FontWeight.w600)),
            )
          : Semantics(
              liveRegion: errore != null,
              child: Text(errore ?? invito,
                  style: TextStyle(
                      color: errore != null ? kArancio : kSmorto,
                      fontSize: 17)),
            ),
    );
  }
}
