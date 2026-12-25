import '../widget/prologo_solo.dart';
import '../servizi/aspetto_remoto.dart';
import '../widget/figure_celesti.dart';
import '../widget/stato_vuoto.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/ricordo_stella.dart';
import '../tema.dart';
import '../servizi/lingua.dart';
import '../servizi/categorie_nomi.dart';

class _Stella {
  final Enigma? enigma;
  final RicordoStella? ricordo;
  const _Stella(this.enigma, this.ricordo);

  String get parola => enigma?.parola ?? ricordo?.parola ?? tr('Scoperta archiviata');
}

/// Usa esclusivamente progressi reali già salvati. Non rivela enigmi non risolti,
/// non crea premi economici e non modifica il catalogo o la mappa mondiale.
class CostellazionePersonale extends StatelessWidget {
  final Gioco gioco;
  const CostellazionePersonale({super.key, required this.gioco});
  @override
  Widget build(BuildContext context) {
    final pr = gioco.progressi;
    final tavole = atlanteAttivo ? tavoleAttive(gioco) : <String,List<Enigma>>{};
    final incontri = atlanteAttivo ? incontriVinti(gioco, tavole) : <(String,String)>[];
    final gruppi = <String, List<_Stella>>{};
    final visti = <String>{};
    for (final e in gioco.catalogo.tutti) {
      if (!pr.risolti.contains(e.id) || !visti.add(e.id)) continue;
      (gruppi[gioco.temaDi(e) ?? gioco.temi[e.parolaItaliana] ?? tr('Altre scoperte')] ??= []).add(_Stella(e, pr.stelle[e.id]));
    }
    // ID storici non più in catalogo: si conserva il conteggio senza inventare parole.
    for (final id in pr.risolti.difference(visti)) {
      (gruppi[tr('Archivio')] ??= []).add(_Stella(null, pr.stelle[id]));
    }
    final temi = gruppi.keys.toList()..sort();
    for (final parole in gruppi.values) { parole.sort((a, b) => a.parola.compareTo(b.parola)); }
    final universo = _Universo(temi, gruppi, {
      for (final t in temi)
        if (tavole.containsKey(t) && tavole[t]!.length <= 240)
          t:TavolaAstrale(t,tavole[t]!,pr.risolti),
    });
    return Scaffold(body: Cosmo(scena: 'osservatorio', intensitaNebulosa: .56, accento: kCiano, child: SafeArea(child: Column(children: [
      TestataScena(arte: 'osservatorio', child: Row(children: [IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOro)), Expanded(child: Text(tr('La mia costellazione'), style: serif(21))),
        if(gioco.soloRisolti>0 && AspettoRemoto.funzione('prologo_solo'))
          IconButton(tooltip:tr('La prima costellazione'),icon:const Icon(Icons.auto_stories_outlined,color:kOroChiaro),
            onPressed:()=>riapriPrologo(context,gioco)),
      ])),
      Text('${trN(pr.risolti.length, '{n} stella', '{n} stelle')} · ${trN(temi.length, '{n} costellazione', '{n} costellazioni')}', style: const TextStyle(color: kSmorto)),
      const SizedBox(height: 8),
      Expanded(child: temi.isEmpty ? Center(child: SingleChildScrollView(child: StatoVuoto.informativo(arte: 'osservatorio', frase: tr('Risolvi il primo enigma per accendere una stella.')))) : InteractiveViewer(
        minScale: 1, maxScale: 5, boundaryMargin: const EdgeInsets.all(40),
        child: LayoutBuilder(builder: (context, box) {
          final size = Size(box.maxWidth, box.maxHeight);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (gesto) {
              var distanza = 22.0;
              _Stella? scelto;
              for (var i = 0; i < temi.length; i++) {
                final parole = gruppi[temi[i]]!;
                final punti = universo.posizioni(size,i);
                for (var j = 0; j < punti.length; j++) {
                  final d = (punti[j] - gesto.localPosition).distance;
                  if (d <= distanza) { distanza = d; scelto = parole[j]; }
                }
              }
              if (scelto != null) _dettaglio(context, scelto);
            },
            child: RepaintBoundary(child: CustomPaint(size: size, painter: universo)),
          );
        }),
      )),
      if (temi.isNotEmpty) Padding(padding: EdgeInsets.all(8), child: Text(tr('Pizzica per ingrandire · tocca una stella o esplora un tema'), style: TextStyle(color: kSmorto, fontSize: 12))),
      if (incontri.isNotEmpty && MediaQuery.sizeOf(context).height > 470) SizedBox(height:76,child:ListView(
        scrollDirection:Axis.horizontal, children:[for(final coppia in incontri)
          Container(width: 256,margin:const EdgeInsets.fromLTRB(12,2,2,4),
            decoration:BoxDecoration(border:Border.all(color:kBordoOro),borderRadius:BorderRadius.circular(14),
              color:const Color(0xDB0C1024)),
            child:InkWell(onTap:()=>esploraIncontro(context,coppia),child:Row(children:[
              SizedBox(width:106,child:IncontroCeleste(coppia)),
              Expanded(child:Text(tr(titoliIncontro[coppia.$1]!),maxLines:2,
                overflow:TextOverflow.ellipsis,style:serif(15,color:kOroChiaro))),
              const Icon(Icons.chevron_right, size:19,color:kOroChiaro),
            ])))])),
      if (temi.isNotEmpty) SizedBox(height: 146, child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 14), itemCount: temi.length, itemBuilder: (context, i) {
          final nome = temi[i]; final parole = gruppi[nome]!;
          return Material(type: MaterialType.transparency, child: ListTile(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: _colore(i).withValues(alpha: .32))),
            tileColor: const Color(0xE011142E),
            leading: IconaAffinity(Icons.auto_awesome, colore: _colore(i), lato: 30), title: Text(nomeCategoria(nome), maxLines: 2, overflow: TextOverflow.ellipsis),
            subtitle: Text(trN(parole.length, '{n} stella', '{n} stelle')), trailing: const Icon(Icons.chevron_right),
            onTap: () => showModalBottomSheet<void>(context: context, isScrollControlled: true, useSafeArea: true,
              sheetAnimationStyle: MediaQuery.disableAnimationsOf(context) ? AnimationStyle.noAnimation : null,
              builder: (context) => SafeArea(child: Column(children: [
              Row(children: [
                Expanded(child: Padding(padding: const EdgeInsets.all(16),
                    child: Text(nomeCategoria(nome), style: serif(20)))),
                IconButton(tooltip: tr('Chiudi'), icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context)),
              ]),
              if(tavole[nome] case final lista? when MediaQuery.sizeOf(context).height>430)
                InkWell(onTap:()=>esploraFigura(context,gioco,nome,lista),
                  child:SizedBox(height:148,width:double.infinity,child:QuadroAstrale(
                    pagineAstrali(nome,lista,pr.risolti).first,scena:true))),
              Expanded(child: ListView.builder(itemCount: parole.length, itemBuilder: (context, j) {
                final stella = parole[j];
                return ListTile(
                  leading: MedaglioneCeleste(icona: Icons.star, colore: _colore(i)),
                  title: Text(stella.parola),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => _dettaglio(context, stella),
                );
              })),
            ])))));
        },
      )),
    ]))));
  }
  void _dettaglio(BuildContext context, _Stella stella) {
    final definizione = stella.enigma?.definizione ?? '';
    final r = stella.ricordo;
    final lingua = Lingua.nomi[r?.lingua];
    final data = DateTime.tryParse(r?.quando ?? '');
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(stella.parola, style: serif(24)),
        scrollable: true,
        content: Column(
          mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (definizione.isNotEmpty) ...[
            Text(definizione),
            const SizedBox(height: 12),
          ],
          if (r != null) ...[
            Text(r.prima ? tr('Prima vittoria') : tr('Vittoria nello storico'),
                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
            if (r.parola != stella.parola || lingua != null)
              Text([if (r.parola != stella.parola) Lingua.cita(r.parola), if (lingua != null) lingua].join(' · ')),
            if (data != null)
              Text(tr('Trovata il {first}', {'first': MaterialLocalizations.of(context).formatShortDate(data)})),
            if (r.tentativi != null && r.indizi != null)
              Text(tr('{t} tentativi · {i} indizi', {'t': r.tentativi, 'i': r.indizi})),
            if (r.secondi != null) Text(tr('Durata: {s} s', {'s': r.secondi})),
          ] else
            Text(tr('La parola è nella tua costellazione. Il dettaglio della partita non è più nello storico.'),
              style: const TextStyle(color: kSmorto)),
        ]),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Chiudi')))],
      ),
    );
  }
}
Color _colore(int i) => const [kCiano, kViola, kOro, Color(0xFFEB89D2), Color(0xFF76E8AA), Color(0xFFFF986B)][i % 6];
class _Universo extends CustomPainter {
  final List<String> temi;
  final Map<String, List<_Stella>> gruppi;
  final Map<String,TavolaAstrale> tavole;
  _Universo(this.temi, this.gruppi, this.tavole);
  static Offset _centro(Size size, int i, int temi) =>
      temi == 1 ? size.center(Offset.zero) : size.center(Offset.zero) +
      Offset.fromDirection(i * 2.399963, .37 * math.sqrt((i + .5) / temi))
        .scale(size.width, size.height);

