import 'volto_duello.dart';
import 'package:flutter/material.dart';
import '../tema.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/aspetto_remoto.dart';
import 'sigillo_stellare.dart';
import 'effetto_vittoria.dart';
import 'trionfo.dart';
import 'regia_esito.dart';
import '../servizi/lingua.dart';

bool movimentoArena(BuildContext context) =>
    GraficaVfx.qualita.value != QualitaVfx.eco &&
    !MediaQuery.disableAnimationsOf(context) &&
    !MediaQuery.accessibleNavigationOf(context);

/// Il valore letto è subito quello nuovo. Si anima solo il suo ingresso,
/// senza copie del testo durante la transizione o interpolazioni del dato.
class CambioArena extends StatefulWidget {
  final Object valore;
  final Widget child;
  const CambioArena({super.key, required this.valore, required this.child});

  @override
  State<CambioArena> createState() => _CambioArenaState();
}

class _CambioArenaState extends State<CambioArena> {
  int cambio = 0;
  double direzione = 1;

  @override
  void didUpdateWidget(CambioArena oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.valore == oldWidget.valore) return;
    final prima = oldWidget.valore, dopo = widget.valore;
    direzione = prima is num && dopo is num && dopo < prima ? -1 : 1;
    cambio++;
  }

  @override
  Widget build(BuildContext context) {
    if (cambio == 0 || !movimentoArena(context)) return widget.child;
    return RepaintBoundary(child: TweenAnimationBuilder<double>(
      key: ValueKey('arena-$cambio'),
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      builder: (_, v, child) => Transform.translate(
        offset: Offset(0, direzione * 3 * (1 - v)),
        child: child,
      ),
      child: widget.child,
    ));
  }
}

/// Due scie si incontrano alla presentazione. Al sorpasso una sola
/// percorre il bordo verso chi guida. I valori restano leggibili e fermi.
class BaglioreArena extends StatelessWidget {
  final Color tinta;
  final bool destra, ingresso;
  const BaglioreArena({super.key, required this.tinta, this.destra = true, this.ingresso = false});

  @override
  Widget build(BuildContext context) {
    if (!movimentoArena(context)) return const SizedBox.shrink();
    return IgnorePointer(child: RepaintBoundary(child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: ingresso ? 680 : 510),
      curve: Curves.easeInOutCubic,
      builder: (_, v, __) => v == 1 ? const SizedBox.shrink()
          : CustomPaint(painter: _SciaArena(v, tinta, destra, ingresso)),
    )));
  }
}

class _SciaArena extends CustomPainter {
  final double fase;
  final Color tinta;
  final bool destra, ingresso;
  const _SciaArena(this.fase, this.tinta, this.destra, this.ingresso);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final intensita = (4 * fase * (1 - fase)).clamp(0.0, 1.0);
    final pennello = Paint();
    void scia(bool inverti, Color colore) {
      final x = ingresso ? .09 + .41 * fase : .06 + .88 * fase;
      final punta = Offset((inverti ? 1 - x : x) * size.width, size.height - 4);
      final bagliore = Rect.fromCircle(center: punta, radius: 11);
      canvas.drawOval(bagliore, pennello..shader = RadialGradient(
        colors: [colore.withValues(alpha: .72 * intensita), colore.withAlpha(0)],
      ).createShader(bagliore));
      final coda = punta.translate(inverti ? 38 : -38, 0);
      canvas.drawLine(coda, punta, pennello
        ..shader = LinearGradient(
          begin: inverti ? Alignment.centerRight : Alignment.centerLeft,
          end: inverti ? Alignment.centerLeft : Alignment.centerRight,
          colors: [colore.withAlpha(0), colore.withValues(alpha: intensita)],
        ).createShader(Rect.fromPoints(coda.translate(0,-1), punta.translate(0,1)))
        ..strokeWidth = 1.6);
      canvas.drawPath(Path()..moveTo(punta.dx, punta.dy - 4)
        ..lineTo(punta.dx + 2.4, punta.dy)..lineTo(punta.dx, punta.dy + 4)
        ..lineTo(punta.dx - 2.4, punta.dy)..close(),
        pennello..shader = null..color = Colors.white.withValues(alpha: intensita));
    }
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    if (ingresso) {
      scia(false, kOroChiaro);
      scia(true, kCiano);
    } else {
      scia(!destra, tinta);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SciaArena old) => fase != old.fase || tinta != old.tinta ||
      destra != old.destra || ingresso != old.ingresso;
}

