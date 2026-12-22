import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../tema.dart';
import 'home/sala_celeste.dart' show DidascaliaCeleste;
import 'movimento.dart';

/// I pezzi comuni dell'edizione Celestial (22/12/2026): copertine illustrate, righe con il medaglione,
/// tessere, linguette, numeri e astrolabio. Stesse misure del prototipo web (celestial-edition/web/base.css).
const kFiletto = Color(0x59E1C287);
const kAvorio = Color(0xFFFFF3DB);
const kOroVivo = Color(0xFFFFDFA0);
const kAcqua = Color(0xFFA1EDF9);
const kNebbia = Color(0xFFC5CCE6);

const _ombraTesto = [Shadow(color: Color(0xFF070921), blurRadius: 7, offset: Offset(0, 2))];

/// Surrexi a figura intera, con la sfera: benvenuto e «Parla con Surrexi».
const kImgSurrexiScena = 'assets/grafica/celeste/surrexi.webp';
/// Sui telefoni l'immagine è larga: così restano in vista il volto e la sfera.
const kPostoSurrexi = Alignment(.56, -1);

/// Il soprattitolo dorato in maiuscoletto.
class SoprattitoloCeleste extends StatelessWidget {
  final String testo;
  const SoprattitoloCeleste(this.testo, {super.key});
  @override
  Widget build(BuildContext context) => Text(testo.toUpperCase(),
      style: const TextStyle(fontFamily: 'AffinitySans', fontSize: 11, height: 1.4, letterSpacing: 2.2,
          fontWeight: FontWeight.w800, color: kOroVivo, shadows: _ombraTesto));
}

/// Copertina illustrata in testa a una pagina: immagine, soprattitolo, titolo grande e una frase.
/// Con [emblema] il contenuto è centrato e l'emblema sta sopra il titolo.
class CopertinaCeleste extends StatelessWidget {
  final String arte;
  final String? sopra, testo;
  final String titolo;
  final Widget? emblema, figlio;
  final double altezza;
  final Alignment allineamento;
  final EdgeInsets margine;
  final Widget? sotto;
  const CopertinaCeleste({super.key, required this.arte, required this.titolo, this.sopra, this.testo, this.sotto, this.emblema,
    this.figlio, this.altezza = 212, this.allineamento = const Alignment(0, -.22), this.margine = EdgeInsets.zero});

  @override
  Widget build(BuildContext context) {
    final centrata = emblema != null;
    final verso = centrata ? TextAlign.center : TextAlign.start;
    // sui telefoni bassi la copertina lascia spazio ai comandi
    final minima = math.min(altezza, MediaQuery.sizeOf(context).height * .27);
    return Container(
      margin: margine,
      constraints: BoxConstraints(minHeight: minima),
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: const Color(0xFF0A0E25),
        boxShadow: const [BoxShadow(color: Color(0x33030616), blurRadius: 15, offset: Offset(0, 5))],
      ),
      foregroundDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: MediaQuery.highContrastOf(context) ? kOro : kFiletto),
      ),
      child: Stack(alignment: Alignment.bottomLeft, children: [
        Positioned.fill(child: Image.asset(arte.contains('/') ? arte : kImgScena(arte), fit: BoxFit.cover, alignment: allineamento,
          excludeFromSemantics: true, cacheWidth: 1000, errorBuilder: (_, __, ___) => const SizedBox.expand())),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.bottomCenter, end: Alignment.topCenter,
          colors: [Color(0xFF0A0E25), Color(0xEC101630), Color(0x99080E21), Color(0x040A0C21)], stops: [0, .24, .5, .92])))),
        Padding(
          padding: const EdgeInsets.fromLTRB(19, 20, 19, 19),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: centrata ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              if (emblema != null) ...[SizedBox(width: double.infinity, child: Center(child: emblema)), const SizedBox(height: 8)],
              if (sopra != null) ...[
                if (centrata) DidascaliaCeleste(sopra!, dimensione: 10.5) else SoprattitoloCeleste(sopra!),
                const SizedBox(height: 6),
              ],
              Semantics(header: true, child: ParoleIntere(titolo, allineamento: verso,
                stile: serif(centrata ? 29 : 32, color: kAvorio).copyWith(height: 1.06, shadows: _ombraTesto))),
              if (testo != null) ...[
                const SizedBox(height: 7),
                ConstrainedBox(constraints: const BoxConstraints(maxWidth: 330), child: Text(testo!, textAlign: verso,
                  style: const TextStyle(color: Color(0xFFDFE3F6), fontSize: 14, height: 1.4, shadows: _ombraTesto))),
              ],
              if (sotto != null) ...[const SizedBox(height: 8), sotto!],
              if (figlio != null) ...[const SizedBox(height: 14), figlio!],
            ]),
        ),
      ]),
    );
  }
}

