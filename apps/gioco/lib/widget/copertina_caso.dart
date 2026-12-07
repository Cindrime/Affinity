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
                                        Text(azione,
                                            style: TextStyle(
                                                color: inEvidenza ? const Color(0xFF2A1B10) : kOroChiaro,
                                                fontWeight: FontWeight.w800,
                                                fontSize: 14.5)),
                                        const SizedBox(width: 4),
                                        Icon(Icons.chevron_right, size: 18,
                                            color: inEvidenza ? const Color(0xFF2A1B10) : kOroChiaro),
                                      ])),
                                ]))),
                      ]))))));
}
