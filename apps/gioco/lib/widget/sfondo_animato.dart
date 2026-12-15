import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../servizi/aspetto_remoto.dart';
import '../tema.dart';
import '../servizi/lingua.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/ritmo.dart';

/// Sfondo del profilo animato (fase 2 dello Studio, 7/12/2026): un video breve di LTX-Video che gira
/// in loop, senza audio, sopra l'immagine ferma. La licenza di LTX chiede di dire che il contenuto è
/// generato da una macchina: per questo c'è sempre la piccola etichetta.
///
/// Per non scaldare il telefono: con la grafica Eco (scelta o automatica per calore/risparmio
/// energetico) resta l'immagine ferma, e il video si ferma quando l'app va in background o la
/// schermata non si vede. Dal 15/12/2026 si ferma anche col resto delle animazioni dopo qualche secondo
/// senza tocchi (riposo del [Ritmo]) e riparte al primo tocco.
class SfondoAnimato extends StatefulWidget {
  /// Impronta del video sul server, oppure [file] già sul telefono (anteprima nel pannello).
  final String? impronta;
  final File? file;
  final Widget immagine;
  final bool etichetta;
  const SfondoAnimato({super.key, this.impronta, this.file, required this.immagine, this.etichetta = true});

  @override
  State<SfondoAnimato> createState() => _SfondoAnimatoState();
}

class _SfondoAnimatoState extends State<SfondoAnimato> with WidgetsBindingObserver {
  VideoPlayerController? _c;
  bool _pronto = false, _attiva = true, _caricando = false;
  // 15/12/2026, bug segnalato nel secondo parere: initState e didChangeDependencies potevano avviare due
  // caricamenti insieme; il secondo lettore prendeva il posto del primo, che restava acceso in loop anche
  // dopo aver lasciato la pagina. Ora un solo caricamento alla volta, e uno superato si chiude da solo.
  int _giro = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GraficaVfx.qualita.addListener(_aggiorna);
    Ritmo.sveglio.addListener(_aggiorna);
    // tiene acceso l'orologio comune, che si accorge del riposo (il battito non ridisegna niente)
    Ritmo.aggiungi(_battito);
    _carica();
  }

  static void _battito() {}

  @override
  void didUpdateWidget(SfondoAnimato vecchio) {
    super.didUpdateWidget(vecchio);
    if (vecchio.impronta != widget.impronta || vecchio.file?.path != widget.file?.path) {
      _libera();
      _carica();
    }
  }

  bool get _eco => GraficaVfx.qualita.value == QualitaVfx.eco;

  Future<void> _carica() async {
    if (_eco || _caricando || _c != null) return;
    _caricando = true;
    final giro = _giro;
    bool superato() => giro != _giro || !mounted || _eco;
    try {
      final f = widget.file ?? (widget.impronta == null ? null : await AspettoRemoto.fileVideo(widget.impronta!));
      if (f == null || superato()) return;
      final c = VideoPlayerController.file(f, videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true));
      try {
        await c.initialize();
        await c.setVolume(0);
        await c.setLooping(true);
      } catch (_) {
        await c.dispose();
        return;
      }
      if (superato() || _c != null) {
        await c.dispose();
        return;
      }
      setState(() {
        _c = c;
        _pronto = true;
      });
    } finally {
      if (giro == _giro) _caricando = false;
    }
    _aggiorna();
  }

  void _aggiorna() {
    if (_eco && _c != null) {
      _libera();
      if (mounted) setState(() {});
      return;
    }
    if (!_eco && _c == null) {
      _carica();
      return;
    }
    final c = _c;
    if (c == null || !_pronto) return;
    if (!mounted) return;
    final suona = _attiva && Ritmo.sveglio.value && TickerMode.valuesOf(context).enabled;
    if (suona && !c.value.isPlaying) c.play();
    if (!suona && c.value.isPlaying) c.pause();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _aggiorna();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    _attiva = stato == AppLifecycleState.resumed;
    _aggiorna();
  }

  void _libera() {
    _giro++;
    _caricando = false;
    final c = _c;
    _c = null;
    _pronto = false;
    c?.dispose();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GraficaVfx.qualita.removeListener(_aggiorna);
    Ritmo.sveglio.removeListener(_aggiorna);
    Ritmo.togli(_battito);
    _libera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Stack(fit: StackFit.expand, children: [
      widget.immagine,
      if (c != null && _pronto)
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
        ),
      if (widget.etichetta && c != null && _pronto)
        Positioned(
          right: 6,
          top: 6,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(color: const Color(0x99000000), borderRadius: BorderRadius.circular(6)),
            child: Text(tr('Animazione creata con IA'), style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: Scala.minima)),
          ),
        ),
    ]);
  }
}
