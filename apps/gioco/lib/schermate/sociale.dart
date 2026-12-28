import 'osservatorio.dart';
import '../widget/scultura_3d.dart';
import '../widget/scheletro.dart';
import '../widget/stato_vuoto.dart';
import 'ripresa_lettura.dart';
import '../servizi/account.dart' show frasiProfilo;
import 'benvenuto.dart' show InvitoAccount;
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/collezione.dart' show kImgEmblema;
import 'negozio.dart' show Intestazione;
import '../servizi/lingua.dart';

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

String _quando(String iso) {
  final d = DateTime.tryParse(iso);
  if (d == null) return '';
  final m = DateTime.now().difference(d).inMinutes;
  if (m < 2) return tr('adesso');
  if (m < 60) return tr('{m} min fa', {'m': m});
  if (m < 60 * 24) return tr('{m} h fa', {'m': m ~/ 60});
  return tr('{m} g fa', {'m': m ~/ (60 * 24)});
}

// ================================================================ idea 1: profilo pubblico (+ idea 11: regala monete)

class SchermataProfiloPubblico extends StatefulWidget {
  final Gioco gioco;
  final String nick;
  final String? rivale;
  final Map<String, dynamic>? prova;
  const SchermataProfiloPubblico({super.key, required this.gioco, required this.nick, this.rivale, this.prova});
  @override
  State<SchermataProfiloPubblico> createState() => _SchermataProfiloPubblicoState();
}

class _SchermataProfiloPubblicoState extends State<SchermataProfiloPubblico> with RipresaLettura<SchermataProfiloPubblico> {
  Map<String, dynamic>? _d;
  String? _errore;

  @override
  void initState() {
    super.initState();
    if (widget.prova != null) {
      _d = widget.prova;
    } else {
      _carica();
    }
  }

  String? _stato;
  Future<void> _leggiStato(String id) async {
    final a = widget.gioco.account;
    final sessione = a.token;
    final frasi = await frasiProfilo(a.acc, Lingua.codice.value);
    if (mounted && sessione == a.token && _d?['statoId'] == id) {
      setState(() => _stato = frasi[id]);
    }
  }

  Future<void> _carica() => leggi(() async {
    final (j, e) = await widget.gioco.account.acc('profilo-pubblico', {'nick': widget.nick, if (widget.rivale != null) 'rivale':widget.rivale});
    if (mounted) {
      setState(() {
        _d = j;
        _stato = null;
        _errore = e;
      });
      if (j?['statoId'] case final String id) _leggiStato(id);
    }
    return e;
  });

  bool _invioRegalo = false;

  Future<void> _regala() async {
    if (_invioRegalo) return;
    setState(() => _invioRegalo = true);
    try {
      await _scegliEInviaRegalo();
    } finally {
      if (mounted) setState(() => _invioRegalo = false);
    }
  }

