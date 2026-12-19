part of '../../schermate/modalita.dart';

/// Arena centrale: la scelta del duello resta leggibile anche prima del matchmaking.
class _ArenaDuello extends StatelessWidget {
  final bool amichevole, classificata;
  final int abilita;
  const _ArenaDuello({required this.classificata, required this.amichevole, required this.abilita});

  @override
  Widget build(BuildContext context) => Container(
        constraints: BoxConstraints(minHeight: 105 + MediaQuery.textScalerOf(context).scale(140)),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF482381), Color(0xFF18295C), Color(0xFF30144D)],
          ),
          border: Border.all(color: kOroChiaro, width: 1.4),
          boxShadow: const [BoxShadow(color: Color(0x775F32B0), blurRadius: 28, spreadRadius: 2)],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(25),
          child: Stack(children: [
            Positioned.fill(child: Image.asset(kImgArte('anfiteatro'), fit: BoxFit.cover)),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0xBD101225), Color(0x70161A35), Color(0xF6101225)])))),
            const Positioned(top: -55, right: -25, child: _DuelloAnello(dimensione: 210)),
            const Positioned(bottom: -80, left: -45, child: _DuelloAnello(dimensione: 220)),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(children: [
                Text(amichevole ? tr('ARENA AMICHEVOLE') : classificata ? tr('ARENA CLASSIFICATA') : tr('ARENA CLASSICA'),
                    textAlign: TextAlign.center, style: const TextStyle(color: kCiano, letterSpacing: 2.4, fontSize: 11, fontWeight: FontWeight.w900)),
                const SizedBox(height: 12),
                Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                  Expanded(child: _Duellante(emblema: Emblema.scudo, nome: tr('TU'), colore: kOroChiaro)),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: MediaQuery.disableAnimationsOf(context) ? 1.0 : .5, end: 1),
                    duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 900),
                    builder: (_, v, child) => Transform.scale(scale: v, child: child),
                    child: Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(colors: [Color(0xFFFFF1BC), Color(0xFFDF8B45), Color(0xFF613084)]),
                        boxShadow: [BoxShadow(color: Color(0xAADD9BFF), blurRadius: 24, spreadRadius: 3)],
                      ),
                      child: const SigilloStellare(Emblema.arena, kOroChiaro, 46),
                    ),
                  ),
                  Expanded(child: _Duellante(emblema: Emblema.scudo, nome: tr('RIVALE'), colore: kCiano)),
                ]),
                const SizedBox(height: 12),
                Text(tr('Stesso enigma · una sola parola vincente'), style: serif(17, color: kTesto), textAlign: TextAlign.center),
                const SizedBox(height: 4),
                // lo stesso numero della classifica «Classificata 1v1» (rating dei duelli sul server),
                // non l'abilità stimata dalle partite in solitaria
                Text(amichevole ? tr('Sfida fra amici · nessun punto classificata')
                    : classificata ? tr('Rating classificata {abilita} · sfida in tempo reale', {'abilita': abilita})
                    : tr('Classica online · il rating classificata non cambia'),
                    textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontSize: 13, fontWeight: FontWeight.w600)),
              ]),
            ),
          ]),
        ),
      );
}

class _DuelloAnello extends StatelessWidget {
  final double dimensione;
  const _DuelloAnello({required this.dimensione});
  @override
  Widget build(BuildContext context) => Container(
        width: dimensione,
        height: dimensione,
        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: const Color(0x668DEAFF), width: 2),
            boxShadow: const [BoxShadow(color: Color(0x443DD3FF), blurRadius: 24)]),
      );
}

class _Duellante extends StatelessWidget {
  final Emblema emblema;
  final String nome;
  final Color colore;
  const _Duellante({required this.emblema, required this.nome, required this.colore});
  @override
  Widget build(BuildContext context) => Column(children: [
        Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(shape: BoxShape.circle, color: const Color(0xFF191439), border: Border.all(color: colore, width: 2),
              boxShadow: [BoxShadow(color: colore.withValues(alpha: .34), blurRadius: 16)]),
          padding: const EdgeInsets.all(11), child: SigilloStellare(emblema, colore, 44),
        ),
        const SizedBox(height: 5),
        FittedBox(fit: BoxFit.scaleDown, child: Text(nome, style: TextStyle(color: colore, fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.8))),
      ]);
}
