import 'package:affinity/main.dart';
import 'package:affinity/schermate/benvenuto.dart';
import 'package:affinity/schermate/home.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'classica_indizi_test.dart' show preparaGioco;

class _Rete extends MockClient {
  _Rete() : super((_) async => http.Response('{}', 503));
  bool disegnata = false;
  final eventi = <bool>[];
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    if (request.url.path == '/api/evento') eventi.add(disegnata);
    return super.send(request);
  }
}

void main() {
  testWidgets('La richiesta evento segue il primo frame della Home', (t) async {
    final rete = _Rete();
    final g = await preparaGioco(t, server: rete);
    await t.pumpWidget(AffinityApp(gioco: Future.value(g)));
    await t.pump();
    Navigator.of(t.element(find.byType(SchermataBenvenuto))).push(
        PageRouteBuilder<void>(pageBuilder: (_, a, b) {
      WidgetsBinding.instance.addPostFrameCallback((_) => rete.disegnata = true);
      return SchermataHome(gioco: g);
    }));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(rete.eventi, [true]);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
