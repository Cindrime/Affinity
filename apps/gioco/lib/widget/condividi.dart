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

/// Il titolo completo è tradotto, senza inserire frammenti italiani.
String percorsoDaily({
  required bool risolta,
  required List<double> valori,
  required int indizi,
  required String link,
}) {
  final nodi = [
    for (final n in valori)
      if (n == 100) '✦'
      else if (n >= 75) '◆'
      else if (n >= 40) '◇'
      else '·',
  ];
  return [
    risolta ? tr('Allusive · Daily risolto') : tr('Allusive · Daily non risolto'),
    tr('{tentativi} tentativi · {indiziUsati} indizi',
        {'tentativi': valori.length, 'indiziUsati': indizi}),
    for (var i = 0; i < nodi.length; i += 8)
      nodi.skip(i).take(8).join('─'),
    link,
  ].join('\n');
}

/// La soluzione potrebbe essere corta, una forma composta o contenere
/// punteggiatura. Un simbolo fisso evita di suggerirne anche la lunghezza.
String oscuraSoluzione(String testo, Iterable<String> forme) {
  final parole = forme.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList()
    ..sort((a, b) => b.length.compareTo(a.length));
  if (parole.isEmpty) return testo;
  final alternative = parole.map((s) {
    final forma = RegExp.escape(s).replaceAll(RegExp("[’']"), "[’']");
    return s.length > 2 ? forma : r'(?<![\p{L}\p{M}])' + forma + r'(?![\p{L}\p{M}])';
  }).join('|');
  return testo.replaceAll(RegExp(alternative, unicode: true, caseSensitive: false), '✦✦✦');
}
