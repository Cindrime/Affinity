import 'package:affinity/servizi/messaggio_servizio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Il messaggio del duello non espone dettagli del gateway', () {
    const rete = 'Nessuna connessione con il server. Riprova tra poco.';
    expect(
        messaggioServizio(
            '$rete\n[HTTP 400 · FormatException: Unexpected EOF]'),
        rete);
    for (final errore in [
      '502',
      'Risposta non valida · FormatException: Unexpected EOF',
      'Remote error: <html lang="it">',
      {'stack': 'dettaglio tecnico'},
    ]) {
      expect(messaggioServizio(errore), 'Errore del server.');
    }
    const invito = 'Invito già accettato.';
    expect(messaggioServizio(invito), invito);
  });
}
