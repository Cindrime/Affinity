import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tema.dart';
import '../versione.dart';
import 'dati.dart';
import 'lingua.dart';

/// «Invia un parere» (dicembre 2026): voto da 1 a 5 stelle, testo libero e, se si vuole, la foto di una schermata.
/// Arriva nel pannello admin (Pareri dei giocatori) con lingua, modello di iPhone e versione dell'app.
///
/// Volutamente separato dalla recensione dell'App Store (servizi/recensione.dart): il voto dato qui
/// non decide mai chi vede la finestra di Apple (Apple e Google vietano di filtrare le recensioni).
class Parere {
  Parere._();

  /// Partite giocate prima che compaia (una sola volta) l'invito in fondo alla fine partita.
  static const partitePerInvito = 5;
  static const _chiaveInvito = 'parere-invito-visto';
  static const _canale = MethodChannel('allusive/calore');

  /// Vero se l'invito va mostrato adesso: dalla quinta partita in poi, mai visto prima.
  static bool invitoDaMostrare(SharedPreferences prefs, int partite) =>
      partite >= partitePerInvito && !(prefs.getBool(_chiaveInvito) ?? false);

  /// Da chiamare appena l'invito compare: non tornerà più.
  static Future<void> invitoVisto(SharedPreferences prefs) => prefs.setBool(_chiaveInvito, true);

  /// Codice del modello (es. iPhone16,2) e versione di iOS, dal plugin del gioco.
  static Future<Map<String, String>> _telefono() async {
    if (kIsWeb || !Platform.isIOS) return {};
    try {
      final m = await _canale.invokeMapMethod<String, Object?>('modello').timeout(const Duration(seconds: 2));
      return {'modello': '${m?['codice'] ?? ''}', 'ios': '${m?['ios'] ?? ''}'};
    } catch (_) {
      return {};
    }
  }

  static String get _sistema {
    if (kIsWeb) return 'web';
    final v = Platform.operatingSystemVersion;
    return '${Platform.operatingSystem} ${v.length > 40 ? v.substring(0, 40) : v}';
  }

  /// Per le prove: risposta del server al posto della chiamata vera.
  @visibleForTesting
  static Future<String?> Function(Map<String, dynamic> dati)? inviaPerProva;

  /// Apre il riquadro. Restituisce vero se il parere è partito.
  static Future<bool> apri(BuildContext context, Gioco g, {String dove = ''}) async {
    final dati = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const RiquadroParere(),
    );
    if (dati == null || !context.mounted) return false;
    final versione = await VersioneApp.installata;
    final corpo = {
      ...dati,
      'dove': dove,
      'versione': versione?.completa ?? 'sconosciuta',
      'sistema': _sistema,
      'dispositivo': g.prefs.getString('aehtra-dispositivo') ?? '',
      ...await _telefono(),
    };
    final String? errore;
    if (inviaPerProva != null) {
      errore = await inviaPerProva!(corpo);
    } else {
      final (_, e) = await g.account.acc('parere', corpo);
      errore = e;
    }
    if (!context.mounted) return errore == null;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(errore ?? tr('Grazie! Il tuo parere è arrivato: lo leggiamo tutto.')),
    ));
    return errore == null;
  }
}

/// Il riquadro con le stelle, il testo e la foto. Si chiude con i dati da mandare (o null se si annulla).
class RiquadroParere extends StatefulWidget {
  /// Per le prove: foto già scelta, senza aprire la galleria.
  final Uint8List? fotoProva;
  const RiquadroParere({super.key, this.fotoProva});
  @override
  State<RiquadroParere> createState() => _RiquadroParereState();
}

class _RiquadroParereState extends State<RiquadroParere> {
  int _stelle = 0;
  final _testo = TextEditingController();
  Uint8List? _foto;
  bool _caricoFoto = false;

  @override
  void initState() {
    super.initState();
    _foto = widget.fotoProva;
    _testo.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _testo.dispose();
    super.dispose();
  }

  bool get _pronto => _stelle > 0 || _testo.text.trim().length >= 3;

