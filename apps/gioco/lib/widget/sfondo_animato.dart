import 'dart:io';
import 'ritmo_visibile.dart';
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
class SfondoAnimato extends StatelessWidget {
  /// Impronta del video sul server, oppure [file] già sul telefono (anteprima nel pannello).
  final String? impronta;
  final File? file;
  final Widget immagine;
  final bool etichetta;
  const SfondoAnimato({super.key, this.impronta, this.file, required this.immagine, this.etichetta = true});

  @override
  Widget build(BuildContext context) => RitmoVisibile(
      attendiLayout: true, child: _LivelloVideo(this));
}

class _LivelloVideo extends StatefulWidget {
  final SfondoAnimato sfondo;
  const _LivelloVideo(this.sfondo);
  @override
  State<_LivelloVideo> createState() => _SfondoAnimatoState();
}

class _SfondoAnimatoState extends State<_LivelloVideo> with WidgetsBindingObserver {
  bool _memoria = true;
  Future<void> _comandi = Future<void>.value();
  VideoPlayerController? _c;
  bool _pronto = false, _attiva = false, _caricando = false;
  // 15/12/2026, bug segnalato nel secondo parere: initState e didChangeDependencies potevano avviare due
  // caricamenti insieme; il secondo lettore prendeva il posto del primo, che restava acceso in loop anche
  // dopo aver lasciato la pagina. Ora un solo caricamento alla volta, e uno superato si chiude da solo.
  int _giro = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    GraficaVfx.riserva.addListener(_aggiorna);
    GraficaVfx.qualita.addListener(_aggiorna);
    Ritmo.sveglio.addListener(_aggiorna);
  }

  @override
  void didUpdateWidget(_LivelloVideo vecchio) {
    super.didUpdateWidget(vecchio);
    if (vecchio.sfondo.impronta != widget.sfondo.impronta || vecchio.sfondo.file?.path != widget.sfondo.file?.path) {
      _libera();
      _carica();
    }
  }

  @override
  void didHaveMemoryPressure() {
    _memoria = false;
    if (_attiva) {
      _attiva = false;
      Ritmo.rimuoviVideo();
    }
    _aggiorna();
  }

  bool get _eco => !_memoria || GraficaVfx.riserva.value || GraficaVfx.qualita.value == QualitaVfx.eco;

  Future<void> _carica() async {
    if (!_attiva || !Ritmo.sveglio.value || _eco || _caricando || _c != null) return;
    _caricando = true;
    final giro = _giro;
    bool superato() => giro != _giro || !mounted || _eco || !_attiva || !Ritmo.sveglio.value;
    try {
      final f = widget.sfondo.file ?? (widget.sfondo.impronta == null ? null : await AspettoRemoto.fileVideo(widget.sfondo.impronta!));
      if (f == null || superato()) return;
      final c = VideoPlayerController.file(f, videoPlayerOptions: VideoPlayerOptions(
          mixWithOthers: true, preventsDisplaySleepDuringVideoPlayback: false));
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
    } catch (_) {
      // Un video remoto non disponibile lascia visibile il disegno.
      return;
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
    // Il plugin avvia il controllo periodico della posizione *dopo* play.
    // Una pausa o una chiusura in volo devono seguire quel completamento.
    _comandi = _comandi.then((_) async {
      if (!mounted || c != _c) return;
      final suona = _attiva && Ritmo.sveglio.value && !_eco;
      try {
        if (suona && !c.value.isPlaying) await c.play();
        if (!suona && c.value.isPlaying) await c.pause();
      } catch (_) {
        if (mounted && c == _c) setState(_libera);
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visibile = _memoria && TickerMode.valuesOf(context).enabled &&
        (ModalRoute.isCurrentOf(context) ?? true) &&
        !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
        !(MediaQuery.maybeAccessibleNavigationOf(context) ?? false);
    if (visibile != _attiva) {
      _attiva = visibile;
      if (visibile) {
        Ritmo.registraVideo();
      } else {
        Ritmo.rimuoviVideo();
      }
    }
    _aggiorna();
  }

  void _libera() {
    _giro++;
    _caricando = false;
    final c = _c;
    _c = null;
    _pronto = false;
    if (c != null) {
      _comandi = _comandi.then((_) => c.dispose()).catchError((Object _) {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    GraficaVfx.riserva.removeListener(_aggiorna);
    GraficaVfx.qualita.removeListener(_aggiorna);
    Ritmo.sveglio.removeListener(_aggiorna);
    if (_attiva) Ritmo.rimuoviVideo();
    _libera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Stack(fit: StackFit.expand, children: [
      widget.sfondo.immagine,
      if (c != null && _pronto)
        FittedBox(
          fit: BoxFit.cover,
          clipBehavior: Clip.hardEdge,
          child: SizedBox(width: c.value.size.width, height: c.value.size.height, child: VideoPlayer(c)),
        ),
      if (widget.sfondo.etichetta && c != null && _pronto)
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
