import 'package:flutter/material.dart';
import '../tema.dart';

/// La fascia resta dietro il titolo e i comandi nativi della barra.
class FasciaStudio extends StatelessWidget {
  final String arte;
  const FasciaStudio(this.arte, {super.key});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: kInchiostro,
            image: MediaQuery.highContrastOf(context)
                ? null
                : DecorationImage(
                    image: AssetImage(kImgArte(arte)),
                    fit: BoxFit.cover,
                    alignment: const Alignment(0, -.2),
                  ),
          ),
          child: const DecoratedBox(
              decoration: BoxDecoration(
            gradient: LinearGradient(colors: [
              Color(0xF40C1026),
              Color(0xD8151533),
              Color(0xB31C1736)
            ]),
            border: Border(bottom: BorderSide(color: kBordoOro)),
          )),
        ),
      );
}
