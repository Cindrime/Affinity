import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../servizi/qualita_vfx.dart';
import '../../servizi/ritmo.dart';
import '../../tema.dart';
import '../vetro_orbe.dart';

/// Edizione Celestial (20/12/2026): la Home come sala dell'osservatorio.
/// La sfera con la Cittadella è dipinta nello sfondo; sopra stanno il nucleo
/// «Gioca», il nome della modalità, la scelta Classica/Classificata e «Oggi».
/// Le posizioni seguono il prototipo (percentuali dell'altezza della sala).
const kImgSalaCeleste = 'assets/grafica/celeste/home.webp';

/// La stessa sala dipinta in largo, per il PC e per il telefono girato.
const kImgSalaLarga = 'assets/grafica/celeste/home_larga.webp';

/// Sfondo della sala: quadro, veli e bagliore della sfera. Tutto a tutto schermo.
class FondaleSalaCeleste extends StatelessWidget {
  /// Trama dell'orbe scelto nel negozio: prende il posto della Cittadella dentro la sfera di vetro.
  final String? orbe;
  final int impulso;
  const FondaleSalaCeleste({super.key, this.orbe, this.impulso = 0});

  static const _allineamento = Alignment(0, -.24);
  /// Misure del quadro e della sfera dipinta (centro e raggio interno al bordo di vetro).
  static const _quadro = Size(852, 1847), _centro = Offset(422, 681), _raggio = 266.0;

  /// Dove cade la sfera dipinta quando il quadro riempie [spazio] con BoxFit.cover.
  static Rect sfera(Size spazio) {
    final scala = math.max(spazio.width / _quadro.width, spazio.height / _quadro.height);
    final avanzo = Offset(spazio.width - _quadro.width * scala, spazio.height - _quadro.height * scala);
    return Rect.fromCircle(center: _allineamento.alongOffset(avanzo) + _centro * scala, radius: _raggio * scala);
  }

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        const ColoredBox(color: Color(0xFF080C26)),
        Image.asset(kImgSalaCeleste,
            fit: BoxFit.cover,
            alignment: _allineamento,
            cacheWidth: (MediaQuery.sizeOf(context).width * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(320, 1100)),
        LayoutBuilder(builder: (_, spazio) => Stack(children: [
          Positioned.fromRect(rect: sfera(spazio.biggest), child: _SferaSala(orbe, impulso)),
        ])),
        // bagliore caldo dietro la sfera
        const IgnorePointer(
            child: FractionallySizedBox(
          heightFactor: .44,
          alignment: Alignment(0, -.5),
          child: DecoratedBox(
              decoration: BoxDecoration(
            backgroundBlendMode: BlendMode.screen,
            gradient: RadialGradient(colors: [Color(0x40FFF4D8), Color(0x30F4953B), Color(0x00F4953B)], stops: [0, .42, .68]),
          )),
        )),
        const IgnorePointer(
            child: DecoratedBox(
                decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [
            Color(0xCC04081F), Color(0x0004081F), Color(0x0004081F), Color(0x70040821),
            Color(0xBA05081A), Color(0x4608091C), Color(0xC706081D),
          ], stops: [.01, .16, .49, .55, .64, .70, .91]),
        ))),
        const IgnorePointer(
            child: DecoratedBox(
                decoration: BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xBD080D21), Color(0x00080D21), Color(0x00080D21), Color(0xBD080D21)], stops: [0, .11, .89, 1]),
        ))),
      ]);
}

/// La maschera appartiene alla sola trama 2D, mai alla vista nativa.
class _SferaSala extends StatelessWidget {
  const _SferaSala(this.trama, this.impulso);
  final String? trama;
  final int impulso;

  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
    if (trama case final immagine?) _OrbeNelVetro(immagine),
    VetroOrbe(trama: trama, impulso: impulso),
  ]);
}

