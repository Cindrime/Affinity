import 'ritmo_visibile.dart';
import 'vetro_orbe.dart';
import 'scritta_stile.dart';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import '../servizi/ritmo.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/tema_festa.dart';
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
  final Widget? evoluzione;
  /// Solo l'orbe grande o la prova selezionata nel negozio.
  final bool vetro3D;
  final int impulso3D;
  const OrbGioca({super.key, this.vetro3D = false, this.impulso3D = 0, this.evoluzione, this.targhetta = false, this.allineamentoTrama = Alignment.center, this.dimensione = 170, required this.onTap, this.colore, this.simbolo, this.soloSfera = false, this.opacitaTitolo = 1, this.ombraNucleo = 0, this.rivelazioneTitolo, this.chiaveTitolo, this.secondaTrama, this.fusione = 0, this.carica = 0, this.sotto = 'QUICK PLAY', this.titolo = 'GIOCA', this.trama, this.chiaveScritta});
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
    _riduci = (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false);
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
    final natale = !widget.soloSfera && TemaFesta.attivo?.id == 'natale';
    final alone = tinta ?? (natale ? const Color(0xFF99CCF6) : const Color(0xFF9B64E9));
    // La sfera (immagine, ombre, scritte) non cambia mentre l'orbe respira: si disegna una volta sola
    // e resta pronta. A ogni battito si muovono solo l'alone (che cambia luce, senza ricalcolare la
    // sfocatura), l'anello del nucleo e i puntini dell'orbita.
    final sfera = RepaintBoundary(child: Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: tinta ?? const Color(0xFFEFD29A), width: widget.soloSfera ? 2 : 1.25),
                image: DecorationImage(image: AssetImage(widget.trama ?? Aspetto.orbe), fit: BoxFit.cover, alignment: widget.allineamentoTrama,
                  colorFilter: widget.colore == null ? null : ColorFilter.mode(widget.colore!.withValues(alpha: .48), BlendMode.color)),
                boxShadow: [
                  BoxShadow(color: (tinta ?? const Color(0xFFDCA454)).withValues(alpha: .19),
                    spreadRadius: widget.soloSfera ? 5 : 2),
                ],
              ),
              child: DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle,
                image: widget.secondaTrama == null ? null : DecorationImage(
                  image: AssetImage(widget.secondaTrama!), fit: BoxFit.cover, alignment: allineamentoScena(widget.secondaTrama), opacity: widget.fusione)),
                child: Stack(fit: StackFit.expand, children: [
                  if (widget.vetro3D && !widget.soloSfera)
                    VetroOrbe(trama: widget.trama ?? Aspetto.orbe, impulso: widget.impulso3D),
                  Container(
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
                child: widget.soloSfera ? (widget.simbolo == null ? null : Center(child: SigilloStellare(widget.simbolo!, tinta ?? kOroChiaro, d * .60))) :
                CustomPaint(painter: _VetroHome(natale: natale, luce: 1 - widget.ombraNucleo),
                  child: Stack(fit: StackFit.expand, children: [
                  if (widget.evoluzione case final decorazione?)
                    IgnorePointer(child: decorazione),
                  Padding(padding: EdgeInsets.symmetric(horizontal: d * .075), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Opacity(opacity: widget.opacitaTitolo, child: CustomPaint(
                    size: Size.square(d * .158), painter: const _PlayOro(),
                  )),
                  SizedBox(height: d * .025),
                  FittedBox(fit: BoxFit.scaleDown, child: !widget.targhetta ? _titolo(d) : DecoratedBox(
                    decoration: BoxDecoration(borderRadius: BorderRadius.circular(d), boxShadow: [
                      BoxShadow(color: Color.fromRGBO(10, 8, 26, .62 * widget.opacitaTitolo), blurRadius: d * .09, spreadRadius: d * .02)]),
                    child: _titolo(d))),
                  Opacity(opacity: widget.opacitaTitolo, child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr(widget.sotto),
                      style: TextStyle(fontSize: d * (tr(widget.sotto).length > 10 ? .06 : .075), letterSpacing: tr(widget.sotto).length > 10 ? 1 : 2,
                        color: const Color(0xFFF9F3E9), fontWeight: FontWeight.w600,
                        shadows: const [Shadow(color: kInchiostro, blurRadius: 5)])))),
                ])),
                ])),
              ),
              ])),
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
          if (!_riduci)
            SizedBox(width: d * 1.2, height: d * 1.12, child: NucleoCosmico(colore: tinta ?? const Color(0xFFE9C88D), potenza: .4 + .55 * widget.carica)),
          IgnorePointer(
            child: AnimatedBuilder(
              animation: TickerMode.valuesOf(context).enabled ? _a : kAlwaysDismissedAnimation,
              builder: (c, _) => widget.soloSfera
                ? CustomPaint(size: Size(d * 1.45, d * 1.45), painter: _Orbita(fase: _a.value * math.pi * 2 / 6))
                : CustomPaint(size: Size(d * 1.24, d * 1.12), painter: _OrbitaHome(d, _a.value)),
            ),
          ),
          ],
        ]),
      ),
    )));
  }
}

