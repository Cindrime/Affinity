import '../servizi/aspetto_remoto.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';

import '../tema.dart';
import 'regia_esito.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/lingua.dart';

/// Cielo dei tentativi dietro all'orbe. I nuovi tentativi occupano le posizioni libere.
class RiquadroAffinita extends StatelessWidget {
  final double diametro;
  final List<Tentativo> tentativi;
  final Widget orbe;
  final int? impulso;
  final double? salto;
  final bool risolta;
  final Key? ancoraRecord;

  const RiquadroAffinita({super.key, required this.diametro, required this.tentativi, required this.orbe, this.impulso, this.salto, this.ancoraRecord, this.risolta = false});

  @override
  Widget build(BuildContext context) {
    // Ricostruibile anche a partita finita. Ogni parola prende il primo posto
    // libero o quello della più vecchia, preservando la migliore della partita.
    final posti = <Tentativo, int>{};
    Tentativo? migliore;
    for (final t in tentativi) {
      if (migliore == null || t.percentuale > migliore.percentuale) migliore = t;
      final posto = posti.length < 4
          ? posti.length
          : posti.remove(posti.keys.firstWhere((vecchio) => vecchio != migliore))!;
      posti[t] = posto;
    }
    final recenti = posti.keys.toList();
    final altezza = diametro * 1.05 + 8;
    return SizedBox(
      height: altezza,
      width: double.infinity,
      child: LayoutBuilder(builder: (context, box) {
            final larghezza = box.maxWidth;
            final fascia = (larghezza - diametro * 1.5) / 2;
            final centro = Offset(larghezza / 2, altezza / 2);
            // Al primo colpo la parola è già nel titolo e nella voce dell’orbe.
            // Due stelle simmetriche raccolgono l’impulso senza ripeterla.
            final perfetta = risolta && tentativi.length == 1;
            final punti = perfetta ? [
              Offset(fascia * .55, centro.dy),
              Offset(larghezza - fascia * .55, centro.dy),
            ] : [
              for (final t in recenti) _posizione(posti[t]!, t.percentuale, larghezza, fascia, altezza),
            ];
            final archivio = tentativi.where((t) => !posti.containsKey(t)).toList();
            final stelleArchivio = [
              for (final t in archivio)
                Offset(
                  t.ordine.isEven
                    ? fascia * (.2 + .65 * t.percentuale / 100)
                    : larghezza - fascia * (.2 + .65 * t.percentuale / 100),
                  altezza * (.1 + .75 * ((t.ordine * .61803398875) % 1)),
                ),
            ];
            final indiceRecord = recenti.indexWhere((t) => t.ordine == impulso);
            return Stack(alignment: Alignment.center, children: [
              if (fascia > 24 && archivio.isNotEmpty)
                Positioned.fill(
                  child: IgnorePointer(child: RepaintBoundary(
                    child: CustomPaint(painter: _ArchivioStellare(
                      stelleArchivio,
                      [for (final t in archivio) coloreAffinita(t.percentuale)],
                      risolta,
                    )),
                  )),
                ),
              if (fascia > 24 && recenti.isNotEmpty) ...[
                Positioned.fill(
                  child: RepaintBoundary(child: CustomPaint(painter: _StelleTentativi(
                    punti, perfetta ? const [kOroChiaro, kOroChiaro] : [for (final t in recenti) coloreAffinita(t.percentuale)], centro,
                    kViola, risolta, migliore: perfetta ? null : recenti.indexOf(migliore!),
                  ))),
                ),
                if (ancoraRecord != null && indiceRecord >= 0 && !risolta)
                  Positioned(left: punti[indiceRecord].dx - 1, top: punti[indiceRecord].dy - 1,
                    child: SizedBox.square(key: ancoraRecord, dimension: 2)),
                if (!perfetta) for (var i = 0; i < recenti.length; i++)
                  Positioned(
                    left: posti[recenti[i]]!.isEven ? 4 : larghezza - fascia + 4,
                    top: punti[i].dy + 5,
                    width: fascia - 8,
                    height: altezza * .34,
                    child: KeyedSubtree(
                      key: ValueKey(recenti[i].ordine),
                      child: Text(
                        recenti[i].parola,
                        textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: recenti[i] == migliore ? kOroChiaro : kTesto,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          shadows: const [Shadow(color: kInchiostro, blurRadius: 4)],
                        ),
                      ),
                    ),
                  ),
                if (indiceRecord >= 0)
                  Positioned.fill(child: _ImpulsoCostellazione(
                    key: ValueKey(impulso),
                    punti: risolta ? punti : [punti[indiceRecord]],
                    tinta: salto != null || risolta ? kOroChiaro : coloreAffinita(recenti[indiceRecord].percentuale),
                    salto: salto,
                    raggio: diametro * .48,
                    centro: centro,
                    risolta: risolta,
                  )),
              ],
              orbe,
            ]);
      }),
    );
  }

  Offset _posizione(int indice, double percentuale, double larghezza, double fascia, double altezza) {
    final vicinanza = (percentuale / 100).clamp(0, 1);
    final x = fascia * (.3 + .4 * vicinanza);
    return Offset(indice.isEven ? x : larghezza - x, altezza * (indice < 2 ? .14 : .55));
  }
}

