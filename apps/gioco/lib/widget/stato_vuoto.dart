import 'package:flutter/material.dart';
import '../tema.dart';
import 'rosa_celeste.dart';

/// Da inserire nella lista scorrevole. I testi sono tradotti dalla schermata.
class StatoVuoto extends StatelessWidget {
  final String arte, frase;
  final String? azione;
  final VoidCallback? onTap;

  const StatoVuoto({
    super.key,
    required this.arte,
    required this.frase,
    required String this.azione,
    required VoidCallback this.onTap,
  });

  const StatoVuoto.informativo({
    super.key,
    required this.arte,
    required this.frase,
  })  : azione = null,
        onTap = null;

  @override
  Widget build(BuildContext context) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Container(
            margin: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [kPannello, kPannello, Color(0xFF0D1228)],
                stops: [0, .45, 1],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                  color: MediaQuery.highContrastOf(context) ? kOro : kBordoOro),
            ),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              SizedBox(
                height: 108,
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(kImgArte(arte),
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, -.2),
                      excludeFromSemantics: true,
                      cacheWidth: (MediaQuery.sizeOf(context).width *
                              MediaQuery.devicePixelRatioOf(context))
                          .ceil()
                          .clamp(320, 800),
                      errorBuilder: (_, __, ___) => const SizedBox.expand()),
                  const DecoratedBox(
                      decoration: BoxDecoration(
                    gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Color(0x00171B34),
                          Color(0x33171B34),
                          kPannello
                        ],
                        stops: [
                          0,
                          .54,
                          1
                        ]),
                  )),
                  const Align(
                    alignment: Alignment(0, .91),
                    child: RosaCeleste(lato: 32, ali: true),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 18),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(frase,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: kTesto,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          height: 1.4)),
                  if (azione case final testo?) ...[
                    const SizedBox(height: 12),
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kOroChiaro,
                        backgroundColor: kInchiostro,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 10),
                        minimumSize: const Size(120, 48),
                        side: const BorderSide(color: kOro),
                      ),
                      onPressed: onTap,
                      child: Text(testo, textAlign: TextAlign.center),
                    ),
                  ],
                ]),
              ),
            ]),
          ),
        ),
      );
}

/// Solo per viste a tutta pagina. Mantiene raggiungibile l'azione di recupero
/// anche quando il testo ingrandito supera lo spazio sotto l'intestazione.
class ErrorePagina extends StatelessWidget {
  final String messaggio;
  final VoidCallback riprova;
  const ErrorePagina(this.messaggio, {super.key, required this.riprova});

  @override
  Widget build(BuildContext context) => Center(
        child: SingleChildScrollView(
          primary: false,
          child: TextButtonTheme(
            data: TextButtonThemeData(
                style: TextButton.styleFrom(
              foregroundColor: kOroChiaro,
              minimumSize: const Size(48, 48),
              backgroundColor: kInchiostro,
              side: const BorderSide(color: kBordoOro),
            )),
            child: ErroreCaricamento(messaggio, riprova: riprova),
          ),
        ),
      );
}