/// Il medaglione tondo delle righe: un'icona dorata o una piccola immagine.
class MedaglioneCeleste extends StatelessWidget {
  final IconData? icona;
  final Widget? immagine;
  final double lato;
  final Color colore;
  const MedaglioneCeleste({super.key, this.icona, this.immagine, this.lato = 40, this.colore = kOroVivo});
  @override
  Widget build(BuildContext context) => Container(
      width: lato, height: lato,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: const BoxDecoration(shape: BoxShape.circle,
        gradient: RadialGradient(center: Alignment(0, -.5), radius: .9, colors: [Color(0xFF39305A), Color(0xFF101631)])),
      foregroundDecoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x66E8CCB8))),
      child: immagine ?? Icon(icona, size: lato * .5, color: colore));
}

/// La superficie delle righe: notte, filetto dorato, angoli morbidi e tocco.
class SuperficieCeleste extends StatelessWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding, margine;
  final double raggio;
  final bool scelta;
  final Color? tinta;
  const SuperficieCeleste({super.key, required this.child, this.onTap, this.padding = const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
    this.margine = EdgeInsets.zero, this.raggio = 17, this.scelta = false, this.tinta});
  @override
  Widget build(BuildContext context) => Padding(
    padding: margine,
    child: Material(
      color: const Color(0xED141832),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(raggio),
        side: BorderSide(color: scelta ? kOroVivo : MediaQuery.highContrastOf(context) ? kOro : kFiletto, width: scelta ? 1.4 : 1)),
      child: Ink(
        decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: scelta
              ? const [Color(0x4D8A6A9A), Color(0x22544070)]
              : [tinta?.withValues(alpha: .22) ?? const Color(0x0FFFFFFF), const Color(0x00FFFFFF)], stops: const [0, .7])),
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      ),
    ),
  );
}

/// La riga di un elenco: medaglione, titolo, dettaglio e freccia.
class RigaCeleste extends StatelessWidget {
  final IconData? icona;
  final Widget? immagine, coda, dettaglioRicco;
  final String titolo;
  final String? testo;
  final VoidCallback? onTap;
  final bool titoloSerif, bloccata, freccia, scelta;
  final Color? tinta, coloreIcona;
  final EdgeInsets margine;
  /// Limite per i titoli che arrivano dal server.
  final int? righeTitolo;
  const RigaCeleste({super.key, this.icona, this.immagine, required this.titolo, this.testo, this.dettaglioRicco, this.onTap, this.coda,
    this.titoloSerif = false, this.bloccata = false, this.freccia = true, this.scelta = false, this.tinta, this.coloreIcona,
    this.margine = const EdgeInsets.only(bottom: 11), this.righeTitolo});
  @override
  Widget build(BuildContext context) => MergeSemantics(child: Semantics(
    button: onTap != null,
    child: SuperficieCeleste(
      margine: margine, onTap: onTap, scelta: scelta, tinta: tinta,
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 40), child: Row(children: [
        if (icona != null || immagine != null) ...[
          MedaglioneCeleste(icona: icona, immagine: immagine, colore: coloreIcona ?? kOroVivo),
          const SizedBox(width: 12),
        ],
        Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(titolo, maxLines: righeTitolo, overflow: righeTitolo == null ? null : TextOverflow.ellipsis, style: titoloSerif ? serif(21, color: kAvorio)
              : const TextStyle(color: kAvorio, fontSize: 15.5, height: 1.25, fontWeight: FontWeight.w700)),
          if (testo != null && testo!.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3),
            child: Text(testo!, style: const TextStyle(color: kNebbia, fontSize: 13.5, height: 1.35))),
          if (dettaglioRicco != null) Padding(padding: const EdgeInsets.only(top: 4), child: dettaglioRicco),
        ])),
        if (coda != null) ...[const SizedBox(width: 8), coda!],
        if (coda == null && bloccata) const Padding(padding: EdgeInsets.only(left: 8), child: Icon(Icons.lock_outline_rounded, size: 19, color: kOroVivo))
        else if (coda == null && onTap != null && freccia)
          const Padding(padding: EdgeInsets.only(left: 6), child: Icon(Icons.chevron_right_rounded, size: 21, color: kOroVivo)),
      ])),
    ),
  ));
}

