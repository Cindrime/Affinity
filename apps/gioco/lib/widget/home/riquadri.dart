part of '../../schermate/home.dart';

/// Riquadro in evidenza in Home (eventi a tempo, speciali delle feste).
class _Avviso extends StatelessWidget {
  final IconData icona;
  final String titolo, testo;
  final VoidCallback? onTap;
  const _Avviso({required this.icona, required this.titolo, required this.testo, this.onTap});
  @override
  Widget build(BuildContext context) => RigaCeleste(
        margine: EdgeInsets.zero, tinta: kOro, titolo: titolo, testo: testo, onTap: onTap,
        icona: icona,
        immagine: switch (icona) {
          Icons.shield_rounded => IconaRicompensa(Bottino.scudo, ripiego: icona, colore: kOroChiaro, lato: 26),
          Icons.monetization_on_rounded => IconaRicompensa(Bottino.moneta, ripiego: icona, colore: kOroChiaro, lato: 26),
          Icons.emoji_events_rounded => IconaRicompensa(Bottino.coppa, ripiego: icona, colore: kOroChiaro, lato: 26),
          _ => null,
        });
}

class _Tessera extends StatelessWidget {
  final IconData icona;
  final String titolo, testo;
  final bool evidenza;
  final VoidCallback onTap;
  /// Banner del pacchetto Studio dietro alla tessera (classica, party, infinity, …).
  final String? banner;
  const _Tessera({required this.icona, required this.titolo, required this.testo, required this.onTap, this.evidenza = false, this.banner});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF4A357E), Color(0xFF241A49)]),
            image: banner == null
                ? null
                : DecorationImage(image: AssetImage('assets/studio/banner/$banner.webp'), fit: BoxFit.cover, alignment: const Alignment(.7, 0)),
            border: Border.all(color: evidenza ? kCiano : const Color(0xFF4E4392)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icona, color: evidenza ? kCiano : kOro, size: 28),
            const SizedBox(height: 6),
            Text(titolo, style: serif(15, spacing: .02), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(testo,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: evidenza ? kCiano : kSmorto, fontSize: 11.5, fontWeight: evidenza ? FontWeight.w700 : FontWeight.w400)),
          ]),
        ),
      );
}