/// L'orbe del negozio dentro la sfera di vetro dipinta.
class _OrbeNelVetro extends StatelessWidget {
  final String trama;
  const _OrbeNelVetro(this.trama);
  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, spazio) => IgnorePointer(child: ShaderMask(
        blendMode: BlendMode.dstIn,
        shaderCallback: (b) => const RadialGradient(colors: [Colors.white, Colors.white, Color(0x00FFFFFF)], stops: [0, .93, 1]).createShader(b),
        child: Stack(fit: StackFit.expand, children: [
          ClipOval(child: Image.asset(trama, fit: BoxFit.cover, excludeFromSemantics: true,
              cacheWidth: (spazio.maxWidth * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(200, 1024))),
          // il riflesso del vetro, come nella sfera dipinta
          const DecoratedBox(decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(
              center: Alignment(-.45, -.62), radius: 1.35, colors: [Color(0x45FFFFFF), Color(0x00FFFFFF), Color(0x66060A22)], stops: [0, .38, 1]))),
        ]),
      )));
}

/// La sala in largo: la sfera a sinistra, i comandi a destra sul blu notte delle finestre.
class FondaleSalaLarga extends StatelessWidget {
  final String? orbe;
  final int impulso;
  const FondaleSalaLarga({super.key, this.orbe, this.impulso = 0});

  /// Misure del quadro largo e della sfera dipinta.
  static const _quadro = Size(2300, 1100), _centro = Offset(760, 466), _raggio = 266.0;

  /// Dove va il quadro: riempie sempre [spazio] e porta la sfera a un terzo della larghezza.
  /// Sugli schermi molto larghi si avvicina un po', così la sfera non resta piccola.
  static Rect quadro(Size spazio) {
    final vicino = (spazio.width / spazio.height / 1.35).clamp(1.0, 1.22);
    final scala = math.max(spazio.width / _quadro.width, spazio.height / _quadro.height * vicino);
    final misura = _quadro * scala;
    return Offset(
          (spazio.width * .32 - _centro.dx * scala).clamp(spazio.width - misura.width, 0.0),
          (spazio.height * .49 - _centro.dy * scala).clamp(spazio.height - misura.height, 0.0),
        ) & misura;
  }

  static Rect sfera(Size spazio) {
    final q = quadro(spazio), scala = q.width / _quadro.width;
    return Rect.fromCircle(center: q.topLeft + _centro * scala, radius: _raggio * scala);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, spazio) {
        final q = quadro(spazio.biggest);
        return Stack(fit: StackFit.expand, children: [
          const ColoredBox(color: Color(0xFF080C26)),
          Stack(children: [
            Positioned.fromRect(rect: q, child: Image.asset(kImgSalaLarga, fit: BoxFit.fill, excludeFromSemantics: true,
                cacheWidth: (q.width * MediaQuery.devicePixelRatioOf(context)).ceil().clamp(800, 2300))),
            Positioned.fromRect(rect: sfera(spazio.biggest), child: _SferaSala(orbe, impulso)),
          ]),
          const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xD904081F), Color(0x1404081F), Color(0x0004081F), Color(0xB806081D)], stops: [0, .2, .68, 1])))),
          const IgnorePointer(child: DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
            colors: [Color(0x66080D21), Color(0x00080D21), Color(0x00080D21), Color(0xB8080D21), Color(0xC9080D21)], stops: [0, .12, .46, .66, 1])))),
        ]);
      });
}

/// Il nucleo «Gioca» al centro della sfera, con due comete che girano sull'orbita.
class NucleoCeleste extends StatefulWidget {
  final double orbita;
  final VoidCallback onTap;
  final String etichetta;
  final Widget? evoluzione;
  const NucleoCeleste({super.key, this.evoluzione, required this.orbita, required this.onTap, required this.etichetta});

  @override
  State<NucleoCeleste> createState() => _NucleoCelesteState();
}

class _NucleoCelesteState extends State<NucleoCeleste> {
  // Un solo ciclo comune alle due orbite, senza il salto dell'azzurra
  // ogni 48 secondi. Il ritmo condiviso va a riposo quando non si gioca.
  final _giro = CicloRitmo(29.0 * 48, fpsMassimi: 12);
  bool _premuto = false;

