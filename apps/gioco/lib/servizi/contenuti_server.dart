import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../tema.dart';
import 'aspetto_remoto.dart';
import 'lingua.dart';

/// Contenuti creati dal pannello admin senza una nuova build (15/12/2026):
/// - **avvisi in Home** (regole `avviso.<id>`): riquadro con titolo, testo e tasto che apre una parte del gioco;
/// - **pagine** (regole `pagina.<id>`): schermate semplici con titoli, testi, immagini e tasti.
///
/// I testi sono nelle 6 lingue (`{"it": …, "en": …}`) oppure una sola frase. Se manca la lingua del giocatore
/// si usa l'inglese, poi l'italiano. Le date «dal»/«al» della regola decidono quando si vedono.
/// Interruttori: `funzioni.avvisi_home`, `funzioni.pagine_server`.
class ContenutiServer {
  /// Dove porta un tasto: lo imposta la Home (nomi come `detective`, `shop`, `pagina:<id>`, oppure un link https).
  static void Function(BuildContext context, String dove)? apri;

  /// Le destinazioni che il pannello propone (nome → spiegazione), le stesse che la Home sa aprire.
  static const destinazioni = <String, String>{
    'modalita': 'Modalità',
    'detective': 'Detective',
    'shop': 'Shop',
    'club': 'Club',
    'classifica': 'Classifica',
    'profilo': 'Profilo',
    'tornei': 'Competizioni (tornei e leghe)',
    'party': 'Party Mode',
    'ruota': 'Ruota delle stelle',
    'storie': 'Storie',
    'posta': 'Posta',
    'amici': 'Amici',
    'impostazioni': 'Impostazioni',
    'parere': 'Invia un parere',
  };

  static String? nellaLingua(Object? x) {
    if (x is String) return x.trim().isEmpty ? null : x.trim();
    if (x is! Map) return null;
    final l = Lingua.codice.value;
    for (final k in [l, if (l == 'pt') 'pt-BR', 'en', 'it']) {
      final v = x[k];
      if (v is String && v.trim().isNotEmpty) return v.trim();
    }
    return null;
  }

  static IconData icona(Object? nome) => switch (nome) {
        'regalo' => Icons.card_giftcard_rounded,
        'torneo' => Icons.emoji_events_rounded,
        'detective' => Icons.search_rounded,
        'festa' => Icons.celebration_rounded,
        'info' => Icons.info_outline_rounded,
        'novita' => Icons.new_releases_outlined,
        'avviso' => Icons.campaign_outlined,
        _ => Icons.auto_awesome,
      };

  static Future<void> vai(BuildContext context, String dove) async {
    if (dove.startsWith('https://')) {
      await launchUrl(Uri.parse(dove), mode: LaunchMode.inAppBrowserView);
      return;
    }
    if (dove.startsWith('pagina:')) {
      final id = dove.substring(7);
      if (PaginaServer.perId(id) != null) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataPaginaServer(id: id)));
      }
      return;
    }
    apri?.call(context, dove);
  }
}

/// Un avviso della Home preso dalla regola `avviso.<id>`.
class AvvisoHome {
  final String id, quando, titolo, testo;
  final String? tasto, apri;
  final IconData icona;
  final bool chiudibile;
  const AvvisoHome({required this.id, required this.quando, required this.titolo, required this.testo,
      this.tasto, this.apri, required this.icona, this.chiudibile = true});

  /// Gli avvisi attivi adesso, in ordine di `ordine` (poi di id).
  static List<AvvisoHome> attivi() {
    if (!AspettoRemoto.funzione('avvisi_home')) return const [];
    final out = <(num, AvvisoHome)>[];
    for (final e in AspettoRemoto.regoleCon('avviso.').entries) {
      final v = e.value.valore;
      if (v is! Map || v['attivo'] == false) continue;
      final titolo = ContenutiServer.nellaLingua(v['titolo']), testo = ContenutiServer.nellaLingua(v['testo']);
      if (titolo == null && testo == null) continue;
      final apri = v['apri'] is String && '${v['apri']}'.isNotEmpty ? '${v['apri']}' : null;
      out.add((v['ordine'] is num ? v['ordine'] as num : 100, AvvisoHome(
        id: e.key, quando: e.value.quando, titolo: titolo ?? '', testo: testo ?? '',
        tasto: apri == null ? null : (ContenutiServer.nellaLingua(v['tasto']) ?? tr('Apri')),
        apri: apri, icona: ContenutiServer.icona(v['icona']), chiudibile: v['chiudibile'] != false,
      )));
    }
    out.sort((a, b) => a.$1 != b.$1 ? a.$1.compareTo(b.$1) : a.$2.id.compareTo(b.$2.id));
    return [for (final x in out) x.$2];
  }

  // Un avviso chiuso dal giocatore resta chiuso finché l'admin non lo cambia (cambia «quando»).
  static const _chiaveChiusi = 'avvisi.chiusi';
  String get _firma => '$id|$quando';
  bool chiuso(SharedPreferences p) => (p.getStringList(_chiaveChiusi) ?? const []).contains(_firma);
  Future<void> chiudi(SharedPreferences p) async {
    final l = [...(p.getStringList(_chiaveChiusi) ?? const <String>[]), _firma];
    await p.setStringList(_chiaveChiusi, l.length > 60 ? l.sublist(l.length - 60) : l);
  }
}

