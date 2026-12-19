import 'ritmo_visibile.dart';
import 'scritta_stile.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../servizi/ritmo.dart';
import '../servizi/aspetto_remoto.dart';
import '../tema.dart';
import '../servizi/qualita_vfx.dart';
import 'vfx_cosmici.dart';
import 'sigillo_stellare.dart';
import '../servizi/lingua.dart';

/// Ellisse d'orbita dorata inclinata, con qualche puntino luminoso (come nel web).
class _Orbita extends CustomPainter {
  final double inclinazione;
  final double schiacciamento;
  final double fase;
  _Orbita({this.inclinazione = -12, this.schiacciamento = .4, this.fase = 0});
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(inclinazione * math.pi / 180);
    canvas.scale(1, schiacciamento);
    final r = Rect.fromCenter(center: Offset.zero, width: s.width, height: s.width);
    canvas.drawOval(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2
          ..shader = const SweepGradient(colors: [kOro, kCiano, kViola, kOro]).createShader(r));
    final p = Paint()..color = const Color(0xFFBFD7FF);
    for (var i = 0; i < 6; i++) {
      final a = fase + i * math.pi / 3;
      final nodo = Offset(math.cos(a) * s.width / 2, math.sin(a) * s.width / 2);
      canvas.drawCircle(nodo, 5, Paint()..color = kCiano.withValues(alpha: .24));
      canvas.drawCircle(nodo, 2.4, p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _Orbita o) => o.fase != fase;
}

class MedaglioneHome extends StatelessWidget {
  final double lato;
  final String scena;
  final Emblema segno;
  final Color colore;
  /// Temi delle feste: un medaglione dipinto al posto della scena con l'incisione.
  final String? medaglione;
  const MedaglioneHome({super.key, required this.lato, required this.scena, required this.segno, required this.colore, this.medaglione});
  @override
  Widget build(BuildContext context) => Container(width: lato, height: lato, alignment: Alignment.center,
          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: colore, width: 1.6),
            image: DecorationImage(image: AssetImage(medaglione ?? kImgArte(scena)), fit: BoxFit.cover,
              colorFilter: medaglione != null ? null : const ColorFilter.mode(Color(0x66170D30), BlendMode.srcATop)),
            boxShadow: [BoxShadow(color: colore.withValues(alpha: .38), blurRadius: 16)]),
          child: medaglione != null ? null : SigilloStellare(segno, colore, lato * .71));
}

/// Le scene delle feste per l'orbe (es. assets/grafica/temi/natale_anfiteatro.jpg) sono verticali con il palco
/// nella parte alta e sotto solo pavimento: centrate, nell'orbe il palco restava in cima. Le si guarda più in alto.
Alignment allineamentoScena(String? trama) =>
    trama != null && trama.contains('/temi/') && trama.contains('anfiteatro') ? const Alignment(0, -.62) : Alignment.center;

/// Il grande GIOCA della home (playorb del web).
class OrbGioca extends StatefulWidget {
  final double dimensione;
  final VoidCallback? onTap;
  final Color? colore;
  final Emblema? simbolo;
  final bool soloSfera;
  final double opacitaTitolo, fusione, carica, ombraNucleo;
  final String? secondaTrama;
  final Key? chiaveTitolo;
  final double? rivelazioneTitolo;
  final String sotto, titolo;
  /// Chiave della scritta del titolo (pannello «Scritta»): ne prende lo stile.
  final String? chiaveScritta;
  final String? trama;
  /// Targhetta scura dietro il titolo: serve quando un tema delle feste mette nell'orbe una scena ricca.
  final bool targhetta;
  /// Dove si centra l'immagine dentro l'orbe (le scene delle feste hanno il palco in alto: vedi [allineamentoScena]).
  final Alignment allineamentoTrama;
  const OrbGioca({super.key, this.targhetta = false, this.allineamentoTrama = Alignment.center, this.dimensione = 170, required this.onTap, this.colore, this.simbolo, this.soloSfera = false, this.opacitaTitolo = 1, this.ombraNucleo = 0, this.rivelazioneTitolo, this.chiaveTitolo, this.secondaTrama, this.fusione = 0, this.carica = 0, this.sotto = 'QUICK PLAY', this.titolo = 'GIOCA', this.trama, this.chiaveScritta});
  @override
  State<OrbGioca> createState() => _OrbGiocaState();
}

