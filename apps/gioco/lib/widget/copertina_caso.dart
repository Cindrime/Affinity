import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../servizi/copertine_casi.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// La copertina di un caso: mostra [riserva] finché l'immagine non arriva (o se non c'è).
class ImmagineCaso extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final String tipo;
  final Widget riserva;
  final BoxFit fit;
  final Alignment alignment;
  const ImmagineCaso({super.key, required this.gioco, required this.id, required this.riserva,
      this.tipo = 'copertina', this.fit = BoxFit.cover, this.alignment = Alignment.center});
  @override
  State<ImmagineCaso> createState() => _ImmagineCasoState();
}

class _ImmagineCasoState extends State<ImmagineCaso> {
  Uint8List? _b;
  @override
  void initState() {
    super.initState();
    _scarica();
  }

  @override
  void didUpdateWidget(ImmagineCaso vecchio) {
    super.didUpdateWidget(vecchio);
    if (vecchio.id != widget.id || vecchio.tipo != widget.tipo) _scarica();
  }

  void _scarica() {
    final id = widget.id, tipo = widget.tipo;
    _b = CopertineCasi.subito(id, tipo);
    if (_b != null) return;
    CopertineCasi.carica(widget.gioco, id, tipo).then((b) {
      if (b != null && mounted && widget.id == id && widget.tipo == tipo) setState(() => _b = b);
    });
  }

  @override
  Widget build(BuildContext context) => AnimatedSwitcher(
      duration: const Duration(milliseconds: 350),
      child: _b == null
          ? KeyedSubtree(key: const ValueKey('riserva'), child: widget.riserva)
          : Image.memory(_b!, key: ValueKey('${widget.id}:${widget.tipo}'), fit: widget.fit, alignment: widget.alignment,
              width: double.infinity, height: double.infinity, gaplessPlayback: true));
}

/// Riquadro di un caso Detective con la sua copertina fatta da Mira (regola delle copertine,
/// eco/copertine_casi.js): copertina verticale 3:4 a sinistra, a destra stato, titolo e azione.
class RiquadroCaso extends StatelessWidget {
  final Gioco gioco;
  final String? id;
  final String etichetta, titolo, azione;
  final VoidCallback onTap;
  final bool inEvidenza;
  const RiquadroCaso({super.key, required this.gioco, required this.id, required this.etichetta,
      required this.titolo, required this.azione, required this.onTap, this.inEvidenza = true});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      label: '$etichetta. $titolo. $azione',
      child: ExcludeSemantics(
          child: Material(
              color: const Color(0xFF1E1730),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(18),
                  side: BorderSide(color: inEvidenza ? kBordoOro : const Color(0xFF4A3D63))),
              child: InkWell(
                  onTap: onTap,
                  child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Container(
                            width: 108,
                            height: 144,
                            decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: kBordoOro),
                                boxShadow: const [BoxShadow(color: Color(0x88000000), blurRadius: 10, offset: Offset(0, 4))]),
                            child: ClipRRect(
                                borderRadius: BorderRadius.circular(9),
                                child: ImmagineCaso(
                                    gioco: gioco,
                                    id: id,
                                    riserva: Image.asset(kImgArte('carte'), fit: BoxFit.cover,
                                        width: double.infinity, height: double.infinity)))),
                        const SizedBox(width: 14),
                        Expanded(
                            child: SizedBox(
                                height: 144,
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(etichetta.toUpperCase(),
                                      style: const TextStyle(color: Color(0xFFFFCB98), fontSize: 11.5, fontWeight: FontWeight.w800, letterSpacing: 1.1)),
                                  const SizedBox(height: 4),
                                  Expanded(
                                      child: Text(titolo.isEmpty ? tr('Un nuovo giallo') : titolo,
                                          style: serif(21), maxLines: 3, overflow: TextOverflow.ellipsis)),
                                  Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                      decoration: BoxDecoration(
                                          gradient: inEvidenza
                                              ? const LinearGradient(colors: [Color(0xFFF7D9A0), Color(0xFFE3A960)])
                                              : null,
                                          color: inEvidenza ? null : const Color(0xFF2C2446),
                                          borderRadius: BorderRadius.circular(12)),
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(azione,
                                            style: TextStyle(
                                                color: inEvidenza ? const Color(0xFF2A1B10) : kOroChiaro,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5)))),
                                        const SizedBox(width: 4),
                                        Icon(Icons.chevron_right_rounded, size: 18,
                                            color: inEvidenza ? const Color(0xFF2A1B10) : kOroChiaro),
                                      ])),
                                ]))),
                      ]))))));
}


