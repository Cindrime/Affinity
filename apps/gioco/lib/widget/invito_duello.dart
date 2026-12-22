import 'package:flutter/material.dart';

import '../servizi/account.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

final _visti = <String>{};
bool _aperto = false;

/// Chiede al server se un amico ha invitato a un duello dal vivo e, se c'è un invito nuovo, lo mostra.
/// Restituisce il codice del duello accettato. Un invito si propone una volta sola, da qualunque pagina.
Future<String?> chiediInvitoDuello(BuildContext context, Account account, {required bool Function() ammesso}) async {
  if (_aperto || !ammesso()) return null;
  final (j, _) = await account.acc('duello-inviti');
  if (j == null || _aperto || !context.mounted || !ammesso()) return null;
  for (final x in (j['inviti'] as List? ?? const [])) {
    final codice = (x as Map)['codice'].toString(), da = x['da'].toString();
    if (!_visti.add(codice)) continue;
    _aperto = true;
    bool? si;
    try {
      si = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          title: Text(tr('Duello dal vivo'), style: serif(22)),
          content: Text(tr('@{da} ti sfida a un duello: stesso enigma, vince chi trova prima la parola.', {'da': da}),
              style: const TextStyle(color: kTesto, height: 1.4)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Rifiuta'), style: TextStyle(color: kSmorto))),
            SizedBox(width: 120, child: PulsanteOro(tr('Accetta'), altezza: 42, dimensione: 15, onTap: () => Navigator.pop(c, true))),
          ],
        ),
      );
    } finally {
      _aperto = false;
    }
    if (si == true) return codice;
    account.acc('duello-rifiuta', {'codice': codice});
    return null;
  }
  return null;
}
