part of '../../schermate/modalita.dart';

/// Arena centrale: la scelta del duello resta leggibile anche prima del matchmaking.
class _ArenaDuello extends StatelessWidget {
  final bool amichevole, classificata;
  final int abilita;
  const _ArenaDuello({required this.classificata, required this.amichevole, required this.abilita});

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF482381), Color(0xFF18295C), Color(0xFF30144D)],
          ),
          border: Border.all(color: kBordoOro),
          boxShadow: const [BoxShadow(color: Color(0x445F32B0), blurRadius: 20)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Stack(children: [
            Positioned.fill(child: Image.asset(kImgArte('anfiteatro'), fit: BoxFit.cover)),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xBD101225), Color(0xA4161A35), Color(0xF6101225)])))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(children: [
                Text(amichevole ? tr('ARENA AMICHEVOLE') : classificata ? tr('ARENA CLASSIFICATA') : tr('ARENA CLASSICA'),
                    textAlign: TextAlign.center, style: const TextStyle(color: kCiano, letterSpacing: 1.6, fontSize: 11, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                const _CieloDuello(),
                const SizedBox(height: 8),
                Text(tr('Stesso enigma · una sola parola vincente'), style: serif(17, color: kTesto), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                // lo stesso numero della classifica «Classificata 1v1» (rating dei duelli sul server),
                // non l'abilità stimata dalle partite in solitaria
                Text(amichevole ? tr('Sfida fra amici · nessun punto classificata')
                    : classificata ? tr('Rating classificata {abilita} · sfida in tempo reale', {'abilita': abilita})
                    : tr('Classica online · il rating classificata non cambia'),
                    textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      );
}

class _Duellante extends StatelessWidget {
  final Emblema emblema;
  final String nome;
  final Color colore;
  final bool rivale;
  const _Duellante({required this.emblema, required this.nome, required this.colore, this.rivale = false});
  @override
  Widget build(BuildContext context) {
    final fermo = movimentoRidotto(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: fermo ? 1 : 0, end: 1),
      duration: fermo ? Duration.zero : const Duration(milliseconds: 490),
      curve: Curves.easeOutCubic,
      builder: (_, fase, child) => Transform.translate(
        offset: Offset((rivale ? 12 : -12) * (1 - fase), 0), child: child),
      child: Column(children: [
        FittedBox(fit: BoxFit.scaleDown, child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF191439), border: Border.all(color: colore, width: 1),
              boxShadow: [BoxShadow(color: colore.withValues(alpha: .34), blurRadius: 16)]),
          padding: const EdgeInsets.all(4), child: SigilloStellare(emblema, colore, 40),
        )),
        const SizedBox(height: 5),
        FittedBox(fit: BoxFit.scaleDown, child: Text(nome, style: TextStyle(color: colore, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.8))),
      ]),
    );
  }
}

/// L'orbita si chiude sul sigillo all'ingresso. Durante la ricerca si
/// riaccende al cambio del timer esistente, senza attivare un nuovo ciclo.
class _CieloDuello extends StatelessWidget {
  final int? secondi;
  const _CieloDuello({this.secondi});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<QualitaVfx>(
    valueListenable: GraficaVfx.qualita,
    builder: (context, _, child) {
      final fermo = movimentoRidotto(context);
      return Stack(alignment: Alignment.center, children: [
        Positioned.fill(child: RepaintBoundary(
          child: TweenAnimationBuilder<double>(
            key: ValueKey((fermo, (secondi ?? 0) ~/ 4)),
            tween: Tween(begin: fermo ? 1 : 0, end: 1),
            duration: fermo ? Duration.zero : const Duration(milliseconds: 760),
            builder: (_, fase, __) => CustomPaint(painter: _OrbiteDuello(fase)),
          ),
        )),
        child!,
      ]);
    },
    child: Row(children: [
      Expanded(child: _Duellante(emblema: Emblema.scudo, nome: tr('TU'), colore: kOroChiaro)),
      Padding(
        padding: const EdgeInsets.only(bottom: 19),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            shape: BoxShape.circle, color: kInchiostro,
            boxShadow: [BoxShadow(color: Color(0x88DA9AFF), blurRadius: 19, spreadRadius: 3)],
          ),
          child: const SigilloStellare(Emblema.arena, kOroChiaro, 52),
        ),
      ),
      Expanded(child: _Duellante(emblema: Emblema.scudo, nome: tr('RIVALE'), colore: kCiano, rivale: true)),
    ]),
  );
}

class _OrbiteDuello extends CustomPainter {
  final double fase;
  const _OrbiteDuello(this.fase);

