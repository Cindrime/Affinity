import '../widget/scheletro.dart';
import 'benvenuto.dart' show InvitoAccount;
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'sociale.dart';
import 'negozio.dart' show Intestazione;
import 'partita.dart';
import 'tornei_online.dart';
import 'torneo_serale.dart';
import '../servizi/lingua.dart';

// ---------------------------------------------------------------- idee 13 e 5: classifica globale e tra amici

/// Bandierina della lingua del giocatore nelle classifiche (classifica mondiale in 6 lingue).
const _bandiere = {'it': '🇮🇹', 'en': '🇬🇧', 'es': '🇪🇸', 'pt': '🇧🇷', 'fr': '🇫🇷', 'de': '🇩🇪'};

class SchermataClassifica extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const SchermataClassifica({super.key, required this.gioco, this.prova});
  @override
  State<SchermataClassifica> createState() => _SchermataClassificaState();
}

class _SchermataClassificaState extends State<SchermataClassifica> {
  String _tipo = 'duelli', _ambito = 'tutti';
  Map<String, dynamic>? _d;
  String? _errore;
  bool _carica = true;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    setState(() {
      _carica = true;
      _errore = null;
    });
    if (_tipo == 'rivali' || (!widget.gioco.account.registrato && widget.prova == null)) return;
    final tipo = _tipo, ambito = _ambito;
    if (widget.prova != null) {
      setState(() {
        _d = widget.prova;
        _carica = false;
      });
      return;
    }
    final (j, e) = await widget.gioco.account.acc('classifica', {'tipo': _tipo, 'ambito': _ambito});
    if (!mounted || tipo != _tipo || ambito != _ambito) return;
    setState(() {
      _carica = false;
      _errore = e;
      _d = j;
    });
  }

  Widget _scelta(String valore, String testo, String attuale, void Function(String) cambia) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: ChoiceChip(
          materialTapTargetSize: MaterialTapTargetSize.padded,
          label: Text(testo, style: const TextStyle(fontFamily: 'AffinitySans', fontFamilyFallback: ['Apple Color Emoji', 'Noto Color Emoji'])),
          selected: attuale == valore,
          selectedColor: kOro,
          showCheckmark: false,
          backgroundColor: const Color(0xFF1B1738),
          side: const BorderSide(color: Color(0xFF4E4392)),
          labelStyle: TextStyle(color: attuale == valore ? const Color(0xFF21132A) : kTesto, fontWeight: FontWeight.w600),
          onSelected: (_) {
            cambia(valore);
            _aggiorna();
          },
        ),
      );

  String _valore(num v) => switch (_tipo) { 'livello' || 'duelli' => '${v.round()}', _ => '${v.round()} pt' };

  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    final lista = _d?['classifica'] as List? ?? const [];
    final mia = _d?['mia'] as Map?;
    return Scaffold(
      body: Cosmo(scena: 'anfiteatro', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Classifica')),
            SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                // la scheda che si apre (Classificata 1v1) va per prima: in fondo restava fuori dallo schermo (18/12/2026)
                _scelta('duelli', tr('Classificata 1v1'), _tipo, (v) => _tipo = v),
                _scelta('livello', tr('Abilità enigmi'), _tipo, (v) => _tipo = v),
                _scelta('settimana', tr('Settimana'), _tipo, (v) => _tipo = v),
                _scelta('mese', tr('Stagione (mese)'), _tipo, (v) => _tipo = v),
              ]),
            ),
            SizedBox(
              height: 52,
              child: ListView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 16), children: [
                _scelta('tutti', tr('🌍 Tutti'), _ambito, (v) => _ambito = v),
                _scelta('amici', tr('👥 Amici'), _ambito, (v) => _ambito = v),
              ]),
            ),
            if (_tipo == 'mese')
              Padding(
                padding: EdgeInsets.fromLTRB(16, 0, 16, 4),
                child: Text(tr('Stagione: a fine mese 1° posto 1000 monete e titolo «Campione», dal 2° al 10° 400 e «Élite», fino al 100° 100 e «Stella».'),
                    style: TextStyle(color: kSmorto, fontSize: 12.5)),
              ),
            if (!g.account.registrato && widget.prova == null)
              Expanded(child: InvitoAccount(g, tr('Accedi per vedere la classifica e confrontare i tuoi risultati.')))
            else
              Expanded(
                child: _carica
                    ? const Scheletro()
                    : _errore != null
                        ? ErroreCaricamento(_errore!, riprova: _aggiorna)
                        : lista.isEmpty
                            ? Center(
                                child: Text(tr('Ancora nessuno qui: gioca una partita!'), style: TextStyle(color: kSmorto)))
                            : RefreshIndicator(
                                color: kOro,
                                onRefresh: _aggiorna,
                                child: ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                                  itemCount: lista.length + (mia == null ? 0 : 1),
                                  itemBuilder: (context, indice) {
                                    if (mia != null && indice == 0) return Pannello(
                                      margin: const EdgeInsets.only(bottom: 10),
                                      child: Wrap(
                                        alignment: WrapAlignment.spaceBetween,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        spacing: 12,
                                        runSpacing: 4,
                                        children: [
                                          Text(tr('Tu: {pos}° su {totale}', {'pos': mia['pos'], 'totale': _d!['totale']}), style: serif(20)),
                                          Text(tr('{n} punti', {'n': (mia['valore'] as num).round()}),
                                              style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                                        ],
                                      ),
                                    );
                                    final x = lista[indice - (mia == null ? 0 : 1)] as Map;
                                    return Container(
                                      margin: const EdgeInsets.only(bottom: 6),
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                      decoration: BoxDecoration(
                                        color: x['io'] == true ? const Color(0x33E9C88D) : const Color(0xFF1B1738),
                                        borderRadius: BorderRadius.circular(12),
                                        border: Border.all(color: x['io'] == true ? kOro : const Color(0xFF3F3578)),
                                      ),
                                      child: Row(children: [
                                        SizedBox(
                                          width: 40,
                                          child: x['pos'] is int && x['pos'] >= 1 && x['pos'] <= 3
                                              ? MedagliaPodio(x['pos'] as int)
                                              : Text("${x['pos']}°",style:const TextStyle(color:kOroChiaro)),
                                        ),
                                        Expanded(
                                            child: GestureDetector(
                                          onTap: () => Navigator.of(context).push(
                                              MaterialPageRoute(builder: (_) => SchermataProfiloPubblico(gioco: g, nick: x['nick'].toString()))),
                                          child: Text.rich(TextSpan(children: [
                                            if (_bandiere[x['lingua']] != null)
                                              TextSpan(
                                                  text: '${_bandiere[x['lingua']]} ',
                                                  semanticsLabel: '',
                                                  style: const TextStyle(fontFamilyFallback: ['Apple Color Emoji', 'Noto Color Emoji'])),
                                            if ((x['sigla'] ?? '').toString().isNotEmpty)
                                              TextSpan(text: '[${x['sigla']}] ', style: const TextStyle(color: kCiano, fontSize: 13, fontWeight: FontWeight.w800)),
                                            TextSpan(text: '@${x['nick']}'),
                                          ]), style: const TextStyle(color: kTesto, fontSize: 16, fontWeight: FontWeight.w600)),
                                        )),
                                        Text(_valore(x['valore'] as num), style: const TextStyle(color: kOro, fontWeight: FontWeight.w700)),
                                      ]),
                                    );
                                  },
                                ),
                              ),
              ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- idea 2: torneo del weekend

class SchermataTorneo extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  final bool soloParty;
  const SchermataTorneo({super.key, required this.gioco, this.prova, this.soloParty = false});
  @override
  State<SchermataTorneo> createState() => _SchermataTorneoState();
}

