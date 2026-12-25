import 'package:flutter/material.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'pista_duello.dart';

typedef PassoDuello = ({int ms, int io, int altro, bool sorpasso});

/// Si leggono solo record confermati. In particolare niente tentativi locali,
/// stime per il rivale o traiettorie ricostruite a partire dal solo esito.
List<PassoDuello> passiDuello(Map stato) {
  final dati = stato['replay'];
  final esito = stato['vincitore'];
  if (esito is! String ||
      esito.isEmpty ||
      stato['annullato'] == true ||
      dati is! List ||
      dati.length < 2 ||
      dati.length > 400) return const [];
  final passi = [(ms: 0, io: 0, altro: 0, sorpasso: false)];
  var guida = 0;
  for (final r in dati) {
    if (r case [int ms, int io, int altro]) {
      final prima = passi.last;
      if (ms < prima.ms ||
          ms > 3600000 ||
          io < prima.io ||
          altro < prima.altro ||
          io > 10000 ||
          altro > 10000 ||
          prima.io == 10000 ||
          prima.altro == 10000 ||
          (io == prima.io && altro == prima.altro) ||
          (io == 10000 && altro == 10000)) return const [];
      final ora = io.compareTo(altro);
      passi.add((
        ms: ms,
        io: io,
        altro: altro,
        sorpasso: ora != 0 && guida != 0 && ora != guida
      ));
      if (ora != 0) guida = ora;
    } else {
      return const [];
    }
  }
  return passi;
}

class ReplayDuello extends StatelessWidget {
  final Map stato;
  const ReplayDuello({super.key, required this.stato});

  @override
  Widget build(BuildContext context) {
    final passi = passiDuello(stato);
    if (passi.isEmpty) return const SizedBox.shrink();
    final animato = movimentoArena(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: OutlinedButton.icon(
        onPressed: () => showModalBottomSheet<void>(
          context: context,
          backgroundColor: kInchiostro,
          useSafeArea: true,
          isScrollControlled: true,
          sheetAnimationStyle: animato ? null : AnimationStyle.noAnimation,
          builder: (_) => _DueScie(passi: passi),
        ),
        icon: const Icon(Icons.replay_rounded, size: 19),
        label: Text(tr('Rivedi il duello'), textAlign: TextAlign.center),
      ),
    );
  }
}

class _DueScie extends StatefulWidget {
  final List<PassoDuello> passi;
  const _DueScie({required this.passi});
  @override
  State<_DueScie> createState() => _DueScieState();
}

class _DueScieState extends State<_DueScie>
    with SingleTickerProviderStateMixin {
  int get fine => widget.passi.length - 1;
  int indice = 0;
  bool? animato;
  late final AnimationController corsa = AnimationController(
    vsync: this,
    upperBound: fine.toDouble(),
    duration: Duration(milliseconds: (fine * 610).clamp(2400, 8000)),
  )..addListener(() {
      final nuovo = corsa.value.floor();
      if (nuovo != indice) setState(() => indice = nuovo);
    });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final consenti = movimentoArena(context);
    if (animato == consenti) return;
    if (!consenti) {
      corsa.value = fine.toDouble();
    } else if (animato == null) {
      corsa.forward();
    }
    animato = consenti;
  }

  @override
  void dispose() {
    corsa.dispose();
    super.dispose();
  }

  void _vai(int passo) => setState(() => corsa.value = passo.toDouble());

  @override
  Widget build(BuildContext context) {
    final p = widget.passi[indice];
    final concluso = indice == fine;
    final rimonta = p.io == 10000 && widget.passi.any((x) => x.io < x.altro);
    final titolo = rimonta
        ? tr('Vittoria in rimonta')
        : p.sorpasso
            ? (p.io > p.altro
                ? tr('Hai superato il rivale')
                : tr('Il rivale ti ha superato'))
            : p.io == p.altro
                ? tr('In parità')
                : p.io > p.altro
                    ? tr('Sei in vantaggio')
                    : tr('Rivale in vantaggio');
    Widget legenda(bool mio) => Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(mio ? Icons.circle : Icons.diamond_rounded,
                size: 13, color: mio ? kOroChiaro : kCiano),
            const SizedBox(width: 4),
            Flexible(
                child: Text(mio ? tr('TU') : tr('Rivale'),
                    style: const TextStyle(fontSize: 13))),
          ]),
          Text(formattaPct((mio ? p.io : p.altro) / 100),
              style: TextStyle(
                  color: mio ? kOroChiaro : kCiano,
                  fontWeight: FontWeight.w700)),
        ]);
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Row(children: [
            Expanded(
                child: Semantics(
                    header: true,
                    child: Text(tr('Le due scie'), style: serif(21)))),
            IconButton(
                tooltip: tr('Chiudi'),
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded)),
          ]),
          Text(tr('Ogni passo è un nuovo record di affinità.'),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kSmorto, fontSize: 13)),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: legenda(true)),
            Expanded(child: legenda(false))
          ]),
          const SizedBox(height: 8),
          RepaintBoundary(
              child: CustomPaint(
            size: const Size(double.infinity, 124),
            painter: _GraficoScie(widget.passi, corsa),
          )),
          const SizedBox(height: 8),
          Semantics(
              liveRegion: true,
              child: Text(titolo,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: kOroChiaro, fontWeight: FontWeight.w600))),
          Text(
              tr('Passo {i} di {n} · {tempo} s', {
                'i': indice,
                'n': fine,
                'tempo': Lingua.decimale(p.ms / 1000, 2),
              }),
              textAlign: TextAlign.center,
              style: const TextStyle(color: kSmorto, fontSize: 13)),
          Row(children: [
            IconButton(
                tooltip: tr('Indietro'),
                onPressed: indice > 0 ? () => _vai(indice - 1) : null,
                icon: const Icon(Icons.skip_previous_rounded)),
            if (animato == true)
              IconButton(
                tooltip: corsa.isAnimating ? tr('Pausa') : tr('Riproduci'),
                onPressed: () => setState(() {
                  if (corsa.isAnimating) {
                    corsa.stop();
                  } else {
                    corsa.forward(from: concluso ? 0 : null);
                  }
                }),
                icon: Icon(
                    corsa.isAnimating
                        ? Icons.pause_rounded
                        : concluso
                            ? Icons.replay_rounded
                            : Icons.play_arrow_rounded,
                    color: kOroChiaro),
              ),
            Expanded(
                child: Slider(
              activeColor: kOroChiaro,
              value: indice.toDouble(),
              max: fine.toDouble(),
              divisions: fine,
              semanticFormatterCallback: (v) => '${v.round()} / $fine',
              onChanged: (v) => _vai(v.round()),
            )),
            IconButton(
                tooltip: tr('Avanti'),
                onPressed: !concluso ? () => _vai(indice + 1) : null,
                icon: const Icon(Icons.skip_next_rounded)),
          ]),
        ]),
      ),
    );
  }
}

