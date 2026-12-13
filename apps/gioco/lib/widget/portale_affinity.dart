import 'package:flutter/material.dart';
import '../tema.dart';

/// Card ricca e riutilizzabile per tutti gli hub di Allusive.
class CartaPortale extends StatelessWidget {
  final String titolo, descrizione;
  final IconData icona;
  final VoidCallback? onTap;
  final double larghezza, altezza;
  final Color accento;
  final String? immagine;
  /// Immagine (e punto da inquadrare) quando la carta occupa tutta la riga perché è rimasta da sola (vedi [CartaLarga]).
  final String? immagineLarga;
  final Alignment allineamentoLarga;
  /// Pallino dell'icona in alto a destra invece che a sinistra (quando a sinistra c'è un pezzo importante dell'immagine).
  final bool iconaADestra;

  const CartaPortale({
    super.key,
    required this.titolo,
    required this.descrizione,
    required this.icona,
    required this.onTap,
    required this.larghezza,
    this.altezza = 156,
    this.accento = kOroChiaro,
    this.immagine,
    this.immagineLarga,
    this.allineamentoLarga = Alignment.center,
    this.iconaADestra = false,
  });

  @override
  Widget build(BuildContext context) {
    final larga = context.dependOnInheritedWidgetOfExactType<CartaLarga>() != null;
    final foto = larga ? (immagineLarga ?? immagine) : immagine;
    return TweenAnimationBuilder<double>(
    tween: Tween(begin: .96, end: 1),
    duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : const Duration(milliseconds: 460),
    curve: Curves.easeOutBack,
    builder: (context, scala, child) => Transform.scale(scale: scala, child: child),
    child: SizedBox(
    // larga: tutta la riga (la Wrap la limita alla sua larghezza)
    width: larga ? double.infinity : larghezza,
    height: altezza + (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, double.infinity) * 4,
    child: Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Ink(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: accento.withValues(alpha: .88), width: 1.25),
            gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [accento.withValues(alpha: .40), const Color(0xF32A214D), const Color(0xF010102A)]),
            image: DecorationImage(
              image: AssetImage(foto ?? kImgArte(context.findAncestorWidgetOfExactType<Cosmo>()?.scena ?? 'atlante')), fit: BoxFit.cover,
              alignment: larga && immagineLarga != null ? allineamentoLarga : Alignment.center,
            ),
            boxShadow: [
              BoxShadow(color: accento.withValues(alpha: .22), blurRadius: 20, spreadRadius: 1, offset: const Offset(0, 7)),
              const BoxShadow(color: Color(0x55000000), blurRadius: 16, offset: Offset(0, 6)),
            ],
          ),
          child: Stack(children: [
            Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0x00101428), Color(0x25101428), Color(0xEA101B34), Color(0xFF101325)],
                stops: [0, .35, .72, 1])))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Align(alignment: iconaADestra ? Alignment.centerRight : Alignment.centerLeft, child: Container(width: 35, height: 35,
                  decoration: BoxDecoration(shape: BoxShape.circle,
                    gradient: RadialGradient(colors: [accento.withValues(alpha: .95), accento.withValues(alpha: .12)]),
                    border: Border.all(color: accento.withValues(alpha: .9))),
                  child: Icon(icona, color: Colors.white, size: 18))),
                const Spacer(),
                // «Abenteuer» non si spezza in «Abenteue-r»: la parola si stringe un po'
                ParoleIntere(titolo, righe: 2, allineamento: TextAlign.start,
                  stile: serif(19, color: kOroTitolo, spacing: .01).copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Row(children: [
                  Expanded(child: Text(descrizione, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Color(0xFFD8D1F0), fontSize: 11.5, height: 1.2))),
                  Icon(Icons.arrow_forward_rounded, size: 17, color: accento),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    ),
    ),
  );
  }
}

/// Avvolge una [CartaPortale] rimasta da sola nell'ultima riga: la carta prende tutta la riga
/// invece di lasciare un buco accanto.
class CartaLarga extends InheritedWidget {
  const CartaLarga({super.key, required super.child});
  @override
  bool updateShouldNotify(CartaLarga old) => false;
}

class SezionePortale extends StatelessWidget {
  final String titolo;
  final String? descrizione;
  final List<Widget> figli;
  /// Con un numero dispari di carte su due colonne l'ultima prende tutta la riga (niente buco a destra).
  final bool ultimaLarga;
  const SezionePortale({super.key, required this.titolo, this.descrizione, required this.figli, this.ultimaLarga = false});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(18, 12, 18, 0),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      LayoutBuilder(builder: (context, vincoli) {
        const dimensioneIcona = 15.0;
        const spazioDopoIcona = 6.0;
        const spazioPrimaDellaLinea = 10.0;
        final larghezzaTitolo =
            (vincoli.maxWidth - dimensioneIcona - spazioDopoIcona - spazioPrimaDellaLinea)
                .clamp(0.0, double.infinity)
                .toDouble();
        return Row(children: [
          const Icon(Icons.auto_awesome_rounded, size: dimensioneIcona, color: kOro),
          const SizedBox(width: spazioDopoIcona),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: larghezzaTitolo),
            child: Text(titolo, style: serif(19, color: kOroTitolo, spacing: .02).copyWith(
              shadows: const [Shadow(color: Color(0x7780BFFF), blurRadius: 10)])),
          ),
          const SizedBox(width: spazioPrimaDellaLinea),
          const Expanded(child: SizedBox(height: 1, child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(
              colors: [Color(0x88E4C57A), Color(0x00E4C57A)]))))),
        ]);
      }),
      if (descrizione != null) ...[
        const SizedBox(height: 3),
        Text(descrizione!, style: const TextStyle(color: kSmorto, fontSize: 12)),
      ],
      const SizedBox(height: 9),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (var i = 0; i < figli.length; i++)
          ultimaLarga && figli.length.isOdd && i == figli.length - 1 ? CartaLarga(child: figli[i]) : figli[i],
      ]),
    ]),
  );
}
