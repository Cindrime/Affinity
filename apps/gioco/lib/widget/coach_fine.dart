import '../servizi/lingua.dart';
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';

import '../schermate/allenamento_temi.dart' show SchermataAllenamento;
import '../schermate/prova.dart' show SchermataProva;
import '../servizi/dati.dart';
import '../servizi/coach.dart';
import '../tema.dart';

/// Il coach a fine partita (13/12/2026): ritratto, frase personale e, se serve, il «prossimo passo»
/// verso una modalità che esiste già (Allenamento sui punti deboli, Prova di grado).
class VoceCoachFine extends StatelessWidget {
  final FraseCoach frase;
  final Gioco gioco;
  const VoceCoachFine({super.key, required this.frase, required this.gioco});

  static String etichetta(PassoCoach p) => switch (p) {
        PassoCoach.allenamento => CoachGioco.testo('passo.allenamento', 'Allenati sui punti deboli'),
        PassoCoach.prova => CoachGioco.testo('passo.prova', 'Fai la prova di grado'),
      };

  void _vai(BuildContext context, PassoCoach p) {
    Navigator.of(context).push(MaterialPageRoute<void>(
        builder: (_) => switch (p) {
              PassoCoach.allenamento => SchermataAllenamento(gioco: gioco),
              PassoCoach.prova => SchermataProva(gioco: gioco),
            }));
  }

  @override
  Widget build(BuildContext context) {
    final passo = frase.passo;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 8, 12, 8),
        decoration: BoxDecoration(
          color: const Color(0x261B1738),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBordoOro),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            ClipOval(
              child: Container(
                width: 46, height: 46, color: const Color(0xFF141832),
                child: Image.asset(kImgPersonaggio(frase.chi.id, 'base'), fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.person, color: kOro)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(frase.chi.nome, style: serif(13, color: kOro, spacing: .1)),
                Text('${Lingua.cita(frase.frase)}', style: const TextStyle(color: kOroChiaro, fontSize: 14, height: 1.25)),
              ]),
            ),
          ]),
          if (passo != null)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => _vai(context, passo),
                icon: const Icon(Icons.arrow_forward_rounded, size: 18, color: kOro),
                label: Text(etichetta(passo), style: const TextStyle(color: kOro, fontWeight: FontWeight.w600)),
              ),
            ),
        ]),
      ),
    );
  }
}