/// Copertina provvisoria di un libro (caso senza immagine di Mira, o scritto al momento):
/// rilegatura scura con cornice d'oro, una lente e il titolo inciso.
class CopertinaLibro extends StatelessWidget {
  final String titolo;
  const CopertinaLibro({super.key, required this.titolo});
  @override
  Widget build(BuildContext context) => Container(
      decoration: const BoxDecoration(
          gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF3A2459), Color(0xFF1C1433), Color(0xFF120D22)])),
      child: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(border: Border.all(color: kOro.withValues(alpha: .55)), borderRadius: BorderRadius.circular(3)),
          padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(Icons.search_rounded, color: kOro.withValues(alpha: .8), size: 30),
            const SizedBox(height: 10),
            Flexible(child: LayoutBuilder(builder: (context, vincoli) => FittedBox(
              fit: BoxFit.scaleDown,
              child: SizedBox(width: vincoli.maxWidth, child: Text(
                titolo.isEmpty ? tr('Un nuovo giallo') : titolo,
                textAlign: TextAlign.center, maxLines: 4,
                overflow: TextOverflow.ellipsis, style: serif(14.5, color: kOroChiaro),
              )),
            ))),
            const SizedBox(height: 6),
            Container(width: 28, height: 1, color: kOro.withValues(alpha: .55)),
          ])));
}

/// Un libro della vetrina del Detective: copertina 3:4 con un dorso a sinistra, un nastro
/// («In corso», «Nuovo») e il titolo sotto. I libri già letti sono un po' spenti.
class LibroCaso extends StatelessWidget {
  final Gioco gioco;
  final String? id;
  final String titolo;
  final String? nastro;
  final bool letto;
  final VoidCallback onTap;
  const LibroCaso({super.key, required this.gioco, required this.id, required this.titolo, required this.onTap, this.nastro, this.letto = false});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      label: [if (nastro != null) nastro!, titolo, if (letto) tr('Letto')].join('. '),
      child: ExcludeSemantics(
          child: GestureDetector(
              onTap: onTap,
              behavior: HitTestBehavior.opaque,
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                AspectRatio(
                    aspectRatio: 3 / 4,
                    child: Opacity(
                        opacity: letto ? .62 : 1,
                        child: Container(
                            decoration: BoxDecoration(
                                borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(3), bottomLeft: Radius.circular(3), topRight: Radius.circular(8), bottomRight: Radius.circular(8)),
                                border: Border.all(color: nastro != null ? kOro : kBordoOro, width: nastro != null ? 1.4 : 1),
                                boxShadow: const [BoxShadow(color: Color(0xAA000000), blurRadius: 14, offset: Offset(2, 7))]),
                            child: ClipRRect(
                                borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(2), bottomLeft: Radius.circular(2), topRight: Radius.circular(7), bottomRight: Radius.circular(7)),
                                child: Stack(fit: StackFit.expand, children: [
                                  ImmagineCaso(gioco: gioco, id: id, riserva: CopertinaLibro(titolo: titolo)),
                                  // dorso del libro
                                  const Positioned(
                                      left: 0,
                                      top: 0,
                                      bottom: 0,
                                      width: 12,
                                      child: DecoratedBox(
                                          decoration: BoxDecoration(
                                              gradient: LinearGradient(colors: [Color(0xAA000000), Color(0x33FFFFFF), Color(0x00000000)], stops: [0, .45, 1])))),
                                  if (nastro != null)
                                    Positioned(
                                        left: 16,
                                        top: 0,
                                        child: Container(
                                            padding: const EdgeInsets.fromLTRB(8, 7, 8, 6),
                                            decoration: const BoxDecoration(
                                                gradient: LinearGradient(colors: [Color(0xFFF7D9A0), Color(0xFFE3A960)]),
                                                borderRadius: BorderRadius.vertical(bottom: Radius.circular(6)),
                                                boxShadow: [BoxShadow(color: Color(0x88000000), blurRadius: 6, offset: Offset(0, 2))]),
                                            child: Text(nastro!.toUpperCase(),
                                                style: const TextStyle(color: Color(0xFF2A1B10), fontSize: Scala.minima, fontWeight: FontWeight.w900, letterSpacing: .8)))),
                                  if (letto)
                                    Positioned(
                                        right: 6,
                                        bottom: 6,
                                        child: Container(
                                            padding: const EdgeInsets.all(3),
                                            decoration: const BoxDecoration(color: Color(0xCC120D22), shape: BoxShape.circle),
                                            child: const Icon(Icons.check_rounded, color: kOroChiaro, size: 16))),
                                ]))))),
                const SizedBox(height: 8),
                Text(titolo.isEmpty ? tr('Un nuovo giallo') : titolo,
                    textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: serif(15.5, color: letto ? kSmorto : kOroTitolo)),
              ]))));
}

/// Il posto in vetrina per far scrivere a Surrexi un caso nuovo: un libro vuoto, discreto.
class LibroNuovo extends StatelessWidget {
  final VoidCallback onTap;
  const LibroNuovo({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        AspectRatio(
            aspectRatio: 3 / 4,
            child: Container(
                decoration: BoxDecoration(
                    color: const Color(0x331B1738),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: kOro.withValues(alpha: .35))),
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.edit_outlined, color: kOro.withValues(alpha: .75), size: 30),
                  const SizedBox(height: 8),
                  Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(tr('Fai scrivere un caso a Surrexi'),
                          textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3))),
                ]))),
        const SizedBox(height: 8),
        const Text(' ', style: TextStyle(fontSize: 15.5)),
      ]));
}