/// Riquadri degli avvisi in cima alla Home.
class AvvisiHome extends StatefulWidget {
  final SharedPreferences prefs;
  const AvvisiHome({super.key, required this.prefs});
  @override
  State<AvvisiHome> createState() => _AvvisiHomeState();
}

class _AvvisiHomeState extends State<AvvisiHome> {
  @override
  Widget build(BuildContext context) {
    final avvisi = [for (final a in AvvisoHome.attivi()) if (!a.chiuso(widget.prefs)) a];
    if (avvisi.isEmpty) return const SizedBox.shrink();
    return Column(children: [
      for (final a in avvisi)
        Padding(
          key: ValueKey('avviso-${a.id}'),
          padding: const EdgeInsets.only(bottom: 10),
          child: Pannello(child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(padding: const EdgeInsets.only(top: 2, right: 12), child: Icon(a.icona, color: kOroChiaro, size: 26)),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (a.titolo.isNotEmpty) Text(a.titolo, style: serif(18)),
              if (a.testo.isNotEmpty) Padding(
                padding: EdgeInsets.only(top: a.titolo.isEmpty ? 0 : 4),
                child: Text(a.testo, style: const TextStyle(color: kTesto, fontSize: 15, height: 1.35)),
              ),
              if (a.apri != null) Padding(
                padding: const EdgeInsets.only(top: 8),
                child: FilledButton.tonal(
                  onPressed: () => ContenutiServer.vai(context, a.apri!),
                  child: Text(a.tasto!),
                ),
              ),
            ])),
            if (a.chiudibile)
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                visualDensity: VisualDensity.compact,
                onPressed: () async {
                  await a.chiudi(widget.prefs);
                  if (mounted) setState(() {});
                },
                icon: const Icon(Icons.close, color: kSmorto),
              ),
          ])),
        ),
    ]);
  }
}

/// Una pagina creata dal pannello (regola `pagina.<id>`).
class PaginaServer {
  final String id, titolo;
  final List<Map<String, dynamic>> blocchi;
  const PaginaServer(this.id, this.titolo, this.blocchi);

  static PaginaServer? perId(String id) {
    if (!AspettoRemoto.funzione('pagine_server')) return null;
    final v = AspettoRemoto.regoleCon('pagina.')[id]?.valore;
    if (v is! Map) return null;
    final b = v['blocchi'];
    return PaginaServer(id, ContenutiServer.nellaLingua(v['titolo']) ?? '',
        [if (b is List) for (final x in b) if (x is Map) Map<String, dynamic>.from(x)]);
  }

  /// Tutte le pagine (id → titolo), per il pannello.
  static Map<String, String> elenco() => {
        for (final e in AspettoRemoto.regoleCon('pagina.').entries)
          e.key: e.value.valore is Map ? (ContenutiServer.nellaLingua((e.value.valore as Map)['titolo']) ?? e.key) : e.key,
      };
}

class SchermataPaginaServer extends StatelessWidget {
  final String id;
  const SchermataPaginaServer({super.key, required this.id});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: AspettoRemoto.versione,
        builder: (context, _, __) {
          final p = PaginaServer.perId(id);
          return Scaffold(
            backgroundColor: kInchiostro,
            appBar: AppBar(title: Text(p?.titolo ?? '')),
            body: p == null
                ? Center(child: Text(tr('Questa pagina non è più disponibile.'), style: const TextStyle(color: kSmorto)))
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [for (final b in p.blocchi) _blocco(context, b)],
                  ),
          );
        },
      );

  Widget _blocco(BuildContext context, Map<String, dynamic> b) {
    final testo = ContenutiServer.nellaLingua(b['testo']);
    switch (b['tipo']) {
      case 'titolo':
        return testo == null ? const SizedBox.shrink()
            : Padding(padding: const EdgeInsets.only(top: 14, bottom: 6), child: Text(testo, style: serif(22)));
      case 'immagine':
        final img = '${b['img'] ?? ''}';
        Widget? w;
        if (RegExp(r'^[0-9a-f]{24}$').hasMatch(img)) {
          w = FutureBuilder(
            future: AspettoRemoto.immagineServer(img),
            builder: (_, s) => s.data == null ? const SizedBox(height: 160) : Image.memory(s.data!, fit: BoxFit.cover),
          );
        } else if (img.startsWith('assets/')) {
          w = Image.asset(img, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink());
        }
        return w == null ? const SizedBox.shrink()
            : Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: ClipRRect(borderRadius: BorderRadius.circular(16), child: w));
      case 'tasto':
        final dove = '${b['apri'] ?? ''}';
        if (testo == null || dove.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: FilledButton(onPressed: () => ContenutiServer.vai(context, dove), child: Text(testo)),
        );
      default:
        return testo == null ? const SizedBox.shrink()
            : Padding(padding: const EdgeInsets.symmetric(vertical: 5),
                child: Text(testo, style: const TextStyle(color: kTesto, fontSize: 16, height: 1.45)));
    }
  }
}

/// Per le prove: un avviso o una pagina in forma di JSON leggibile.
String descriviContenuto(Object? v) => const JsonEncoder.withIndent('  ').convert(v);