/// Il triangolo ha il baricentro sulla verticale del titolo.
class _PlayOro extends CustomPainter {
  const _PlayOro();

  @override
  void paint(Canvas canvas, Size size) {
    final d = size.shortestSide;
    if (d <= 0) return;
    canvas.save();
    canvas.scale(d);
    final forma = Path()
      ..moveTo(.18, .135)
      ..quadraticBezierTo(.18, .02, .285, .078)
      ..lineTo(.936, .438)
      ..quadraticBezierTo(1.038, .5, .936, .562)
      ..lineTo(.285, .922)
      ..quadraticBezierTo(.18, .98, .18, .865)
      ..close();
    const area = Rect.fromLTWH(0, 0, 1, 1);
    canvas.drawCircle(const Offset(.5, .5), .79, Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xB5090925), Color(0x77090925), Color(0x00090925)],
        stops: [0, .45, 1],
      ).createShader(area.inflate(.29)));
    canvas.drawPath(forma.shift(const Offset(0, .045)), Paint()..color = const Color(0xCF90551C));
    canvas.drawPath(forma, Paint()..shader = const LinearGradient(
      begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xFFFFFCDB), Color(0xFFFFD988), Color(0xFFE59933), Color(0xFFFFE689)],
      stops: [0, .42, .76, 1],
    ).createShader(area));
    canvas.drawPath(forma, Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .026
      ..color = const Color(0xFFFFF2BB));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PlayOro old) => false;
}

/// Riflessi e fiocchi sono parte del vetro statico, dietro le scritte.
/// La neve in movimento è già disegnata dallo sfondo della Home.
class _VetroHome extends CustomPainter {
  final bool natale;
  final double luce;
  const _VetroHome({required this.natale, required this.luce});

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || luce <= 0) return;
    final r = size.shortestSide / 2;
    final disco = Rect.fromCircle(center: Offset.zero, radius: r);
    final fredda = natale ? const Color(0xFFA8DEFF) : const Color(0xFFB4B1FF);
    final pennello = Paint();
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    pennello.shader = RadialGradient(
      colors: [
        kInchiostro.withValues(alpha: .42 * luce),
        kInchiostro.withValues(alpha: .26 * luce),
        kInchiostro.withValues(alpha: 0),
        fredda.withValues(alpha: .24 * luce),
        kInchiostro.withValues(alpha: .62 * luce),
      ],
      stops: const [0, .43, .76, .955, 1],
    ).createShader(disco);
    canvas.drawOval(disco, pennello);
    canvas.rotate(-.56);
    final riflesso = Rect.fromCenter(center: Offset(0, -.735 * r), width: 1.16 * r, height: .36 * r);
    pennello.shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Colors.white.withValues(alpha: .46 * luce), fredda.withValues(alpha: 0)],
    ).createShader(riflesso);
    canvas.drawOval(riflesso, pennello);
    pennello
      ..shader = null
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = r * .011
      ..color = Colors.white.withValues(alpha: .78 * luce);
    canvas.drawArc(disco.deflate(.04 * r), -2.04, .59, false, pennello);
    canvas.drawArc(disco.deflate(.04 * r), -1.38, .08, false, pennello);
    canvas.drawArc(disco.deflate(.055 * r), .8, .91, false,
      pennello..color = fredda.withValues(alpha: .56 * luce));
    if (natale) {
      pennello.style = PaintingStyle.fill;
      for (var i = 0; i < 27; i++) {
        final punto = Offset.fromDirection(i * 2.4, r * (.68 + .23 * ((i * .414) % 1)));
        pennello.color = Colors.white.withValues(alpha: luce * (.33 + (i % 4) * .14));
        canvas.drawCircle(punto, r * (.004 + (i % 3) * .0035), pennello);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_VetroHome old) => old.natale != natale || old.luce != luce;
}