/// Tessera illustrata, due per riga: immagine piena, titolo e frase in basso.
class TesseraCeleste extends StatelessWidget {
  final String arte, titolo;
  final String? testo;
  final VoidCallback? onTap;
  final bool bloccata;
  final double altezza;
  final Alignment allineamento;
  const TesseraCeleste({super.key, required this.arte, required this.titolo, this.testo, this.onTap, this.bloccata = false,
    this.altezza = 128, this.allineamento = Alignment.center});
  @override
  Widget build(BuildContext context) => Semantics(button: true, enabled: onTap != null, child: Material(
    color: const Color(0xFF0B102A),
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17), side: const BorderSide(color: kFiletto)),
    child: Stack(alignment: Alignment.bottomLeft, children: [
      Positioned.fill(child: Image.asset(arte.contains('/') ? arte : kImgScena(arte), fit: BoxFit.cover, alignment: allineamento,
        excludeFromSemantics: true, cacheWidth: 620, errorBuilder: (_, __, ___) => const SizedBox.expand())),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
        begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0xF50A0E26), Color(0xB30B1029), Color(0x080B1029)], stops: [0, .42, .95])))),
      Material(type: MaterialType.transparency, child: InkWell(onTap: onTap, child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: altezza, minWidth: double.infinity),
        child: Align(alignment: Alignment.bottomLeft, heightFactor: 1, child: Padding(padding: const EdgeInsets.fromLTRB(13, 40, 10, 12), child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(titolo, style: serif(23, color: kAvorio).copyWith(height: 1.05, shadows: _ombraTesto)),
            if (testo != null) Padding(padding: const EdgeInsets.only(top: 3), child: Text(testo!,
              style: const TextStyle(color: Color(0xFFDFE3F6), fontSize: 13, height: 1.3, shadows: _ombraTesto))),
          ])),
          Icon(bloccata ? Icons.lock_outline_rounded : Icons.chevron_right_rounded, size: bloccata ? 17 : 21, color: kOroVivo),
        ])))))),
    ]),
  ));
}

/// Due (o più) tessere affiancate della stessa altezza; con il testo molto grande vanno una sotto l'altra.
class CoppiaCeleste extends StatelessWidget {
  final List<Widget> children;
  final double spazio;
  const CoppiaCeleste({super.key, required this.children, this.spazio = 11});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    if (box.maxWidth / children.length < MediaQuery.textScalerOf(context).scale(118)) {
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        for (final (i, c) in children.indexed) ...[if (i > 0) SizedBox(height: spazio), c]]);
    }
    return IntrinsicHeight(child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      for (final (i, c) in children.indexed) ...[if (i > 0) SizedBox(width: spazio), Expanded(child: c)]]));
  });
}

