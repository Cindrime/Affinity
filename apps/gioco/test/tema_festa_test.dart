import 'package:affinity/servizi/aspetto_remoto.dart';
import 'package:affinity/servizi/tema_festa.dart';
import 'package:affinity/widget/particelle_festa.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _tema(String id, {required DateTime dal, required DateTime al, int priorita = 10, String effetto = 'neve'}) => {
      'id': id, 'nome': id, 'dal': dal.toUtc().toIso8601String(), 'al': al.toUtc().toIso8601String(), 'priorita': priorita,
      'luce': '#E0434F', 'accento': '#F2C879', 'effetto': {'tipo': effetto, 'colore': '#EAF6FF'},
      'immagini': {'scena_osservatorio': 'aaaaaaaaaaaaaaaaaaaaaaaa', 'medaglione_solo': 'bbbbbbbbbbbbbbbbbbbbbbbb'},
    };

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final ora = DateTime.now();
  final ieri = ora.subtract(const Duration(days: 1)), domani = ora.add(const Duration(days: 1));

  tearDown(() {
    AspettoRemoto.imposta();
    TemaFesta.acceso.value = true;
  });

  test('si sceglie il tema in corso con la priorità più alta; quelli futuri si scaricano ma non si vedono', () {
    final temi = [
      _tema('natale-2026', dal: ieri, al: domani),
      _tema('capodanno-2026', dal: ieri, al: domani, priorita: 20, effetto: 'coriandoli'),
      _tema('sanvalentino-2027', dal: domani, al: domani.add(const Duration(days: 3))),
    ];
    final immagini = TemaFesta.immaginiDa({'temi': temi});
    expect(immagini.length, 6);
    expect(immagini[TemaFesta.percorso('natale-2026', 'scena_osservatorio')], 'aaaaaaaaaaaaaaaaaaaaaaaa');
    AspettoRemoto.imposta(temi: temi, immagini: {TemaFesta.percorso('capodanno-2026', 'scena_osservatorio'): Uint8List.fromList([1])});
    final t = TemaFesta.attivo!;
    expect(t.id, 'capodanno-2026');
    expect(t.effetto, 'coriandoli');
    expect(t.luce, const Color(0xFFE0434F));
    // la grafica fatta a mano dentro l'app vince su quella del server
    expect(TemaFesta.scena('osservatorio', 'originale'), 'assets/grafica/temi/capodanno_home.jpg');
    expect(TemaFesta.scena('anfiteatro', 'originale'), 'assets/grafica/temi/capodanno_anfiteatro.jpg');
    // Anche Solo ha ora un medaglione incluso nell’app.
    expect(TemaFesta.medaglione('solo'), 'assets/grafica/temi/capodanno_medaglione_solo.png');
    expect(TemaFesta.medaglione('inesistente'), isNull);
    expect(TemaFesta.medaglione('party'), 'assets/grafica/temi/capodanno_medaglione_party.png');
  });

  test('scaduto o spento dalle impostazioni: Home di sempre', () {
    AspettoRemoto.imposta(temi: [_tema('natale-2025', dal: ora.subtract(const Duration(days: 30)), al: ieri)]);
    expect(TemaFesta.attivo, isNull);
    AspettoRemoto.imposta(temi: [_tema('natale-2026', dal: ieri, al: domani)]);
    expect(TemaFesta.attivo, isNotNull);
    TemaFesta.acceso.value = false;
    expect(TemaFesta.attivo, isNull);
  });

  testWidgets('le particelle si disegnano per ogni effetto, ferme con «Riduci movimento»', (tester) async {
    for (final tipo in ['neve', 'coriandoli', 'cuori', 'petali', 'foglie', 'stelle']) {
      await tester.pumpWidget(MediaQuery(
        data: const MediaQueryData(disableAnimations: true),
        child: ParticelleFesta(tipo: tipo, colore: Colors.white, accento: Colors.amber),
      ));
      expect(find.byType(CustomPaint), findsWidgets);
      expect(tester.takeException(), isNull);
    }
  });
}
