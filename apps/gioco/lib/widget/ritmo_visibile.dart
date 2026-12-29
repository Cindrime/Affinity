import 'package:flutter/widgets.dart';

/// Anche la parte già costruita di una lista può essere fuori dalla finestra.
/// Controlla dopo lo scorrimento, senza aggiungere un timer per ogni elemento.
class RitmoVisibile extends StatefulWidget {
  final Widget child;
  /// Per le risorse costose, verifica la posizione prima di attivarle.
  final bool attendiLayout;
  const RitmoVisibile({super.key, required this.child, this.attendiLayout = false});

  @override
  State<RitmoVisibile> createState() => _RitmoVisibileState();
}

class _RitmoVisibileState extends State<RitmoVisibile> {
  final _posizioni = <ScrollPosition>{};
  late bool _visibile = !widget.attendiLayout;
  bool _inAttesa = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.maybeSizeOf(context);
    final attuali = <ScrollPosition>{
      for (final asse in Axis.values)
        if (Scrollable.maybeOf(context, axis: asse) case final scorrimento?)
          scorrimento.position,
    };
    for (final p in _posizioni.difference(attuali)) {
      p.removeListener(_controlla);
    }
    for (final p in attuali.difference(_posizioni)) {
      p.addListener(_controlla);
    }
    _posizioni..clear()..addAll(attuali);
    _controlla();
  }

  void _controlla() {
    if (_inAttesa) return;
    _inAttesa = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _inAttesa = false;
      if (!mounted) return;
      final box = context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) return;
      final view = View.of(context);
      var rect = (box.localToGlobal(Offset.zero) & box.size)
          .intersect(Offset.zero & (view.physicalSize / view.devicePixelRatio));
      for (final p in _posizioni) {
        final vista = p.context.notificationContext?.findRenderObject();
        if (vista is RenderBox && vista.attached && vista.hasSize) {
          rect = rect.intersect(vista.localToGlobal(Offset.zero) & vista.size);
        }
      }
      if (_visibile != !rect.isEmpty) setState(() => _visibile = !rect.isEmpty);
    });
  }

  @override
  void dispose() {
    for (final p in _posizioni) {
      p.removeListener(_controlla);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TickerMode(enabled: _visibile, child: widget.child);
}
