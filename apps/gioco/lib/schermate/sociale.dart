import '../widget/fondale_insegna.dart';
import '../widget/scena_destinazione.dart';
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
        backgroundColor: const Color(0xFF1C1838),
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

  Widget _dato(String v, String t) => Expanded(
        child: MergeSemantics(child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: Text(v, style: serif(19, color: kOroChiaro)
              .copyWith(fontFeatures: const [FontFeature.tabularFigures()]))),
          const SizedBox(height: 3),
          ParoleIntere(t, stile: const TextStyle(color: kSmorto, fontSize: 11.5)),
        ])),
      );

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final sfondo = kImgArte(d?['simulato'] == true ? 'arena' : 'orizzonte');
    final accento = d?['simulato'] == true ? kOro : kCiano;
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
                      ScenaDestinazione(
                        arte: sfondo,
                        accento: accento,
                        arteViva: FondaleInsegna(arte: sfondo, tinta: accento),
                        altezzaArte: 116,
                        simbolo: AvatarCornice(
                            cornice: (d['cornice'] ?? '').toString().isEmpty ? 'nessuna' : d['cornice'].toString(),
                            ritratto: (d['ritratto'] ?? '').toString().isEmpty && d['simulato'] == true ? ritrattoRivale(d['id'].toString()) : (d['ritratto'] ?? '').toString().isEmpty ? 'avatar' : d['ritratto'].toString(),
                            dimensione: 84,
                            vivo: !MediaQuery.disableAnimationsOf(context)),
                        child: Column(children: [
                      Center(child: FittedBox(fit: BoxFit.scaleDown, child: Text('@${d['nick']}', style: serif(23, spacing: .02)))),
                      if (_stato != null) Text(_stato!, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
                      if ((d['titolo'] ?? '').toString().isNotEmpty)
                        Center(child: Text(d['titolo'].toString(), style: const TextStyle(color: kOroChiaro, fontStyle: FontStyle.italic))),
                      const SizedBox(height: 6),
                      if (d['simulato'] == true) ...[
                        Center(child: Text(d['nome'].toString(),style:serif(20,color:kOroChiaro))),
                        Text(d['bio'].toString(),textAlign:TextAlign.center,style:const TextStyle(color:kSmorto)),
                      ] else
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Image.asset(kImgEmblema(grado), height: 26),
                        const SizedBox(width: 6),
                        Flexible(child: Text(Progressi.gradi[grado].$2,
                            style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700))),
                      ]),
                      if ((d['club'] ?? '').toString().isNotEmpty)
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          const Icon(Icons.shield_outlined, size: 15, color: kCiano),
                          const SizedBox(width: 4),
                          Flexible(child: Text(tr('🛡 Club «{club}»', {'club': d['club']}).replaceFirst('🛡', '').trim(),
                              textAlign: TextAlign.center, style: const TextStyle(color: kCiano))),
                        ]),
                        ]),
                      ),
                      const SizedBox(height: 14),
                      Pannello(
                        child: Column(children: [
                          if (d['simulato']==true) ...[
                            Row(children:[_dato("${d['duello']}",tr('Elo duelli')),_dato("${d['vittorie']}",tr('vittorie')),_dato("${d['pareggi']}",tr('pareggi'))]),
                            const Divider(height: 12, thickness: .6),
                            Row(children:[_dato("${d['partiteCircuito']}",tr('duelli nel circuito')),_dato("${d['partiteControGiocatori']}",tr('duelli con giocatori')),_dato("${d['puntiCircuito']}",tr('punti circuito'))]),
                          ] else ...[
                          Row(children: [
                            _dato('${d['livello']}', tr('livello')),
                            _dato('${d['elo']}', tr('livello onesto')),
                            _dato('${d['duello']}', tr('Elo duelli')),
                          ]),
                          const Divider(height: 12, thickness: .6),
                          Row(children: [
                            _dato('${d['partite']}', tr('partite')),
                            _dato('${d['vittorie']}', tr('vittorie')),
                            _dato('${d['serie']}', tr('serie record')),
                          ]),
                          const Divider(height: 12, thickness: .6),
                          Row(children: [
                            _dato('${d['settimana']}', tr('punti settimana')),
                            _dato('${d['mese']}', tr('punti stagione')),
                            _dato(_quando((d['ultimo'] ?? '').toString()), tr('ultima partita')),
                          ]),
                          ],
                        ]),
                      ),
                      const SizedBox(height: 16),
                      if (d['amico'] == true) PulsanteOro(tr('🎁 Regala monete').replaceFirst('🎁', '').trim(), altezza: 48, dimensione: 16, onTap: _invioRegalo ? null : _regala),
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
                            Material(type: MaterialType.transparency, child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              shape: const Border(bottom: BorderSide(color: Color(0x424F729D))),
                              tileColor: const Color(0xC70E1125),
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
