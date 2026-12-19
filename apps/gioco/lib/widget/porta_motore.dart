import 'package:flutter/material.dart';

import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// Copre tutta l'app finché il caldo/freddo della lingua del giocatore non è pronto
/// (prima apertura in inglese, spagnolo... o cambio di lingua nelle Impostazioni).
/// Così non si gioca mai con le parole italiane in un'altra lingua.
class PortaMotore extends StatelessWidget {
  final Widget child;
  const PortaMotore({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<({String lingua, bool errore})?>(
        valueListenable: Gioco.statoMotore,
        builder: (context, stato, _) => Stack(fit: StackFit.expand, children: [
          ExcludeFocus(excluding: stato != null, child: ExcludeSemantics(excluding: stato != null, child: child)),
          if (stato != null) _Copertura(lingua: stato.lingua, errore: stato.errore),
        ]),
      );
}

class _Copertura extends StatelessWidget {
  final String lingua;
  final bool errore;
  const _Copertura({required this.lingua, required this.errore});

  @override
  Widget build(BuildContext context) => Material(
        key: const ValueKey('porta-motore'),
        color: kInchiostro.withValues(alpha: .97),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Pannello(
                      padding: const EdgeInsets.all(22),
                      child: Semantics(
                          liveRegion: true,
                          child: Column(mainAxisSize: MainAxisSize.min, children: [
                            if (!errore)
                              const SizedBox(
                                  width: 34, height: 34, child: CircularProgressIndicator(strokeWidth: 3, color: kOro)),
                            if (errore) const Icon(Icons.wifi_off_rounded, color: kOro, size: 38),
                            const SizedBox(height: 18),
                            Text(
                              errore
                                  ? tr('Non riesco a scaricare le parole in {lingua}', {'lingua': Lingua.nomi[lingua] ?? lingua})
                                  : tr('Preparo le parole in {lingua}…', {'lingua': Lingua.nomi[lingua] ?? lingua}),
                              textAlign: TextAlign.center,
                              style: serif(23),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              errore
                                  ? tr('Serve internet una volta sola (circa 13 MB), poi si gioca anche senza rete.')
                                  : tr('Solo la prima volta: circa 13 MB. Il caldo/freddo usa le parole della tua lingua.'),
                              textAlign: TextAlign.center,
                              style: const TextStyle(color: kTesto, fontSize: 15, height: 1.35),
                            ),
                            if (errore) ...[
                              const SizedBox(height: 22),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                    backgroundColor: kOroChiaro, foregroundColor: kInchiostro, minimumSize: const Size(138, 48)),
                                onPressed: () => Gioco.riprovaMotore?.call(),
                                child: Text(tr('Riprova')),
                              ),
                              const SizedBox(height: 8),
                              TextButton(
                                onPressed: () => Lingua.scegli('it'),
                                child: Text(tr('Gioca in italiano per ora')),
                              ),
                            ],
                          ])))),
            ),
          ),
        ),
      );
}
