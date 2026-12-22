// Importa file JSON nel pannello admin (14/12/2026, richiesta di Andrei): enigmi o casi Detective
// caricati a mano entrano direttamente nella coda «Da approvare». Il server (rotta
// /api/gestione/importa-json) usa gli stessi controlli dell'import dei 35 enigmi e dei casi.
import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../servizi/dati.dart';
import '../tema.dart';

/// Tasto «Importa file JSON»; sparisce se l'interruttore del pannello è spento.
class TastoImportaJson extends StatefulWidget {
  final Gioco gioco;
  /// 'enigmi' oppure 'casi'.
  final String tipo;
  /// Chiamato dopo un import andato a buon fine, per ricaricare l'elenco.
  final VoidCallback onFatto;
  const TastoImportaJson({super.key, required this.gioco, required this.tipo, required this.onFatto});
  @override
  State<TastoImportaJson> createState() => _TastoImportaJsonState();
}

class _TastoImportaJsonState extends State<TastoImportaJson> {
  bool _attivo = true, _occupato = false;

  @override
  void initState() {
    super.initState();
    widget.gioco.account.gestione('importa-json-attivo').then((r) {
      if (mounted && r.$1 != null) setState(() => _attivo = r.$1!['attivo'] != false);
    });
  }

  Future<String?> _leggiFile() async {
    final r = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: const ['json', 'txt'], withData: true);
    final f = r?.files.single;
    if (f == null) return null;
    final byte = f.bytes;
    if (byte == null) throw 'Non riesco a leggere il file.';
    return utf8.decode(byte, allowMalformed: true);
  }

  Future<void> _avvia() async {
    final scelta = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(widget.tipo == 'enigmi' ? 'Importa enigmi (file JSON)' : 'Importa casi Detective (file JSON)', style: const TextStyle(color: kTesto)),
        children: [
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'file'), child: const Text('Scegli un file…', style: TextStyle(color: kOroChiaro))),
          SimpleDialogOption(onPressed: () => Navigator.pop(ctx, 'incolla'), child: const Text('Incolla dagli appunti', style: TextStyle(color: kOroChiaro))),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 8, 24, 8),
            child: Text('Finisce nella coda «Da approvare»: non va ai giocatori finché non lo approvi.', style: TextStyle(color: kSmorto, fontSize: 12)),
          ),
        ],
      ),
    );
    if (scelta == null || !mounted) return;
    setState(() => _occupato = true);
    String? testo;
    try {
      testo = scelta == 'file' ? await _leggiFile() : (await Clipboard.getData(Clipboard.kTextPlain))?.text;
    } catch (_) {
      if (!mounted) return;
      setState(() => _occupato = false);
      _msg('Non riesco a leggere il contenuto. Riprova.', errore: true);
      return;
    }
    if (!mounted) return;
    if (testo == null || testo.trim().isEmpty) {
      setState(() => _occupato = false);
      if (scelta == 'incolla' || testo != null) {
        _msg(scelta == 'incolla' ? 'Nessun testo negli appunti.' : 'Il file è vuoto.', errore: true);
      }
      return;
    }
    Object? dati;
    try {
      dati = jsonDecode(testo.trim().replaceFirst('﻿', ''));
    } catch (e) {
      if (mounted) {
        setState(() => _occupato = false);
        _msg('Il contenuto non è un JSON valido (controlla virgole e parentesi).', errore: true);
      }
      return;
    }
    final (j, e) = await widget.gioco.account.gestione('importa-json', {'tipo': widget.tipo, 'dati': dati});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (e != null || j == null) {
      _msg(e ?? 'Importazione non riuscita.', errore: true);
      return;
    }
    await _esito(j);
    if (mounted && (j['salvati'] as num? ?? 0) > 0) widget.onFatto();
  }

  void _msg(String t, {bool errore = false}) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(t), backgroundColor: errore ? const Color(0xFF5A1F2A) : const Color(0xFF141832)));

  Future<void> _esito(Map<String, dynamic> j) {
    final scartati = [for (final x in j['scartati'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final salvati = (j['salvati'] as num? ?? 0).toInt(), ricevuti = (j['ricevuti'] as num? ?? 0).toInt();
    final cosa = widget.tipo == 'enigmi' ? 'enigmi' : 'casi';
    final extra = widget.tipo == 'casi' && (j['traduzioni'] as num? ?? 0) > 0 ? ' (di cui ${j['traduzioni']} traduzioni collegate)' : '';
    return showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text('$salvati su $ricevuti $cosa salvati', style: const TextStyle(color: kTesto)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(shrinkWrap: true, children: [
            Text(salvati > 0 ? 'Sono nella coda «Da approvare»$extra.' : 'Nessuno è stato salvato.', style: const TextStyle(color: kTesto)),
            if (scartati.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Scartati: ${scartati.length}', style: const TextStyle(color: Color(0xFFFFC46B), fontWeight: FontWeight.w600)),
              for (final s in scartati)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text('• ${s['nome'] ?? '?'}: ${s['motivo'] ?? ''}', style: const TextStyle(color: kSmorto, fontSize: 13)),
                ),
            ],
          ]),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Ok'))],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_attivo) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        onPressed: _occupato ? null : _avvia,
        avatar: _occupato
            ? const SizedBox(width: 16, height: 16, child: AttesaCeleste(lato: 16, colore: kOroChiaro))
            : const Icon(Icons.upload_file_rounded, size: 18, color: kOroChiaro),
        label: const Text('Importa file JSON'),
        labelStyle: const TextStyle(color: kTesto, fontWeight: FontWeight.w600),
        backgroundColor: const Color(0xFF141832),
        side: const BorderSide(color: Color(0xFF8A7049)),
      ),
    );
  }
}