class _ArchivioStellare extends CustomPainter {
  final List<Offset> punti;
  final List<Color> colori;
  final bool risolta;
  const _ArchivioStellare(this.punti, this.colori, this.risolta);

  @override
  void paint(Canvas canvas, Size size) {
    final pennello = Paint();
    for (var i = 0; i < punti.length; i++) {
      pennello.color = risolta ? kOroChiaro.withValues(alpha: .6) : colori[i].withValues(alpha: .28);
      canvas.drawCircle(punti[i], risolta ? 1.8 : 1.2, pennello);
    }
  }

  @override
  bool shouldRepaint(covariant _ArchivioStellare prima) =>
      risolta != prima.risolta || !listEquals(punti, prima.punti) || !listEquals(colori, prima.colori);
}

class _ImpulsoCostellazione extends StatelessWidget {
  final List<Offset> punti;
  final Offset centro;
  final bool risolta;
  final Color tinta;
  final double raggio;
  final double? salto;
  const _ImpulsoCostellazione({super.key, required this.punti, required this.centro,
    required this.risolta, required this.tinta, required this.raggio, this.salto});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: GraficaVfx.qualita,
    builder: (context, qualita, _) {
      if (qualita == QualitaVfx.eco || MediaQuery.disableAnimationsOf(context) ||
          MediaQuery.accessibleNavigationOf(context)) return const SizedBox.shrink();
      final durata = risolta ? 760 : salto != null ? 720 : 480;
      return IgnorePointer(child: RepaintBoundary(child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: durata),
        builder: (_, fase, __) => fase >= 1 ? const SizedBox.shrink() : CustomPaint(
          painter: _ScintilleCostellazione(punti, centro, fase * durata, risolta, tinta, raggio, salto)),
      )));
    },
  );
}

class _ScintilleCostellazione extends CustomPainter {
  final List<Offset> punti;
  final Offset centro;
  final double tempo, raggio;
  final bool risolta;
  final Color tinta;
  final double? salto;
  const _ScintilleCostellazione(this.punti, this.centro, this.tempo, this.risolta, this.tinta, this.raggio, this.salto);