/// Pulsante secondario: notte con filetto dorato.
class PulsanteNotte extends StatelessWidget {
  final String testo;
  final IconData? icona;
  final VoidCallback? onTap;
  const PulsanteNotte(this.testo, {super.key, this.icona, this.onTap});
  @override
  Widget build(BuildContext context) {
    final etichetta = FittedBox(fit: BoxFit.scaleDown, child: Text(testo, maxLines: 1));
    return SizedBox(width: double.infinity, child: icona == null
      ? OutlinedButton(onPressed: onTap, child: etichetta)
      : OutlinedButton.icon(onPressed: onTap, icon: Icon(icona, size: 19), label: etichetta));
  }
}

/// Titolo di una sezione, con un'azione facoltativa a destra.
class SezioneCeleste extends StatelessWidget {
  final String titolo;
  final String? azione;
  final VoidCallback? onAzione;
  final EdgeInsets margine;
  const SezioneCeleste(this.titolo, {super.key, this.azione, this.onAzione, this.margine = const EdgeInsets.fromLTRB(1, 14, 0, 9)});
  @override
  Widget build(BuildContext context) => Padding(padding: margine, child: Row(children: [
    Expanded(child: Semantics(header: true, child: Text(titolo, style: serif(24, color: kAvorio)))),
    if (azione != null) TextButton(onPressed: onAzione, child: Row(mainAxisSize: MainAxisSize.min, children: [
      Text(azione!), const Icon(Icons.chevron_right_rounded, size: 18)])),
  ]));
}

/// Tre numeri grandi separati da un filo.
class NumeriCelesti extends StatelessWidget {
  final List<(String, String)> voci;
  final bool filetti;
  const NumeriCelesti(this.voci, {super.key, this.filetti = true});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 13),
    decoration: filetti ? const BoxDecoration(border: Border.symmetric(horizontal: BorderSide(color: kFiletto))) : null,
    child: IntrinsicHeight(child: Row(children: [
      for (final (i, (valore, nome)) in voci.indexed) ...[
        if (i > 0) const VerticalDivider(width: 1, thickness: 1, color: kFiletto),
        Expanded(child: MergeSemantics(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(valore, style: serif(26, color: kAvorio).copyWith(fontFeatures: const [FontFeature.liningFigures()]))),
          const SizedBox(height: 2),
          Text(nome, textAlign: TextAlign.center, style: const TextStyle(color: kNebbia, fontSize: 13, height: 1.25)),
        ])))),
      ],
    ])),
  );
}

/// La barra di luce blu con il diamante sul valore raggiunto (livelli e obiettivi).
class BarraDiLuce extends StatelessWidget {
  final double valore;
  const BarraDiLuce(this.valore, {super.key});
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: CustomPaint(size: const Size(double.infinity, 14),
      painter: _BarraDiLuce(valore.isFinite ? valore.clamp(0.0, 1.0).toDouble() : 0)));
}

class _BarraDiLuce extends CustomPainter {
  final double v;
  const _BarraDiLuce(this.v);
  @override
  void paint(Canvas canvas, Size s) {
    if (s.width < 12) return;
    final y = s.height / 2, x = 5 + (s.width - 10) * v;
    final p = Paint()..strokeWidth = 5..strokeCap = StrokeCap.round..color = const Color(0x85555978);
    canvas.drawLine(Offset(3, y), Offset(s.width - 3, y), p);
    if (v <= 0) return;
    canvas.drawLine(Offset(3, y), Offset(x, y), Paint()..strokeWidth = 5..strokeCap = StrokeCap.round
      ..shader = const LinearGradient(colors: [Color(0xFF4E78D6), Color(0xFFA8EDFF)]).createShader(Rect.fromLTRB(0, 0, x, s.height)));
    canvas.drawCircle(Offset(x, y), 7, Paint()..shader = const RadialGradient(colors: [Color(0xB3BFF6FF), Color(0x00BFF6FF)])
      .createShader(Rect.fromCircle(center: Offset(x, y), radius: 7)));
    canvas.drawPath(Path()..moveTo(x, y - 5)..lineTo(x + 5, y)..lineTo(x, y + 5)..lineTo(x - 5, y)..close(), Paint()..color = const Color(0xFFF1FEFF));
  }
  @override
  bool shouldRepaint(_BarraDiLuce old) => old.v != v;
}