  Future<void> _scegliFoto() async {
    setState(() => _caricoFoto = true);
    try {
      // ridotta sul telefono: abbastanza per leggere la schermata, leggera da mandare
      final x = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 1080, maxHeight: 1920, imageQuality: 60);
      if (x != null) {
        final b = await x.readAsBytes();
        if (b.length > 650000) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('La foto è troppo grande: prova con un\'altra schermata.'))));
        } else if (mounted) {
          setState(() => _foto = b);
        }
      }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Non riesco ad aprire le foto.'))));
    } finally {
      if (mounted) setState(() => _caricoFoto = false);
    }
  }

  static List<String> get _frasiStelle => ['', tr('Non mi piace'), tr('Così così'), tr('Carino'), tr('Mi piace'), tr('Lo adoro!')];

  @override
  Widget build(BuildContext context) {
    final basso = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: basso > 0 ? basso + 16 : 0),
      child: Container(
        key: const ValueKey('riquadro-parere'),
        decoration: BoxDecoration(
          color: const Color(0xFF1C1838),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border.all(color: const Color(0xFF6E5DB0)),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Center(child: Container(width: 42, height: 4, decoration: BoxDecoration(color: const Color(0xFF6E5DB0), borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 14),
            Text(tr('Invia un parere'), textAlign: TextAlign.center, style: serif(24)),
            const SizedBox(height: 6),
            Text(tr('Cosa ti piace di Allusive e cosa cambieresti? Lo leggiamo tutto, davvero.'),
                textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, height: 1.35)),
            const SizedBox(height: 14),
            Semantics(
              label: tr('Voto'),
              value: _stelle == 0 ? null : tr('{n} stelle su 5', {'n': _stelle}),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (var i = 1; i <= 5; i++)
                  IconButton(
                    key: ValueKey('parere-stella-$i'),
                    tooltip: tr('{n} stelle su 5', {'n': i}),
                    iconSize: 38,
                    onPressed: () => setState(() => _stelle = i),
                    icon: Icon(i <= _stelle ? Icons.star_rounded : Icons.star_outline_rounded, color: i <= _stelle ? kArancio : const Color(0xFF6E5DB0)),
                  ),
              ]),
            ),
            SizedBox(
              height: 20,
              child: Text(_stelle == 0 ? '' : _frasiStelle[_stelle], textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('parere-testo'),
              textInputAction: TextInputAction.newline,
              scrollPadding: const EdgeInsets.all(24),
              controller: _testo,
              maxLines: 5,
              minLines: 3,
              maxLength: 1500,
              style: const TextStyle(color: kTesto),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF15122C),
                hintText: tr('Scrivi qui il tuo parere (facoltativo)'),
                hintStyle: const TextStyle(color: Color(0xFF8D86AB)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            if (_foto != null)
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.memory(_foto!, width: 64, height: 96, fit: BoxFit.cover)),
                const SizedBox(width: 12),
                Expanded(child: Text(tr('Foto della schermata allegata'), style: const TextStyle(color: kTesto))),
                IconButton(
                  key: const ValueKey('parere-togli-foto'),
                  tooltip: tr('Togli la foto'),
                  onPressed: () => setState(() => _foto = null),
                  icon: const Icon(Icons.close_rounded, color: kSmorto),
                ),
              ])
            else
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const ValueKey('parere-foto'),
                  onPressed: _caricoFoto ? null : _scegliFoto,
                  icon: const Icon(Icons.add_photo_alternate_outlined, color: kCiano),
                  label: Text(tr('Aggiungi una foto della schermata'), style: const TextStyle(color: kCiano)),
                ),
              ),
            const SizedBox(height: 4),
            Text(tr('Insieme al parere mandiamo solo lingua, modello del telefono e versione del gioco, per capire meglio i problemi.'),
                style: const TextStyle(color: kSmorto, fontSize: 11.5, height: 1.3)),
            const SizedBox(height: 14),
            FilledButton(
              key: const ValueKey('parere-invia'),
              style: FilledButton.styleFrom(
                backgroundColor: kOro,
                foregroundColor: const Color(0xFF21132A),
                disabledBackgroundColor: const Color(0xFF3A2E6E),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              onPressed: _pronto
                  ? () => Navigator.pop(context, {
                        if (_stelle > 0) 'stelle': _stelle,
                        'testo': _testo.text.trim(),
                        if (_foto != null) 'foto': base64Encode(_foto!),
                      })
                  : null,
              child: Text(tr('Invia'), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Invito discreto in fondo alla fine partita, una volta sola dalla quinta partita: «Ti piace Allusive?».
class InvitoParere extends StatefulWidget {
  final VoidCallback onApri;
  const InvitoParere({super.key, required this.onApri});
  @override
  State<InvitoParere> createState() => _InvitoParereState();
}

class _InvitoParereState extends State<InvitoParere> {
  bool _chiuso = false;
  @override
  Widget build(BuildContext context) {
    if (_chiuso) return const SizedBox.shrink();
    return Container(
      key: const ValueKey('invito-parere'),
      decoration: BoxDecoration(
        color: const Color(0xCC1B1738),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF6E5DB0)),
      ),
      child: Row(children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() => _chiuso = true);
              widget.onApri();
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
              child: Row(children: [
                const Icon(Icons.favorite_border_rounded, color: kArancio, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(TextSpan(children: [
                    TextSpan(text: '${tr('Ti piace Allusive?')} ', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                    TextSpan(text: tr('Dicci cosa ne pensi'), style: const TextStyle(color: kCiano, decoration: TextDecoration.underline, decorationColor: kCiano)),
                  ])),
                ),
              ]),
            ),
          ),
        ),
        IconButton(
          key: const ValueKey('invito-parere-chiudi'),
          tooltip: tr('Chiudi'),
          onPressed: () => setState(() => _chiuso = true),
          icon: const Icon(Icons.close_rounded, color: kSmorto, size: 20),
        ),
      ]),
    );
  }
}
