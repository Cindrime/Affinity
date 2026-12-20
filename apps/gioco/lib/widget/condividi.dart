import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../servizi/lingua.dart';

/// Apre il pannello «Condividi» del telefono. Su iPhone/iPad serve sapere da dove parte
/// (sharePositionOrigin), altrimenti il pannello non si apre. Se qualcosa va storto,
/// il testo viene copiato e lo si può incollare dove si vuole.
Future<void> condividi(BuildContext context, String testo, {Future<Uint8List> Function()? immagine}) async {
  final box = context.findRenderObject() as RenderBox?;
  final origine = box == null || !box.hasSize ? const Rect.fromLTWH(0, 0, 1, 1) : box.localToGlobal(Offset.zero) & box.size;
  final messenger = ScaffoldMessenger.maybeOf(context);
  // senza un'immagine il pannello di iOS mostrava un'icona generica a griglia (build 685): ogni
  // condivisione porta almeno la «A» di Allusive, che fa da anteprima
  immagine ??= _logo;
  try {
    final png = XFile.fromData(await immagine(), mimeType: 'image/png', name: 'Allusive.png');
    await Share.shareXFiles([png], fileNameOverrides: ['Allusive.png'], text: testo, sharePositionOrigin: origine);
    return;
  } catch (_) { /* Il canale testuale resta disponibile anche senza allegati. */ }
  try {
    await Share.share(testo, sharePositionOrigin: origine);
  } catch (_) {
    await Clipboard.setData(ClipboardData(text: testo));
    messenger?.showSnackBar(SnackBar(content: Text(tr('Testo copiato: incollalo dove vuoi'))));
  }
}

/// La «A» di Allusive su fondo scuro (logo fisso del gioco), per l'anteprima delle condivisioni.
const kLogoCondividi = 'assets/grafica/marchio/a_condividi.png';

Future<Uint8List> _logo() async => (await rootBundle.load(kLogoCondividi)).buffer.asUint8List();

/// Stesso formato della pagina pubblica in eco/daily_scheda.js.
/// Il risultato resta condivisibile anche offline, senza inviare i tentativi.
String? linkSchedaDaily({
  required bool attiva,
  required String lingua,
  required String id,
  required bool risolta,
  required int indizi,
  String? giorno,
}) {
  final l = lingua == 'pt' ? 'pt-BR' : lingua;
  if (!attiva || !const {'it', 'en', 'es', 'fr', 'de', 'pt-BR'}.contains(l) ||
      !RegExp(r'^[\w-][\w.-]{0,79}$').hasMatch(id) ||
      indizi < 1 || indizi > 5) return null;
  if (giorno != null) {
    final d = DateTime.tryParse('${giorno}T00:00:00Z');
    if (d == null || d.toIso8601String().split('T').first != giorno) return null;
  }
  final url = 'https://cindrime.eu/daily/scheda/$l/$id/${risolta ? 1 : 0}/$indizi';
  return giorno == null ? url : '$url?giorno=$giorno';
}
