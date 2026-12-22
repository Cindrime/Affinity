import 'package:flutter/widgets.dart';
import '../servizi/effetti.dart';

/// Le schermate che hanno la loro musica (22/12/2026): finché sono aperte suonano i brani di
/// [scenaMusica] (nomi in eco/musica.js, campo `scene`); chiudendole torna la musica di prima.
/// La scena si rilegge a ogni setState, così il Party la cambia da un round all'altro.
mixin ScenaMusica<T extends StatefulWidget> on State<T> {
  String? get scenaMusica;

  @override
  void initState() {
    super.initState();
    Effetti.scena(this, scenaMusica);
  }

  @override
  void setState(VoidCallback fn) {
    super.setState(fn);
    Effetti.scena(this, scenaMusica);
  }

  @override
  void dispose() {
    Effetti.scena(this, null);
    super.dispose();
  }
}
