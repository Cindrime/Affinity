import 'package:flutter/material.dart';
import '../tema.dart';

/// Selettore per i filtri di pagina. Il bordo mantiene la stessa larghezza
/// anche dopo il tocco, così le opzioni vicine restano al loro posto.
class SceltaAffinity extends StatelessWidget {
  final String testo;
  final bool attiva;
  final IconData? icona;
  final VoidCallback onTap;

  const SceltaAffinity({
    super.key,
    required this.testo,
    required this.attiva,
    required this.onTap,
    this.icona,
  });

  @override
  Widget build(BuildContext context) {
    final contrasto = MediaQuery.highContrastOf(context);
    return ChoiceChip(
      selected: attiva,
      onSelected: (_) => onTap(),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      shape: const StadiumBorder(),
      showCheckmark: false,
      pressElevation: 0,
      elevation: 0,
      selectedColor: kOroChiaro,
      backgroundColor: kInchiostro,
      side:
          BorderSide(color: attiva ? kOro : (contrasto ? kTesto : kBordoTasto)),
      avatar: icona == null
          ? null
          : Icon(icona, size: 17, color: attiva ? kInchiostro : kOroChiaro),
      label: Text(testo,
          style: TextStyle(
            fontFamily: 'AffinitySans',
            fontFamilyFallback: const ['Apple Color Emoji', 'Noto Color Emoji'],
            fontWeight: FontWeight.w700,
            color: attiva ? kInchiostro : kTesto,
          )),
    );
  }
}