/// L'arco superiore sparisce dietro al globo, quello inferiore passa
/// sotto il sottotitolo. Le due luci scorrono sullo stesso ritmo dell'alone.
class _OrbitaHome extends CustomPainter {
  final double diametro, fase;
  const _OrbitaHome(this.diametro, this.fase);

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final rx = size.width * .49;
    final ry = diametro * .34;
    if (rx <= ry) return;
    final r = diametro / 2;
    final angolo = math.acos(math.sqrt(((r * r - ry * ry) / (rx * rx - ry * ry)).clamp(0, 1)));
    final arco = Rect.fromLTRB(-rx, -ry, rx, ry);
    canvas.save();
    canvas.translate(size.width / 2, size.height / 2);
    canvas.rotate(-.19);
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..shader = const LinearGradient(colors: [
        Color(0xFFF9E3A9), Color(0x55FFE5BE), Color(0x38C5D8FF), Color(0xFFF4D894),
      ], stops: [0, .25, .75, 1]).createShader(arco);
    canvas.drawArc(arco, -angolo, math.pi + 2 * angolo, false, p);
    p..shader = null..style = PaintingStyle.fill;
    for (final a in [-.42 + fase * .76, math.pi - .52 + fase * .76]) {
      final punto = Offset(rx * math.cos(a), ry * math.sin(a));
      canvas.drawCircle(punto, 4.5, p..color = const Color(0x50FFCF76));
      canvas.drawCircle(punto, 1.85, p..color = const Color(0xFFFFF7D6));
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_OrbitaHome old) => old.fase != fase || old.diametro != diametro;
}

/// Il numero è sempre il record. Le scie reagiscono alla temperatura del
/// record, l'impulso breve anche a una parola che non lo migliora.
enum _Energia {
  ghiaccio(0xFF76CBFF, 6, 1, .18),
  viola(0xFFBC9AFF, 9, 2, .28),
  ambra(0xFFFFC45E, 12, 3, .46),
  fiamma(0xFFFF873D, 18, 4, .64),
  brace(0xFFFF554B, 24, 3, .82),
  soluzione(0xFF66E9AE, 12, 2, 1);

  final int tinta, battiti, scie;
  final double intensita;
  const _Energia(this.tinta, this.battiti, this.scie, this.intensita);
  Color get colore => Color(tinta);

  static _Energia di(double p) => switch (p) {
    >= 100 => soluzione,
    >= 90 => brace,
    >= 75 => fiamma,
    >= 50 => ambra,
    >= 20 => viola,
    _ => ghiaccio,
  };
}

