import 'dart:async';
import 'package:affinity/schermate/ripresa_lettura.dart';
import 'package:affinity/servizi/lingua.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

class _Vista extends StatefulWidget {
  @override
  State<_Vista> createState() => _Stato();
}

class _Stato extends State<_Vista> with RipresaLettura<_Vista> {
  @override
  Widget build(BuildContext context) => const SizedBox();
}

void main() {
  final rete = tr('Nessuna connessione con il server. Riprova tra poco.');
  testWidgets('recupera dopo 5 e 10 secondi e si ferma al successo', (t) async {
    await t.pumpWidget(_Vista());
    final s = t.state<_Stato>(find.byType(_Vista));
    var n = 0;
    await s.leggi(() async => ++n < 3 ? '$rete\n[TimeoutException]' : null);
    await t.pump(const Duration(seconds: 5));
    expect(n, 2);
    await t.pump(const Duration(seconds: 9));
    expect(n, 2);
    await t.pump(const Duration(seconds: 1));
    expect(n, 3);
    await t.pump(const Duration(minutes: 1));
    expect(n, 3);
  });

  testWidgets('riprova manuale, richieste concorrenti, HTTP e chiusura', (t) async {
    await t.pumpWidget(_Vista());
    final s = t.state<_Stato>(find.byType(_Vista));
    var n = 0;
    Future<String?> errore() async { n++; return rete; }
    await s.leggi(errore);
    final attesa = Completer<String?>();
    final manuale = s.leggi(() => attesa.future);
    await s.leggi(errore);
    await t.pump(const Duration(seconds: 6));
    expect(n, 1);
    attesa.complete('$rete\n[HTTP 403 · FormatException]');
    await manuale;
    await t.pump(const Duration(minutes: 1));
    expect(n, 1);
    await s.leggi(errore);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(minutes: 1));
    expect(n, 2);
  });
}
