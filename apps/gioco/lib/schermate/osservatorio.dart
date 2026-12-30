import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/catalogo_3d.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../servizi/modi.dart';
import '../servizi/premi.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/collezione.dart';
import '../widget/figure_celesti.dart';
import '../widget/movimento.dart';
import '../widget/scultura_3d.dart';

bool get osservatorioAttivo =>
    AspettoRemoto.funzione('osservatorio_personale') &&
    AspettoRemoto.funzione('collezione_3d');

typedef Reperto = ({String nome, String percorso});

class SalaPersonale {
  final String? nick;
  final List<Reperto> oggetti;
  final List<String> temi;
  final int grado;
  SalaPersonale._(this.nick, this.oggetti, this.temi, this.grado);

  static Iterable<Reperto> _emblemi(int grado, int serie) sync* {
    yield (nome: Progressi.gradi[grado].$2, percorso: kImgEmblema(grado));
    if (emblemaSerie(serie) case final percorso?) {
      yield (
        nome: tr('{n} giorni', {'n': sogliaSerie.lastWhere((s) => s <= serie)}),
        percorso: percorso
      );
    }
  }

  /// Si espongono solo oggetti ottenuti, mai il catalogo intero.
  factory SalaPersonale.mia(Progressi p) {
    final grado = p.gradoIndice.clamp(0, Progressi.gradi.length - 1);
    final trofei = premiTrofei
        .where((x) => modelloPerImmagine(x.immagine) != null && x.vinto(p))
        .toList()
      ..sort((a, b) =>
          (p.premiStudio?[b.id] ?? 0).compareTo(p.premiStudio?[a.id] ?? 0));
    final oggetti = <Reperto>[
      for (final x in trofei) (nome: x.nome, percorso: x.immagine),
      for (final x in Trofeo.tutti)
        if (modelloPerImmagine(x.immagine) != null && x.vinto(p))
          (nome: x.nome, percorso: x.immagine),
      for (final s in SkinOrbe.tutte)
        if ((s.id == p.skin || p.posseduti.contains(s.id)) &&
            modelloPerImmagine(s.immagine) != null)
          (nome: s.nome, percorso: s.immagine),
      ..._emblemi(grado, p.recordSerie),
    ];
    final temi = Modi(p)
        .costellazioniComplete
        .where((t) => t.trim().isNotEmpty)
        .toSet()
        .toList();
    return SalaPersonale._(null, oggetti, temi, grado);
  }

  /// Una visita usa esclusivamente i dati già visibili nel profilo pubblico.
  /// Nessun accesso ai salvataggi, ai premi privati o all'inventario altrui.
  static SalaPersonale? visita(Map<String, dynamic> profilo) {
    if (profilo['amico'] != true ||
        profilo['io'] == true ||
        profilo['simulato'] == true) return null;
    final nick = profilo['nick'];
    if (nick is! String ||
        nick.trim().isEmpty ||
        profilo['gradoIndice'] is! num) return null;
    final grado = (profilo['gradoIndice'] as num)
        .toInt()
        .clamp(0, Progressi.gradi.length - 1);
    final ritratto = Ritratto.per(profilo['ritratto']?.toString() ?? '');
    final serie = profilo['serie'];
    return SalaPersonale._(
        nick,
        [
          if (modelloPerImmagine(ritratto.immagine) != null)
            (nome: ritratto.nome, percorso: ritratto.immagine),
          ..._emblemi(grado, serie is num ? serie.toInt() : 0)
        ],
        const [],
        grado);
  }
}

class AccessoOsservatorio extends StatelessWidget {
  final Progressi? progressi;
  final SalaPersonale? visita;
  const AccessoOsservatorio.mio(Progressi p, {super.key})
      : progressi = p,
        visita = null;
  const AccessoOsservatorio.amico(SalaPersonale sala, {super.key})
      : visita = sala,
        progressi = null;

  @override
  Widget build(BuildContext context) {
    if (!osservatorioAttivo) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: () {
        if (!osservatorioAttivo) return;
        final sala = visita ?? SalaPersonale.mia(progressi!);
        Navigator.push<void>(
            context,
            MaterialPageRoute(
                settings: const RouteSettings(name: '/osservatorio'),
                builder: (_) => Osservatorio(sala: sala)));
      },
      icon: const Icon(Icons.auto_awesome_outlined, size: 19, color: kOro),
      label: Text(tr('Osservatorio'),
          style: serif(17), textAlign: TextAlign.center),
    );
  }
}

class Osservatorio extends StatefulWidget {
  final SalaPersonale sala;
  const Osservatorio({super.key, required this.sala});
  @override
  State<Osservatorio> createState() => _OsservatorioState();
}

