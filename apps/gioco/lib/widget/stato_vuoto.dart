import 'package:flutter/material.dart';
import '../tema.dart';

/// Da inserire nella lista scorrevole. I testi sono tradotti dalla schermata.
class StatoVuoto extends StatelessWidget {
  final String arte, frase, azione;
  final VoidCallback onTap;

  const StatoVuoto({
    super.key,
    required this.arte,
    required this.frase,
    required this.azione,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset(kImgArte(arte), width: 144, height: 96,
          fit: BoxFit.cover, excludeFromSemantics: true, cacheWidth: 432),
      ),
      const SizedBox(height: 12),
      Text(frase, textAlign: TextAlign.center,
        style: const TextStyle(color: kTesto, height: 1.4)),
      const SizedBox(height: 8),
      OutlinedButton(
        style: OutlinedButton.styleFrom(foregroundColor: kOroChiaro,
          minimumSize: const Size(48, 48), side: const BorderSide(color: kBordoOro)),
        onPressed: onTap,
        child: Text(azione, textAlign: TextAlign.center),
      ),
    ]),
  );
}
