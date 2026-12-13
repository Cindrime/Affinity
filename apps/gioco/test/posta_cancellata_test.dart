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
}