  @override
  void paint(Canvas canvas, Size size) {
    // Con un record la prima scia raggiunge la stella in 240 ms.
    final inizio = salto != null && !risolta ? 240 : 0;
    if (tempo <= inizio) return;
    final fase = (tempo - inizio) / 480;
    final forza = risolta ? 1.0 : salto == null ? .14 : .35 + .65 * (salto! / 35).clamp(0.0, 1.0);
    final tratta = Curves.easeInOut.transform((fase * 2).clamp(0.0, 1.0));
    final luce = 1 - (fase * 2 - 1).clamp(0.0, 1.0);
    final penna = Paint()..strokeWidth = 1.2 + forza..strokeCap = StrokeCap.round;
    for (final punto in punti) {
      final vettore = punto - centro;
      if (vettore.distance <= raggio) continue;
      final bordo = centro + vettore * (raggio / vettore.distance);
      final testa = Offset.lerp(punto, bordo, tratta)!;
      final coda = Offset.lerp(punto, bordo, (tratta - .28 * luce).clamp(0.0, 1.0))!;
      canvas.drawLine(coda, testa, penna..color = tinta.withValues(alpha: luce * .78));
      canvas.drawCircle(testa, 4 + 3 * forza, penna..color = tinta.withValues(alpha: luce * .2));
      canvas.drawCircle(testa, 1.5 + 1.5 * forza, penna..color = kTesto.withValues(alpha: luce));
      if (risolta && fase > .5) {
        final uscita = ((tempo - 240) / 520).clamp(0.0, 1.0);
        final stella = Offset.lerp(bordo, punto, Curves.easeOutCubic.transform(uscita))!;
        canvas.drawCircle(stella, 3.2, penna..color = tinta.withValues(alpha: 1 - uscita));
      }
    }
    if (fase > .5 && luce > 0) {
      canvas.drawCircle(centro, raggio + (1 - luce) * (4 + 10 * forza), penna
        ..style = PaintingStyle.stroke..color = tinta.withValues(alpha: luce * (.32 + .5 * forza)));
    }
  }

  @override
  bool shouldRepaint(covariant _ScintilleCostellazione prima) =>
      tempo != prima.tempo || centro != prima.centro || risolta != prima.risolta ||
      tinta != prima.tinta || raggio != prima.raggio || salto != prima.salto || !listEquals(punti, prima.punti);
}

class _StelleTentativi extends CustomPainter {
  final List<Offset> punti;
  final List<Color> colori;
  final Offset destinazione;
  final Color coloreDestinazione;
  final bool rivelata;
  final int? migliore;

  const _StelleTentativi(this.punti, this.colori, this.destinazione, this.coloreDestinazione, this.rivelata, {this.migliore});

  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < punti.length; i++) {
      final colore = rivelata ? kOroChiaro : colori[i];
      canvas.drawLine(punti[i], destinazione, Paint()..color = colore.withValues(alpha: .6)..strokeWidth = 1.2);
      _stella(canvas, punti[i], colore, 3.2);
      if (rivelata && migliore == null) {
        final p = punti[i];
        final alone = Rect.fromCircle(center: p, radius: 18);
        canvas.drawOval(alone, Paint()..shader = const RadialGradient(
          colors: [Color(0xBBFFCD75), Color(0x00FFCD75)],
        ).createShader(alone));
        final stella = Path()
          ..moveTo(p.dx, p.dy - 13)
          ..quadraticBezierTo(p.dx + 1, p.dy - 1, p.dx + 9, p.dy)
          ..quadraticBezierTo(p.dx + 1, p.dy + 1, p.dx, p.dy + 13)
          ..quadraticBezierTo(p.dx - 1, p.dy + 1, p.dx - 9, p.dy)
          ..quadraticBezierTo(p.dx - 1, p.dy - 1, p.dx, p.dy - 13);
        canvas.drawPath(stella, Paint()..color = kOroChiaro);
        final verso = p.dx < destinazione.dx ? 1 : -1;
        for (final distanza in [15.0, 23.0]) {
          canvas.drawCircle(p.translate(verso * distanza, 0), distanza == 15 ? 2 : 1, Paint()..color = kOroChiaro);
        }
      } else if (i == migliore) {
        final p = punti[i];
        canvas.drawCircle(p, 12, Paint()..shader = RadialGradient(
          colors: [kOroChiaro.withValues(alpha: .8), kOro.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: p, radius: 12)));
        final raggi = Path()
          ..moveTo(p.dx - 8, p.dy)..lineTo(p.dx + 8, p.dy)
          ..moveTo(p.dx, p.dy - 8)..lineTo(p.dx, p.dy + 8);
        canvas.drawPath(raggi, Paint()..color = kOroChiaro..style = PaintingStyle.stroke);
        canvas.drawCircle(p, 6, Paint()..color = kOroChiaro..style = PaintingStyle.stroke..strokeWidth = 1.2);
      }
    }
    if (rivelata) {
      _stella(canvas, destinazione, coloreDestinazione, 4.5);
    } else {
      canvas.drawCircle(
        destinazione,
        4,
        Paint()..color = coloreDestinazione..style = PaintingStyle.stroke..strokeWidth = 1.4,
      );
    }
  }

  void _stella(Canvas canvas, Offset punto, Color colore, double raggio) {
    canvas.drawCircle(
      punto,
      raggio + 2,
      Paint()..color = colore.withValues(alpha: .6)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(punto, raggio, Paint()..color = colore);
  }

  @override
  bool shouldRepaint(covariant _StelleTentativi oldDelegate) =>
      !listEquals(punti, oldDelegate.punti) ||
      !listEquals(colori, oldDelegate.colori) ||
      destinazione != oldDelegate.destinazione ||
      coloreDestinazione != oldDelegate.coloreDestinazione ||
      rivelata != oldDelegate.rivelata || migliore != oldDelegate.migliore;
}