/// L'astrolabio che incornicia ritratti, stemmi e tesori: ghiera graduata, quattro stelle e un'orbita.
class AstrolabioCeleste extends StatelessWidget {
  final Widget child;
  final double lato;
  final bool pedana;
  const AstrolabioCeleste({super.key, required this.child, this.lato = 230, this.pedana = false});
  @override
  Widget build(BuildContext context) => SizedBox.square(dimension: lato, child: CustomPaint(
    painter: _Ghiera(pedana),
    foregroundPainter: const _Orbita(),
    child: Center(child: child)));
}

Path _stella(Offset c, double r) => Path()
  ..moveTo(c.dx, c.dy - r)..lineTo(c.dx + r * .24, c.dy - r * .24)..lineTo(c.dx + r, c.dy)..lineTo(c.dx + r * .24, c.dy + r * .24)
  ..lineTo(c.dx, c.dy + r)..lineTo(c.dx - r * .24, c.dy + r * .24)..lineTo(c.dx - r, c.dy)..lineTo(c.dx - r * .24, c.dy - r * .24)..close();

class _Ghiera extends CustomPainter {
  final bool pedana;
  const _Ghiera(this.pedana);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.width * .415;
    canvas.drawCircle(c, r * 1.1, Paint()..shader = const RadialGradient(colors: [Color(0x59F6C87A), Color(0x1F8D7CE8), Color(0x00000000)], stops: [0, .62, 1])
      .createShader(Rect.fromCircle(center: c, radius: r * 1.1)));
    final filo = Paint()..style = PaintingStyle.stroke..strokeWidth = .8..color = const Color(0x80F0D3A0);
    canvas.drawCircle(c, r, filo);
    for (var i = 0; i < 72; i++) {
      final a = i * math.pi / 36, d = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(c + d * r, c + d * (r - (i % 6 == 0 ? 5 : 2.5)), filo);
    }
    for (var i = 0; i < 4; i++) {
      final a = math.pi / 4 + i * math.pi / 2;
      canvas.drawCircle(c + Offset(math.cos(a), math.sin(a)) * r, 3, filo);
    }
    if (pedana) canvas.drawOval(Rect.fromCenter(center: Offset(c.dx, s.height * .93), width: s.width * .72, height: s.height * .07), filo..color = const Color(0xA6F0D3A0));
    for (var i = 0; i < 4; i++) {
      final a = i * math.pi / 2, p = c + Offset(math.cos(a), math.sin(a)) * r;
      canvas.drawCircle(p, 15, Paint()..shader = const RadialGradient(colors: [Color(0x73FFE2A3), Color(0x00FFE2A3)]).createShader(Rect.fromCircle(center: p, radius: 15)));
      canvas.drawPath(_stella(p, s.width * .055), Paint()..color = const Color(0xFFFFEDC2));
    }
  }
  @override
  bool shouldRepaint(_Ghiera old) => old.pedana != pedana;
}

class _Orbita extends CustomPainter {
  const _Orbita();
  @override
  void paint(Canvas canvas, Size s) {
    canvas..save()..translate(s.width / 2, s.height / 2)..rotate(-.42);
    final o = Rect.fromCenter(center: Offset.zero, width: s.width * .93, height: s.height * .62);
    final p = Paint()..style = PaintingStyle.stroke..strokeWidth = .9..color = const Color(0x80A8E4F6);
    // l'orbita passa dietro alla figura: davanti restano solo i due estremi
    canvas..drawArc(o, -.62, 1.24, false, p)..drawArc(o, math.pi - .62, 1.24, false, p);
    for (final a in [.18, math.pi + .4]) {
      canvas.drawCircle(Offset(o.width / 2 * math.cos(a), o.height / 2 * math.sin(a)), 2.4, Paint()..color = const Color(0xFFD9FAFF));
    }
    canvas.restore();
  }
  @override
  bool shouldRepaint(_Orbita old) => false;
}