class _OrbGiocaState extends State<OrbGioca> {
  late final CicloRitmo _a = CicloRitmo(5);
  bool _riduci = false;
  @override
  void initState() {
    super.initState();
    GraficaVfx.qualita.addListener(_aggiorna);
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _riduci = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    _aggiorna();
  }
  /// 15/12/2026 (telefono bollente): i medaglioni piccoli sotto l'orbe (dopo lo sblocco della Classificata
  /// sono altri 3 OrbGioca) restano fermi, senza anello a shader né orbita: prima i nuclei animati in Home
  /// diventavano 4. Segue l'interruttore admin «Animazioni leggere».
  bool get _fermoPiccolo => widget.soloSfera && AspettoRemoto.funzione('animazioni_leggere');

  void _aggiorna() {
    if (_riduci || GraficaVfx.qualita.value == QualitaVfx.eco || _fermoPiccolo) {
      _a.stop();
    } else if (!_a.isAnimating) {
      _a.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    GraficaVfx.qualita.removeListener(_aggiorna);
    _a.dispose();
    super.dispose();
  }

  Widget _titolo(double d) {
    // lo stile della scritta scelto dal pannello «Scritta» (se c'è), sennò il testo di sempre
    final testo = ScrittaStile(tr(widget.titolo), chiaveTesto: widget.chiaveTitolo, maxLines: 1, chiave: widget.chiaveScritta,
      style: serif(d * (tr(widget.titolo).length > 9 ? .105 : tr(widget.titolo).length > 5 ? .155 : .2), spacing: .02));
    final luce = widget.rivelazioneTitolo;
    if (luce == null || luce >= 1) return Opacity(opacity: luce == null ? widget.opacitaTitolo : 1, child: testo);
    if (luce <= 0) return Opacity(opacity: 0, child: testo);
    final distanza = 1 - luce;
    return Transform.scale(scale: 1 - .63 * distanza * distanza, child: Opacity(
      opacity: Curves.easeOut.transform(luce),
      child: ImageFiltered(imageFilter: ImageFilter.blur(
        sigmaX: 8 * distanza * distanza, sigmaY: 4 * distanza * distanza), child: testo)));
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dimensione;
    final tinta = widget.colore ?? Aspetto.sfera;
    final alone = tinta ?? const Color(0xFF9B64E9);
    // La sfera (immagine, ombre, scritte) non cambia mentre l'orbe respira: si disegna una volta sola
    // e resta pronta. A ogni battito si muovono solo l'alone (che cambia luce, senza ricalcolare la
    // sfocatura), l'anello del nucleo e i puntini dell'orbita.
    final sfera = RepaintBoundary(child: Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tinta ?? const Color(0xFFEFD29A), width: 2),
                image: DecorationImage(image: AssetImage(widget.trama ?? Aspetto.orbe), fit: BoxFit.cover, alignment: widget.allineamentoTrama,
                  colorFilter: widget.colore == null ? null : ColorFilter.mode(widget.colore!.withValues(alpha: .48), BlendMode.color)),
                boxShadow: [
                  BoxShadow(color: (tinta ?? const Color(0xFFDCA454)).withValues(alpha: .19), spreadRadius: 5),
                ],
              ),
              child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle,
                image: widget.secondaTrama == null ? null : DecorationImage(
                  image: AssetImage(widget.secondaTrama!), fit: BoxFit.cover, alignment: allineamentoScena(widget.secondaTrama), opacity: widget.fusione)),
                child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  // velo scuro per far leggere titolo e simbolo; i medaglioni delle feste (orbi piccoli senza
                  // simbolo) hanno solo un filo d'ombra sul bordo, sennò sembrano spenti
                  gradient: RadialGradient(colors: widget.soloSfera && widget.simbolo == null ? [
                    Color.lerp(const Color(0x0018102B), const Color(0xF8060614), widget.ombraNucleo)!,
                    Color.lerp(const Color(0x2617112C), const Color(0xCB100E22), widget.ombraNucleo)!,
                  ] : [
                    Color.lerp(const Color(0xAA18102B), const Color(0xF8060614), widget.ombraNucleo)!,
                    Color.lerp(const Color(0x4417112C), const Color(0xCB100E22), widget.ombraNucleo)!,
                  ]),
                ),
                child: widget.soloSfera ? (widget.simbolo == null ? null : Center(child: SigilloStellare(widget.simbolo!, tinta ?? kOroChiaro, d * .60))) : Padding(padding: EdgeInsets.symmetric(horizontal: d * .075), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Opacity(opacity: widget.opacitaTitolo, child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: kOroChiaro,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: const [BoxShadow(color: Color(0x66000000), blurRadius: 6)],
                    ),
                    child: const Icon(Icons.play_arrow_rounded, color: Color(0xFF24163F), size: 26),
                  )),
                  const SizedBox(height: 6),
                  FittedBox(fit: BoxFit.scaleDown, child: !widget.targhetta ? _titolo(d) : DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(d), boxShadow: [
                      BoxShadow(color: Color.fromRGBO(10, 8, 26, .62 * widget.opacitaTitolo), blurRadius: d * .09, spreadRadius: d * .02)]),
                    child: _titolo(d))),
                  Opacity(opacity: widget.opacitaTitolo, child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr(widget.sotto),
                      style: TextStyle(fontSize: d * (tr(widget.sotto).length > 10 ? .06 : .075), letterSpacing: tr(widget.sotto).length > 10 ? 1 : 2, color: const Color(0xFFE3D8F6))))),
                ])),
              )),
            ));
    // alone fisso a metà della vecchia pulsazione (26-36): ne cambia solo la luce
    final aloneFisso = RepaintBoundary(child: Container(width: d, height: d, decoration: BoxDecoration(
      shape: BoxShape.circle, boxShadow: [BoxShadow(color: alone.withValues(alpha: .68), blurRadius: 31)])));
    return RitmoVisibile(child: Builder(builder: (context) => GestureDetector(
      onTap: widget.onTap,
      child: SizedBox(
        width: d * 1.5,
        height: d * 1.12,
        child: Stack(alignment: Alignment.center, children: [
          AnimatedBuilder(
            animation: TickerMode.valuesOf(context).enabled && !_fermoPiccolo ? _a : kAlwaysDismissedAnimation,
            child: aloneFisso,
            builder: (c, figlio) => Opacity(opacity: .72 + .28 * _a.value, child: figlio),
          ),
          sfera,
          if (!_fermoPiccolo) ...[
          SizedBox(width: d * 1.2, height: d * 1.12, child: NucleoCosmico(colore: tinta ?? const Color(0xFFE9C88D), potenza: .4 + .55 * widget.carica)),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: TickerMode.valuesOf(context).enabled ? _a : kAlwaysDismissedAnimation,
              builder: (c, _) => CustomPaint(size: Size(d * 1.45, d * 1.45), painter: _Orbita(fase: _a.value * math.pi * 2 / 6)),
            ),
          ),
          ],
        ]),
      ),
    )));
  }
}

