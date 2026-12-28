import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/catalogo_3d.dart';
import '../servizi/qualita_vfx.dart';
import 'visore_3d.dart';

enum Stile3D { oggetto, ritratto, orbe, premio, ruota, scrigno, teca }

/// Gesti del busto, privi di dipendenze da uno scheletro facciale.
enum Reazione3D { saluto, pensa, sorpresa, vittoria, rivincita }

bool get _consentito =>
    !GraficaVfx.riserva.value &&
    GraficaVfx.qualita.value != QualitaVfx.eco &&
    GraficaVfx.protezione.value == null &&
    AspettoRemoto.funzione('collezione_3d') &&
    AspettoRemoto.funzione('sculture_3d');

final _condizioni = Listenable.merge([
  GraficaVfx.qualita,
  GraficaVfx.riserva,
  GraficaVfx.protezione,
  AspettoRemoto.versione,
]);

Modello3D? _risolvi(String percorso) {
  final m = modelloPerImmagine(percorso);
  // Un'immagine personalizzata o stagionale ha precedenza sul GLB di serie.
  if (m != null &&
      m.famiglia == 'Orbi' &&
      AspettoRemoto.immagine(m.immagine.replaceFirst('.webp', '_trama.webp')) !=
          null) return null;
  return m != null && AspettoRemoto.immagine(m.immagine) == null ? m : null;
}

/// Fotogramma dello stesso GLB, senza creare un contesto grafico per cella.
class Miniatura3D extends StatelessWidget {
  const Miniatura3D(
      {super.key,
      required this.percorso,
      required this.alternativa,
      this.lato,
      this.larghezza,
      this.altezza,
      this.cacheWidth,
      this.fit = BoxFit.contain});
  final String percorso;
  final Widget alternativa;
  final double? lato, larghezza, altezza;
  final int? cacheWidth;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: _condizioni,
        builder: (_, __) {
          final m = _consentito ? _risolvi(percorso) : null;
          if (m == null) return alternativa;
          return Image.asset('assets/modelli3d/miniature/${m.id}.webp',
              fit: fit,
              width: larghezza ?? lato,
              height: altezza ?? lato,
              excludeFromSemantics: true,
              cacheWidth: cacheWidth ??
                  (lato == null
                      ? null
                      : (lato! * MediaQuery.devicePixelRatioOf(context))
                          .ceil()
                          .clamp(48, 320)),
              errorBuilder: (_, __, ___) => alternativa);
        },
      );
}

/// Solo le scene effettivamente visibili concorrono per l'unico posto.
/// La scelta avviene a layout concluso, mai dentro il build di una sorella.
class _Regia {
  static final _visibili = <_Scultura3DState>{};
  static _Scultura3DState? attiva;

  static void aggiorna(_Scultura3DState s, bool visibile) {
    if (visibile) {
      _visibili.add(s);
    } else {
      _visibili.remove(s);
    }
    _Scultura3DState? prima;
    for (final v in _visibili) {
      if (prima == null || v.widget.priorita > prima.widget.priorita) prima = v;
    }
    if (identical(attiva, prima)) return;
    final vecchia = attiva;
    attiva = prima;
    vecchia?._spegni();
    prima?._accendi();
  }
}

/// Scena decorativa. Il gesto resta al pulsante, alla ruota o alla lista.
class Scultura3D extends StatefulWidget {
  const Scultura3D(
      {super.key,
      required this.percorso,
      required this.alternativa,
      this.impulso = 0,
      this.reazione = Reazione3D.saluto,
      this.onPronto,
      this.priorita = 0,
      this.stile = Stile3D.oggetto});
  final String percorso;
  final Widget alternativa;
  final int impulso, priorita;
  final ValueChanged<bool>? onPronto;
  final Stile3D stile;
  final Reazione3D reazione;

  @override
  State<Scultura3D> createState() => _Scultura3DState();
}