/// L'orbe dell'affinità della partita (meter del web), con anello colorato.
class OrbAffinita extends StatelessWidget {
  final double percentuale;
  final String? parola;
  final double dimensione;
  final EventoVfx? evento;
  final int sequenza;
  final bool nucleoAnimato;
  final int? ultimoTentativo;
  final double? affinitaTentativo;
  const OrbAffinita({super.key, required this.percentuale, this.parola, this.dimensione = 150,
    this.ultimoTentativo, this.affinitaTentativo,
    this.evento, this.sequenza = 0, this.nucleoAnimato = true});

  @override
  Widget build(BuildContext context) {
    final d = dimensione;
    final vinto = percentuale >= 100;
    final temperatura = temperaturaAffinita(percentuale).$1;
    final energia = _Energia.di(percentuale);
    final colore = parola == null ? coloreAffinita(0) : energia.colore;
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
                : parola == null
                  ? const [BoxShadow(color: Color(0x44000000), blurRadius: 18)]
                  : [BoxShadow(color: colore.withValues(alpha: .13 + .25 * energia.intensita),
                      blurRadius: 9 + 9 * energia.intensita)],
            ),
            child: Padding(
                padding: const EdgeInsets.all(8),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0x75F8D3A0)),
                    image: DecorationImage(image: AssetImage(Aspetto.orbe), fit: BoxFit.cover),
                  ),
                  child: Stack(fit: StackFit.expand, children: [
                    // Il numero, la corona e le scie restano sopra il vetro.
                    // Cambia solo con un tentativo accettato, mai mentre si scrive.
                    VetroOrbe(trama: Aspetto.orbe, impulso: ultimoTentativo ?? -1),
                    const DecoratedBox(decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(colors: [Color(0xBA130F2C), Color(0x941A1033)], stops: [.35, .9]),
                    )),
                  ]),
                ),
              ),
          ),
          Positioned.fill(child: IgnorePointer(child: _CoronaEnergia(
            energia: energia, movimento: movimento, diametro: d,
            tensione: ((percentuale - 90) / 10).clamp(0.0, 1.0),
            attiva: parola != null, tentativo: ultimoTentativo ?? parola,
          ))),
          SizedBox.square(dimension: d - 2,
            child: ValueListenableBuilder<QualitaVfx>(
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
                            fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()],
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
          ),
          if (movimento && nucleoAnimato)
            Positioned.fill(child: NucleoCosmico(colore: colore, potenza: percentuale / 100)),
          if (movimento && evento != null)
            Positioned.fill(child: ImpulsoCosmico(key: ValueKey(sequenza), evento: evento!,
              temperatura: colore, percentuale: percentuale)),
          if (movimento && !vinto && ultimoTentativo != null && affinitaTentativo != null &&
              (ultimoTentativo == 1 || affinitaTentativo! < percentuale))
            Positioned.fill(child: ImpulsoCosmico(
              key: ValueKey(('parola', ultimoTentativo)),
              evento: EventoVfx.vicino,
              temperatura: _Energia.di(affinitaTentativo!).colore,
              percentuale: affinitaTentativo!,
            )),
        ]),
      ),
    ));
  }
}

/// Solo la luce e le particelle si ridisegnano. L'orologio comune si ferma a riposo e
/// quando l'app è in secondo piano. Non si aggiungono ticker allo schermo.
class _CoronaEnergia extends StatefulWidget {
  final _Energia energia;
  final bool movimento;
  final double diametro, tensione;
  final bool attiva;
  final Object? tentativo;
  const _CoronaEnergia({required this.energia, required this.movimento, required this.diametro,
    required this.attiva, required this.tentativo, required this.tensione});

  @override
  State<_CoronaEnergia> createState() => _CoronaEnergiaState();
}

class _CoronaEnergiaState extends State<_CoronaEnergia> {
  final _tempo = CicloRitmo(36, fpsMassimi: 12);
  double? _impatto;