/// L'asse orizzontale è l'ordine dei record. Tratti a gradino, mai valori
/// intermedi inventati. Solo il livello di pittura segue tutti i frame.
class _GraficoScie extends CustomPainter {
  final List<PassoDuello> passi;
  final Animation<double> corsa;
  _GraficoScie(this.passi, this.corsa) : super(repaint: corsa);

  @override
  void paint(Canvas canvas, Size size) {
    final area = (Offset.zero & size).deflate(10);
    if (area.isEmpty) return;
    final indice = corsa.value.floor();
    final dx = area.width / (passi.length - 1);
    final x = area.left + dx * corsa.value;
    final pennello = Paint();
    for (var i = 0; i <= 4; i++) {
      final y = area.top + area.height * i / 4;
      canvas.drawLine(Offset(area.left, y), Offset(area.right, y),
          pennello..color = kSmorto.withAlpha(55));
    }
    for (final mio in [false, true]) {
      final colore = mio ? kOroChiaro : kCiano;
      final nodi = Path(), lampi = Path();
      final linea = Path()..moveTo(area.left, area.bottom);
      var y = area.bottom;
      for (var i = 1; i <= indice; i++) {
        final punto = passi[i];
        final v = mio ? punto.io : punto.altro;
        final nuovoY = area.bottom - v * area.height / 10000;
        if (nuovoY == y) continue;
        final nuovoX = area.left + dx * i;
        linea
          ..lineTo(nuovoX, y)
          ..lineTo(nuovoX, nuovoY);
        if (dx >= 8) {
          nodi.addOval(
              Rect.fromCircle(center: Offset(nuovoX, nuovoY), radius: 2.6));
          if (punto.sorpasso && dx >= 14) {
            lampi
              ..moveTo(nuovoX, nuovoY - 8)
              ..relativeLineTo(1.7, 6.3)
              ..relativeLineTo(4.3, 1.7)
              ..relativeLineTo(-4.3, 1.7)
              ..relativeLineTo(-1.7, 6.3)
              ..relativeLineTo(-1.7, -6.3)
              ..relativeLineTo(-4.3, -1.7)
              ..relativeLineTo(4.3, -1.7)
              ..close();
          }
        }
        y = nuovoY;
      }
      linea.lineTo(x, y);
      canvas.drawPath(
          Path.from(linea)
            ..lineTo(x, area.bottom)
            ..close(),
          Paint()
            ..shader = LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [colore.withAlpha(46), colore.withAlpha(0)])
                .createShader(area));
      canvas.drawPath(lampi, Paint()..color = colore);
      canvas.drawPath(nodi, Paint()..color = colore);
      canvas.drawPath(
          linea,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeJoin = StrokeJoin.round
            ..strokeWidth = mio ? 1.8 : 2.8
            ..color = colore);
      final punto = Offset(x, y);
      final alone = Rect.fromCircle(center: punto, radius: 11);
      canvas.drawOval(
          alone,
          Paint()
            ..shader = RadialGradient(colors: [colore, colore.withAlpha(0)])
                .createShader(alone));
      if (mio) {
        canvas.drawCircle(punto, 3.8, pennello..color = colore);
      } else {
        canvas.drawPath(
            Path()
              ..moveTo(x, y - 6)
              ..lineTo(x + 6, y)
              ..lineTo(x, y + 6)
              ..lineTo(x - 6, y)
              ..close(),
            pennello..color = colore);
      }
    }
  }

  @override
  bool shouldRepaint(_GraficoScie old) =>
      passi != old.passi || corsa != old.corsa;
}
