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
        Text(tr('Indizio {numero}', {'numero': numero}), style: serif(23)),
        const SizedBox(height: 12),
        Text(testo, style: const TextStyle(color: kTesto, fontSize: 17, height: 1.4)),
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
      color: recente ? const Color(0xFF172A49) : const Color(0xFF191D32),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: recente ? const Color(0xAD82E4EE) : const Color(0x775E6782))),
      child: Semantics(
        label: extra ? tr('Indizio extra {numero}', {'numero': numero}) : tr('Indizio {numero}', {'numero': numero}),
        hint: onVoto == null ? null : tr('Tocca per leggere e valutare'),
        child: InkWell(
          onTap: onVoto == null ? null : () => _valuta(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 11),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              // Il lettore vocale ha già ricevuto il numero nel titolo.
              ExcludeSemantics(child: Container(
                width: 26, height: 22,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: recente ? const Color(0xFF254664) : const Color(0xFF29314B),
                  borderRadius: BorderRadius.circular(7),
                ),
                child: FittedBox(fit: BoxFit.scaleDown,
                  child: Text(extra ? '+' : numero.toString().padLeft(2, '0'),
                    style: const TextStyle(color: kCiano, fontWeight: FontWeight.w800, fontSize: 13))),
              )),
              const SizedBox(width: 8),
              Expanded(child: Text(testo, style: TextStyle(
                fontSize: 16, height: 1.34,
                color: recente ? Colors.white : const Color(0xFFE2E2F2),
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
