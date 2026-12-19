import 'package:flutter/material.dart';
import '../servizi/qualita_vfx.dart';

/// Un solo orologio per il resoconto, indipendente dal conteggio dei premi.
/// Il tocco conclude la scena senza partecipare alla gara dei riconoscitori:
/// un pulsante risponde già al primo tocco e la lista può scorrere subito.
class RegiaEsito extends StatefulWidget {
  final Widget child;

  /// Accento del premio già assegnato, sincronizzato con la scia XP.
  final VoidCallback? allArrivo;
  const RegiaEsito({super.key, required this.child, this.allArrivo});

  static bool attiva(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_Tempo>()?.attiva ?? false;

  @override
  State<RegiaEsito> createState() => _RegiaEsitoState();
}

class _RegiaEsitoState extends State<RegiaEsito>
    with SingleTickerProviderStateMixin {
  late final _tempo = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  );
  bool _saltata = false;
  bool _arrivoPassato = false;

  void _arrivo() {
    if (_arrivoPassato || _tempo.value < .72) return;
    _arrivoPassato = true;
    // Un salto, una pausa lunga o una pagina sovrapposta non devono
    // produrre un suono tardivo quando il giocatore è già altrove.
    if (!_attiva || _tempo.isCompleted || !TickerMode.valuesOf(context).enabled)
      return;
    if (ModalRoute.of(context)?.isCurrent == false) return;
    final stato = WidgetsBinding.instance.lifecycleState;
    if (stato == null || stato == AppLifecycleState.resumed) {
      widget.allArrivo?.call();
    }
  }

  bool _ridotta = false;
  bool get _attiva =>
      !_saltata && !_ridotta && GraficaVfx.qualita.value != QualitaVfx.eco;

  @override
  void initState() {
    super.initState();
    _tempo.addListener(_arrivo);
    GraficaVfx.qualita.addListener(_cambiaQualita);
  }

  void _aggiornaTempo() {
    if (!_attiva) {
      if (!_tempo.isCompleted) _tempo.value = 1;
    } else if (_tempo.isDismissed && !_tempo.isAnimating) {
      _tempo.forward();
    }
  }

  void _cambiaQualita() => setState(_aggiornaTempo);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _ridotta = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    _aggiornaTempo();
  }

  @override
  void dispose() {
    GraficaVfx.qualita.removeListener(_cambiaQualita);
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (_) {
          if (!_tempo.isAnimating) return;
          _tempo.value = 1;
          setState(() => _saltata = true);
        },
        child: _Tempo(tempo: _tempo, attiva: _attiva, child: widget.child),
      );
}

class _Tempo extends InheritedWidget {
  final Animation<double> tempo;
  final bool attiva;
  const _Tempo(
      {required this.tempo, required this.attiva, required super.child});
  @override
  bool updateShouldNotify(_Tempo old) =>
      old.attiva != attiva || old.tempo != tempo;
}

/// Fuori dal foglio, ad esempio in un riepilogo autonomo, conserva la
/// durata locale della singola animazione.
class FaseEsito extends StatelessWidget {
  final double inizio, fine;
  final bool anima;
  final Duration durataLocale;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;
  const FaseEsito({
    super.key,
    required this.inizio,
    required this.fine,
    required this.builder,
    this.child,
    this.anima = true,
    this.durataLocale = Duration.zero,
  });

  @override
  Widget build(BuildContext context) {
    final regia = context.dependOnInheritedWidgetOfExactType<_Tempo>();
    if (regia == null) {
      if (!anima) return builder(context, 1, child);
      return TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: durataLocale,
        builder: builder,
        child: child,
      );
    }
    // Mantiene gli stessi elementi durante il salto, incluso il bersaglio
    // dell'eventuale tocco sul legame tra le parole.
    final tempo =
        anima && regia.attiva ? regia.tempo : kAlwaysCompleteAnimation;
    return AnimatedBuilder(
      animation: tempo,
      child: child,
      builder: (c, figlio) =>
          builder(c, Interval(inizio, fine).transform(tempo.value), figlio),
    );
  }
}
