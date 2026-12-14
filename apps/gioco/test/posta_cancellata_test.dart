// Una lettera cancellata dalla Posta non deve tornare, nemmeno se rientra da un'altra strada
// (bug build 686, 13/12/2026: «La tua settimana» cancellata ricomparsa come NUOVA).
import 'dart:convert';
import 'package:affinity/servizi/posta.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('lettera cancellata non torna, anche se rimessa nella casella a mano', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final l = Lettera(id: 'settimana-2026-12-07', tipo: 'settimana', titolo: 'La tua settimana', testo: 'x');
    await Posta.aggiungi(p, l);
    expect(Posta.tutte(p), hasLength(1));
    await Posta.elimina(p, l.id);
    expect(Posta.tutte(p), isEmpty);
    // la lettera rientra nella casella (unione dati account): non deve vedersi
    await p.setString('affinity-posta', jsonEncode([l.toJson()]));
    expect(Posta.tutte(p), isEmpty);
    expect(Posta.nonLette(p), 0);
    await Posta.aggiungi(p, l);
    expect(Posta.tutte(p), isEmpty);
  });

  // Bug 14/12/2026 (build 692): con la memoria del telefono ripartita da zero le lettere cancellate tornavano
  // come NUOVA. L'elenco arriva dall'account e le toglie anche se sono già nella casella.
  test('le cancellate arrivate dall\'account tolgono le lettere e bloccano quelle future', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final benvenuto = Lettera(id: 'regalo-benvenuto-v1', tipo: 'avviso', titolo: 'Un messaggio da Allusive', testo: 'x');
    final settimana = Lettera(id: 'settimana-2026-12-14', tipo: 'settimana', titolo: 'La tua settimana', testo: 'y');
    final daily = Lettera(id: 'regalo-daily-2026-12-14', tipo: 'avviso', titolo: 'Un messaggio da Allusive', testo: 'z');
    await Posta.aggiungi(p, benvenuto);
    await Posta.aggiungi(p, settimana);
    expect(Posta.nonLette(p), 2);
    await Posta.unisciCancellate(p, ['regalo-benvenuto-v1', 'settimana-2026-12-14', 'regalo-daily-2026-12-14']);
    expect(Posta.tutte(p), isEmpty);
    expect(Posta.nonLette(p), 0);
    // la casella salvata non le tiene più
    expect(p.getString('affinity-posta'), '[]');
    await Posta.aggiungi(p, daily);
    await Posta.aggiungi(p, settimana);
    expect(Posta.tutte(p), isEmpty);
    expect(Posta.cancellate(p), containsAll(['regalo-benvenuto-v1', 'settimana-2026-12-14', 'regalo-daily-2026-12-14']));
    // unire di nuovo lo stesso elenco non crea doppioni
    await Posta.unisciCancellate(p, ['regalo-benvenuto-v1']);
    expect(p.getStringList('affinity-posta-cancellate'), hasLength(3));
  });

  test('una lettera con l\'ora del server la tiene', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    final arrivo = DateTime.utc(2026, 12, 13, 23, 20).toLocal();
    await Posta.aggiungi(p, Lettera(id: 'regalo-a', tipo: 'avviso', titolo: 't', testo: 'x', quando: arrivo));
    expect(Posta.tutte(p).single.quando, arrivo);
  });
}