/// I due cursori avanzano verso lo stesso traguardo mantenendo riservate le parole.
class PistaDuello extends StatefulWidget {
  final double mio;
  final double? altro;
  final String rivale;
  final int? vinteIo, vinteRivale;
  final String? bustoMio, bustoRivale;
  const PistaDuello(
      {super.key,
      required this.mio,
      required this.altro,
      required this.rivale, this.bustoMio, this.bustoRivale, this.vinteIo, this.vinteRivale});

  @override
  State<PistaDuello> createState() => _PistaDuelloState();
}

class _PistaDuelloState extends State<PistaDuello> {
  int ultimoLeader = 0, sorpassi = 0;
  bool mostraScia = false;
  double distaccoMassimo = 0;
  bool sorpasso = false;
  double get distacco => (widget.altro ?? 0) - widget.mio;
  int posizione(PistaDuello w) => w.altro == null ? 0 : w.mio.compareTo(w.altro!);

  @override
  void initState() {
    super.initState();
    ultimoLeader = posizione(widget);
    distaccoMassimo = distacco.clamp(0, 100);
  }

  @override
  void didUpdateWidget(PistaDuello old) {
    super.didUpdateWidget(old);
    final nuovo = posizione(widget);
    if (widget.altro != old.altro || widget.mio != old.mio) sorpasso = false;
    if (widget.rivale != old.rivale || distacco <= 0) distaccoMassimo = 0;
    if (distacco > distaccoMassimo) distaccoMassimo = distacco;
    if (widget.altro == null || widget.rivale != old.rivale) {
      ultimoLeader = nuovo;
      sorpassi = 0;
      sorpasso = false;
      mostraScia = false;
    } else if (nuovo != 0) {
      if (ultimoLeader != 0 && nuovo != ultimoLeader) {
        sorpassi++;
        sorpasso = true;
        mostraScia = true;
      }
      ultimoLeader = nuovo;
    } else {
      mostraScia = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final leader = posizione(widget);
    final animato = movimentoArena(context);
    final vicino = (widget.altro ?? 0) >= 90;
    final inRecupero = leader < 0 && distaccoMassimo >= 15 && distacco <= distaccoMassimo / 2;
    final testaATesta = widget.altro != null && widget.mio >= 70 && distacco.abs() <= 3;
    final evidenza = !AspettoRemoto.funzione('replay_sfide') ? null :
        sorpasso ? tr('Sorpasso') : inRecupero ? tr('In rimonta') :
        testaATesta ? tr('Testa a testa') : null;
    final tintaRivale = vicino ? const Color(0xFFFF9985) : kCiano;
    final stato = widget.altro == null ? tr('In attesa del rivale') :
        leader == 0 ? tr('In parità') : leader > 0 ? tr('Sei in vantaggio') : tr('Rivale in vantaggio');
    return Column(children: [
      Stack(alignment: Alignment.center, children: [
        Row(children: [
          _Stemma(busto:widget.bustoMio, record:widget.mio, attivo: leader > 0, tinta: kOroChiaro, vittorie: widget.vinteIo),
          const SizedBox(width: 6),
          Expanded(child: _Corsia(tr('TU'), widget.mio, kOroChiaro, false)),
          const SizedBox(width: 10),
          Expanded(child: _Corsia(widget.rivale, widget.altro, tintaRivale, true)),
          const SizedBox(width: 6),
          _Stemma(busto:widget.bustoRivale, record:widget.altro??0, attivo: leader < 0, tinta: tintaRivale, vittorie: widget.vinteRivale),
        ]),
        if (animato && widget.altro != null && (mostraScia || sorpassi == 0))
          Positioned.fill(child: BaglioreArena(
            key: mostraScia ? ValueKey<int>(sorpassi) : ValueKey<String>(widget.rivale),
            destra: leader < 0,
            tinta: leader < 0 ? tintaRivale : kOroChiaro,
            ingresso: !mostraScia,
          )),
      ]),
      // Se due sorpassi arrivano vicini si legge soltanto lo stato attuale,
      // anche con lo screen reader. Il bagliore segnala la direzione.
      Semantics(liveRegion: true, child: CambioArena(
        valore: (leader, evidenza),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (evidenza != null) ...[
            DecoratedBox(
              decoration: BoxDecoration(color: kOroChiaro.withAlpha(28),
                borderRadius: BorderRadius.circular(9)),
              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Icon(sorpasso ? Icons.swap_horiz_rounded : inRecupero
                      ? Icons.double_arrow_rounded : Icons.bolt_rounded, size: 15,
                    color: kOroChiaro, semanticLabel: evidenza),
                  if (MediaQuery.sizeOf(context).width >= 320 &&
                      MediaQuery.textScalerOf(context).scale(12) <= 13)
                    ExcludeSemantics(child: Text(evidenza, style: const TextStyle(
                      color: kOroChiaro, fontSize: 11, fontWeight: FontWeight.w700))),
                ])),
            ),
            const SizedBox(width: 4),
          ] else if (leader != 0) ...[
            Icon(leader > 0 ? Icons.trending_up_rounded : vicino ? Icons.local_fire_department_rounded : Icons.bolt,
                color: leader > 0 ? kOroChiaro : tintaRivale, size: 15),
            const SizedBox(width: 4),
          ],
          Flexible(child: Text(stato, textAlign: TextAlign.center, style: TextStyle(
            color: leader == 0 ? kSmorto : leader > 0 ? kOroChiaro : tintaRivale,
            fontWeight: FontWeight.w600, fontSize: 12))),
        ]),
      )),
    ]);
  }
}