  static double _raggio(Size size, int temi) =>
      (size.shortestSide * (temi == 1 ? .31 : .17) / math.sqrt(temi)).clamp(6.0, 110.0).toDouble();

  List<Offset> posizioni(Size size, int i) {
    final nome = temi[i];
    final parole = gruppi[nome]!;
    final count = parole.length;
    final n = temi.length;
    final centro = _centro(size,i,n);
    final raggio = _raggio(size,n);
    if(tavole[nome] case final tavola?) {
      final indice = <String,Offset>{
        for(final (j, e) in tavola.enigmi.indexed) e.id:tavola.punti[j],
      };
      return [
        for(final (j, stella) in parole.take(240).indexed)
          if (indice[stella.enigma?.id] case final punto?)
            centro + (punto - const Offset(50,35)) * (raggio * .026)
          else centro + Offset.fromDirection(j*2.399963, raggio),
      ];
    }
    return _spirale(size,i,n,count);
  }

  static List<Offset> _spirale(Size size, int i, int temi, int count) {
    final c = _centro(size, i, temi);
    final r = _raggio(size, temi);
    final visibili = math.min(count, 240);
    return [
      for (var j = 0; j < visibili; j++)
        c + Offset.fromDirection(j * 2.399963, r * math.sqrt((j + .5) / visibili)),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final p = Paint();
    for (var i = 0; i < temi.length; i++) {
      final col = _colore(i);
      final c = _centro(size, i, temi.length);
      final count = gruppi[temi[i]]!.length;
      final r = _raggio(size, temi.length);
      if (count >= 1) {
        p.color = Colors.white;
        p.shader = RadialGradient(colors: [col.withValues(alpha: count >= 20 ? .28 : .13), col.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r * 2));
        canvas.drawCircle(c, r * 2, p); p.shader = null;
      }
      // Gli aloni si leggono anche quando la prima scoperta è ancora sola.
      if (temi.length <= 16) {
        final orbita = Rect.fromCenter(center: c, width: r * 2.85, height: r * 2.15);
        canvas.save();
        canvas.translate(c.dx, c.dy);
        canvas.rotate(-.27 + (i % 5) * .11);
        canvas.translate(-c.dx, -c.dy);
        canvas.drawArc(orbita, i.toDouble(), math.pi * 1.76, false,
          Paint()..style = PaintingStyle.stroke..strokeWidth = .7..color = col.withValues(alpha: .38));
        canvas.restore();
      }
      Offset? last;
      // Su cataloghi molto grandi si aggregano le stelle solo nella vista; il dettaglio resta completo.
      final punti = posizioni(size,i);
      if(tavole[temi[i]] case final figura?){
        canvas.save();
        canvas.translate(c.dx - r * 1.3, c.dy - r * .91);
        IncisioneAstrale(figura).paint(canvas,Size(r * 2.6, r * 1.82));
        canvas.restore();
        continue;
      }
      for (var j = 0; j < punti.length; j++) {
        final pos = punti[j];
        if (!atlanteAttivo && last != null && j < 18) { p..color = col.withValues(alpha: .38)..strokeWidth = .75; canvas.drawLine(last, pos, p); }
        if (j % 8 == 0) {
          p.color = col.withValues(alpha: .18);
          if (j == 0) {
            final lunghezza = count == 1 ? 10.0 : 6.0;
            final raggi = Path()
              ..moveTo(pos.dx, pos.dy - lunghezza)
              ..lineTo(pos.dx + 1.3, pos.dy - 1.3)
              ..lineTo(pos.dx + lunghezza * .72, pos.dy)
              ..lineTo(pos.dx + 1.3, pos.dy + 1.3)
              ..lineTo(pos.dx, pos.dy + lunghezza)
              ..lineTo(pos.dx - 1.3, pos.dy + 1.3)
              ..lineTo(pos.dx - lunghezza * .72, pos.dy)
              ..lineTo(pos.dx - 1.3, pos.dy - 1.3)
              ..close();
            canvas.drawCircle(pos, lunghezza, p);
            canvas.drawPath(raggi, Paint()..color = col);
          }
          canvas.drawCircle(pos, 4, p);
          p.color = Color.lerp(col, Colors.white, .65)!;
          canvas.drawCircle(pos, 1.9, p);
        } else {
          p.color = col.withValues(alpha: .95);
          canvas.drawCircle(pos, 1.1, p);
        }
        last = pos;
      }
      if (count >= 10) { p.color = col; canvas.drawCircle(c, 3.5, p); }
    }
  }
  @override
  bool shouldRepaint(covariant _Universo o) => o.gruppi != gruppi;
}
