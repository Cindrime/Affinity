part of 'catture.dart';

/// Cattura gli effettivi frame del compositore Flutter a 30 Hz. Le scene
/// vengono attraversate usando la tastiera e i controlli reali dell'app.
Future<void> filma(WidgetTester t, GlobalKey key, Gioco g, String lingua,
    Future<void> Function(Widget) mostra) async {
  final cartella = Directory('build/celestial/$lingua/video')
    ..createSync(recursive: true);
  final path = '${cartella.absolute.path}/gioco.mp4';
  final encoder = (await t.runAsync(() => Process.start('ffmpeg', [
        '-y',
        '-loglevel',
        'error',
        '-f',
        'rawvideo',
        '-pixel_format',
        'rgba',
        '-video_size',
        '886x1920',
        '-framerate',
        '30',
        '-i',
        'pipe:0',
        '-an',
        '-c:v',
        'libx264',
        '-threads',
        '2',
        '-preset',
        'veryfast',
        '-profile:v',
        'high',
        '-level:v',
        '4.1',
        '-g',
        '60',
        '-pix_fmt',
        'yuv420p',
        '-b:v',
        '11M',
        '-maxrate',
        '11M',
        '-minrate',
        '11M',
        '-bufsize',
        '11M',
        '-x264-params',
        'nal-hrd=cbr:force-cfr=1',
        '-color_primaries',
        'bt709',
        '-colorspace',
        'bt709',
        '-color_trc',
        'bt709',
        '-vf',
        'scale=out_color_matrix=bt709',
        path
      ])))!;
  // Le notifiche di uscita di FFmpeg arrivano sul ciclo eventi reale.
  final errori = StringBuffer();
  await t.runAsync(() async {
    encoder.stderr.transform(utf8.decoder).listen(errori.write);
    encoder.stdout.drain<void>();
  });
  int frame = 0;
  final eventi = <String>[];
  void suono(String s) => eventi.add('$frame $s');

  Future<void> fino(int fine) async {
    while (frame < fine) {
      final micros =
          (((frame + 1) * 1000000) ~/ 30) - ((frame * 1000000) ~/ 30);
      await t.pump(Duration(microseconds: micros));
      final boundary =
          key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final image = await boundary.toImage(pixelRatio: 2);
        try {
          final data =
              (await image.toByteData(format: ui.ImageByteFormat.rawRgba))!;
          encoder.stdin.add(
              data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
          await encoder.stdin.flush();
        } finally {
          image.dispose();
        }
      });
      if (++frame % 60 == 0) debugPrint('$lingua · $frame');
    }
    expect(find.byType(ErrorWidget), findsNothing);
  }

  Future<void> scrivi(String parola, int invio) async {
    final lettere = parola.toLowerCase().split('');
    final start = frame;
    for (var i = 0; i < lettere.length; i++) {
      await t.tap(find.text(lettere[i]).last);
      suono(i.isEven ? 'tocco' : 'tocco_2');
      await fino(start + ((invio - start - 7) * (i + 1) ~/ lettere.length));
    }
    await fino(invio);
    await t.tap(find.text(tr('Invia')).last);
  }

  try {
    await Parere.invitoVisto(g.prefs);
    final luna =
        g.catalogo.base.firstWhere((e) => e.id == 'p002').inLingua(lingua);
    await mostra(SchermataPartita(
        gioco: g,
        enigma: luna,
        modo: Modo.classic,
        libera: true,
        classica: true));
    final prova = const {
      'it': 'stella',
      'en': 'star',
      'es': 'estrella',
      'pt': 'estrela',
      'de': 'stern',
      'fr': 'astre'
    }[lingua]!;
    await fino(43);
    await scrivi(prova, 85);
    suono('scia_2');
    await fino(143);
    await t.tap(find.text(tr('Indizio')).last);
    await fino(153);
    final conferma = find.text(tr('Tocca ancora'));
    if (conferma.evaluate().isNotEmpty) await t.tap(conferma.last);
    suono('indizio');
    await fino(204);
    await scrivi(luna.parola, 237);
    suono('trovata');
    await fino(275);
    suono('costellazione');
    await fino(340);
    expect(g.progressi.risolti, contains(luna.id));
    expect(find.byType(BottomSheet), findsWidgets);
    final mondo = mondiAvventura(g).first;
    for (var i = 0; i < 5; i++) {
      g.progressi.avventura[mondo.tappe[i]] = i == 2 ? 2 : 3;
    }
    await mostra(SchermataAvventura(gioco: g));
    suono('scia_4');
    await fino(417);
    await mostra(const Scaffold(body: Center(child: AccessoCollezione3D())));
    await t.tap(find.byType(AccessoCollezione3D));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 500)));
    await t.pump();
    await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 250)));
    suono('raro');
    await fino(438);
    final drag = await t.startGesture(const Offset(206, 655));
    for (var i = 0; i < 36; i++) {
      await drag.moveBy(Offset(0, -(1 - math.cos(2 * math.pi * i / 36)) * 9));
      await fino(frame + 1);
    }
    await drag.up();
    await fino(507);
    await mostra(SchermataHome(gioco: g));
    suono('firma');
    await fino(600);
    File('${cartella.path}/eventi.txt').writeAsStringSync(eventi.join('\n'));
  } finally {
    await t.runAsync(() async {
      await encoder.stdin.close();
      final rc = await encoder.exitCode;
      expect(rc, 0, reason: errori.toString());
    });
  }
}