class _Stemma extends StatelessWidget {
  final bool attivo;
  final Color tinta;
  final int? vittorie;
  final String? busto;
  final double record;
  const _Stemma({required this.busto, required this.record, required this.attivo, required this.tinta, this.vittorie});

  @override
  Widget build(BuildContext context) => Column(mainAxisSize: MainAxisSize.min, children: [DecoratedBox(
    decoration: BoxDecoration(shape: BoxShape.circle,
      color: kInchiostro,
      boxShadow: [if (attivo) BoxShadow(color: tinta.withAlpha(90), blurRadius: 10)],
      border: Border.all(color: attivo ? tinta : tinta.withValues(alpha: .3),
        width: 1)),
    child: Padding(padding: const EdgeInsets.all(3), child: busto==null ? SigilloStellare(Emblema.scudo, tinta, 20) : VoltoCorsia(percorso:busto!,record:record)),
  ), if (vittorie != null) Semantics(label: tr('{vittorie} vittorie nella serie', {'vittorie': vittorie}),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(vittorie! > 0 ? Icons.star_rounded : Icons.star_outline_rounded, size: 14,
        color: vittorie! > 0 ? kOroChiaro : kSmorto),
      if (vittorie! > 1) Text('$vittorie', style: const TextStyle(fontSize: 12)),
    ]))]);
}

class _Corsia extends StatelessWidget {
  final String nome;
  final double? percentuale;
  final Color colore;
  final bool inversa;
  const _Corsia(this.nome, this.percentuale, this.colore, this.inversa);

  @override
  Widget build(BuildContext context) {
    final valore = percentuale;
    final testo = valore == null
        ? '—'
        : formattaPct(valore);
    return Column(
        crossAxisAlignment:
            inversa ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Tooltip(message: nome, excludeFromSemantics: true, child: Text(nome,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: colore, fontSize: 13, height: 1.15, fontWeight: FontWeight.w600))),
          FittedBox(fit: BoxFit.scaleDown, child: CambioArena(valore: valore ?? -1, child: Text(testo,
              style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700,
                fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()], fontSize: 13, height: 1.25)))),
          SizedBox(
              height: 9,
              child: LayoutBuilder(
                  builder: (_, box) => TweenAnimationBuilder<double>(
                      tween: Tween(end: (valore ?? 0).clamp(0, 100) / 100),
                      duration: !movimentoArena(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 480),
                      curve: Curves.easeOutCubic,
                      builder: (_, v, __) => Stack(
                              alignment: inversa
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              children: [
                                Container(
                                    height: 2,
                                    color: colore.withValues(alpha: .24)),
                                Container(
                                    height: 4,
                                    width: box.maxWidth * v,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(4),
                                      gradient: LinearGradient(
                                        begin: inversa ? Alignment.centerRight : Alignment.centerLeft,
                                        end: inversa ? Alignment.centerLeft : Alignment.centerRight,
                                        colors: [colore.withAlpha(120), colore],
                                      ),
                                    )),
                                if (valore != null)
                                  Align(
                                      alignment: Alignment(
                                          (inversa ? -1 : 1) * (2 * v - 1), 0),
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              color: Colors.white,
                                              shape: BoxShape.circle,
                                              boxShadow: [
                                                BoxShadow(
                                                    color: colore,
                                                    blurRadius: 6,
                                                    spreadRadius: 1)
                                              ]),
                                          child: const SizedBox.square(
                                              dimension: 5))),
                              ])))),
        ]);
  }
}