class _OsservatorioState extends State<Osservatorio> {
  int indice = 0, tema = 0;
  final _mensola = ScrollController();
  SalaPersonale get sala => widget.sala;
  @override
  void dispose() {
    _mensola.dispose();
    super.dispose();
  }

  void _cambia(int i) {
    setState(() => indice = i % sala.oggetti.length);
    if (!_mensola.hasClients) return;
    final pos = _mensola.position;
    final x = (indice * 74.0 + 37 - pos.viewportDimension / 2)
        .clamp(0.0, pos.maxScrollExtent);
    if (movimentoRidotto(context)) {
      _mensola.jumpTo(x);
    } else {
      _mensola.animateTo(x,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic);
    }
  }

  Widget _cielo(double h) {
    if (sala.temi.isEmpty || !atlanteAttivo) return const SizedBox.shrink();
    final titolo = sala.temi[tema];
    final figura = figureAstrali[titolo] ?? stellaPolare;
    return Semantics(
      button: sala.temi.length > 1,
      liveRegion: true,
      child: InkWell(
        onTap: sala.temi.length == 1
            ? null
            : () => setState(() => tema = (tema + 1) % sala.temi.length),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          SizedBox(
              width: h * 1.35,
              height: h,
              child: CustomPaint(
                  painter: IncisioneAstrale(TavolaAstrale(titolo, [], {}),
                      sigillo: true))),
          const SizedBox(width: 10),
          Flexible(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(tr(figura == stellaPolare ? titolo : figura.nome),
                    style: serif(18, color: figura.colore)),
                Text('${tr('Costellazioni')} · ${tema + 1}/${sala.temi.length}',
                    style: const TextStyle(color: kTesto, fontSize: 12)),
              ])),
          if (sala.temi.length > 1)
            const Icon(Icons.chevron_right_rounded, color: kOro),
        ]),
      ),
    );
  }

  Widget _esposizione(double lato, Reperto x) {
    final avatar = modelloPerImmagine(x.percorso)?.famiglia == 'Avatar';
    return SizedBox.square(
        dimension: lato,
        child: CustomPaint(
          painter: _Meridiano(sala.grado, sala.temi.length),
          child: ExcludeSemantics(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onHorizontalDragEnd: sala.oggetti.length < 2 ? null : (d) {
                final v = d.primaryVelocity ?? 0;
                if (v.abs() > 95) _cambia(indice + (v < 0 ? 1 : -1));
              },
              child: Padding(
                  padding: EdgeInsets.all(lato * .05),
                  child: Scultura3D(
                      percorso: x.percorso,
                      priorita: 10,
                      stile: avatar ? Stile3D.ritratto : Stile3D.teca,
                      alternativa: Padding(
                          padding: EdgeInsets.all(lato * .08),
                          child: Image.asset(x.percorso,
                              fit: BoxFit.contain,
                              excludeFromSemantics: true)))),
            ),
          ),
        ));
  }

  Widget _ripiano() => Container(
        height: 86,
        margin: const EdgeInsets.fromLTRB(14, 8, 14, 14),
        decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: kOro, width: 1.4)),
            gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x001E2451),
                  Color(0xBB292854),
                  Color(0xFF121124),
                  Color(0xFF78523F)
                ],
                stops: [
                  0,
                  .8,
                  .93,
                  1
                ])),
        child: ListView.builder(
          controller: _mensola,
          scrollDirection: Axis.horizontal,
          itemExtent: 74,
          itemCount: sala.oggetti.length,
          itemBuilder: (context, i) {
            final o = sala.oggetti[i];
            return Semantics(
                selected: i == indice,
                button: true,
                label: o.nome,
                child: InkWell(
                  onTap: () => _cambia(i),
                  child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Container(
                            width: 64,
                            height: 64,
                            padding: const EdgeInsets.all(4),
                            decoration: i == indice
                                ? const BoxDecoration(
                                    gradient: RadialGradient(colors: [
                                    Color(0x808B75D6),
                                    Color(0x00614EBC)
                                  ]))
                                : null,
                            child: Miniatura3D(
                                percorso: o.percorso,
                                lato: 56,
                                alternativa: Image.asset(o.percorso,
                                    cacheWidth: 144,
                                    excludeFromSemantics: true))),
                        Container(
                            width: i == indice ? 48 : 30,
                            height: 2,
                            color: i == indice ? kOroChiaro : kBordoOro),
                        const SizedBox(height: 10),
                      ]),
                ));
          },
        ),
      );

  @override
  Widget build(BuildContext context) {
    final x = sala.oggetti[indice];
    final molti = sala.oggetti.length > 1;
    return Scaffold(
        body: Stack(fit: StackFit.expand, children: [
      Image.asset('assets/grafica/arte/osservatorio.webp',
          fit: BoxFit.cover, cacheWidth: 1080),
      const DecoratedBox(
          decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
            Color(0xEB07071C),
            Color(0x660F102B),
            Color(0x560C0B22),
            Color(0xFB06071D)
          ],
                  stops: [
            0,
            .32,
            .56,
            .87
          ]))),
      SafeArea(child: LayoutBuilder(builder: (context, b) {
        final alto = b.maxHeight > 700;
        final lato = math.min(math.min(b.maxWidth * .9, 410.0),
            (b.maxHeight - (molti ? 340 : 235)).clamp(190.0, 410.0));
        return SingleChildScrollView(
            child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: b.maxHeight),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Stack(alignment: Alignment.center, children: [
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: IconButton(
                      tooltip: tr('Indietro'),
                      icon: const Icon(Icons.arrow_back, color: kOroChiaro),
                      onPressed: () => Navigator.maybePop(context)),
                  ),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 52),
                      child: Text(tr('Osservatorio'),
                          style: serif(23), textAlign: TextAlign.center)),
                ]),
                if (sala.nick != null)
                  Text('@${sala.nick}', style: serif(20, color: kAvorio))
                else
                  _cielo(alto ? 78 : 50),
                _esposizione(lato, x),
                Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Row(children: [
                      if (molti)
                        IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .previousPageTooltip,
                            icon: const Icon(Icons.chevron_left_rounded,
                                color: kOro),
                            onPressed: () => _cambia(indice - 1)),
                      Expanded(
                          child: Semantics(
                              liveRegion: true,
                              child: Column(children: [
                                Text(x.nome,
                                    textAlign: TextAlign.center,
                                    style: serif(24, color: kOroChiaro)
                                        .copyWith(shadows: const [
                                      Shadow(color: Colors.black, blurRadius: 6)
                                    ])),
                                const SizedBox(height: 5),
                                Text(
                                    '${Progressi.gradi[sala.grado].$2}  ·  ${indice + 1} / ${sala.oggetti.length}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 13, color: kTesto)),
                              ]))),
                      if (molti)
                        IconButton(
                            tooltip: MaterialLocalizations.of(context)
                                .nextPageTooltip,
                            icon: const Icon(Icons.chevron_right_rounded,
                                color: kOro),
                            onPressed: () => _cambia(indice + 1)),
                    ])),
                if (molti)
                  _ripiano()
                else if (sala.nick == null && sala.temi.isEmpty)
                  Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                          tr('Qui appariranno i tuoi trofei e le costellazioni completate.'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: kTesto))),
              ]),
        ));
      })),
    ]));
  }
}

