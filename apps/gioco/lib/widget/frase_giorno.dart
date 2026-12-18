import 'dart:async';

import 'package:flutter/widgets.dart';

import '../servizi/frase_giorno.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

class FraseInHome extends StatelessWidget {
  final FraseGiorno servizio;
  const FraseInHome(this.servizio, {super.key});

  @override
  Widget build(BuildContext context) => ContenutoDelGiorno<String>(
    carica: servizio.leggi,
    builder: (frase) => frase == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Text(
              frase,
              textAlign: TextAlign.center,
              style: serif(17, color: kOroChiaro),
            ),
          ),
  );
}

/// Mantiene la lettura tra i rebuild e scarta risposte di ieri o di un'altra lingua.
class ContenutoDelGiorno<T> extends StatefulWidget {
  final Future<T?> Function(String, DateTime) carica;
  final Widget Function(T?) builder;
  const ContenutoDelGiorno({
    super.key,
    required this.carica,
    required this.builder,
  });

  @override
  State<ContenutoDelGiorno<T>> createState() => _StatoContenuto<T>();
}

class _StatoContenuto<T> extends State<ContenutoDelGiorno<T>>
    with WidgetsBindingObserver {
  Timer? _timer;
  String? _id;
  Future<T?>? _lettura;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Lingua.codice.addListener(_aggiorna);
    _leggi();
  }

  void _leggi() {
    final ora = DateTime.now();
    final lingua = Lingua.codice.value;
    final id = '$lingua/${dataRoma(ora)}';
    if (_id != id) {
      _id = id;
      _lettura = widget.carica(lingua, ora);
    }
    _timer?.cancel();
    _timer = Timer(prossimaMezzanotte(ora).difference(ora), _aggiorna);
  }

  void _aggiorna() => setState(_leggi);

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _aggiorna();
  }

  @override
  void dispose() {
    _timer?.cancel();
    Lingua.codice.removeListener(_aggiorna);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<T?>(
    key: ValueKey(_id),
    future: _lettura,
    builder: (_, s) => widget.builder(s.data),
  );
}