  Future<void> _scegliEInviaRegalo() async {
    final pr = widget.gioco.progressi;
    final account = widget.gioco.account;
    final sessione = account.token;
    final nick = widget.nick;
    final quante = await showDialog<int>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(tr('Regala monete a @{nick}', {'nick': nick}), style: serif(19)),
        content: Text(tr('Ne hai {monete}. Fino a 300 al giorno.', {'monete': pr.monete}), style: const TextStyle(color: kSmorto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'))),
          for (final n in [20, 50, 100])
            TextButton(
              onPressed: pr.monete >= n ? () => Navigator.pop(c, n) : null,
              child: Text('$n 🪙', style: TextStyle(color: pr.monete >= n ? kOroChiaro : kSmorto, fontSize: 16)),
            ),
        ],
      ),
    );
    if (quante == null || !mounted || account.token != sessione) return;
    final (_, e) = await account.acc('regala-monete', {'nick': nick, 'monete': quante});
    if (account.token != sessione) return;
    if (e != null) {
      if (mounted) _avviso(context, e);
      return;
    }
    // Il server ha confermato il regalo anche se il profilo è stato chiuso.
    pr.monete -= quante;
    await pr.salva();
    if (!mounted || account.token != sessione) return;
    _avviso(context, tr('🎁 {quante} monete inviate a @{nick}', {'quante': quante, 'nick': nick}));
  }

  Widget _riga(String v, String t) => MergeSemantics(child: Padding(
    padding: const EdgeInsets.symmetric(vertical: 11),
    child: Row(children: [
      Expanded(child: Text(t, style: const TextStyle(color: kTesto, fontSize: 14.5))),
      const SizedBox(width: 10),
      Text(v, style: const TextStyle(color: kOroChiaro, fontSize: 14.5, fontWeight: FontWeight.w700,
        fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
    ]),
  ));

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final grado = (d?['gradoIndice'] as num? ?? 0).toInt().clamp(0, Progressi.gradi.length - 1);
    return Scaffold(
      body: Cosmo(scena: 'lanterne', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: widget.gioco, titolo: '@${d?['nick'] ?? widget.nick}'),
            Expanded(
              child: d == null
                  ? (_errore != null
                      ? ErrorePagina(_errore!, riprova: _carica)
                      : Scheletro(descrizione: '@${widget.nick}'))
                  : ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 24), children: [
                      Center(child: AstrolabioCeleste(lato: 214, pedana: true, child: AvatarCornice(
                            cornice: (d['cornice'] ?? '').toString().isEmpty ? 'nessuna' : d['cornice'].toString(),
                            ritratto: (d['ritratto'] ?? '').toString().isEmpty && d['simulato'] == true ? ritrattoRivale(d['id'].toString()) : (d['ritratto'] ?? '').toString().isEmpty ? 'avatar' : d['ritratto'].toString(),
                            dimensione: 112, primoPiano: true,
                            vivo: !MediaQuery.disableAnimationsOf(context)))),
                      const SizedBox(height: 8),
                      Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('@${d['nick']}', style: serif(31, color: kAvorio)))),
                      if (_stato != null) Text(_stato!, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
                      if ((d['titolo'] ?? '').toString().isNotEmpty)
                        Center(child: Text(d['titolo'].toString(), style: const TextStyle(color: kOroChiaro, fontStyle: FontStyle.italic))),
                      const SizedBox(height: 6),
                      if (d['simulato'] == true) ...[
                        Center(child: Text(d['nome'].toString(), style: serif(21, color: kOroChiaro))),
                        Text(d['bio'].toString(), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto)),
                      ] else
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Miniatura3D(percorso: kImgEmblema(grado), lato: 26,
                            alternativa: Image.asset(kImgEmblema(grado), height: 26)),
                          const SizedBox(width: 6),
                          Flexible(child: Text(Progressi.gradi[grado].$2,
                              style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700))),
                        ]),
                      if ((d['club'] ?? '').toString().isNotEmpty)
                        Padding(padding: const EdgeInsets.only(top: 4), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.shield_outlined, size: 15, color: kOroVivo),
                          const SizedBox(width: 4),
                          Flexible(child: Text(tr('🛡 Club «{club}»', {'club': d['club']}).replaceFirst('🛡', '').trim(),
                              textAlign: TextAlign.center, style: const TextStyle(color: kTesto))),
                        ])),
                      const SizedBox(height: 14),
                      if (d['simulato'] == true) NumeriCelesti([
                        ('${d['duello']}', tr('Elo duelli')), ('${d['vittorie']}', tr('vittorie')), ('${d['pareggi']}', tr('pareggi')),
                      ]) else NumeriCelesti([
                        ('${d['livello']}', tr('livello')), ('${d['elo']}', tr('livello onesto')), ('${d['duello']}', tr('Elo duelli')),
                      ]),
                      if (osservatorioAttivo && d['amico'] == true)
                        if (SalaPersonale.visita(d) case final sala?)
                          Center(child: AccessoOsservatorio.amico(sala)),
                      if (d['amico'] == true) Padding(padding: const EdgeInsets.only(top: 14), child: PulsanteOro(
                        tr('🎁 Regala monete').replaceFirst('🎁', '').trim(), altezza: 48, dimensione: 16, onTap: _invioRegalo ? null : _regala)),
                      const SizedBox(height: 14),
                      SuperficieCeleste(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                        child: Column(children: [
                          for (final (i, (v, t)) in [
                            if (d['simulato'] == true) ...[
                              ('${d['partiteCircuito']}', tr('duelli nel circuito')),
                              ('${d['partiteControGiocatori']}', tr('duelli con giocatori')),
                              ("${d['puntiCircuito']}",tr('punti circuito')),
                            ] else ...[
                              ('${d['partite']}', tr('partite')),
                              ('${d['vittorie']}', tr('vittorie')),
                              ('${d['serie']}', tr('serie record')),
                              ('${d['settimana']}', tr('punti settimana')),
                              ('${d['mese']}', tr('punti stagione')),
                              (_quando((d['ultimo'] ?? '').toString()), tr('ultima partita')),
                            ],
                          ].indexed) ...[
                            if (i > 0) const Divider(height: 1, thickness: 1, color: Color(0x1FE1C287)),
                            _riga(v, t),
                          ],
                        ]),
                      ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

// ================================================================ idea 12: cosa fanno gli amici

class SchermataAttivita extends StatefulWidget {
  final Gioco gioco;
  const SchermataAttivita({super.key, required this.gioco});
  @override
  State<SchermataAttivita> createState() => _SchermataAttivitaState();
}

class _SchermataAttivitaState extends State<SchermataAttivita> with RipresaLettura<SchermataAttivita> {
  List<Map<String, dynamic>>? _l;
  String? _errore;
  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() => leggi(() async {
    if (!widget.gioco.account.registrato) return null;
    final sessione = widget.gioco.account.token;
    final (j, e) = await widget.gioco.account.acc('attivita-amici');
    if (!mounted || widget.gioco.account.token != sessione) return null;
    final righe = j?['attivita'];
    final errore = e ?? (righe is List ? null : tr('Errore del server.'));
    setState(() {
      _errore = errore;
      if (errore == null && righe is List) {
        _l = [
          for (final x in righe.whereType<Map<String, dynamic>>())
            if (x['nick'] is String && x['testo'] is String) x,
        ];
      } else {
        _l ??= [];
      }
    });
    return errore;
  });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'lanterne', 
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: tr('Cosa fanno gli amici')),
              Expanded(
                child: !widget.gioco.account.registrato
                    ? InvitoAccount(widget.gioco, tr('Accedi per seguire le attività dei tuoi amici.'), arte: 'cittadella')
                    : _l == null
                    ? Scheletro(descrizione: tr('Cosa fanno gli amici'))
                    : RefreshIndicator(
                        color: kOro,
                        backgroundColor: kInchiostro,
                        onRefresh: _carica,
                        child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 6, 16, 20), children: [
                          if (_errore != null) ErroreCaricamento(_errore!, riprova: _carica),
                          if (_l!.isEmpty && _errore == null) ...[
                            Text(tr('Trascina verso il basso per aggiornare.'), textAlign: TextAlign.center, style: const TextStyle(color: kTesto)),
                            const SizedBox(height: 12),
                            StatoVuoto.informativo(arte: 'lanterne',
                              frase: tr('Ancora niente: quando i tuoi amici trovano parole, vincono duelli o entrano in un club, lo vedi qui.')),
                          ],
                          for (final x in _l!)
                            SuperficieCeleste(margine: const EdgeInsets.only(bottom: 9), padding: EdgeInsets.zero, child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 3),
                              trailing: const Icon(Icons.chevron_right, color: kOroChiaro, size: 18),
                              leading: _SigilloAmico(x['nick']?.toString() ?? ''),
                              title: Text.rich(TextSpan(children: [
                                TextSpan(text: '@${x['nick']} ', style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
                                TextSpan(text: x['testo'].toString(), style: const TextStyle(color: kTesto)),
                              ])),
                              subtitle: Text(_quando(x['t'].toString()), style: const TextStyle(color: kSmorto, fontSize: 12)),
                              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                                  builder: (_) => SchermataProfiloPubblico(gioco: widget.gioco, nick: x['nick'].toString()))),
                            )),
                        ]),
                      ),
              ),
            ]),
          ),
        ),
      );
}


/// Il feed espone solo il soprannome. Mantiene lo stesso sigillo per ogni
/// autore senza scaricare un profilo per ciascuna voce della cronaca.
class _SigilloAmico extends StatelessWidget {
  final String nick;
  const _SigilloAmico(this.nick);

  @override
  Widget build(BuildContext context) {
    const tinte = [kOroChiaro, kCiano, Color(0xFFEAB2E8), Color(0xFFB8B8FF)];
    final lettera = nick.trim().characters.take(1).toString().toUpperCase();
    final tinta = tinte[nick.toLowerCase().codeUnits.fold(0, (a, b) => a + b) % tinte.length];
    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            center: const Alignment(-.35, -.5),
            radius: .9,
            colors: [tinta.withValues(alpha: .28), kInchiostro],
          ),
          border: Border.all(color: tinta.withValues(alpha: .72)),
        ),
        child: Stack(alignment: Alignment.center, children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(lettera, style: serif(17, color: tinta))),
          Positioned(right: 0, bottom: 1, child: Icon(Icons.auto_awesome, size: 10, color: tinta)),
        ]),
      ),
    );
  }
}
