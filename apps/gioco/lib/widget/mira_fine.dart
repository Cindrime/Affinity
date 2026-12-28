import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import '../servizi/lingua.dart';
import '../servizi/mira_personale.dart';
import '../tema.dart';

class MiraFine extends StatefulWidget {
  final BattutaMira battuta;
  final AudioPlayer Function() creaLettore;
  const MiraFine(this.battuta, {super.key, this.creaLettore = Effetti.creaLettore});
  @override
  State<MiraFine> createState() => _MiraFineState();
}

class _MiraFineState extends State<MiraFine> with WidgetsBindingObserver {
  AudioPlayer? _audio;
  Timer? _limite;
  bool _errore = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Effetti.sessione.addListener(_cambioUscita);
  }

  void _cambioUscita() {
    if (!Effetti.sessione.disponibile) _ferma();
  }

  @override
  void didUpdateWidget(MiraFine oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.battuta != oldWidget.battuta) {
      _ferma(aggiorna: false);
      _errore = false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _ferma();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false || !TickerMode.of(context))
      _ferma(aggiorna: false);
  }

  @override
  void dispose() {
    Effetti.sessione.removeListener(_cambioUscita);
    WidgetsBinding.instance.removeObserver(this);
    _ferma(aggiorna: false);
    super.dispose();
  }

  void _ferma({bool aggiorna = true}) {
    final a = _audio;
    if (a == null) return;
    _audio = null;
    _limite?.cancel();
    Effetti.terminaMira(a);
    unawaited(a.dispose().catchError((Object _) {}));
    if (aggiorna && mounted) setState(() {});
  }

  Future<void> _ascolta() async {
    if (_audio != null) {
      _ferma();
      return;
    }
    if (!Effetti.voceMira || Lingua.codice.value != 'it') return;
    if (Effetti.sessione.ripresaManuale) Effetti.sessione.riprendi();
    if (!Effetti.sessione.disponibile) return;
    final a = widget.creaLettore();
    setState(() => _audio = a);
    try {
      // Se un lettore nativo perde l'evento finale, restituiamo comunque
      // il mix e il pulsante. Le cinque frasi durano meno di quattro secondi.
      _limite = Timer(const Duration(seconds: 8), _ferma);
      a.onPlayerComplete.listen((_) {
        if (_audio == a) _ferma();
      }, onError: (Object _) {
        if (_audio == a) _ferma();
      });
      await Effetti.preparaMira();
      if (_audio != a) return;
      await a.setVolume(.85);
      if (_audio != a) return;
      await a.setSource(AssetSource(widget.battuta.file));
      if (_audio != a) return;
      Effetti.iniziaMira(a);
      await a.resume();
    } catch (_) {
      if (_audio == a) {
        _errore = true;
        _ferma();
      }
    }
  }

  @override
  Widget build(BuildContext context) =>
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        Flexible(
            child: Text('Mira · ${widget.battuta.testo}',
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: kOroChiaro, fontSize: 14, height: 1.3))),
        if (Lingua.codice.value == 'it' && Effetti.voceMira && !_errore)
          IconButton(
              onPressed: _ascolta,
              tooltip:
                  _audio == null ? tr('Ascolta Mira') : tr('Ferma la voce'),
              icon: Icon(
                  _audio == null
                      ? Icons.volume_up_outlined
                      : Icons.stop_circle_outlined,
                  color: kCiano,
                  size: 21)),
      ]);
}
