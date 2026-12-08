// Pubblicità gentili (8/12/2026): le regole degli annunci tra le partite e i valori dal server.
import 'package:affinity/servizi/pubblicita.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final ora = DateTime(2026, 12, 30, 18);
  const accesi = RegolePubblicita(guadagni: true, interstiziali: true, interstizialiDal: '2026-12-21');
  String? motivo(RegolePubblicita r,
          {int partite = 5, DateTime? ultimo, int oggi = 0, bool dopoVideo = false, bool senza = false, bool plus = false, int giorniDaPrimo = 30}) =>
      Pubblicita.motivoNo(r,
          ora: ora,
          primoAvvio: ora.subtract(Duration(days: giorniDaPrimo)),
          partiteDaUltimo: partite,
          ultimo: ultimo,
          oggi: oggi,
          dopoVideo: dopoVideo,
          senzaPubblicita: senza,
          plus: plus);

  test('al lancio niente annunci tra le partite', () {
    expect(motivo(const RegolePubblicita()), 'guadagni spenti', reason: 'interruttore generale spento di base');
    expect(motivo(const RegolePubblicita(guadagni: true)), 'spenti');
    expect(motivo(const RegolePubblicita(guadagni: true, interstiziali: true)), 'non ancora', reason: 'senza giorno di partenza');
    expect(motivo(const RegolePubblicita(guadagni: true, interstiziali: true, interstizialiDal: '2027-01-02')), 'non ancora');
  });

  test('regole gentili: 1 ogni 5 partite, 4 minuti, 3 giorni ai nuovi, salto dopo un video', () {
    expect(motivo(accesi), isNull);
    expect(motivo(accesi, partite: 4), 'poche partite');
    expect(motivo(accesi, ultimo: ora.subtract(const Duration(minutes: 3))), 'troppo presto');
    expect(motivo(accesi, ultimo: ora.subtract(const Duration(minutes: 5))), isNull);
    expect(motivo(accesi, giorniDaPrimo: 2), 'giocatore nuovo');
    expect(motivo(accesi, dopoVideo: true), 'appena visto un video');
    expect(motivo(accesi, oggi: 6), 'tetto del giorno');
    expect(motivo(accesi, senza: true), 'togli pubblicità');
    expect(motivo(accesi, plus: true), 'plus');
  });

  test('valori dal server, con limiti di sicurezza sul telefono', () {
    final r = RegolePubblicita.da({'interstiziali': true, 'ogniPartite': 1, 'minutiTra': 0, 'videoAlGiorno': 8, 'prezzoSenzaPubblicita': '1,99 €'});
    expect(r.ogniPartite, 2);
    expect(r.minutiTra, 1);
    expect(r.videoAlGiorno, 8);
    expect(r.prezzoSenzaPubblicita, '1,99 €');
    expect(RegolePubblicita.da(r.json).json, r.json);
  });

  test('dopo una partita: conta, mostra al turno giusto, poi salta dopo un video con premio', () async {
    SharedPreferences.setMockInitialValues({'pub-primo-avvio': DateTime(2026, 1, 1).millisecondsSinceEpoch});
    final prefs = await SharedPreferences.getInstance();
    final p = Pubblicita(prefs, () async => {'guadagni': true, 'interstiziali': true, 'interstizialiDal': '2026-01-02', 'minutiTra': 1});
    await p.aggiornaRegole();
    for (var i = 0; i < 4; i++) {
      await p.dopoPartita();
      expect(p.ultimoMotivo, 'poche partite');
    }
    await p.dopoPartita();
    expect(p.ultimoMotivo, isNull, reason: 'quinta partita: annuncio');
    expect(prefs.getInt('pub-partite'), 0);
    // un video con premio, poi altre 5 partite (e abbastanza minuti): il prossimo annuncio salta
    expect(await p.guarda(), isTrue);
    await prefs.setInt('pub-ultimo', DateTime.now().subtract(const Duration(minutes: 10)).millisecondsSinceEpoch);
    for (var i = 0; i < 5; i++) {
      await p.dopoPartita();
    }
    expect(p.ultimoMotivo, 'appena visto un video');
    expect(prefs.getInt('pub-partite'), 0);
    await p.segnaSenzaPubblicita(true);
    for (var i = 0; i < 5; i++) {
      await p.dopoPartita();
    }
    expect(p.ultimoMotivo, 'togli pubblicità');
  });

  test('«Guadagni» spento: nessun video, nessun annuncio', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final p = Pubblicita(prefs, () async => {'guadagni': false, 'interstiziali': true, 'interstizialiDal': '2026-01-02'});
    await p.avvia();
    expect(p.regole.value.videoAttivi, isFalse);
    expect(Pubblicita.guadagniAccesi, isFalse);
    expect(await p.guarda(), isFalse);
    await p.dopoPartita();
    expect(p.ultimoMotivo, 'guadagni spenti');
  });
}
