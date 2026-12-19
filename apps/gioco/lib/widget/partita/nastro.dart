part of '../../schermate/partita.dart';

/// Le battute arrivano da destra, nel loro spazio riservato sotto l'orbe.
class _Nastro extends StatelessWidget {
  final Commento commento;
  final int chiave;
  final bool spento, compatto;
  final StatoVivo umore;
  const _Nastro({
    required this.commento,
    required this.chiave,
    required this.spento,
    required this.compatto,
    this.umore = StatoVivo.riposo,
  });

  @override
  Widget build(BuildContext context) {
    final riduciMovimento = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context) || GraficaVfx.qualita.value == QualitaVfx.eco;
    final ingresso = switch (commento.chi.id) {
      'nova' => const Offset(.12, .20),
      'loki' => const Offset(.30, -.08),
      'aehtra' => const Offset(.06, 0),
      'atlas' => const Offset(.10, 0),
      'nyx' => const Offset(.08, .12),
      'echo' => const Offset(.20, .06),
      _ => const Offset(.16, 0),
    };
    final isAethra = commento.chi.id == 'aehtra';
    final accento = switch (commento.chi.id) {
      'nova' => const Color(0xFFFFC97E), 'atlas' => kCiano,
      'loki' => const Color(0xFFFF9DBB), 'nyx' => kViola,
      'echo' => const Color(0xFF91E0BB), _ => kOro,
    };
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: compatto ? 57 : 70),
      child: AnimatedSwitcher(
        layoutBuilder: (corrente, _) => corrente ?? const SizedBox.shrink(),
        duration: riduciMovimento ? Duration.zero : const Duration(milliseconds: 260),
        transitionBuilder: (child, animation) => FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: riduciMovimento ? Offset.zero : ingresso, end: Offset.zero).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: ScaleTransition(
              scale: Tween<double>(begin: riduciMovimento ? 1 : .96, end: 1).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutBack)),
              child: child,
            ),
          ),
        ),
        child: AnimatedOpacity(
          key: ValueKey(chiave),
          opacity: spento ? 0 : 1,
          duration: riduciMovimento ? Duration.zero : const Duration(milliseconds: 900),
          child: ExcludeSemantics(
            excluding: spento,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(begin: Alignment.centerRight, end: Alignment.centerLeft,
                  colors: isAethra
                    ? const [Color(0xDD46346D), Color(0xEE17152E)]
                    : const [Color(0xDD26385A), Color(0xEE17152E)]),
                border: Border.all(color: accento.withValues(alpha: .8), width: isAethra ? 1.2 : .8),
                boxShadow: [BoxShadow(color: accento.withValues(alpha: .14), blurRadius: 12)],
              ),
              child: Row(children: [
              Expanded(
                child: SingleChildScrollView(primary: false, child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text('${commento.chi.nome} · ${tr(commento.chi.campo)}',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: 11, color: accento, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      '«${commento.frase}»',
                      textAlign: TextAlign.right,
                      style: TextStyle(fontSize: compatto ? 14 : 16, height: 1.2, color: kTesto, fontStyle: FontStyle.italic),
                    ),
                  ],
                )),
              ),
              const SizedBox(width: 8),
              Container(
                decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accento.withValues(alpha: .8), width: 1.2)),
                child: ExcludeSemantics(child: riduciMovimento
                    ? ClipOval(child: Image.asset(kImgPersonaggio(commento.chi.id, 'base'), fit: BoxFit.cover, width: compatto ? 43 : 54, height: compatto ? 43 : 54))
                    : RitrattoVivo(id: commento.chi.id, cerchio: compatto ? 43 : 54, stato: umore,
                        parlaPer: RegiaSurrexi.letturaMs(commento.frase) / 1000, battuta: chiave + 1)),
              ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
