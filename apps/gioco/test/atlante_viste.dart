import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Future<void> caricaFontViste() async {
  for (final (nome, file) in [
    ('AffinitySans', 'assets/caratteri/DMSans.ttf'),
    ('AffinitySerif', 'assets/caratteri/CormorantGaramond.ttf'),
    ('MaterialIcons', 'fonts/MaterialIcons-Regular.otf'),
  ]) {
    final font = FontLoader(nome)..addFont(rootBundle.load(file));
    await font.load();
  }
}

// Facoltativo. Salva copie per ispezione a parte, senza aggiornare i golden.
Future<void> osservaVista(
    WidgetTester tester, String sezione, String nome) async {
  final output = Platform.environment['ALLUSIVE_ATLANTE'];
  if (output == null || output.isEmpty) return;
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 160)));
  await tester.pump(const Duration(milliseconds: 150));
  final size = tester.view.physicalSize;
  final cartella = '${size.width.toInt()}x${size.height.toInt()}';
  final file = nome.replaceAll(RegExp('[^a-zA-Z0-9]+'), '_');
  RenderObject area =
      tester.element(find.byType(Navigator).first).renderObject!;
  while (!area.isRepaintBoundary) {
    area = area.parent!;
  }
  final layer = area.debugLayer! as OffsetLayer;
  await tester.runAsync(() async {
    final immagine = await layer.toImage(area.paintBounds);
    try {
      final bytes =
          (await immagine.toByteData(format: ui.ImageByteFormat.png))!;
      final out = File('$output/$cartella/${sezione}_$file.png');
      await out.parent.create(recursive: true);
      await out.writeAsBytes(
          bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes));
    } finally {
      immagine.dispose();
    }
  });
}