  @override
  void didUpdateWidget(_CoronaEnergia oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tentativo != oldWidget.tentativo) {
      _impatto = widget.attiva && widget.movimento && GraficaVfx.qualita.value != QualitaVfx.eco
          ? Ritmo.secondi : null;
    }
  }

  @override
  void dispose() {
    _tempo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RitmoVisibile(
    child: ValueListenableBuilder<QualitaVfx>(
      valueListenable: GraficaVfx.qualita,
      builder: (context, qualita, _) {
        final anima = widget.movimento && qualita != QualitaVfx.eco && TickerMode.of(context);
        return RepaintBoundary(child: CustomPaint(
          painter: _ScieEnergia(widget.energia, widget.diametro, anima ? _tempo : null,
            widget.attiva, _impatto, widget.tensione),
        ));
      },
    ),
  );
}

class _ScieEnergia extends CustomPainter {
  final _Energia energia;
  final double diametro;
  final Animation<double>? tempo;
  final bool attiva;
  final double? impatto;
  final double tensione;
  _ScieEnergia(this.energia, this.diametro, this.tempo, this.attiva, this.impatto, this.tensione) : super(repaint: tempo);

  // Il cielo della skin resta dietro la lente. Le nubi scorrono a due
  // velocità e l'onda di pressione deforma solo la luce, mai le cifre.
  void _interno(Canvas canvas, Offset centro, double r, double fase, double impulso, double onda) {
    final tinta = attiva ? energia.colore : const Color(0xFFA68AFF);
    final forza = attiva ? energia.intensita : .12;
    final luce = .30 + .18 * forza + .09 * impulso + .27 * onda.abs();
    final p = Paint();
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    final disco = Rect.fromCircle(center: Offset.zero, radius: r);
    canvas.clipPath(Path()..addOval(disco));
    canvas.save();
    canvas.scale(1 + .085 * onda, 1 - .085 * onda);
    canvas.rotate(-.43 + .09 * math.sin(fase * 2));
    for (var i = 0; i < 2; i++) {
      final a = fase * (i == 0 ? 2 : -3) + i * math.pi;
      final origine = Offset(.45 * r * math.cos(a), r * ((i == 0 ? -.66 : .66) + .11 * math.sin(a)));
      final colore = i == 0 ? tinta : Color.lerp(tinta, kViola, .48)!;
      final nube = Rect.fromCircle(center: origine, radius: r * .88);
      p.shader = RadialGradient(colors: [
        colore.withValues(alpha: luce), colore.withValues(alpha: .24), colore.withValues(alpha: 0),
      ], stops: const [0, .46, 1]).createShader(nube);
      canvas.drawOval(nube, p);
    }
    p.shader = null;
    // Proiezione di due gusci concentrici. La coordinata z determina
    // prospettiva, luminosità e dimensione delle particelle.
    final numero = tempo == null ? 10 : 14 + energia.index * 2;
    for (var i = 0; i < numero; i++) {
      final vicino = i.isEven;
      final lat = ((i * .61803398875 + .13) % 1) * 1.84 - .92;
      final a = i * 2.4 + fase * (vicino ? 2 : -1);
      final parallelo = math.sqrt(1 - lat * lat);
      final z = parallelo * math.sin(a);
      final scala = (vicino ? .94 : .81) / (1 - .18 * z);
      final punto = Offset(parallelo * math.cos(a), lat) * (r * scala);
      if (punto.distanceSquared < r * r * .36) continue;
      final prof = (1 + z) * .5;
      p.color = (vicino ? Colors.white : tinta).withValues(alpha: .18 + .70 * prof);
      canvas.drawCircle(punto, (vicino ? .7 : .45) + .55 * prof, p);
    }
    canvas.restore();
    // Pancia scura per il testo, bordo rifrangente e luce radente.
    p.shader = RadialGradient(colors: [
      const Color(0xD409091A), const Color(0xB009091A), const Color(0x2809091A),
      tinta.withValues(alpha: .24 + .16 * impulso), const Color(0x70070518),
    ], stops: const [0, .48, .74, .94, 1]).createShader(disco);
    canvas.drawOval(disco, p);
    // Un secondo bordo di vetro sul lato in ombra. Il centro resta opaco
    // e le due luci si muovono in direzioni opposte.
    canvas.rotate(.16 * math.sin(fase * 2));
    p..style = PaintingStyle.stroke..strokeWidth = r * .07
      ..shader = const SweepGradient(
        colors: [Color(0x00FFFFFF), Color(0x70DEFBFF), Color(0x00FFFFFF),
          Color(0x00FFFFFF), Color(0x52FFF0C1), Color(0x00FFFFFF)],
        stops: [0, .13, .27, .45, .55, 1],
      ).createShader(disco);
    canvas.drawOval(disco.deflate(r * .13), p);
    p.style = PaintingStyle.fill;
    canvas.rotate(-.53 + .06 * math.sin(fase * 3) + .11 * onda);
    final riflesso = Rect.fromCenter(center: Offset(0, -.74 * r), width: 1.06 * r, height: .36 * r);
    p.shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0x99FFFFFF), Color(0x00E8F8FF)]).createShader(riflesso);
    canvas.drawOval(riflesso, p);
    p..shader = null..style = PaintingStyle.stroke..strokeCap = StrokeCap.round;
    canvas.drawArc(disco.deflate(1.6), -1.96, .64, false,
      p..strokeWidth = 1.25..color = const Color(0xDDFFFFFF));
    canvas.drawArc(disco.deflate(2.4), .92, .86, false,
      p..strokeWidth = 1.6..color = tinta.withValues(alpha: .66 + .23 * impulso));
    canvas.restore();
  }

  // La fascia laterale (1/4 del diametro) è libera anche sugli orbi
  // da 82 punti. La polvere si raccoglie lungo l'arco fino all'anello.
  // Al 100% inverte il moto e apre i due raggi della stella.
  void _attrazione(Canvas canvas, Offset centro, double fase, double u, double battito) {
    final vittoria = energia == _Energia.soluzione;
    final calore = energia == _Energia.brace;
    if (!vittoria && !calore && (tempo == null || u >= 1)) return;
    final r = diametro / 2;
    final tinta = vittoria ? kOroChiaro : energia.colore;
    final p = Paint()..strokeCap = StrokeCap.round;
    final apertura = vittoria ? Curves.easeOutCubic.transform(u) : .65 + .25 * tensione;
    final intensita = vittoria ? .8 + .2 * battito : .44 + .34 * tensione + .2 * battito;
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    // Incrocia l'orbita e lascia libera la coppia orizzontale del primo colpo.
    if (vittoria) canvas.rotate(.22 * apertura);
    for (var lato = 0; lato < 2; lato++) {
      if (calore || vittoria) {
        final x = r * (1.07 + .24 * apertura);
        final y = r * (.05 + .12 * apertura) * intensita;
        final sigillo = Path()
          ..moveTo(r * .99, 0)
          ..quadraticBezierTo(x, -y * .08, x, -y)
          ..quadraticBezierTo(x, -y * .08, x + .15 * r, 0)
          ..quadraticBezierTo(x, y * .08, x, y)
          ..quadraticBezierTo(x, y * .08, r * .99, 0);
        canvas.drawCircle(Offset(x, 0), .13 * r,
            p..color = tinta.withValues(alpha: .18 * intensita));
        canvas.drawPath(sigillo, p..color = kOroChiaro.withValues(alpha: intensita));
      }
      if (tempo != null) {
        final n = vittoria ? 7 : calore ? 5 : 3;
        for (var i = 0; i < n; i++) {
          final t = vittoria ? u : calore
              ? (fase * 26 / (2 * math.pi) + i * .618) % 1 : u;
          if (t >= 1) continue;
          final luce = math.sin(math.pi * t);
          final corsa = vittoria ? apertura : 1 - t * t;
          final y = (i - (n - 1) * .5) * .15;
          final punto = Offset(r * (.98 + (.42 - .42 * y.abs()) * corsa),
              r * (y * (.6 + corsa) + .09 * luce));
          final coda = punto + Offset(vittoria ? -1 : 1, vittoria ? -y : y) * (r * .14 * luce);
          p..strokeWidth = 1.4..color = tinta.withValues(alpha: .7 * luce);
          canvas.drawLine(coda, punto, p);
          canvas.drawCircle(punto, 1.1, p..color = Colors.white.withValues(alpha: luce));
        }
      }
      canvas.rotate(math.pi);
    }
    canvas.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty || diametro <= 0) return;
    final centro = size.center(Offset.zero);
    final fase = (tempo?.value ?? 0) * 2 * math.pi;
    final base = .5 + .5 * math.sin(fase * energia.battiti);
    // Al 99% il secondo battito diventa quasi forte quanto il primo.
    final impulso = energia == _Energia.brace
        ? base * (1 - .6 * tensione) + .6 * tensione * (.5 + .5 * math.sin(fase * 48))
        : base;
    final forza = energia.intensita;
    final u = impatto == null || tempo == null ? 1.0 :
        ((Ritmo.secondi - impatto!) / .72).clamp(0.0, 1.0).toDouble();
    final onda = math.sin(2 * math.pi * u) * (1 - u);
    final raggio = diametro / 2 - 9;
    if (raggio > 0) {
      _interno(canvas, centro, raggio, fase, impulso, onda);
    }
    if (!attiva) return;
    _attrazione(canvas, centro, fase, u, impulso);
    // Ellisse appena allungata ai lati per non invadere il testo sotto.
    final rx = diametro * (.535 + forza * (.026 + .024 * impulso) + onda * .041);
    final ry = diametro * (.508 - onda * .014);
    final bordo = Rect.fromCenter(center: centro, width: rx * 2, height: ry * 2);
    final pennello = Paint()..strokeCap = StrokeCap.round;
    final colore = energia.colore;
    final lunghezza = .23 + forza * .46;
    final giro = fase * (2 + energia.index);
    for (var i = 0; i < energia.scie; i++) {
      final a = giro + i * 2 * math.pi / energia.scie;
      final punta = centro + Offset(rx * math.cos(a), ry * math.sin(a));
      pennello
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1 + forza * impulso
        ..color = colore.withValues(alpha: .32 + .46 * impulso);
      canvas.drawArc(bordo, a - lunghezza, lunghezza, false, pennello);
      pennello
        ..style = PaintingStyle.fill
        ..color = colore.withValues(alpha: .18 + .19 * impulso);
      canvas.drawCircle(punta, 3 + 2.5 * forza, pennello);
      pennello.color = energia == _Energia.soluzione ? kOroChiaro : Colors.white;
      canvas.drawCircle(punta, 1.1 + .85 * forza, pennello);
    }
  }

  @override
  bool shouldRepaint(covariant _ScieEnergia old) =>
      old.tempo != tempo || old.energia != energia || old.diametro != diametro ||
      old.attiva != attiva || old.impatto != impatto || old.tensione != tensione;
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
    final tacca = Paint();
    for (var i = 0; i < 12; i++) {
      final a = -math.pi / 2 + i * math.pi / 6;
      final punto = Offset(centro.dx + (s.width / 2 - 7) * math.cos(a), centro.dy + (s.width / 2 - 7) * math.sin(a));
      final acceso = i / 12 <= p;
      final raggio = i % 3 == 0 ? 2.2 : 1.25;
      // Una velatura locale evita dodici sfocature per fotogramma.
      canvas.drawCircle(punto, raggio * 2, tacca
        ..color = (acceso ? colore : const Color(0xFFB8C5F5)).withValues(alpha: .20));
      canvas.drawCircle(punto, raggio, tacca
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
