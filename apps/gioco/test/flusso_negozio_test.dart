import 'package:flutter/services.dart';
import 'package:affinity/schermate/negozio.dart';
import 'package:affinity/widget/avatar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'ripasso_modalita_hub_test.dart' show apriVista;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    for (final (famiglia, file) in [
      ('AffinitySans', 'DMSans'),
      ('AffinitySerif', 'CormorantGaramond')
    ]) {
      await (FontLoader(famiglia)
            ..addFont(rootBundle.load('assets/caratteri/$file.ttf')))
          .load();
    }
  });

  testWidgets('Cornice, anteprima, conferma e riutilizzo senza altro addebito',
      (t) async {
    final oggetto = Cornice.tutte.firstWhere((c) => c.prezzo > 0);
    const resto = 17;
    final g = await apriVista(t, 'it', (g) {
      g.progressi.monete = oggetto.prezzo + resto;
      return SchermataNegozio(gioco: g);
    }, (req) async => http.Response('{}', 200));
    t.view.physicalSize = const Size(430, 932);
    await t.pump();
    Future<void> scegli(String nome) async {
      final comando = nome == oggetto.nome || nome == Cornice.tutte.first.nome
          ? find.descendant(of: find.byType(GridView), matching: find.text(nome)).first
          : find.text(nome).last;
      await t.ensureVisible(comando);
      await t.pump();
      await t.tap(comando);
      await t.pump();
      await t.pump(const Duration(seconds: 1));
    }

    await scegli('Aspetto');
    final lista = find.byKey(const PageStorageKey(2));
    await t.scrollUntilVisible(find.text('Cornici avatar'), 250,
        scrollable: find.descendant(of: lista, matching: find.byType(Scrollable)).first);
    await scegli(oggetto.nome);
    expect(find.text('Cornice ${oggetto.nome}'), findsOneWidget);
    expect(g.progressi.monete, oggetto.prezzo + resto);
    expect(g.progressi.posseduti, isNot(contains(oggetto.id)));
    await scegli('Sblocca · ${oggetto.prezzo} monete');
    expect(g.progressi.monete, resto);
    expect(g.progressi.posseduti, contains(oggetto.id));
    expect(g.progressi.cornice, oggetto.id);
    await scegli(Cornice.tutte.first.nome);
    await scegli('Usa');
    expect(g.progressi.cornice, Cornice.tutte.first.id);
    await scegli(oggetto.nome);
    await scegli('Usa');
    expect(g.progressi.cornice, oggetto.id);
    expect(g.progressi.monete, resto);
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });
}