  @override
  void dispose() {
    _giro.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final o = widget.orbita;
    final nucleo = (o * .23).clamp(54.0, 92.0);
    final fermo = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context) || !TickerMode.valuesOf(context).enabled;
    return Semantics(
      button: true,
      label: widget.etichetta,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _premuto = true),
        onTapCancel: () => setState(() => _premuto = false),
        onTapUp: (_) => setState(() => _premuto = false),
        onTap: widget.onTap,
        child: SizedBox.square(
          dimension: o,
          child: AnimatedScale(
            scale: _premuto ? .97 : 1,
            duration: const Duration(milliseconds: 120),
            child: Stack(alignment: Alignment.center, children: [
              if (widget.evoluzione case final decorazione?)
                Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: decorazione))),
              if (!fermo)
                Positioned.fill(child: IgnorePointer(child: ValueListenableBuilder<QualitaVfx>(
                  valueListenable: GraficaVfx.qualita,
                  builder: (_, qualita, comete) =>
                      qualita == QualitaVfx.eco ? const SizedBox.shrink() : comete!,
                  child: RepaintBoundary(child: CustomPaint(painter: _Comete(_giro))),
                ))),
              Container(
                width: nucleo,
                height: nucleo,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: const Color(0xFFFFE4A4), width: 1.5),
                  gradient: const RadialGradient(
                      center: Alignment(-.36, -1), radius: 1.2, colors: [Color(0xACFFF5DE), Color(0xCB18183B), Color(0xDB0A0D26)], stops: [0, .41, 1]),
                  boxShadow: const [
                    BoxShadow(color: Color(0xFFFFF4BB), blurRadius: 33),
                    BoxShadow(color: Color(0x6BF9D179), spreadRadius: 5),
                  ],
                ),
                child: Padding(
                  padding: EdgeInsets.only(left: nucleo * .07),
                  child: Icon(Icons.play_arrow_rounded, size: nucleo * .52, color: const Color(0xFFFFF1B7)),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Comete extends CustomPainter {
  final Animation<double> giro;
  _Comete(this.giro) : super(repaint: giro);
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    void cometa(double raggio, double angolo, Color alone) {
      final p = c + Offset(math.sin(angolo), -math.cos(angolo)) * raggio;
      canvas.drawCircle(p, 6, Paint()
        ..color = alone
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
      canvas.drawCircle(p, 2.5, Paint()..color = Colors.white);
    }
    // stessa coppia del prototipo: una azzurra in 29 s, una dorata in 48 s al contrario
    final t = giro.value * 2 * math.pi;
    cometa(size.width / 2, t * 48, const Color(0xCC8CDAFF));
    cometa(size.width / 2 * 1.24, -t * 29 + .68, const Color(0xCCFFDA7C));
  }

  @override
  bool shouldRepaint(_Comete old) => old.giro != giro;
}

/// Piccola didascalia dorata con i filetti ai lati («DUELLO ONLINE»).
class DidascaliaCeleste extends StatelessWidget {
  final String testo;
  final double dimensione;
  const DidascaliaCeleste(this.testo, {super.key, this.dimensione = 11});

  @override
  Widget build(BuildContext context) {
    final titolo = testo.toUpperCase();
    final stile = TextStyle(
      fontFamily: 'AffinitySans',
      fontWeight: FontWeight.w800,
      fontSize: dimensione,
      letterSpacing: dimensione * .23,
      color: const Color(0xFFFFE5A8),
      shadows: const [
        Shadow(color: Color(0xFF10051A), blurRadius: 8),
        Shadow(color: Color(0xFF120E1C), blurRadius: 4, offset: Offset(0, 1)),
      ],
    );
    return LayoutBuilder(builder: (context, vincoli) {
      // Prima il testo, poi i fregi nello spazio rimasto.
      final larghezza = TextPainter.computeWidth(
        text: TextSpan(text: titolo, style: stile),
        textDirection: Directionality.of(context),
        textScaler: MediaQuery.textScalerOf(context),
      );
      final spazio = (vincoli.maxWidth - larghezza.ceil()) / 2;
      final testoVisibile = Text(titolo, textAlign: TextAlign.center, style: stile);
      if (spazio < 18) return Center(heightFactor: 1, child: testoVisibile);
      Widget filo(bool sinistra) => Container(
        width: math.min(47.0, spazio - 12),
        height: 1,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: sinistra ? const [Color(0x00FFCC85), Color(0xFFFFCC85)] : const [Color(0xFFFFCC85), Color(0x00FFCC85)],
          ),
        ),
      );
      return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        filo(true),
        const SizedBox(width: 12),
        Flexible(child: testoVisibile),
        const SizedBox(width: 12),
        filo(false),
      ]);
    });
  }
}

