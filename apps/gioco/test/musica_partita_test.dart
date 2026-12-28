import 'package:affinity/schermate/partita.dart';
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/effetti.dart';
import 'package:affinity/tema.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motore_gioco/motore_gioco.dart';

import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    AspettoRemoto.imposta();
    Effetti.musica = true;
  });

  test(
      'Il record porta il secondo strato. Lettura, stallo e vittoria lo chiudono',
      () {
    final m = Effetti.iniziaPartita();
    expect(Effetti.obiettivoPartita, (caldo: 0.0, livello: .84));
    m.tentativo(85);
    final record = Effetti.obiettivoPartita;
    expect(record.caldo, .78);
    m.indizio();
    expect(Effetti.obiettivoPartita, (caldo: 0.0, livello: .68));
    m.tentativo(85);
    expect(Effetti.obiettivoPartita, record);
    m.tentativo(85);
    expect(Effetti.obiettivoPartita.caldo, lessThan(record.caldo));
    m.tentativo(85);
    m.tentativo(85);
    expect(Effetti.obiettivoPartita.caldo, 0);
    m.tentativo(95);
    expect(Effetti.obiettivoPartita, (caldo: 1.0, livello: 1.0));
    m.concludi(vittoria: true);
    m.tentativo(96);
    expect(Effetti.obiettivoPartita, (caldo: 0.0, livello: 1.0));
  });

  test(
      'La vecchia partita non può azzerare il nuovo round. La musica resta spenta',
      () {
    Effetti.musica = false;
    final a = Effetti.iniziaPartita(migliore: 80);
    final b = Effetti.iniziaPartita(secondi: 15);
    a.concludi();
    a.tentativo(97);
    expect(Effetti.obiettivoPartita.caldo, .35);
    b.tempo(6);
    expect(Effetti.obiettivoPartita.caldo, .68);
    b.indizio();
    expect(Effetti.obiettivoPartita.caldo, 0);
    b.tempo(3);
    b.indizio();
    expect(Effetti.obiettivoPartita.caldo, 1);
    expect(Effetti.musica, isFalse);
    b.concludi();
  });

  test('Percussioni solo nel finale attivo e mai trascinate nella rivincita', () {
    final m = Effetti.iniziaPartita(secondi: 12);
    expect(Effetti.finaleRitmico, isFalse);
    m.tempo(10);
    expect(Effetti.finaleRitmico, isTrue);
    m.indizio();
    m.tempo(8);
    expect(Effetti.finaleRitmico, isFalse);
    m.tempo(5);
    expect(Effetti.finaleRitmico, isTrue);
    final altra = Effetti.iniziaPartita();
    m.tempo(4);
    expect(Effetti.finaleRitmico, isFalse);
    altra.tempo(7);
    m.concludi();
    expect(Effetti.finaleRitmico, isTrue);
    altra.tempo(0);
    expect(Effetti.finaleRitmico, isFalse);
    altra.concludi();
  });

  test('Con regia disattivata si conserva il mix storico per fascia', () {
    AspettoRemoto.imposta(regole: {'funzioni.musica_dinamica': false});
    final m = Effetti.iniziaPartita(secondi: 15);
    m.tentativo(61);
    m.tempo(4);
    expect(Effetti.finaleRitmico, isFalse);
    m.indizio();
    expect(Effetti.obiettivoPartita, (caldo: .53, livello: 1.0));
    m.concludi();
  });

  testWidgets(
      'Lampo usa il cronometro originale e ripristina la scena allo scadere',
      (t) async {
    t.view.physicalSize = const Size(430, 932);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final g = await preparaGioco(t);
    await t.pumpWidget(MaterialApp(
        theme: temaAffinity,
        home: SchermataPartita(
            gioco: g,
            enigma: g.catalogo.base.first,
            modo: Modo.classic,
            classica: true,
            allenamentoOffline: true,
            limite: const Duration(seconds: 21))));
    expect(Effetti.obiettivoPartita.caldo, 0);
    for (final (secondi, caldo) in [(1, .35), (8, .68), (7, 1.0), (5, 0.0)]) {
      await t.pump(Duration(seconds: secondi));
      expect(Effetti.obiettivoPartita.caldo, caldo);
    }
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
    expect(Effetti.obiettivoPartita, (caldo: 0.0, livello: 1.0));
  });
}
