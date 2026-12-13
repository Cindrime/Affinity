// Cambio d'ora e fusi orari (dicembre 2026): premio di accesso, serie del Daily e promemoria del Daily.
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/servizi/missioni.dart';
import 'package:affinity/servizi/notifiche.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();

  test('ieri e giorniTra contano giorni di calendario, anche a cavallo del cambio d\'ora', () {
    expect(Progressi.ieri(DateTime(2027, 3, 29, 0, 30)), '2027-03-28');
    expect(Progressi.ieri(DateTime(2027, 3, 1)), '2027-02-28');
    expect(Progressi.ieri(DateTime(2027, 1, 1)), '2026-12-31');
    expect(Progressi.ieri(DateTime(2027, 11, 1, 0, 5)), '2027-10-31');
    expect(Progressi.giorniTra('2027-03-28', '2027-03-29'), 1);
    expect(Progressi.giorniTra('2027-03-27', '2027-03-29'), 2);
    expect(Progressi.giorniTra('2027-10-31', '2027-11-01'), 1);
    expect(Progressi.giorniTra('2026-12-31', '2027-01-30'), 30);
  });

  test('premio di accesso: subito dopo mezzanotte il secondo giorno vale 15 e un giorno saltato riparte da 10', () async {
    SharedPreferences.setMockInitialValues({});
    final pr = Progressi(await SharedPreferences.getInstance());
    pr.accessoUltimo = '2027-03-28';
    pr.accessoSerie = 1;
    final adesso = DateTime(2027, 3, 29, 0, 30);
    expect(Obiettivi.accessoDiOggi(pr, adesso), 2);
    expect(Obiettivi.premiAccesso[Obiettivi.accessoDiOggi(pr, adesso)! - 1], 15);
    pr.accessoUltimo = '2027-03-27';
    expect(Obiettivi.accessoDiOggi(pr, adesso), 1);
    pr.accessoUltimo = '2027-03-29';
    expect(Obiettivi.accessoDiOggi(pr, adesso), isNull);
  });

  test('promemoria del Daily: alle 19 nel fuso del giocatore, mai di notte', () {
    final adesso = DateTime.utc(2026, 12, 13, 12); // 13:00 a Roma, 21:00 a Tokyo, 7:00 a New York
    for (final nome in ['Europe/Rome', 'Asia/Tokyo', 'America/New_York', 'America/Sao_Paulo', 'Australia/Sydney']) {
      final luogo = tz.getLocation(nome);
      final q = Notifiche.prossimoPromemoria(luogo, 19, adesso: adesso);
      expect(q.location.name, nome);
      expect(q.hour, 19, reason: nome);
      expect(q.isAfter(tz.TZDateTime.from(adesso, luogo)), isTrue, reason: nome);
      expect(q.difference(adesso) <= const Duration(hours: 24), isTrue, reason: nome);
    }
    // a Tokyo le 19 di oggi sono passate: domani alle 19 di Tokyo (prima era alle 19 di Roma = 3 di notte)
    final tokyo = Notifiche.prossimoPromemoria(tz.getLocation('Asia/Tokyo'), 19, adesso: adesso);
    expect([tokyo.day, tokyo.hour], [14, 19]);
    // un orario notturno salvato da una versione vecchia diventa le 19
    for (final o in [0, 3, 7, 22, 23]) {
      expect(Notifiche.oraSicura(o), 19);
    }
    for (final o in [8, 12, 19, 21]) {
      expect(Notifiche.oraSicura(o), o);
    }
    expect(Notifiche.oraSicura(null), 19);
    // anche nel giorno del cambio d'ora resta alle 19 locali
    final cambio = Notifiche.prossimoPromemoria(tz.getLocation('Europe/Rome'), 19, adesso: DateTime.utc(2027, 3, 28, 1));
    expect([cambio.day, cambio.hour], [28, 19]);
  });

  test('senza nome del fuso si sceglie un fuso con lo stesso scarto (Roma se coincide)', () {
    final inverno = DateTime.utc(2026, 12, 13, 12);
    expect(Notifiche.fusoDaScarto(const Duration(hours: 1), adesso: inverno).name, 'Europe/Rome');
    final ny = Notifiche.fusoDaScarto(const Duration(hours: -5), adesso: inverno);
    expect(ny.timeZone(inverno.millisecondsSinceEpoch).offset, -5 * 3600 * 1000);
    final q = Notifiche.prossimoPromemoria(ny, 19, adesso: inverno);
    expect(q.toUtc().hour, 0, reason: '19:00 a UTC-5 = mezzanotte UTC');
  });
}