/// La scelta a pillola Classica / Classificata: la voce scelta è d'oro.
class SceltaCeleste extends StatelessWidget {
  final List<({String testo, bool bloccata, bool scelta, VoidCallback onTap})> voci;
  final double altezza;
  const SceltaCeleste({super.key, required this.voci, this.altezza = 40});

  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(maxWidth: 288),
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: const Color(0xED090E28),
          borderRadius: BorderRadius.circular(32),
          border: Border.all(color: const Color(0x9CE1BC7D)),
          boxShadow: const [BoxShadow(color: Color(0x9302061F), blurRadius: 16, offset: Offset(0, 5))],
        ),
        child: Row(children: [
          for (final v in voci)
            Expanded(
                child: Semantics(
              button: true,
              selected: v.scelta,
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: v.onTap,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  height: altezza,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    gradient: v.scelta ? const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFEBBF), Color(0xFFE4B979)]) : null,
                    boxShadow: v.scelta ? const [BoxShadow(color: Color(0x54020515), blurRadius: 7, offset: Offset(0, 1))] : null,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        if (v.bloccata) ...[
                          Icon(Icons.lock_outline_rounded, size: 13, color: v.scelta ? const Color(0xFF150F27) : kTesto),
                          const SizedBox(width: 4),
                        ],
                        Text(v.testo,
                            style: TextStyle(
                                fontFamily: 'AffinitySans',
                                fontWeight: FontWeight.w700,
                                fontSize: 15,
                                color: v.scelta ? const Color(0xFF150F27) : kTesto)),
                      ]),
                    ),
                  ),
                ),
              ),
            )),
        ]),
      );
}

/// Il riquadro «Oggi» in basso, con l'aurora come fondo.
class RigaOggiCeleste extends StatelessWidget {
  final String titolo, dettaglio;
  final VoidCallback onTap;
  final int avvisi;
  const RigaOggiCeleste({super.key, required this.titolo, required this.dettaglio, required this.onTap, this.avvisi = 0});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '$titolo. $dettaglio',
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0x59E1C287)),
              boxShadow: const [BoxShadow(color: Color(0x99050920), blurRadius: 22, offset: Offset(0, 7))],
            ),
            child: Stack(fit: StackFit.expand, children: [
              Image.asset('assets/grafica/sfondi/sfondo_aurora.jpg', fit: BoxFit.cover, alignment: const Alignment(0, -.4), cacheWidth: 900),
              const DecoratedBox(
                  decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xEF181537), Color(0xCA141832), Color(0xBD403150)], stops: [0, .67, 1]),
              )),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 13),
                child: Row(children: [
                  const SizedBox(width: 32, child: Icon(Icons.wb_twilight_rounded, color: Color(0xFFFFDFA0), size: 24)),
                  const SizedBox(width: 8),
                  Expanded(
                      child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .66),
                      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(titolo, maxLines: 1, style: serif(23, color: const Color(0xFFFFF3DB))),
                        const SizedBox(height: 1),
                        Text(dettaglio,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontFamily: 'AffinitySans', fontSize: 13.5, height: 1.13, color: Color(0xFFCFD9EF))),
                      ]),
                    ),
                  )),
                  if (avvisi > 0)
                    Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(color: const Color(0xFFD9364F), borderRadius: BorderRadius.circular(10)),
                      child: Text('$avvisi', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
                    ),
                  const Icon(Icons.chevron_right_rounded, color: Color(0xFFFFDFA0)),
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Pillola piccola in alto (Storie, grado).
class PillolaCeleste extends StatelessWidget {
  final IconData icona;
  final String testo;
  final VoidCallback onTap;
  final bool serifa;
  final Color coloreIcona;
  const PillolaCeleste({super.key, required this.icona, required this.testo, required this.onTap, this.serifa = false, this.coloreIcona = const Color(0xFFFFDFA0)});

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: testo,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 44, minWidth: 44),
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xCE0D1026),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0x59E1C287)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icona, size: serifa ? 18 : 15, color: coloreIcona, shadows: serifa ? null : const [Shadow(color: Color(0xFF39E3F7), blurRadius: 4)]),
              const SizedBox(width: 6),
              Flexible(child: Text(testo,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: serifa
                      ? serif(20, color: const Color(0xFFFFEBC5))
                      : const TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w700, fontSize: 13, color: Color(0xFFFFEBC5)))),
            ]),
          ),
        ),
      );
}
