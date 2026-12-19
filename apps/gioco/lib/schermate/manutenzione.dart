import '../widget/scena_destinazione.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../servizi/indirizzo_server.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import '../widget/sola_lettura.dart';

class Manutenzione extends StatefulWidget {
  final Widget child;
  const Manutenzione({super.key, required this.child});
  @override
  State<Manutenzione> createState() => _ManutenzioneState();
}

class _ManutenzioneState extends State<Manutenzione> {
  Timer? _timer;
  bool _verifica = false;

  @override
  void initState() {
    super.initState();
    manutenzione.addListener(_cambia);
    _programma();
  }

  void _cambia() => setState(_programma);

  void _programma() {
    _timer?.cancel();
    final avviso = manutenzione.value;
    if (avviso != null)
      _timer = Timer(avviso.attesa, () async {
        if (!mounted || !identical(manutenzione.value, avviso)) return;
        setState(() => _verifica = true);
        manutenzione.value = null;
        try {
          await avviso.verifica();
        } catch (_) {
          // A scadenza la sola assenza di rete non trattiene il giocatore.
        } finally {
          if (mounted) setState(() => _verifica = false);
        }
      });
  }

  @override
  void dispose() {
    _timer?.cancel();
    manutenzione.removeListener(_cambia);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final m = manutenzione.value;
    final testi = MaterialLocalizations.of(context);
    return Stack(fit: StackFit.expand, children: [
      Offstage(offstage: m != null || _verifica, child: TickerMode(enabled: m == null && !_verifica, child: widget.child)),
      if (m == null && !_verifica) const AvvisoSolaLettura(),
      if (m != null || _verifica)
        Scaffold(
            backgroundColor: kInchiostro,
            body: SafeArea(
              child: Center(
                  child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 460),
                    child: ScenaDestinazione(
                  arte: kImgArte('osservatorio'),
                  altezzaArte: MediaQuery.sizeOf(context).height < 650 ? 78 : 130,
                  simbolo: const Icon(Icons.schedule_rounded, color: kOroChiaro, size: 32),
                  child: Semantics(
                            liveRegion: true,
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                              if (m != null) ...[
                                Text(m.testo, style: serif(22), textAlign: TextAlign.center),
                                const SizedBox(height: 16),
                                Text(
                                    tr('Fine prevista: {data} · {ora}', {
                                      'data': testi.formatMediumDate(m.fine),
                                      'ora': TimeOfDay.fromDateTime(m.fine).format(context),
                                    }),
                                    style: const TextStyle(fontSize: 16, color: kTesto),
                                    textAlign: TextAlign.center),
                              ] else
                                const CircularProgressIndicator(color: kOro),
                            ])))),
              )),
            )),
    ]);
  }
}