/// Le tappe restano allineate alle rispettive didascalie. L’altezza indica
/// la percentuale già assegnata dal gioco. Anche i tentativi fra due tappe
/// sono visibili, ciascuno al suo posto in ordine di invio.
class RottaTentativi extends CustomPainter {
  final List<Tentativo> tentativi, tappe;
  final double fase;
  RottaTentativi(this.tentativi,this.tappe,this.fase);

  static double quota(Tentativo t) => 16 + 28 * (1 - t.percentuale.clamp(0,100) / 100);

  @override
  void paint(Canvas canvas, Size size) {
    if(tappe.length<2 || size.isEmpty)return;
    final passo=size.width/tappe.length;
    final penna=Paint()..style=PaintingStyle.stroke..strokeCap=StrokeCap.round..strokeWidth=1.3;
    final punto=Paint();
    int indice=0;
    for(int i=1;i<tappe.length;i++){
      final a=tappe[i-1], b=tappe[i];
      final t=(fase*tappe.length-i).clamp(0.0,1.0);
      if(t<=0) break;
      final x=passo*(i-.5);
      final inizio=Offset(x,quota(a)), fine=Offset(x+passo,quota(b));
      final p=Path()..moveTo(inizio.dx,inizio.dy);
      while(indice<tentativi.length && tentativi[indice].ordine<b.ordine){
        final e=tentativi[indice++];
        if(e.ordine<=a.ordine)continue;
        final posizione=(e.ordine-a.ordine)/(b.ordine-a.ordine);
        if(posizione>t)continue;
        final y=Offset(x+passo*posizione,quota(e));
        p.lineTo(y.dx,y.dy);
        canvas.drawCircle(y,1.6,punto..color=kCiano.withValues(alpha:.85));
      }
      final f=Offset.lerp(inizio,fine,t)!;
      p.lineTo(f.dx,f.dy);
      penna.shader=const LinearGradient(colors:[kCiano,kOroChiaro]).createShader(
        Rect.fromLTWH(x,0,passo,60));
      canvas.drawPath(p,penna);
      if(t<1)canvas.drawCircle(f,2.4,punto..color=kOroChiaro);
    }
  }

  @override
  bool shouldRepaint(RottaTentativi old)=>fase!=old.fase ||
    !listEquals(tappe,old.tappe) || !listEquals(tentativi,old.tentativi);
}

/// I nodi seguono l'ordine delle parole realmente inviate dal giocatore.
class CostellazioneFinale extends StatelessWidget {
  final List<Tentativo> tentativi;
  final String? Function(String parola)? spiega;
  const CostellazioneFinale({super.key, required this.tentativi, this.spiega});