class _Meridiano extends CustomPainter {
  final int grado, temi;
  _Meridiano(this.grado, this.temi);
  @override
  void paint(Canvas canvas, Size s) {
    final c = s.center(Offset.zero), r = s.width * .47;
    canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = const RadialGradient(colors: [
            Color(0xFF0A102A),
            Color(0xD6121034),
            Color(0x99272960),
            Color(0x251A1C46)
          ], stops: [
            0,
            .68,
            .9,
            1
          ]).createShader(Rect.fromCircle(center: c, radius: r)));
    final p = Paint()
      ..style = PaintingStyle.stroke
      ..color = kOro.withAlpha(150);
    canvas.drawCircle(c, r, p);
    canvas.drawArc(
        Rect.fromCircle(center: c, radius: r * .965), -2.6, 2.1, false, p);
    for (int i = 0; i < 60; i++) {
      final d = Offset.fromDirection(math.pi * i / 30);
      canvas.drawLine(c + d * r, c + d * (r + (i % 5 == 0 ? 6 : 2)), p);
    }
    p.style = PaintingStyle.fill;
    for (int i = 0; i < 11; i++) {
      p.color = i <= grado ? kOroChiaro : kBordoOro;
      canvas.drawCircle(
          c + Offset.fromDirection(-math.pi / 2 + (i - 5) * .24, r * .965),
          i <= grado ? 2.8 : 1.5,
          p);
    }
    p.color = kCiano;
    for (int i = 0; i < math.min(temi, figureAstrali.length); i++) {
      canvas.drawCircle(
          c +
              Offset.fromDirection(
                  math.pi / 2 +
                      (i - (math.min(temi, figureAstrali.length) - 1) / 2) *
                          .072,
                  r * .96),
          1.6,
          p);
    }
  }

  @override
  bool shouldRepaint(_Meridiano old) => old.grado != grado || old.temi != temi;
}
