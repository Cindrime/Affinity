import 'package:affinity/schermate/sblocco_classificata.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('I sigilli nascono, orbitano e confluiscono uno alla volta',
      (tester) async {
    final campo = GlobalKey(), orbe = GlobalKey(), titolo = GlobalKey();
    const area = Size(280, 248);
    await tester.pumpWidget(Center(
      child: SizedBox.fromSize(
          key: campo,
          size: area,
          child: Align(
            alignment: Alignment.topCenter,
            child: SizedBox.square(
                key: orbe,
                dimension: 180,
                child: Center(
                  child: SizedBox(key: titolo, width: 120, height: 24),
                )),
          )),
    ));
    void Function(Canvas) scena(double t) => (canvas) =>
        OrbiteClassificate(t, campo, orbe, titolo).paint(canvas, area);

    expect(scena(0), paintsNothing);
    // Ogni sfera ha un solo arco di riflesso sul vetro.
    for (final (secondi, sigilli) in const [
      (.9, 1),
      (1.2, 2),
      (2.1, 3),
      (6.0, 3),
      (8.5, 2),
      (10.0, 1),
      (11.8, 0)
    ]) {
      expect(scena(secondi), paintsExactlyCountTimes(#drawArc, sigilli),
          reason: 'Fotogramma a $secondi secondi');
    }
    expect(scena(12.8), paints..circle());
    expect(scena(15), paintsNothing);
  });
}