class _SchermataTorneoState extends State<SchermataTorneo> {
  Map<String, dynamic>? _d;
  String? _errore;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    if (widget.prova != null) {
      setState(() => _d = widget.prova);
      return;
    }
    if (widget.soloParty || !g.account.registrato) return;
    final (j, e) = await g.account.acc('torneo', {});
    if (!mounted) return;
    setState(() {
      _d = j;
      _errore = e;
    });
  }

  Future<void> _gioca(int i, Enigma e) async {
    final weekend = _d!['weekend'].toString();
    Partita? fatta;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, 
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '${tr('Torneo').toUpperCase()} · ${i + 1}/5',
        onFine: (p) => fatta = p,
      ),
    ));
    final p = fatta;
    if (p != null) {
      final (j, errore) = await g.account.acc('torneo-esito', {
        'weekend': weekend, 'enigma': e.id, if (p.risolta) 'parola': p.tentativi.last.parola,
        'indice': i,
        'risolta': p.risolta,
        'indizi': p.indiziUsati,
        'secondi': p.durata.inSeconds,
      });
      if (!mounted) return;
      if (errore != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore)));
      if (j != null) setState(() => _d = j);
    }
    _aggiorna();
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final attivo = d?['attivo'] == true;
    final fatti = {for (final x in (d?['mio'] as Map?)?['fatti'] as List? ?? const []) (x as num).toInt()};
    final enigmi = [for (final id in (d?['enigmi'] as List? ?? const [])) g.catalogo.perId(id.toString())];
    final lista = [for (final x in d?['classifica'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    return Scaffold(
      body: Cosmo(scena: 'anfiteatro', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: widget.soloParty ? tr('Tornei Party') : tr('Tornei')),
            Expanded(
              child: !g.account.registrato && widget.prova == null
                  ? InvitoAccount(g, widget.soloParty ? tr('Accedi per creare un torneo privato o entrare con un codice.') : tr('Accedi per iscriverti ai tornei e seguire le partite.'))
                  : widget.soloParty
                      ? ListView(padding: const EdgeInsets.all(16), children: [TorneiOnline(gioco: g, soloParty: true)])
                      : ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 20), children: [
                          TorneiOnline(gioco: g),
                          TorneoSerale(gioco: g),
                          Semantics(header: true, child: Text(tr('Torneo del weekend'), style: serif(21, color: kOroTitolo))),
                          const SizedBox(height: 8),
                          if (d == null)
                            _errore != null ? ErroreCaricamento(_errore!, riprova: _aggiorna)
                                : LinearProgressIndicator(semanticsLabel: tr('Caricamento del torneo del weekend'))
                          else ...[
                            Pannello(
                              child: Column(children: [
                                Image.asset('assets/grafica/coppe/coppa_torneo.webp', height: 90),
                                const SizedBox(height: 6),
                                Text(attivo ? tr('Il torneo è aperto!') : tr('Il torneo apre sabato'), style: serif(21)),
                                const SizedBox(height: 4),
                                Text(
                                    tr('5 enigmi uguali per tutti, si gioca sabato e domenica. Ogni enigma una volta sola: meno indizi usi, più punti fai. Ai primi 3: {d} monete e la coppa del torneo.', {'d': (d['premi'] as List).join(' · ')}),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                                if ((d['mio'] as Map)['punti'] != null && fatti.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  Text(tr('I tuoi punti: {punti}{testo}', {'punti': (d['mio'] as Map)['punti'], 'testo': (d['posizione'] as num? ?? 0) > 0 ? tr(' · {posizione}° posto', {'posizione': d['posizione']}) : ''}),
                                      style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700, fontSize: 15)),
                                ],
                              ]),
                            ),
                            const SizedBox(height: 12),
                            for (var i = 0; i < enigmi.length; i++)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Material(
                                  color: const Color(0xFF1B1738),
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14), side: BorderSide(color: fatti.contains(i) ? kBordoOro : const Color(0xFF3F3578))),
                                  child: ListTile(
                                    enabled: attivo && !fatti.contains(i) && enigmi[i] != null,
                                    leading: Text('${i + 1}', style: serif(22, color: kOro)),
                                    title: Text(fatti.contains(i) && enigmi[i] != null ? enigmi[i]!.parola.toUpperCase() : tr('Enigma {i}', {'i': i + 1}),
                                        style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                                    subtitle: Text(fatti.contains(i) ? tr('Già giocato') : enigmi[i] == null ? tr('Questo enigma richiede un catalogo aggiornato') : (attivo ? tr('tocca per giocare') : tr('apre sabato')),
                                        style: const TextStyle(color: kSmorto)),
                                    trailing: Icon(fatti.contains(i) ? Icons.check_circle : Icons.play_circle_outline,
                                        color: fatti.contains(i) ? const Color(0xFF7BE0A0) : kOroChiaro),
                                    onTap: enigmi[i] == null ? null : () => _gioca(i, enigmi[i]!),
                                  ),
                                ),
                              ),
                            if (lista.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              Text(tr('Classifica del torneo'), style: serif(19)),
                              const SizedBox(height: 8),
                              for (var k = 0; k < lista.length; k++)
                                Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 4),
                                  child: Row(children: [
                                    SizedBox(width: 36, child: Text('${k + 1}°', style: const TextStyle(color: kOroChiaro))),
                                    Expanded(
                                        child: Text('@${lista[k]['nick']}',
                                            style: TextStyle(
                                                color: lista[k]['io'] == true ? kOro : kTesto, fontWeight: FontWeight.w600))),
                                    Text(tr('{punti} pt · {fatti}/5', {'punti': lista[k]['punti'], 'fatti': lista[k]['fatti']}), style: const TextStyle(color: kSmorto)),
                                  ]),
                                ),
                            ],
                          ],
                        ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------- idea 14: se nessuno risponde, si gioca contro LOKI

/// Una partita contro LOKI: lui «gioca» in parallelo (la sua percentuale sale col tempo) e trova la parola
/// dopo un tempo che dipende dalla difficoltà. Se la trovi prima tu, vinci 15 monete.
Future<void> giocaControLoki(BuildContext context, Gioco g) async {
  final e = g.enigmaPerTe();
  final caso = math.Random();
  final secondiLoki = 45 + caso.nextInt(40) + (Progressi.valoreDifficolta(g.difficoltaDi(e)) - 1000).clamp(0, 600) ~/ 10;
  var vinta = false;
  await Navigator.of(context).push(MaterialPageRoute(
    builder: (_) => SchermataPartita(unoSolo: true, 
      gioco: g,
      enigma: e,
      modo: Modo.classic,
      titolo: tr('DUELLO · LOKI'),
      sopra: _BarraLoki(secondi: secondiLoki),
      onFine: (p) {
        if (p.risolta && p.durata.inSeconds < secondiLoki) {
          vinta = true;
          g.progressi.guadagna('duello-loki', 15);
        }
      },
    ),
  ));
  if (!context.mounted) return;
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text(vinta ? tr('Hai battuto LOKI: +15 monete!') : tr('LOKI ha vinto questa volta. «Ritenta, se hai coraggio.»')),
    backgroundColor: const Color(0xFF241C3A),
  ));
}

