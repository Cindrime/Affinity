import 'package:flutter/material.dart';

import '../tema.dart';

/// Pannello admin «Età dei giocatori» (sezione Numeri): solo conteggi per fascia, mai il singolo giocatore.
/// I dati arrivano dal cruscotto (`eta`, eco/eta.js). «Sotto i 14 anni» è un conteggio anonimo per telefono.
class PannelloEtaAdmin extends StatelessWidget {
  final Map<String, dynamic>? dati;
  const PannelloEtaAdmin({super.key, required this.dati});

  @override
  Widget build(BuildContext context) {
    final d = dati;
    if (d == null) return const SizedBox.shrink();
    final fasce = [for (final x in d['fasce'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final risposte = (d['risposte'] as num? ?? 0).toInt();
    final massimo = fasce.fold<int>(1, (m, x) => (x['n'] as num? ?? 0).toInt() > m ? (x['n'] as num).toInt() : m);
    return Pannello(
      key: const ValueKey('admin-eta'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(header: true, child: Text('Età dei giocatori', style: serif(16))),
        const SizedBox(height: 4),
        Text(
          risposte == 0
              ? 'Ancora nessuna risposta. La domanda si accende in Impostazioni › Interruttori («Domanda sull\'età»).'
              : '$risposte risposte · ${d['minorenni'] ?? 0} minorenni · ${d['sconosciuta'] ?? 0} account senza risposta',
          style: const TextStyle(color: kSmorto, fontSize: 12),
        ),
        const SizedBox(height: 10),
        for (final x in fasce)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(children: [
              Flexible(flex: 2, fit: FlexFit.tight, child: Text('${x['nome']}', style: const TextStyle(color: kTesto, fontSize: 12.5))),
              Expanded(
                child: LayoutBuilder(
                  builder: (_, c) => Align(
                    alignment: Alignment.centerLeft,
                    child: Container(
                      height: 12,
                      width: c.maxWidth * ((x['n'] as num? ?? 0) / massimo).clamp(0.0, 1.0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(6),
                        gradient: const LinearGradient(colors: [Color(0xFF6B4FD8), kCiano]),
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(
                width: 64,
                child: Text(
                  risposte == 0 ? '${x['n']}' : '${x['n']} · ${((x['n'] as num? ?? 0) * 100 / risposte).round()}%',
                  textAlign: TextAlign.right,
                  style: const TextStyle(color: kOroChiaro, fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ]),
          ),
        const SizedBox(height: 4),
        const Text('«Sotto i 14 anni» è contato in modo anonimo dal telefono: non è legato a nessun account. '
            'Le fasce servono a coach e difficoltà, mai alla pubblicità.',
            style: TextStyle(color: kSmorto, fontSize: 12)),
      ]),
    );
  }
}
