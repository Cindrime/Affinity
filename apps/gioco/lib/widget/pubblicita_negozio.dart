import '../servizi/grafica_nuova.dart';
import 'icona_ricompensa.dart';
import 'package:flutter/material.dart';

import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context)
    .showSnackBar(SnackBar(content: Text(t), backgroundColor: const Color(0xFF241C3A), behavior: SnackBarBehavior.floating));

/// La «vita» del Daily: uno scudo serie al giorno guardando un video (se il pannello admin lo permette).
class ScudoConVideo extends StatefulWidget {
  final Gioco gioco;
  final VoidCallback cambiato;
  const ScudoConVideo({super.key, required this.gioco, required this.cambiato});
  static const chiaveGiorno = 'pub-scudo-giorno';
  @override
  State<ScudoConVideo> createState() => _ScudoConVideoState();
}

class _ScudoConVideoState extends State<ScudoConVideo> {
  bool _occupato = false;
  Gioco get g => widget.gioco;
  bool get _giaOggi => g.prefs.getString(ScudoConVideo.chiaveGiorno) == Progressi.giorno(DateTime.now());

  Future<void> _guarda() async {
    if (_occupato) return;
    setState(() => _occupato = true);
    final ok = await g.guardaVideoPremio();
    if (!mounted) return;
    if (ok && g.progressi.scudi < Progressi.maxScudi) {
      g.progressi.scudi++;
      await g.progressi.salva();
      await g.prefs.setString(ScudoConVideo.chiaveGiorno, Progressi.giorno(DateTime.now()));
      Effetti.vibra(2);
      if (mounted) _avviso(context, tr('+1 scudo serie!'));
    } else if (!ok && mounted) {
      _avviso(context, g.videoDisponibile ? tr('Nessun video disponibile in questo momento, riprova tra poco.') : tr('Per oggi hai visto tutti i video. Torna domani!'));
    }
    if (mounted) setState(() => _occupato = false);
    widget.cambiato();
  }

  @override
  Widget build(BuildContext context) {
    final r = g.pubblicita.regole.value;
    if (!r.video || !r.premioScudo || g.progressi.scudi >= Progressi.maxScudi) return const SizedBox.shrink();
    final puoi = !_giaOggi && g.videoDisponibile && !_occupato;
    return Pannello(
      margin: const EdgeInsets.only(top: 10),
      child: Row(children: [
        if (GraficaNuova.se(percorsoRicompensa(Bottino.scudo)) case final img?)
          Image.asset(img, width: 52, height: 52, fit: BoxFit.contain)
        else
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              gradient: const LinearGradient(colors: [Color(0xFFFF9E40), Color(0xFFE2463B)]),
            ),
            child: const Icon(Icons.shield_outlined, color: Colors.white, size: 28),
          ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(tr('Scudo serie gratis'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kTesto)),
            Text(_giaOggi ? tr('Preso oggi. Torna domani!') : tr('Guarda un video: salva la serie Daily se salti un giorno · uno al giorno'),
                style: const TextStyle(fontSize: 13, color: kSmorto)),
          ]),
        ),
        SizedBox(width: 84, child: PulsanteOro(tr('Guarda'), altezza: 42, dimensione: 15, onTap: puoi ? _guarda : null)),
      ]),
    );
  }
}

/// Acquisto unico «Togli pubblicità»: niente più annunci tra una partita e l'altra.
/// I video con premio restano, solo quando li sceglie il giocatore.
class OffertaSenzaPubblicita extends StatelessWidget {
  final Gioco gioco;
  const OffertaSenzaPubblicita({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: Listenable.merge([gioco.acquistiPlus, gioco.pubblicita.senzaPubblicita, gioco.pubblicita.regole]),
        builder: (context, _) {
          final r = gioco.pubblicita.regole.value;
          final comprato = gioco.pubblicita.senzaPubblicita.value;
          if (!r.senzaPubblicita && !comprato) return const SizedBox.shrink();
          final negozio = gioco.acquistiPlus;
          final prezzo = negozio.prodottoSenzaPubblicita?.price ?? r.prezzoSenzaPubblicita;
          return Pannello(
            margin: const EdgeInsets.only(top: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(14),
                    gradient: const LinearGradient(colors: [Color(0xFF3FB68B), Color(0xFF2F7BD6)]),
                  ),
                  child: Icon(comprato ? Icons.check_rounded : Icons.block_rounded, color: Colors.white, size: 28),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tr('Togli pubblicità'), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: kTesto)),
                    Text(
                        comprato
                            ? tr('Fatto: niente annunci tra una partita e l’altra. Grazie per il sostegno!')
                            : tr('Un acquisto, per sempre: niente annunci tra una partita e l’altra. I video con premio restano, solo se li scegli tu.'),
                        style: const TextStyle(fontSize: 13, color: kSmorto)),
                  ]),
                ),
                if (!comprato)
                  SizedBox(
                    width: 84,
                    child: PulsanteOro(prezzo, altezza: 42, dimensione: 15, onTap: negozio.occupato
                        ? null
                        : () async {
                            final errore = await negozio.compraSenzaPubblicita();
                            if (errore != null && context.mounted) _avviso(context, errore);
                          }),
                  ),
              ]),
              if (!comprato && negozio.ripristinabile)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(onPressed: negozio.ripristina, child: Text(tr('Ripristina acquisti'))),
                ),
            ]),
          );
        },
      );
}
