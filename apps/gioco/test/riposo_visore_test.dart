import 'package:affinity/widget/visore_3d.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Un visore nascosto rimanda anche la lettura del modello alla riapertura',
      (t) async {
    final comando = ValueNotifier('');
    addTearDown(comando.dispose);
    int errori = 0;
    Widget pagina(bool visibile) => Directionality(
        textDirection: TextDirection.ltr,
        child: TickerMode(
            enabled: visibile,
            child: Visore3D(
              // Il primo controllo del percorso deve avvenire solo in primo piano.
              asset: 'assente.glb',
              descrizione: 'Coppa',
              anteprima: const Text('Anteprima'),
              comando: comando,
              onPronto: (_) {},
              onErrore: () => errori++,
            )));
    await t.pumpWidget(pagina(false));
    await t.pump(const Duration(seconds: 35));
    expect(errori, 0);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await t.pump();
    expect(errori, 0);
    await t.pumpWidget(pagina(true));
    await t.pump();
    expect(errori, 1);
    expect(find.text('Anteprima'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
  });
}
