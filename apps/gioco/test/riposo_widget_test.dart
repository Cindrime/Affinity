import 'dart:async';
import 'dart:io';

import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:affinity/widget/particelle_festa.dart';
import 'package:affinity/widget/sfondo_animato.dart';
import 'package:affinity/widget/stemma.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';

class _Lettore extends VideoPlayerPlatform {
  int creati = 0, avvii = 0, chiusi = 0, letture = 0;
  bool? impedisce;
  bool inRiproduzione = false;
  Completer<void>? attesa;
  @override
  Future<void> init() async {}
  @override
  Future<void> setMixWithOthers(bool mixWithOthers) async {}
  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async =>
      ++creati;
  @override
  Stream<VideoEvent> videoEventsFor(int playerId) {
    // Il canale nativo resta aperto fino alla cancellazione del controller.
    final eventi = StreamController<VideoEvent>(onCancel: () async {});
    eventi.add(VideoEvent(
        eventType: VideoEventType.initialized,
        size: const Size(100, 100),
        duration: const Duration(seconds: 10)));
    return eventi.stream;
  }

  @override
  Future<void> setPreventsDisplaySleepDuringVideoPlayback(
      int playerId, bool valore) async {
    impedisce = valore;
  }

  @override
  Future<void> play(int playerId) async {
    avvii++;
    await attesa?.future;
    inRiproduzione = true;
  }

  @override
  Future<void> pause(int playerId) async {
    inRiproduzione = false;
  }

  @override
  Future<void> dispose(int playerId) async {
    chiusi++;
    inRiproduzione = false;
  }

  @override
  Future<Duration> getPosition(int playerId) async {
    letture++;
    return Duration.zero;
  }

  @override
  Future<void> setPlaybackSpeed(int playerId, double speed) async {}
  @override
  Future<void> setVolume(int playerId, double volume) async {}
  @override
  Future<void> setLooping(int playerId, bool looping) async {}
  @override
  Widget buildViewWithOptions(VideoViewOptions options) =>
      const SizedBox.expand();
}

_Lettore _installa() {
  final precedente = VideoPlayerPlatform.instance;
  final lettore = _Lettore();
  VideoPlayerPlatform.instance = lettore;
  GraficaVfx.simula();
  Ritmo.avvia();
  Ritmo.tocco();
  addTearDown(() {
    GraficaVfx.simula();
    VideoPlayerPlatform.instance = precedente;
  });
  return lettore;
}

Widget _profilo(ScrollController controller) => MaterialApp(
    home: Scaffold(
        body: SingleChildScrollView(
            controller: controller,
            child: Column(children: [
              SizedBox(
                  height: 100,
                  child: SfondoAnimato(
                      file: File('test.mp4'),
                      immagine: const SizedBox.expand(),
                      etichetta: false)),
              const SizedBox(height: 1200),
            ]))));

Future<void> _aggiorna(WidgetTester t) async {
  await t.pump();
  await t.pump();
  await t.pump();
}

void main() {
  testWidgets('Lo sfondo profilo segue lo scorrimento, i dialoghi e la riserva',
      (t) async {
    final lettore = _installa();
    final scroll = ScrollController(initialScrollOffset: 200);
    addTearDown(scroll.dispose);
    await t.pumpWidget(_profilo(scroll));
    await _aggiorna(t);
    expect(lettore.creati, 0);
    scroll.jumpTo(0);
    await _aggiorna(t);
    expect(lettore.creati, 1);
    expect(lettore.inRiproduzione, isTrue);
    expect(lettore.impedisce, isFalse);
    await t.pump(const Duration(milliseconds: 300));
    expect(lettore.letture, greaterThan(0));
    scroll.jumpTo(200);
    await _aggiorna(t);
    expect(lettore.inRiproduzione, isFalse);
    final letture = lettore.letture;
    await t.pump(const Duration(seconds: 1));
    expect(lettore.letture, letture);
    scroll.jumpTo(0);
    await _aggiorna(t);
    expect(lettore.avvii, 2);
    expect(lettore.creati, 1);
    final dialogo = showDialog<void>(
        context: t.element(find.byType(SfondoAnimato)),
        builder: (_) => const AlertDialog(content: Text('Dialogo')));
    await _aggiorna(t);
    expect(lettore.inRiproduzione, isFalse);
    Navigator.of(t.element(find.byType(AlertDialog))).pop();
    await _aggiorna(t);
    await dialogo;
    expect(lettore.inRiproduzione, isTrue);
    GraficaVfx.simula(batteriaBassa: true);
    await _aggiorna(t);
    expect(lettore.chiusi, 1);
    GraficaVfx.simula();
    await _aggiorna(t);
    expect(lettore.avvii, 4);
    t.binding.handleMemoryPressure();
    await _aggiorna(t);
    expect(lettore.chiusi, 2);
    scroll.jumpTo(200);
    await _aggiorna(t);
    scroll.jumpTo(0);
    await _aggiorna(t);
    expect(lettore.creati, 2);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Chiusura durante play, nessuna lettura tardiva del video',
      (t) async {
    final lettore = _installa()..attesa = Completer<void>();
    final scroll = ScrollController();
    addTearDown(scroll.dispose);
    await t.pumpWidget(_profilo(scroll));
    await _aggiorna(t);
    expect(lettore.avvii, 1);
    await t.pumpWidget(const SizedBox());
    expect(lettore.chiusi, 0);
    lettore.attesa!.complete();
    await _aggiorna(t);
    expect(lettore.chiusi, 1);
    await t.pump(const Duration(seconds: 1));
    expect(lettore.letture, 0);
  });

  testWidgets('Stemma e particelle rispettano la navigazione accessibile',
      (t) async {
    Widget scena(bool accessibile) => Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
            data: MediaQueryData(
                size: const Size(800, 600), accessibleNavigation: accessibile),
            child: const Stack(children: [
              ParticelleFesta(
                  tipo: 'neve', colore: Colors.white, accento: Colors.white),
              Stemma(animato: true, dati: null),
            ])));
    bool festa() => t
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .map((w) => w.painter)
        .whereType<PittoreFesta>()
        .single
        .a is CicloRitmo;
    bool stemma() => t
        .widgetList<AnimatedBuilder>(find.byType(AnimatedBuilder))
        .any((w) => w.listenable is CicloRitmo);
    await t.pumpWidget(scena(false));
    expect(festa(), isTrue);
    expect(stemma(), isTrue);
    await t.pumpWidget(scena(true));
    expect(festa(), isFalse);
    expect(stemma(), isFalse);
    await t.pumpWidget(scena(false));
    expect(festa(), isTrue);
    expect(stemma(), isTrue);
    await t.pumpWidget(const SizedBox());
  });
}
