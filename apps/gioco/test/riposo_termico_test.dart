import 'dart:async';
import 'package:affinity/servizi/qualita_vfx.dart';
import 'package:affinity/servizi/ritmo.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Al rientro rilegge iOS e ignora stati vecchi o incompleti',
      (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    const canale = MethodChannel('allusive/calore');
    final ponte = t.binding.defaultBinaryMessenger;
    final iniziale = Completer<Object?>();
    var letture = 0;
    ponte.setMockMethodCallHandler(canale, (chiamata) async {
      expect(chiamata.method, 'stato');
      if (++letture == 1) return iniziale.future;
      if (letture == 2) return {'termico': 0};
      return {'termico': 0, 'risparmio': false};
    });
    try {
      SharedPreferences.setMockInitialValues({});
      GraficaVfx.carica(await SharedPreferences.getInstance());
      await GraficaVfx.imposta(QualitaVfx.cinematic);
      await ponte.handlePlatformMessage(
          canale.name,
          canale.codec.encodeMethodCall(
              const MethodCall('cambiato', {'termico': 3, 'risparmio': false})),
          null);
      expect(GraficaVfx.qualita.value, QualitaVfx.eco);
      iniziale.complete({'termico': 0, 'risparmio': false});
      await t.pump();
      expect(GraficaVfx.qualita.value, QualitaVfx.eco);
      for (final attesa in [QualitaVfx.eco, QualitaVfx.cinematic]) {
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        await t.pump();
        expect(GraficaVfx.qualita.value, attesa);
      }
      expect(letture, 3);
    } finally {
      ponte.setMockMethodCallHandler(canale, null);
      debugDefaultTargetPlatformOverride = null;
      GraficaVfx.simula();
      await GraficaVfx.imposta(QualitaVfx.standard);
    }
  });

  testWidgets('Il solo video va a riposo senza far avanzare il ciclo grafico',
      (t) async {
    Ritmo.avvia();
    Ritmo.tocco();
    Ritmo.registraVideo();
    try {
      final prima = Ritmo.secondi;
      await t.pump(Ritmo.riposo + const Duration(milliseconds: 100));
      expect(Ritmo.sveglio.value, isFalse);
      expect(Ritmo.secondi, prima);
      Ritmo.tocco();
      expect(Ritmo.sveglio.value, isTrue);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      expect(Ritmo.sveglio.value, isFalse);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    } finally {
      Ritmo.rimuoviVideo();
    }
  });

  testWidgets(
      'Il caricamento non richiede un frame a ogni refresh dello schermo',
      (t) async {
    await t.pumpWidget(const Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(data: MediaQueryData(), child: AttesaCeleste())));
    await t.pump(const Duration(milliseconds: 200));
    expect(t.binding.transientCallbackCount, 0);
    GraficaVfx.simula(calore: 2);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pumpWidget(const SizedBox.shrink());
    GraficaVfx.simula();
  });
}