/// Linguette con il filo di luce sotto la voce scelta. Si toccano e si leggono come schede.
class LinguetteCelesti extends StatelessWidget {
  final List<String> voci;
  final int scelta;
  final ValueChanged<int> onScelta;
  const LinguetteCelesti({super.key, required this.voci, required this.scelta, required this.onScelta});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: kFiletto))),
    child: LayoutBuilder(builder: (context, box) {
      final figli = [for (final (i, v) in voci.indexed) _Linguetta(testo: v, attiva: i == scelta, onTap: () => onScelta(i))];
      final scala = MediaQuery.textScalerOf(context);
      final larghe = voci.fold<double>(0, (m, v) => math.max(m, v.length * scala.scale(8.4) + 18));
      if (larghe * voci.length <= box.maxWidth) return Row(children: [for (final f in figli) Expanded(child: f)]);
      return SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: figli));
    }),
  );
}

class _Linguetta extends StatelessWidget {
  final String testo;
  final bool attiva;
  final VoidCallback onTap;
  const _Linguetta({required this.testo, required this.attiva, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(button: true, selected: attiva, child: InkWell(
    onTap: () {
      onTap();
      // la linguetta tagliata dal bordo torna in vista
      final scorri = Scrollable.maybeOf(context, axis: Axis.horizontal);
      final oggetto = context.findRenderObject();
      if (scorri != null && oggetto != null) {
        scorri.position.ensureVisible(oggetto, alignment: .5, curve: Curves.easeOutCubic,
          duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 220));
      }
    },
    child: AnimatedContainer(
      duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 46),
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: attiva ? kOroVivo : Colors.transparent, width: 2)),
        gradient: attiva ? const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0x40E7B66C), Color(0x00E7B66C)]) : null),
      child: Text(testo, textAlign: TextAlign.center, maxLines: 1, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: attiva ? kOroVivo : kNebbia)),
    ),
  ));
}

/// Il volume rilegato: copertina, dorso e segnalibro. [inclinato] lo appoggia di lato nelle vetrine.
class VolumeCeleste extends StatelessWidget {
  final Widget copertina;
  final String? titolo;
  final double larghezza;
  final bool inclinato, segnalibro;
  const VolumeCeleste({super.key, required this.copertina, this.titolo, this.larghezza = 112, this.inclinato = false, this.segnalibro = false});
  @override
  Widget build(BuildContext context) {
    const angoli = BorderRadius.horizontal(left: Radius.circular(4), right: Radius.circular(9));
    final libro = SizedBox(width: larghezza, height: larghezza * 1.42, child: Stack(clipBehavior: Clip.none, fit: StackFit.expand, children: [
      // il taglio delle pagine sporge appena dalla copertina
      Positioned(left: 4, right: -3, top: 4, bottom: -4, child: DecoratedBox(decoration: BoxDecoration(borderRadius: angoli,
        gradient: const LinearGradient(colors: [Color(0xFF8C6A45), Color(0xFFE9CC9A)]),
        boxShadow: const [BoxShadow(color: Color(0x99030616), blurRadius: 14, offset: Offset(3, 8))]))),
      Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(borderRadius: angoli, color: Color(0xFF12163A)),
        foregroundDecoration: BoxDecoration(borderRadius: angoli, border: Border.all(color: const Color(0xB3E1C287))),
        child: Stack(fit: StackFit.expand, children: [
          copertina,
          if (titolo != null) const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
            colors: [Color(0xF00A0E26), Color(0xA60A0E26), Color(0x000A0E26)], stops: [0, .32, .7]))),
          const Align(alignment: Alignment.centerLeft, child: SizedBox(width: 11, height: double.infinity, child: DecoratedBox(decoration: BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF6E4A2E), Color(0xFFC99A62), Color(0x33000000), Color(0x00000000)], stops: [0, .35, .55, 1]))))),
          Padding(padding: const EdgeInsets.fromLTRB(15, 6, 6, 6), child: DecoratedBox(decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(4), border: Border.all(color: const Color(0x66F0D3A0), width: .7)))),
          if (titolo != null) Padding(padding: const EdgeInsets.fromLTRB(19, 10, 10, 12), child: Align(alignment: Alignment.bottomCenter,
            child: Text(titolo!, maxLines: 4, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, textScaler: TextScaler.noScaling,
              style: serif(larghezza * .135, color: kAvorio).copyWith(height: 1.05, shadows: _ombraTesto)))),
        ]),
      ),
      if (segnalibro) Positioned(right: larghezza * .12, top: -5, child: CustomPaint(size: Size(larghezza * .13, larghezza * .38), painter: const _Segnalibro())),
    ]));
    return ExcludeSemantics(child: inclinato ? Transform.rotate(angle: .1, child: libro) : libro);
  }
}