/// L'orbe dell'affinità della partita (meter del web), con anello colorato.
class OrbAffinita extends StatelessWidget {
  final double percentuale;
  final String? parola;
  final double dimensione;
  final EventoVfx? evento;
  final int sequenza;
  final bool nucleoAnimato;
  const OrbAffinita({super.key, required this.percentuale, this.parola, this.dimensione = 150,
    this.evento, this.sequenza = 0, this.nucleoAnimato = true});

  @override
  Widget build(BuildContext context) {
    final d = dimensione;
    final vinto = percentuale >= 100;
    // anello e nucleo col colore della temperatura (freddo azzurro → bollente rosso), verde alla soluzione
    final (temperatura, coloreCaldo) = temperaturaAffinita(percentuale);
    final colore = vinto ? coloreAffinita(100) : parola == null ? coloreAffinita(0) : coloreCaldo;
    final movimento = !MediaQuery.disableAnimationsOf(context) && !MediaQuery.accessibleNavigationOf(context);
    return Semantics(
      container: true,
      label: parola == null
          ? tr('Affinità: nessuna parola provata')
          : vinto
              ? tr('Affinità 100%: parola trovata, {parola}', {'parola': parola})
              : tr('Affinità migliore: {parola}, {percentuale}, {temperatura}',
                  {'parola': parola, 'percentuale': formattaPct(percentuale), 'temperatura': temperatura}),
      excludeSemantics: true,
      child: RepaintBoundary(
      child: SizedBox(
        width: d * 1.5,
        height: d * 1.05,
        child: Stack(alignment: Alignment.center, children: [
          IgnorePointer(child: CustomPaint(size: Size(d * 1.4, d * 1.4),
            painter: _Orbita(inclinazione: -17, schiacciamento: .42))),
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFF4DBA4)),
              boxShadow: vinto
                ? const [BoxShadow(color: Color(0x8CF4D78C), blurRadius: 28), BoxShadow(color: Color(0x55F5D992), spreadRadius: 5, blurRadius: 8)]
                : const [BoxShadow(color: Color(0x44000000), blurRadius: 18)],
            ),
            child: Stack(alignment: Alignment.center, fit: StackFit.expand, children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x75F8D3A0)),
                    image: DecorationImage(image: AssetImage(Aspetto.orbe), fit: BoxFit.cover),
                  ),
                  child: const DecoratedBox(decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [Color(0xBA130F2C), Color(0x941A1033)], stops: [.35, .9]),
                  )),
                ),
              ),
              ValueListenableBuilder<QualitaVfx>(
                valueListenable: GraficaVfx.qualita,
                builder: (context, qualita, didascalia) => TweenAnimationBuilder<double>(
                  tween: Tween(end: percentuale),
                  duration: !movimento || qualita == QualitaVfx.eco
                    ? Duration.zero : const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  child: didascalia,
                  builder: (context, valore, didascalia) => CustomPaint(
                    painter: _Anello(valore / 100, colore),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        FittedBox(fit: BoxFit.scaleDown, child: Text(
                          parola == null ? '—' : Lingua.decimale(valore, 2),
                          maxLines: 1,
                          style: serif(d * (vinto ? .22 : .24), color: const Color(0xFFFFF4D2), spacing: -.03).copyWith(
                            shadows: [Shadow(color: colore.withValues(alpha: .64), blurRadius: 12), const Shadow(color: kInchiostro, blurRadius: 5)],
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        )),
                        didascalia!,
                      ]),
                    ),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: FittedBox(fit: BoxFit.scaleDown, child: Text(
                    parola == null ? tr('AFFINITÀ') : tr('% AFFINITÀ'),
                    maxLines: 1,
                    style: const TextStyle(fontSize: Scala.minima, letterSpacing: 1, color: Color(0xFFF0E9FA)),
                  )),
                ),
              ),
            ]),
          ),
          if (movimento && nucleoAnimato)
            Positioned.fill(child: NucleoCosmico(colore: colore, potenza: percentuale / 100)),
          if (movimento && evento != null)
            Positioned.fill(child: ImpulsoCosmico(key: ValueKey(sequenza), evento: evento!,
              temperatura: colore, percentuale: percentuale)),
        ]),
      ),
    ));
  }
}