class _BarraLoki extends StatefulWidget {
  final int secondi;
  const _BarraLoki({required this.secondi});
  @override
  State<_BarraLoki> createState() => _BarraLokiState();
}

class _BarraLokiState extends State<_BarraLoki> {
  late final Timer _t;
  int _passati = 0;

  @override
  void initState() {
    super.initState();
    _t = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _passati++);
      if (_passati >= widget.secondi) _t.cancel();
    });
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fatto = _passati >= widget.secondi;
    // curva credibile: sale in fretta all'inizio, poi rallenta prima della parola
    final pct = fatto ? 100.0 : (95 * (1 - math.exp(-3.2 * _passati / widget.secondi))).clamp(0, 94.9).toDouble();
    return Container(
      margin: const EdgeInsets.only(top: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0x33FF7A7A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0x88FF7A7A)),
      ),
      child: Row(children: [
        const Icon(Icons.bolt, color: Color(0xFFFF9B9B), size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Text(fatto ? tr('🏆 LOKI ha trovato la parola') : 'LOKI: ${formattaPct(pct)}',
              style: const TextStyle(color: kTesto, fontSize: 14, fontWeight: FontWeight.w600)),
        ),
        SizedBox(
          width: 70,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: pct / 100, minHeight: 6, color: const Color(0xFFFF9B9B), backgroundColor: const Color(0x33FFFFFF)),
          ),
        ),
      ]),
    );
  }
}
