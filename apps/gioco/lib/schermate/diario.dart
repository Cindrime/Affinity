import '../servizi/disponibilita_aethra.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../servizi/lingua.dart';
import '../servizi/date_lingua.dart';

/// Idea 75: il diario pubblico di Surrexi. Ogni settimana racconta cosa ha imparato dai giocatori.
class SchermataDiario extends StatefulWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? prova;
  const SchermataDiario({super.key, required this.gioco, this.prova});
  @override
  State<SchermataDiario> createState() => _SchermataDiarioState();
}

class _SchermataDiarioState extends State<SchermataDiario> {
  // Una sola risposta pubblica per sessione. Non trattiene Gioco dopo l'uscita.
  static final _cache = Expando<({
    String lingua, Stopwatch eta, String? richiesta, String? ripiego,
    List<Map<String, dynamic>> pagine,
  })>();

  List<Map<String, dynamic>>? _pagine;
  bool _errore = false;
  String? _linguaRichiesta;
  String? _ripiego;

  // linguaDa normalmente indica il criterio di scelta (es. parametro).
  // La lingua della singola pagina prevale sempre.
  String? _altraLingua(Map<String, dynamic> pagina) {
    final codice = pagina['lingua'] ?? _ripiego;
    final lingua = codice == 'pt-BR' ? 'pt' : codice;
    if (lingua == (_linguaRichiesta ?? Lingua.codice.value)) return null;
    return Lingua.nomi[lingua];
  }

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (widget.prova != null) {
      setState(() => _pagine = widget.prova);
      return;
    }
    final lingua = Lingua.codice.value;
    final copia = _cache[widget.gioco];
    if (!_errore && copia != null && copia.lingua == lingua &&
        copia.eta.elapsed < const Duration(minutes: 3)) {
      _linguaRichiesta = copia.richiesta;
      _ripiego = copia.ripiego;
      _pagine = copia.pagine;
      return;
    }
    if (_errore) setState(() => _errore = false);
    try {
      final r = await widget.gioco.server.get('/api/diario?lingua=$lingua', attesa: const Duration(seconds: 15));
      if (r.statusCode != 200) throw const FormatException();
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (!mounted) return;
      final pagine = [for (final x in j['pagine'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
      if (pagine.any((p) => p['testo'] is! String || (p['testo'] as String).trim().isEmpty)) {
        throw const FormatException();
      }
      setState(() {
        _linguaRichiesta = j['lingua'] == 'pt-BR' ? 'pt' : j['lingua'] as String?;
        _ripiego = j['linguaDa'] as String?;
        _pagine = pagine;
      });
      if (pagine.isNotEmpty && lingua == Lingua.codice.value) {
        _cache[widget.gioco] = (lingua: lingua, eta: Stopwatch()..start(),
            richiesta: _linguaRichiesta, ripiego: _ripiego, pagine: pagine);
      }
    } catch (_) {
      if (mounted) setState(() => _errore = true);
    }
  }
  String _data(String? iso) {
    final d = DateTime.tryParse(iso ?? '');
    return d == null ? '' : '${d.day} ${DateLingua.mese(d.month)} ${d.year}';
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'passaporto',
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 24), children: [
              TestataScena(arte: 'carta_diario', child: Row(children: [
                IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Il diario di Surrexi'), style: serif(23)))),
              ])),
              Center(child: Container(
                height: MediaQuery.sizeOf(context).height < 680 ? 88 : 124, width: 220,
                decoration: const BoxDecoration(gradient: RadialGradient(
                  colors: [Color(0x806873CF), Color(0x006873CF)])),
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (r) => const LinearGradient(begin: Alignment.topCenter,
                    end: Alignment.bottomCenter, stops: [0, .74, 1],
                    colors: [Colors.white, Colors.white, Colors.transparent]).createShader(r),
                  child: Image.asset(kImgPersonaggio('aehtra', 'posa2'), excludeFromSemantics: true)),
              )),
              const SizedBox(height: 8),
              if (_pagine == null)
                Padding(
                  padding: const EdgeInsets.all(30),
                  child: _errore
                      ? ErroreCaricamento(tr('Il diario di Surrexi non è disponibile.'), riprova: _carica)
                      : const Center(child: CircularProgressIndicator(color: kOro)),
                )
              else if (_pagine!.isEmpty) ...[
                Pannello(opaco: true, raggio: 20, child: Column(children: [
                  Semantics(header: true, child: Text(tr('Nessuna pagina per ora.'),
                    textAlign: TextAlign.center, style: serif(19, spacing: .025))),
                  const SizedBox(height: 10),
                  Text(tr('Il diario di Surrexi raccoglie una pagina per ogni settimana di gioco.'),
                      textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, height: 1.45)),
                ])),
              ],
              for (final p in _pagine ?? const <Map<String, dynamic>>[])
                Pannello(
                  raggio: 16, padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  margin: const EdgeInsets.only(bottom: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    if (_data(p['quando']?.toString()) case final data when data.isNotEmpty)
                      Row(children: [
                        const Icon(Icons.history_edu_rounded, color: kOro, size: 20),
                        const SizedBox(width: 8),
                        Flexible(child: Text(data, style: const TextStyle(
                          color: kCiano, fontWeight: FontWeight.w700, fontSize: 12, letterSpacing: .35, fontFeatures: [FontFeature.tabularFigures()]))),
                      ]),
                    if (_altraLingua(p) case final nome?)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text("${tr('Lingua')} · $nome", style: const TextStyle(color: kOroChiaro)),
                      ),
                    if ('${p['titolo'] ?? ''}'.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Semantics(header: true, child: Text(testoDellaGuida(p['titolo'].toString()), style: serif(19, spacing: .025))),
                    ],
                    const SizedBox(height: 8),
                    Text(testoDellaGuida(p['testo'].toString()), style: const TextStyle(color: kTesto, fontSize: 15, height: 1.55)),
                  ]),
                ),
            ]),
          ),
        ),
      );
}