/// Anello di avanzamento attorno all'orbe (il conic-gradient del web).
class _Anello extends CustomPainter {
  final double frazione;
  final Color colore;
  _Anello(this.frazione, this.colore);
  @override
  void paint(Canvas canvas, Size s) {
    final r = Rect.fromLTWH(2, 2, s.width - 4, s.height - 4);
    final centro = s.center(Offset.zero);
    final p = frazione.clamp(0.0, 1.0).toDouble();
    if (p > 0) {
      canvas.drawArc(
        r,
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 13
          ..strokeCap = StrokeCap.round
          ..color = colore.withValues(alpha: .42)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      canvas.drawArc(
        r,
        -math.pi / 2,
        2 * math.pi * p,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.0 + 2.0 * p
          ..strokeCap = StrokeCap.round
          ..color = colore,
      );
    }
    canvas.drawCircle(centro, s.width / 2 - 7, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = const Color(0x55FFF0C7));
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      final punto = Offset(centro.dx + (s.width / 2 - 7) * math.cos(a), centro.dy + (s.width / 2 - 7) * math.sin(a));
      final acceso = i / 12 <= p;
      final raggio = i % 3 == 0 ? 2.2 : 1.25;
      canvas.drawCircle(punto, raggio * 2, Paint()
        ..color = (acceso ? colore : const Color(0xFFB8C5F5)).withValues(alpha: .48)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawCircle(punto, raggio, Paint()
        ..color = acceso ? const Color(0xFFFFF3C9) : const Color(0xFFA8B5DC).withValues(alpha: .68));
    }
    // La punta segue l'anello già animato. Resta leggibile anche senza
    // movimento o percezione del colore, senza introdurre un secondo ciclo.
    if (p > 0) {
      final punta = centro + Offset.fromDirection((2 * p - .5) * math.pi, r.width / 2);
      final luce = 3.0 + 3.0 * p + (p >= .9 ? 1.5 : 0.0);
      final pennello = Paint()..color = colore.withValues(alpha: .55);
      canvas.drawCircle(punta, luce, pennello);
      canvas.drawCircle(punta, 2.2, pennello..color = Colors.white);
      if (p >= .6) {
        pennello..strokeWidth = 1.2..strokeCap = StrokeCap.round;
        canvas.drawLine(punta.translate(-luce, 0), punta.translate(luce, 0), pennello);
        canvas.drawLine(punta.translate(0, -luce), punta.translate(0, luce), pennello);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Anello o) => o.frazione != frazione || o.colore != colore;
}
