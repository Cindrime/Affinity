import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import '../servizi/lingua.dart';
import '../servizi/mira_personale.dart';
import '../tema.dart';

class MiraFine extends StatefulWidget {
  final BattutaMira battuta;
  const MiraFine(this.battuta, {super.key});
  @override
  State<MiraFine> createState() => _MiraFineState();
}

class _MiraFineState extends State<MiraFine> with WidgetsBindingObserver {
  AudioPlayer? _audio;
  bool _errore = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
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
    WidgetsBinding.instance.removeObserver(this);
    _ferma(aggiorna: false);
    super.dispose();
  }

  void _ferma({bool aggiorna = true}) {
    final a = _audio;
    if (a == null) return;
    _audio = null;
    unawaited(a.dispose().catchError((Object _) {}));
    if (aggiorna && mounted) setState(() {});
  }

  Future<void> _ascolta() async {
    if (_audio != null) {
      _ferma();
      return;
    }
    if (!Effetti.suoni || Lingua.codice.value != 'it') return;
    final a = Effetti.creaLettore();
    setState(() => _audio = a);
    try {
      a.onPlayerComplete.listen((_) {
        if (_audio == a) _ferma();
      });
      await a.play(AssetSource(widget.battuta.file), volume: .85);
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
        if (Lingua.codice.value == 'it' && Effetti.suoni && !_errore)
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
