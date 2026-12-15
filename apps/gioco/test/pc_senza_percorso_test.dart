// Web da PC (15/12/2026, Andrei): chi gioca dal sito su un computer (streamer) non ha il blocco dei
// dieci enigmi di Solo; l'app iPhone sì. L'interruttore admin «funzioni.pc_senza_percorso» spento
// rimette il blocco anche sul PC.
import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/schermate/allenamento.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:flutter_test/flutter_test.dart';
import 'classica_indizi_test.dart' show preparaGioco;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(() {
    Gioco.pcPerProva = null;
    AspettoRemoto.imposta();
  });

  testWidgets('Blocco dei dieci enigmi: sì sul telefono, no sul PC, sì sul PC con interruttore spento', (tester) async {
    final g = await preparaGioco(tester);
    expect(g.prossimoSolo, isNotNull, reason: 'giocatore nuovo: Solo ancora da fare');

    Gioco.pcPerProva = false; // app iPhone o sito da telefono
    expect(g.percorsoBloccato, isTrue);

    Gioco.pcPerProva = true; // sito da Windows/Mac/Linux
    expect(g.percorsoBloccato, isFalse);
    expect(g.prossimoSolo, isNotNull, reason: 'il Solo resta giocabile, solo non blocca più');

    AspettoRemoto.imposta(regole: {'funzioni.pc_senza_percorso': false});
    expect(g.percorsoBloccato, isTrue);
  });

  test('Fuori dal browser (app iPhone, prove) non si è mai «su PC»', () {
    expect(Gioco.suPc, isFalse);
  });

  testWidgets('Prima parola in italiano: «mare» ha la sua percentuale (prima «manca dal dizionario»)', (tester) async {
    final g = await preparaGioco(tester);
    final a = valutaAllenamento(g.sasd, primoEnigma, 'mare');
    expect(a.percentuale, isNotNull);
    expect(a.percentuale!, greaterThan(0));
    expect(valutaAllenamento(g.sasd, primoEnigma, 'spiaggia').esatta, isTrue);
  });
}