  @override
  Widget build(BuildContext context) {
    final tappe = tappeCostellazione(tentativi);
    if (tappe.isEmpty) return const SizedBox.shrink();
    final migliore = tentativi.where((t) => t.percentuale < 100).fold<Tentativo?>(null,
      (a, t) => a == null || t.percentuale > a.percentuale ? t : a);
    final frase = migliore == null ? null : spiega?.call(migliore.parola);
    if (frase != null && migliore != null && !tappe.any((x) => x.tentativo == migliore)) {
      tappe.add((titolo:tr('Pista migliore'), tentativo:migliore, salto:0));
      tappe.sort((a,b) => a.tentativo.ordine.compareTo(b.tentativo.ordine));
    }
    void apriLegame() => showDialog<void>(context: context, builder: (ctx) => AlertDialog(
      title: Text(tr('La pista di «{parola}»', {'parola': migliore!.parola})), content: Text(frase!),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('Chiudi')))]));
    final rotta = tappe.length > 1 && AspettoRemoto.funzione('atlante_illustrato');
    final nodi = [for(final t in tappe)t.tentativo];
    final svolta = tappe.where((t) => t.salto > 0).firstOrNull;
    final animato = !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context) && GraficaVfx.qualita.value != QualitaVfx.eco;
    return Column(children: [
      Text(tr('La tua costellazione'), style: serif(19, color: kOroChiaro)),
      const SizedBox(height: 8),
      FaseEsito(
        inizio: .42, fine: .78,
        anima: animato,
        durataLocale: Duration(milliseconds: 360 * tappe.length),
        builder: (_, fase, __) => CustomPaint(
          painter: rotta ? RottaTentativi(tentativi,nodi,fase) : null,
          child:Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var i = 0; i < tappe.length; i++) Expanded(child: Builder(builder: (_) {
            final t = tappe[i].tentativo;
            final luce = (fase * tappe.length - i).clamp(0.0, 1.0).toDouble();
            final soluzione = t.percentuale == 100;
            final decisiva = tappe[i].salto > 0 || soluzione;
            final colore = Color.lerp(kSmorto, decisiva || i == tappe.length - 1 ? kOroChiaro : kCiano, luce)!;
            final apribile = frase != null && migliore == t;
            return Semantics(button: apribile, label: '${tr(tappe[i].titolo)}, ${t.parola}, ${formattaPct(t.percentuale)}',
              excludeSemantics: true, onTap: apribile ? apriLegame : null,
              child: InkWell(onTap: apribile ? apriLegame : null, child: Column(children: [
                SizedBox(height: rotta ? 60 : 34, child: Row(children: [
                  Expanded(child: Divider(color: rotta || i == 0 ? Colors.transparent : colore, thickness: 1)),
                  Transform.translate(offset:Offset(0,rotta ? RottaTentativi.quota(t)-30 : 0),
                    child:SizedBox.square(dimension: 32, child: Center(
                    child: Transform.scale(
                      scale: soluzione ? .78 + .22 * Curves.easeOutCubic.transform(luce) : 1,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: soluzione ? Border.all(color: kOro.withValues(alpha: .85 * luce)) : null,
                          color: soluzione ? kOro.withValues(alpha: .18 * luce) : null,
                        ),
                        child: Icon(decisiva ? Icons.star_rounded : Icons.auto_awesome_rounded,
                          size: soluzione ? 28 : decisiva ? 26 : 22, color: colore,
                          shadows: decisiva ? [Shadow(color: kOro.withValues(alpha: .75 * luce), blurRadius: 9)] : null),
                      ),
                    ),
                  ))),
                  Expanded(child: Divider(color: rotta || i == tappe.length - 1 ? Colors.transparent : colore, thickness: 1)),
                ])),
                Text(tr(tappe[i].titolo), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kSmorto)),
                // una parola lunga si stringe invece di andare a capo a metà («lampad-a»)
                FittedBox(fit: BoxFit.scaleDown, child: Text(t.parola, maxLines: 1, style: TextStyle(color: colore, fontWeight: FontWeight.bold))),
                FittedBox(fit: BoxFit.scaleDown, child: Text(formattaPct(t.percentuale),
                  style: TextStyle(fontSize: 12, color: soluzione ? kOroChiaro : kTesto,
                    fontWeight: soluzione ? FontWeight.bold : FontWeight.normal))),
              ])));
          })),
        ])),
      ),
      if (frase != null)
        TextButton.icon(onPressed: apriLegame, icon: const Icon(Icons.star_rounded, color:kOroChiaro),
          label: Text(tr('Il legame di «{parola}»', {'parola': migliore!.parola}))),
      if (svolta != null)
        Padding(padding: const EdgeInsets.only(top: 8),
          child: Text(tr('La svolta è stata «{parola}» · +{replaceAll} punti', {'parola': svolta.tentativo.parola, 'replaceAll': Lingua.decimale(svolta.salto, 2)}),
            textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700))),
    ]);
  }
}