class _Segnalibro extends CustomPainter {
  const _Segnalibro();
  @override
  void paint(Canvas canvas, Size s) => canvas.drawPath(
    Path()..lineTo(s.width, 0)..lineTo(s.width, s.height)..lineTo(s.width / 2, s.height - s.width * .4)..lineTo(0, s.height)..close(),
    Paint()..shader = const LinearGradient(colors: [Color(0xFF6CC7DA), Color(0xFFB9F1F8)]).createShader(Offset.zero & s));
  @override
  bool shouldRepaint(_Segnalibro old) => false;
}

/// La vetrina di un racconto: scena sullo sfondo, testo a sinistra e volume inclinato a destra.
class VetrinaLibro extends StatelessWidget {
  final String sopra, titolo;
  final String? testo;
  final Widget sfondo, copertina, comando;
  final Widget? dettaglio;
  const VetrinaLibro({super.key, required this.sopra, required this.titolo, this.testo, required this.sfondo, required this.copertina,
    required this.comando, this.dettaglio});
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final libro = box.maxWidth >= 320 && MediaQuery.textScalerOf(context).scale(14) <= 19;
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: const Color(0xFF0B102A)),
      foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: kFiletto)),
      child: Stack(children: [
        Positioned.fill(child: ExcludeSemantics(child: sfondo)),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          colors: [Color(0xE80A0E26), Color(0xB30A0E26), Color(0x66080D22)], stops: [0, .52, 1])))),
        const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.center,
          colors: [Color(0xD90A0E26), Color(0x000A0E26)])))),
        ConstrainedBox(constraints: const BoxConstraints(minHeight: 212), child: Padding(padding: const EdgeInsets.fromLTRB(18, 18, 12, 18), child: Row(children: [
          Expanded(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            SoprattitoloCeleste(sopra),
            const SizedBox(height: 7),
            Semantics(header: true, child: Text(titolo, style: serif(27, color: kAvorio).copyWith(height: 1.04, shadows: _ombraTesto))),
            if (testo?.isNotEmpty == true) ...[
              const SizedBox(height: 7),
              Text(testo!, maxLines: 6, overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Color(0xFFDFE3F6), fontSize: 13.5, height: 1.4, shadows: _ombraTesto)),
            ],
            if (dettaglio != null) ...[const SizedBox(height: 9), dettaglio!],
            const SizedBox(height: 14),
            comando,
          ])),
          if (libro) Padding(padding: const EdgeInsets.fromLTRB(16, 0, 12, 0),
            child: VolumeCeleste(copertina: copertina, larghezza: (box.maxWidth * .29).clamp(96, 150), inclinato: true, segnalibro: true)),
        ]))),
      ]),
    );
  });
}

