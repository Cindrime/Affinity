import 'package:affinity/widget/avatar.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets(
      'Le miniature condividono la cache alla densità fisica e il dettaglio resta integro',
      (t) async {
    Future<ImageProvider> ritratto(double lato) async {
      await t.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
              data: const MediaQueryData(devicePixelRatio: 3),
              child: Center(
                  child: AvatarCornice(
                      cornice: 'nessuna',
                      ritratto: 'avatar_volpe',
                      dimensione: lato)))));
      return t.widget<Image>(find.byType(Image).first).image;
    }

    final piccolo = await ritratto(32);
    expect((piccolo as ResizeImage).width, 96);
    expect(await ritratto(34), piccolo);
    expect(((await ritratto(70)) as ResizeImage).width, 224);
    expect(await ritratto(160), isA<AssetImage>());
  });
}