/// Il sigillo è decorativo. L'esito resta un titolo leggibile anche senza
/// colore o animazioni, tanto nel duello quanto nella classifica di stanza.
class TestataEsito extends StatelessWidget {
  final String titolo;
  final bool vittoria;
  final bool attesa, pareggio;
  final Widget? dettaglio;
  final LuceTrionfo? trionfo;
  final Widget? volto;
  const TestataEsito({
    super.key,
    required this.titolo,
    required this.vittoria,
    this.attesa = false,
    this.pareggio = false,
    this.dettaglio,
    this.trionfo, this.volto,
  });

  @override
  Widget build(BuildContext context) {
    final tinta = vittoria ? kOro : pareggio ? const Color(0xFFDAC5FF) : kCiano;
    final ridotto = !movimentoArena(context);
    Widget raggio(bool sinistra) => Expanded(child: Container(
      height: 1,
      decoration: BoxDecoration(gradient: LinearGradient(
        colors: [tinta.withAlpha(0), tinta.withAlpha(180)],
        begin: sinistra ? Alignment.centerLeft : Alignment.centerRight,
        end: sinistra ? Alignment.centerRight : Alignment.centerLeft,
      )),
    ));
    final scena = vittoria && !attesa && !pareggio &&
        AspettoRemoto.funzione('vittorie_astrali') ? trionfo : null;
    final testata = Container(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tinta.withAlpha(125)),
        gradient: RadialGradient(
          center: const Alignment(0, -.62),
          radius: 1.26,
          colors: [vittoria ? const Color(0xFF5E3F52) : pareggio ? const Color(0xFF4D396D) : const Color(0xFF24446B),
            const Color(0xFF272042), const Color(0xFF111229)],
        ),
      ),
      child: Stack(alignment: Alignment.topCenter, children: [
        if (pareggio && !ridotto)
          Positioned.fill(child: BaglioreArena(tinta: tinta, ingresso: true)),
        if (scena != null)
          Positioned.fill(child: scena)
        else if (vittoria && !ridotto)
          const Positioned.fill(child: ClipRect(child: ExcludeSemantics(
            child: EffettoVittoriaAnimato(colore: kOroChiaro, motivo: 2, centroY: .2, velocita: 1.4),
          ))),
        Column(mainAxisSize: MainAxisSize.min, children: [
        ExcludeSemantics(child: Row(children: [
          raggio(true),
          Icon(Icons.auto_awesome, size: 12, color: tinta),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: ridotto ? 1 : vittoria ? .62 : .85, end: 1),
            duration: ridotto ? Duration.zero : Duration(milliseconds: vittoria ? 620 : 360),
            curve: Curves.easeOutCubic,
            builder: (_, v, child) => vittoria
                ? Transform.scale(scale: v, child: child)
                : Transform.translate(offset: Offset(0, (v - 1) * (pareggio ? 0 : 32)), child: child),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 12),
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                shape: BoxShape.circle, color: kInchiostro,
                border: Border.all(color: tinta),
                boxShadow: [BoxShadow(color: tinta.withAlpha(70), blurRadius: 16)],
              ),
              child: attesa ? Icon(Icons.hourglass_top_rounded, color: tinta, size: 38)
                  : pareggio ? Icon(Icons.balance_rounded, color: tinta, size: 38)
                  : volto ?? SigilloStellare(vittoria ? Emblema.arena : Emblema.scudo, tinta, 38),
            ),
          ),
          Icon(Icons.auto_awesome, size: 12, color: tinta),
          raggio(false),
        ])),
        const SizedBox(height: 8),
        Semantics(header: true, child: Text(titolo, textAlign: TextAlign.center,
          style: serif(24, color: vittoria ? kOroChiaro : kTesto))),
        if (dettaglio != null) ...[const SizedBox(height: 8), dettaglio!],
        ]),
      ]),
    );
    return scena == null ? testata : RegiaEsito(child: testata);
  }
}