class _Scultura3DState extends State<Scultura3D> with WidgetsBindingObserver {
  final _comando = ValueNotifier('');
  int _seq = 0;
  bool _pronta = false, _errore = false, _viva = false, _inCoda = false;
  bool _inPagina = false, _memoria = true;
  final _posizioni = <ScrollPosition>{};
  Timer? _ritardo;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _condizioni.addListener(_cambio);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.maybeSizeOf(context);
    final attuali = <ScrollPosition>{
      for (final asse in Axis.values)
        if (Scrollable.maybeOf(context, axis: asse) case final s?) s.position,
    };
    for (final p in _posizioni.difference(attuali)) {
      p.removeListener(_verifica);
    }
    for (final p in attuali.difference(_posizioni)) {
      p.addListener(_verifica);
    }
    _posizioni
      ..clear()
      ..addAll(attuali);
    _inPagina = (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context);
    _verifica();
  }

  bool get _inPrimoPiano {
    final s = WidgetsBinding.instance.lifecycleState;
    return s == null ||
        s == AppLifecycleState.resumed ||
        (kIsWeb && s == AppLifecycleState.inactive);
  }

  bool get _sfera =>
      widget.percorso == 'orbe:base' && widget.stile == Stile3D.orbe;
  bool get _ammessa =>
      (widget.stile != Stile3D.ritratto ||
          AspettoRemoto.funzione('gesti_ritratto')) &&
      _inPagina &&
      !_errore &&
      _memoria &&
      _inPrimoPiano &&
      _consentito &&
      (_sfera || _risolvi(widget.percorso) != null);

  void _cambio() {
    if (!mounted) return;
    setState(() {});
    _verifica();
  }

  bool _visibile() {
    if (!_ammessa) return false;
    final box = context.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        box.size.shortestSide < 28) return false;
    final area = box.localToGlobal(Offset.zero) & box.size;
    final view = View.of(context);
    var comune = area
        .intersect(Offset.zero & (view.physicalSize / view.devicePixelRatio));
    for (final p in _posizioni) {
      final vista = p.context.notificationContext?.findRenderObject();
      if (vista is RenderBox && vista.attached && vista.hasSize) {
        comune =
            comune.intersect(vista.localToGlobal(Offset.zero) & vista.size);
      }
    }
    return !comune.isEmpty &&
        comune.width * comune.height > area.width * area.height * .18;
  }

  void _verifica() {
    if (_inCoda) return;
    _inCoda = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _inCoda = false;
      if (mounted) _Regia.aggiorna(this, _visibile());
    });
  }

  void _spegni() {
    _ritardo?.cancel();
    if (_pronta && mounted) widget.onPronto?.call(false);
    _pronta = false;
    if (_viva && mounted) setState(() => _viva = false);
  }

  void _accendi() {
    _ritardo?.cancel();
    // Una schermata solo attraversata non alloca una WebView.
    _ritardo = Timer(const Duration(milliseconds: 180), () {
      if (!mounted || _Regia.attiva != this) return;
      if (!_visibile()) {
        _Regia.aggiorna(this, false);
        return;
      }
      setState(() => _viva = true);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => _cambio();

  @override
  void didHaveMemoryPressure() {
    _memoria = false;
    _cambio();
  }

  void _anima() {
    if (!_pronta || !_ammessa) return;
    final comando = switch (widget.stile) {
      Stile3D.scrigno => widget.impulso == 1 ? 'open' : 'close',
      Stile3D.ritratto => widget.reazione.name,
      _ => 'pulse',
    };
    _comando.value = '${++_seq}:$comando';
  }

  @override
  void didUpdateWidget(Scultura3D oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.percorso != oldWidget.percorso ||
        widget.stile != oldWidget.stile) {
      _errore = _pronta = false;
      if (_Regia.attiva == this) {
        // Un dito che scorre fra i premi non deve aprire una WebView
        // per ogni oggetto attraversato. Riparte solo l'ultimo soggetto.
        _viva = false;
        _accendi();
      }
    } else if (oldWidget.impulso != widget.impulso ||
        (widget.stile == Stile3D.ritratto &&
            widget.reazione != oldWidget.reazione)) {
      _anima();
    }
    _verifica();
  }

  @override
  void dispose() {
    _viva = false;
    _ritardo?.cancel();
    _Regia.aggiorna(this, false);
    _condizioni.removeListener(_cambio);
    for (final p in _posizioni) {
      p.removeListener(_verifica);
    }
    WidgetsBinding.instance.removeObserver(this);
    _comando.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ammessa) return widget.alternativa;
    final anteprima = _sfera
        ? widget.alternativa
        : Miniatura3D(
            percorso: widget.percorso, alternativa: widget.alternativa);
    if (!_viva || _Regia.attiva != this) return anteprima;
    return IgnorePointer(
        child: ExcludeSemantics(
            child: Visore3D(
      key: ValueKey(widget.stile),
      asset: _sfera ? 'orbe:base' : _risolvi(widget.percorso)!.asset,
      decorazione: _sfera ? 'vetro' : widget.stile.name,
      descrizione: '',
      anteprima: anteprima,
      comando: _comando,
      onPronto: (v) {
        _pronta = v;
        widget.onPronto?.call(v);
        if (v &&
            ((widget.stile == Stile3D.scrigno && widget.impulso == 1) ||
                (widget.stile == Stile3D.ritratto &&
                    widget.reazione != Reazione3D.saluto))) {
          _anima();
        }
      },
      onErrore: () {
        if (mounted) {
          _errore = true;
          _cambio();
        }
      },
    )));
  }
}
