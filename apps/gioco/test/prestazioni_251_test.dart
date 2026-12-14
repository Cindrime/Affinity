import 'dart:collection';
import 'package:affinity/schermate/amici.dart';
import 'package:affinity/schermate/online.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

class _Righe extends ListBase<Map<String, dynamic>> {
  final lette = <int>{};
  @override
  int get length => 1000;
  @override
  set length(int n) => throw UnsupportedError('lettura');
  @override
  void operator []=(int i, Map<String, dynamic> v) => throw UnsupportedError('lettura');
  @override
  Map<String, dynamic> operator [](int i) {
    lette.add(i);
    return {'nick': 'utente$i', 'livello': 1, 'elo': 10, 'valore': 10, 'pos': i + 1};
  }
}

void main() {
  for (final amici in [false, true]) {
    testWidgets('Mille righe a richiesta, amici $amici', (t) async {
      final righe = _Righe();
      await apriVista(t, 'fr', (g) => amici
          ? SchermataAmici(gioco: g, amiciProva: {'amici': righe},
              sfideProva: const {'sfide': []}, invitiProva: const {'invitati': []})
          : SchermataClassifica(gioco: g, prova: {'classifica': righe}),
          (_) async => http.Response('{}', 503), registrato: true);
      await t.pumpAndSettle();
      debugPrint('Righe iniziali: ${righe.lette.length}');
      expect(righe.lette.length, lessThan(50));
      final lista = find.byWidgetPredicate((w) => w is ListView &&
          w.scrollDirection == Axis.vertical && (w.semanticChildCount ?? 0) >= 1000);
      await t.drag(lista.first, const Offset(0, -900));
      await t.pumpAndSettle();
      expect(righe.lette.length, inExclusiveRange(1, 100));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 21));
    });
  }
}