  @override
  void paint(Canvas canvas, Size size) {
    final centro = Offset(size.width * .5, (size.height - 19) * .5);
    for (final lato in [-1, 1]) {
      final colore = lato == -1 ? kOroChiaro : kCiano;
      final inizio = centro + Offset(lato * size.width * .47, 0);
      final fine = centro + Offset(0, 27.0 * lato);
      final controllo = centro + Offset(lato * size.width * .29, 49.0 * lato);
      final arco = Path()..moveTo(inizio.dx, inizio.dy)
        ..quadraticBezierTo(controllo.dx, controllo.dy, fine.dx, fine.dy);
      final penna = Paint()..style = PaintingStyle.stroke..strokeWidth = .9
        ..color = colore.withValues(alpha: .64);
      canvas.drawPath(arco, penna);
      Offset punto(double t) => Offset.lerp(Offset.lerp(inizio, controllo, t),
          Offset.lerp(controllo, fine, t), t)!;
      penna.style = PaintingStyle.fill;
      for (final t in [.36, .51, .66, .81]) {
        canvas.drawCircle(punto(t), t == .66 ? 2.4 : 1.4, penna..color = colore);
      }
      if (fase < 1) {
        final luce = punto(Curves.easeInOut.transform(fase));
        canvas.drawCircle(luce, 10, penna..shader = RadialGradient(
          colors: [colore, colore.withAlpha(0)],
        ).createShader(Rect.fromCircle(center: luce, radius: 10)));
        canvas.drawCircle(luce, 2.1, penna..shader = null..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(_OrbiteDuello old) => fase != old.fase;
}

class _AttesaDuello extends StatelessWidget {
  final int secondi;
  final String? invitato;
  final VoidCallback? onAnnulla;
  const _AttesaDuello({required this.secondi, required this.onAnnulla, this.invitato});

  @override
  Widget build(BuildContext context) => Pannello(
    raggio: 24,
    child: Column(children: [
      _CieloDuello(secondi: secondi),
      const SizedBox(height: 10),
      Semantics(header: true, liveRegion: true, child: Text(
        invitato == null ? tr('Cerco un avversario del tuo livello…')
            : tr('Ho invitato @{invitato}', {'invitato': invitato}),
        textAlign: TextAlign.center, style: serif(19, color: kOroChiaro))),
      if (invitato != null) ...[
        const SizedBox(height: 4),
        Text(tr('Aspetto che accetti: il duello parte appena entra.'),
          textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
      ],
      const SizedBox(height: 8),
      Text('${secondi ~/ 60}:${(secondi % 60).toString().padLeft(2, '0')}',
        style: const TextStyle(color: kCiano, fontSize: 20, fontWeight: FontWeight.w600,
          fontFeatures: [FontFeature.tabularFigures()])),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: onAnnulla,
        child: Text(onAnnulla == null ? tr('Caricamento…') : tr('Annulla'),
          style: const TextStyle(color: kOroChiaro))),
    ]),
  );
}

/// Solo dati del duello confermato. Nessuna stima locale del rating.
class _ConfrontoDuello extends StatelessWidget {
  final Map stato;
  final String esito;
  final bool classificata;
  const _ConfrontoDuello(this.stato, this.esito, {required this.classificata});

  @override
  Widget build(BuildContext context) {
    final io = stato['io'] as Map?;
    final rivale = stato['avversario'] as Map?;
    final prima = io?['ratingPrima'];
    final dopo = io?['ratingDopo'];
    final animato = movimentoArena(context);
    // Stessa scala sui due lati. La corona segue il verdetto del server,
    // anche quando il rivale in vantaggio si è ritirato.
    Widget lato(Map giocatore, String nome, Color colore, {bool inversa = false}) {
      final vince = giocatore['nick']?.toString().toLowerCase() == esito.toLowerCase();
      final best = giocatore['best'] as num;
      return Expanded(child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (vince) const Padding(padding: EdgeInsets.only(right: 3),
            child: Icon(Icons.workspace_premium_rounded, color: kOroChiaro, size: 14)),
          Flexible(child: Tooltip(message: nome, excludeFromSemantics: true,
            child: Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colore, fontWeight: FontWeight.w700, fontSize: 13)))),
        ]),
        FittedBox(fit: BoxFit.scaleDown, child: Text(formattaPct(best.toDouble()),
          style: TextStyle(color: kTesto, fontWeight: vince ? FontWeight.w900 : FontWeight.w500,
            fontFeatures: const [FontFeature.tabularFigures()]))),
        const SizedBox(height: 3),
        RepaintBoundary(child: TweenAnimationBuilder<double>(
          tween: Tween(begin: animato ? 0 : 1, end: 1),
          duration: animato ? const Duration(milliseconds: 650) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (_, v, __) => Container(
            height: 3,
            decoration: BoxDecoration(color: colore.withAlpha(40), borderRadius: BorderRadius.circular(4)),
            alignment: inversa ? Alignment.centerRight : Alignment.centerLeft,
            child: Transform.scale(
              scaleX: v * best.clamp(0, 100) / 100,
              alignment: inversa ? Alignment.centerRight : Alignment.centerLeft,
              child: DecoratedBox(decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
                gradient: LinearGradient(
                  begin: inversa ? Alignment.centerRight : Alignment.centerLeft,
                  end: inversa ? Alignment.centerLeft : Alignment.centerRight,
                  colors: [colore.withAlpha(130), colore, Colors.white],
                  stops: const [0, .94, 1],
                ),
                boxShadow: vince ? [BoxShadow(color: colore.withAlpha(100), blurRadius: 5)] : null,
              ), child: const SizedBox(width: 350, height: 3)),
            ),
          ),
        )),
      ]));
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      if (io?['best'] is num && rivale?['best'] is num && rivale?['nick'] is String) ...[
        const SizedBox(height: 2),
        Row(children: [
          lato(io!, tr('Tu'), kOroChiaro),
          const Icon(Icons.auto_awesome, color: kOro, size: 15),
          lato(rivale!, '@${rivale['nick']}', kCiano, inversa: true),
        ]),
      ],
      if (classificata && prima is int && dopo is int) ...[
        const SizedBox(height: 10),
        DecoratedBox(
          decoration: BoxDecoration(color: kInchiostro, borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kBordoOro)),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Wrap(alignment: WrapAlignment.center, spacing: 6, children: [
              Text(tr('Classificata'), style: const TextStyle(color: kOroChiaro)),
              Text('$dopo', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w900)),
              Text('${dopo > prima ? '+' : ''}${dopo - prima}',
                style: TextStyle(color: dopo < prima ? kArancio : kCiano, fontWeight: FontWeight.w800)),
            ])),
        ),
      ],
    ]);
  }
}
