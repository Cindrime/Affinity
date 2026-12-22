part of '../../schermate/partita.dart';

class _Indizio extends StatelessWidget {
  final int numero;
  final String testo;
  final bool recente;
  final bool extra;
  final bool? voto;
  final void Function(bool)? onVoto;
  const _Indizio({required this.numero, required this.testo, required this.recente, this.extra = false, this.voto, this.onVoto});

  Future<void> _valuta(BuildContext context) => showModalBottomSheet<void>(
    context: context, showDragHandle: true, isScrollControlled: true,
    builder: (context) => SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Semantics(header: true, child: Text(tr('Indizio {numero}', {'numero': numero}), style: serif(23))),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.only(left: 14),
          decoration: const BoxDecoration(border: Border(left: BorderSide(color: kCiano, width: 2))),
          child: Text(testo, style: const TextStyle(color: kTesto, fontSize: 17, height: 1.4)),
        ),
        const SizedBox(height: 20),
        Text(tr('Ti aiuta a trovare la parola?'), style: TextStyle(color: kSmorto)),
        const SizedBox(height: 10),
        Wrap(spacing: 12, runSpacing: 8, children: [
          OutlinedButton.icon(
            onPressed: () { Navigator.pop(context); onVoto!(true); },
            icon: const Icon(Icons.thumb_up_alt_outlined), label: Text(tr('Indizio chiaro'))),
          OutlinedButton.icon(
            onPressed: () { Navigator.pop(context); onVoto!(false); },
            icon: const Icon(Icons.thumb_down_alt_outlined), label: Text(tr('Da migliorare'))),
        ]),
      ]),
    )),
  );

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: Material(
      color: const Color(0xFF191D32),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: extra ? kBordoOro : recente ? const Color(0x8082E4EE) : const Color(0x775E6782))),
      borderOnForeground: true,
      child: Semantics(
        label: extra ? tr('Indizio extra {numero}', {'numero': numero}) : tr('Indizio {numero}', {'numero': numero}),
        hint: onVoto == null ? null : tr('Tocca per leggere e valutare'),
        child: InkWell(
          onTap: onVoto == null ? null : () => _valuta(context),
          child: Ink(
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: extra
                  ? const [Color(0xFF453445), Color(0xFF141832), Color(0xFF30213D)]
                  : recente
                      ? const [Color(0xFF1E3D56), Color(0xFF16233F), Color(0xFF1C1C3B)]
                      : const [Color(0xFF202942), Color(0xFF191D32), Color(0xFF191B34)],
                  stops: const [0, .35, 1]),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Il lettore vocale ha già ricevuto il numero nel titolo.
              ExcludeSemantics(child: Container(
                width: 26, height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: const Color(0x8010152D),
                  border: Border.all(color: extra ? kBordoOro : const Color(0x4480EFFD)),
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(9),
                      bottomRight: Radius.circular(9), topRight: Radius.circular(3), bottomLeft: Radius.circular(3)),
                ),
                child: FittedBox(fit: BoxFit.scaleDown,
                  child: Text(extra ? '+' : numero.toString().padLeft(2, '0'),
                    style: TextStyle(color: extra ? kOroChiaro : kCiano, fontWeight: FontWeight.w700, fontSize: 13,
                      fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
              )),
              const SizedBox(width: 8),
              Expanded(child: Text(testo, style: TextStyle(
                fontSize: 16, height: 1.34,
                color: recente ? kTesto : const Color(0xFFE2E2F2),
                fontWeight: recente ? FontWeight.w600 : FontWeight.w400))),
              if (onVoto != null) ...[
                const SizedBox(width: 6),
                Icon(voto == true ? Icons.thumb_up_alt_rounded
                  : voto == false ? Icons.thumb_down_alt_rounded : Icons.more_horiz_rounded,
                  size: 21, color: voto == null ? kSmorto : kCiano),
              ],
            ]),
          ),
        ),
      ),
    ),
  );
}
