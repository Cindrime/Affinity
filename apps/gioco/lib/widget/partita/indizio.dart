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
      color: recente ? const Color(0xFF25395B) : const Color(0xFF191D32),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: recente ? kCiano : const Color(0x554D587B),
          width: recente ? 1.2 : .7)),
      child: Semantics(
        label: extra ? tr('Indizio extra {numero}', {'numero': numero}) : tr('Indizio {numero}', {'numero': numero}),
        hint: onVoto == null ? null : tr('Tocca per leggere e valutare'),
        child: InkWell(
          onTap: onVoto == null ? null : () => _valuta(context),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              SizedBox(width: 25, child: Text(extra ? '+' : numero.toString().padLeft(2, '0'),
                style: const TextStyle(color: kCiano, fontWeight: FontWeight.w800, fontSize: 13, height: 1.4))),
              Expanded(child: Text(testo, style: TextStyle(
                fontSize: 14.5, height: 1.35,
                color: recente ? kTesto : const Color(0xFFDAD4EE),
                fontWeight: recente ? FontWeight.w600 : FontWeight.w400))),
              if (onVoto != null) ...[
                const SizedBox(width: 6),
                Icon(voto == true ? Icons.thumb_up_alt_rounded
                  : voto == false ? Icons.thumb_down_alt_rounded : Icons.more_horiz_rounded,
                  size: 16, color: voto == null ? kSmorto : kCiano),
              ],
            ]),
          ),
        ),
      ),
    ),
  );
}
