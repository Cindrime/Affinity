import 'package:aehtra_core/aehtra_core.dart';
import 'package:flutter/foundation.dart';

/// Indirizzo del server del gioco. Sul telefono si usa il dominio principale cindrime.eu
/// (lo stesso Worker di affinity.sascau1607.workers.dev, che resta come riserva dove serve);
/// sul web la pagina parla con il server da cui è stata servita.
const kServerGioco = 'https://cindrime.eu';
const kServerRiserva = 'https://affinity.sascau1607.workers.dev';

Server serverGioco() => kIsWeb ? Server(base: Uri.base.origin) : Server(base: kServerGioco);
