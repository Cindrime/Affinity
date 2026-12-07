import 'package:affinity/servizi/widget_home.dart';
import 'package:flutter_test/flutter_test.dart';

/// Widget della Home dell'iPhone: cosa finisce nel widget Daily (primo indizio) e quali
/// 3 casi mostra il widget Detective.
void main() {
  test('Daily: solo il primo indizio, su una riga, mai la parola', () {
    expect(WidgetHome.indizioPerWidget(['Ha le lancette\n ma  non le mani', 'Segna le ore', 'OROLOGIO']),
        'Ha le lancette ma non le mani');
    expect(WidgetHome.indizioPerWidget(const []), '');
  });

  test('Detective: in corso, poi nuovi, poi letti; al massimo 3, solo caso-N', () {
    final elenco = [
      {'id': 'caso-9', 'titolo': 'Nove'},
      {'id': 'caso-8', 'titolo': 'Otto'},
      {'id': 'scritto-al-momento', 'titolo': 'No'},
      {'id': 'caso-7', 'titolo': 'Sette'},
      {'id': 'caso-6', 'titolo': 'Sei'},
    ];
    final casi = WidgetHome.scegliCasi(elenco, giocati: {'caso-9', 'caso-7'}, inCorso: (id: 'caso-7', titolo: ' Sette '));
    expect([for (final c in casi) '${c.id}:${c.stato}'], ['caso-7:corso', 'caso-8:nuovo', 'caso-6:nuovo']);
    expect(casi.first.titolo, 'Sette');

    final soloLetti = WidgetHome.scegliCasi(elenco, giocati: {'caso-9', 'caso-8', 'caso-7', 'caso-6'});
    expect([for (final c in soloLetti) '${c.id}:${c.stato}'], ['caso-9:letto', 'caso-8:letto', 'caso-7:letto']);

    expect(WidgetHome.scegliCasi(const []), isEmpty);
  });
}
