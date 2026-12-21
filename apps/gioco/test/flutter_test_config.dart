import 'dart:async';

import 'package:affinity/schermate/home.dart';

/// Le prove della Home sono scritte per la Home con l'orbe (fallback dell'interruttore «Edizione Celestial»).
/// La sala Celestial ha le sue prove in test/home_celeste_test.dart, che la riaccendono.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  SchermataHome.salaCeleste = false;
  await testMain();
}