/// Riquadro illustrato con contenuto libero: la scena si vede in alto, il testo poggia sul blu notte.
class RiquadroIllustrato extends StatelessWidget {
  final String arte;
  final Widget child;
  final double cielo;
  const RiquadroIllustrato({super.key, required this.arte, required this.child, this.cielo = 78});
  @override
  Widget build(BuildContext context) => Container(
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: BorderRadius.circular(20), color: const Color(0xFF0A0E25)),
    foregroundDecoration: BoxDecoration(borderRadius: BorderRadius.circular(20), border: Border.all(color: kFiletto)),
    child: Stack(children: [
      Positioned.fill(child: Image.asset(kImgScena(arte), fit: BoxFit.cover, alignment: const Alignment(0, -.3), excludeFromSemantics: true, cacheWidth: 1000)),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
        colors: [Color(0xFF0A0E25), Color(0xE6101630), Color(0xA6080E21), Color(0x1A0A0C21)], stops: [0, .3, .62, 1])))),
      Padding(
        // sui telefoni bassi il cielo si accorcia per lasciare spazio al contenuto
        padding: EdgeInsets.fromLTRB(17, MediaQuery.sizeOf(context).height < 700 ? 18 : cielo, 17, 17),
        child: SizedBox(width: double.infinity, child: child)),
    ]),
  );
}

/// Il punto con numero o icona sul filo di una sequenza (parole, tappe, prove).
class TappaCeleste extends StatelessWidget {
  final IconData icona;
  final String titolo;
  final String? testo;
  final bool attiva;
  final Color? tinta;
  const TappaCeleste({super.key, required this.icona, required this.titolo, this.testo, this.attiva = false, this.tinta});
  @override
  Widget build(BuildContext context) => MergeSemantics(child: Column(children: [
    MedaglioneCeleste(icona: icona, lato: 38, colore: tinta ?? (attiva ? kOroVivo : kNebbia)),
    const SizedBox(height: 6),
    Text(titolo, textAlign: TextAlign.center, style: TextStyle(color: attiva ? kOroVivo : kAvorio, fontSize: 14, height: 1.2, fontWeight: FontWeight.w700)),
    if (testo != null) Text(testo!, textAlign: TextAlign.center, style: const TextStyle(color: kNebbia, fontSize: 12.5, height: 1.3)),
  ]));
}

/// Surrexi con la sfera dietro alla pagina: cielo notturno sopra, dove sta il logo, e notte sotto i comandi.
class ScenaSurrexi extends StatelessWidget {
  final double cielo;
  final Widget child;
  const ScenaSurrexi({super.key, required this.child, this.cielo = .12});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    const ColoredBox(color: Color(0xFF0B0B26)),
    ExcludeSemantics(child: LayoutBuilder(builder: (context, box) {
      final cima = (box.maxHeight * cielo).roundToDouble(), alto = (box.maxHeight * .76).roundToDouble();
      // Sfuma nel blu del fondo con un velo sopra la foto: stesso effetto di una maschera, ma senza
      // un livello in più a ogni fotogramma (pesava molto sui browser senza scheda grafica).
      // Il velo sporge di un punto, così non resta un filo sul bordo della foto.
      return RepaintBoundary(child: Stack(children: [
        Positioned(left: 0, right: 0, top: cima, height: alto,
          child: Image.asset(kImgSurrexiScena, fit: BoxFit.cover, alignment: kPostoSurrexi, gaplessPlayback: true)),
        Positioned(left: 0, right: 0, top: cima - 1, height: alto + 2, child: const DecoratedBox(
          decoration: BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xFF0B0B26), Color(0xFF0B0B26), Color(0x000B0B26), Color(0x000B0B26), Color(0xFF0B0B26), Color(0xFF0B0B26)],
            stops: [0, .005, .16, .62, .995, 1])))),
      ]));
    })),
    const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x33090C21), Color(0x00090C21), Color(0x00090C21), Color(0xC7090C21), Color(0xF2090C21)], stops: [0, .16, .42, .64, 1]))),
    child,
  ]);
}
