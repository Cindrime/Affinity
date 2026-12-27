import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'visore_3d_mobile.dart'
    if (dart.library.js_interop) 'visore_3d_web.dart';

/// Una sola scena alla volta. Ogni cambio di modello chiude il canale della
/// scena precedente, anche se il primo GLB è ancora in caricamento.
class Visore3D extends StatelessWidget {
  const Visore3D({
    super.key,
    required this.asset,
    required this.descrizione,
    required this.anteprima,
    required this.onErrore,
    required this.onPronto,
    required this.comando,
    this.decorazione,
  });

  final String asset;
  final String? decorazione;
  final String descrizione;
  final Widget anteprima;
  final VoidCallback onErrore;
  final ValueChanged<bool> onPronto;
  final ValueListenable<String> comando;

  @override
  Widget build(BuildContext context) =>
      _Scena(key: ValueKey(asset), visore: this);
}

class _Scena extends StatefulWidget {
  const _Scena({super.key, required this.visore});
  final Visore3D visore;

  @override
  State<_Scena> createState() => _ScenaState();
}

String _codifica(ByteData dati) {
  if (dati.lengthInBytes < 20 ||
      dati.lengthInBytes > 3750000 ||
      dati.getUint32(0, Endian.little) != 0x46546c67 ||
      dati.getUint32(4, Endian.little) != 2 ||
      dati.getUint32(8, Endian.little) != dati.lengthInBytes) {
    throw const FormatException('GLB non valido');
  }
  return base64Encode(Uint8List.sublistView(dati));
}

class _ScenaState extends State<_Scena> with WidgetsBindingObserver {
  static const _comandi = {
    'left',
    'right',
    'top',
    'front',
    'back',
    'reset',
    'zoomIn',
    'zoomOut',
    'clay',
    'color',
    'pulse',
    'open',
    'close',
  };
  final _superficie = Superficie3D();
  Widget? _vista;
  Timer? _timeout;
  bool _ricevitorePronto = false;
  bool _inviato = false;
  bool _pronto = false;
  bool _chiuso = false;
  bool _sospeso = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.visore.comando.addListener(_leggiComando);
    final stato = WidgetsBinding.instance.lifecycleState;
    _sospeso = _inPausa(stato);
    scheduleMicrotask(_apri);
  }

  @override
  void didUpdateWidget(_Scena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visore.comando != oldWidget.visore.comando) {
      oldWidget.visore.comando.removeListener(_leggiComando);
      widget.visore.comando.addListener(_leggiComando);
    }
  }

  void _attendi() {
    _timeout?.cancel();
    if (!_sospeso && !_pronto && !_chiuso) {
      _timeout = Timer(const Duration(seconds: 20), _errore);
    }
  }

  Future<void> _apri() async {
    if (_chiuso) return;
    final stile = widget.visore.decorazione;
    final vetro = stile == 'vetro' && widget.visore.asset == 'orbe:base';
    if (stile != null &&
        !const {
          'oggetto',
          'ritratto',
          'orbe',
          'premio',
          'ruota',
          'scrigno',
          'vetro'
        }.contains(stile)) {
      _errore();
      return;
    }
    if (!vetro &&
        !RegExp(r'^assets/modelli3d/[0-9]{4}\.glb$')
            .hasMatch(widget.visore.asset)) {
      _errore();
      return;
    }
    _attendi();
    widget.visore.onPronto(false);
    try {
      var html = await rootBundle.loadString('assets/modelli3d/visore.html');
      if (_chiuso) return;
      if (stile != null) {
        html = html.replaceFirst('<canvas>', '<canvas data-scena="$stile">');
      }
      final vista = await _superficie.apri(
          html, widget.visore.descrizione, _ricevi,
          passiva: stile != null);
      if (!_chiuso) setState(() => _vista = vista);
    } catch (_) {
      _errore();
    }
  }

  void _ricevi(String messaggio) {
    if (_chiuso) return;
    switch (messaggio) {
      case 'ready':
        if (_ricevitorePronto) return;
        _ricevitorePronto = true;
        if (!_sospeso) unawaited(_carica());
      case 'loaded':
        if (!_inviato || _pronto) return;
        _timeout?.cancel();
        setState(() => _pronto = true);
        if (_sospeso) unawaited(_invia('pause'));
        widget.visore.onPronto(true);
      case 'error':
        _errore();
    }
  }

  Future<void> _carica() async {
    _inviato = true;
    try {
      if (widget.visore.asset == 'orbe:base') {
        await _superficie.comando('glass');
        return;
      }
      final dati = await rootBundle.load(widget.visore.asset);
      if (_chiuso) return;
      final base64 = await compute(_codifica, dati);
      if (!_chiuso) await _superficie.carica(base64);
    } catch (_) {
      _errore();
    }
  }

  void _leggiComando() {
    final comando = widget.visore.comando.value.split(':').last;
    if (_pronto && !_sospeso && _comandi.contains(comando)) {
      unawaited(_invia(comando));
    }
  }

  Future<void> _invia(String comando) async {
    if (_chiuso) return;
    try {
      await _superficie.comando(comando);
    } catch (_) {
      _errore();
    }
  }

  // Sul web il semplice tocco nell'iframe sposta il focus dalla finestra
  // genitore. In quel caso il modello deve continuare a rispondere ai gesti.
  bool _inPausa(AppLifecycleState? stato) =>
      stato != null &&
      stato != AppLifecycleState.resumed &&
      !(kIsWeb && stato == AppLifecycleState.inactive);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final pausa = _inPausa(state);
    if (_sospeso == pausa || _chiuso) return;
    _sospeso = pausa;
    _attendi();
    if (!pausa && _ricevitorePronto && !_inviato) unawaited(_carica());
    if (_pronto) unawaited(_invia(pausa ? 'pause' : 'resume'));
  }

  void _chiudi() {
    if (_chiuso) return;
    _chiuso = true;
    _timeout?.cancel();
    unawaited(_superficie.chiudi());
  }

  void _errore() {
    if (_chiuso) return;
    _chiudi();
    setState(() {
      _pronto = false;
      _vista = null;
    });
    widget.visore.onPronto(false);
    widget.visore.onErrore();
  }

  @override
  void dispose() {
    widget.visore.comando.removeListener(_leggiComando);
    WidgetsBinding.instance.removeObserver(this);
    _chiudi();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: widget.visore.descrizione,
        child: ClipRect(
          child: Stack(fit: StackFit.expand, children: [
            if (_vista != null)
              IgnorePointer(ignoring: !_pronto, child: _vista),
            if (!_pronto) widget.visore.anteprima,
          ]),
        ),
      );
}
