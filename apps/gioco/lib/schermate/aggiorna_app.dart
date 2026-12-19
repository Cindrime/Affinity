import '../widget/scena_destinazione.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../servizi/frase_giorno.dart';
import '../servizi/lingua.dart';
import '../servizi/recensione.dart';
import '../servizi/indirizzo_server.dart';
import '../tema.dart';
import '../versione.dart';

typedef AvvisoVersione = ({String testo, bool obbligatoria});

Future<AvvisoVersione?> controllaAggiornamento(LetturaPubblica get, String? versione, String lingua) async {
  final valida = RegExp(r'^(0|[1-9][0-9]{0,8})(\.(0|[1-9][0-9]{0,8})){2}$');
  if (versione == null || !valida.hasMatch(versione)) return null;
  try {
    final r = await get('/api/versione-minima?versione=$versione');
    if (r.stato != 200) return null;
    final j = jsonDecode(utf8.decode(r.dati));
    if (j is! Map ||
        j['version'] != 1 ||
        j['attivo'] != true ||
        j['aggiorna'] != true ||
        j['testi'] is! Map ||
        j['errore'] != null) return null;
    final minima = j['minima'];
    if (minima is! String || !valida.hasMatch(minima)) return null;
    final testo = j['testi'][lingua == 'pt' ? 'pt-BR' : lingua];
    if (testo is! String || testo.trim().isEmpty) return null;
    final attuale = versione.split('.').map(int.parse).toList();
    final limite = minima.split('.').map(int.parse).toList();
    for (var i = 0; i < 3; i++) {
      if (attuale[i] != limite[i])
        return attuale[i] < limite[i] ? (testo: testo.trim(), obbligatoria: j['obbligatoria'] == true) : null;
    }
    return null;
  } catch (_) {
    return null;
  }
}

Future<AvvisoVersione?> aggiornamentoAvvio() async {
  if (kIsWeb || ![TargetPlatform.iOS, TargetPlatform.android].contains(defaultTargetPlatform)) return null;
  final versione = (await VersioneApp.installata)?.versione;
  return controllaAggiornamento((via) async {
    final r = await serverGioco().get(via, attesa: const Duration(seconds: 2));
    return (stato: r.statusCode, dati: r.bodyBytes);
  }, versione, Lingua.codice.value);
}

class AggiornaApp extends StatelessWidget {
  final String testo;
  final bool obbligatoria;
  final VoidCallback continua;
  final Future<void> Function() apri;
  const AggiornaApp(
      {super.key, required this.testo, this.obbligatoria = false, required this.continua, this.apri = Recensione.apriNegozio});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ScenaDestinazione(
                  arte: kImgArte('orizzonte'),
                  altezzaArte: MediaQuery.sizeOf(context).height < 650 ? 78 : 130,
                  simbolo: const Icon(Icons.system_update_alt, color: kOroChiaro, size: 32),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                          backgroundColor: kOroChiaro,
                          foregroundColor: kInchiostro,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        onPressed: () async {
                          try {
                            await apri();
                          } catch (_) {
                            if (context.mounted)
                              ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(content: Text(tr('Negozio non disponibile. Riprova tra poco.'))));
                          }
                        },
                        child: Text(testo, textAlign: TextAlign.center)),
                    if (!obbligatoria) ...[
                      const SizedBox(height: 12),
                      TextButton(onPressed: continua, child: Text(tr('Continua'))),
                    ],
                  ]))),
        ))),
      );
}
