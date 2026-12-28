import '../servizi/aspetto_remoto.dart';
import '../servizi/qualita_vfx.dart';
import '../widget/traguardi_3d.dart';
import '../widget/pc_largo.dart';
import '../servizi/account.dart' show frasiProfilo, impostaStato;
import 'allenamento_temi.dart' show ProgressiAllenamento;
import 'raccolta.dart';
import '../servizi/modi.dart';
import 'avventura_espansione.dart';
import '../widget/scena_destinazione.dart';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/movimento.dart' show movimentoRidotto, SuperficieTattile;
import '../widget/avatar.dart';
import '../widget/collezione.dart';
import '../widget/collezione_3d.dart';
import '../widget/scultura_3d.dart';
import '../widget/cosmetici.dart';
import '../widget/effetto_vittoria.dart';
import '../servizi/premi.dart';
import 'club.dart' show clubSalvato;
import '../widget/stemma.dart';
import 'bacheca.dart';
import 'benvenuto.dart';
import 'negozio.dart';
import 'prova.dart';
import 'impostazioni.dart';
import 'modalita.dart';
import '../servizi/coach.dart';
import '../widget/coach_scelte.dart';
import '../servizi/lingua.dart';
import '../servizi/studio_remoto.dart';
import '../widget/sfondo_animato.dart';

/// Il profilo: avatar con cornice, nome e titolo, livello con barra, statistiche,
/// medaglie, personaggi sbloccati e ultime parole trovate.
class SchermataProfilo extends StatefulWidget implements PaginaLargaPc {
  final Gioco gioco;
  const SchermataProfilo({super.key, required this.gioco});
  @override
  State<SchermataProfilo> createState() => _SchermataProfiloState();
}

class _SchermataProfiloState extends State<SchermataProfilo> {
  Gioco get g => widget.gioco;
  Progressi get pr => g.progressi;
  int _scheda = 0;

  Map<String, String> _frasi = const {};
  String? _stato;
  bool _salvataggioStato = false;

  Future<void> _caricaStato() async {
    final a = g.account;
    final sessione = a.token;
    if (sessione == null) return;
    final frasi = await frasiProfilo(a.acc, Lingua.codice.value);
    if (!mounted || frasi.isEmpty || a.token != sessione) return;
    final (p, errore) = await a.acc('profilo-pubblico', {'nick': a.nick});
    if (!mounted || a.token != sessione || errore != null || p?['io'] != true) return;
    setState(() {
      _frasi = frasi;
      _stato = p?['statoId'] is String ? p!['statoId'] as String : null;
    });
  }

  Future<void> _scegliStato() async {
    final a = g.account;
    final sessione = a.token;
    if (sessione == null || _salvataggioStato) return;
    final scelta = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      builder: (c) => SafeArea(child: ListView(shrinkWrap: true, children: [
        for (final f in _frasi.entries)
          ListTile(title: Text(f.value), selected: f.key == _stato,
            onTap: () => Navigator.pop(c, f.key)),
        if (_stato != null)
          ListTile(title: Text(tr('Rimuovi stato')), onTap: () => Navigator.pop(c, '')),
      ])),
    );
    if (!mounted || scelta == null || scelta == _stato || a.token != sessione) return;
    final id = scelta.isEmpty ? null : scelta;
    setState(() => _salvataggioStato = true);
    final ok = await impostaStato(a.acc, id);
    if (!mounted) return;
    setState(() {
      _salvataggioStato = false;
      if (a.token != sessione) {
        _frasi = const {};
        _stato = null;
      } else if (ok) {
        _stato = id;
      }
    });
    if (!ok && a.token == sessione) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Stato non salvato. Riprova.'))));
    }
  }

  @override
  void initState() {
    super.initState();
    _caricaStato();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await controllaCostellazioni(context, g);
      if (mounted) setState(() {});
    });
  }

  static List<List<Object>> get _medaglie => [
    [1, tr('Prima parola')],
    [10, tr('Dieci connessioni')],
    [25, tr('Cercatore')],
    [50, tr('Cinquanta parole')],
    [100, tr('Cento parole')],
    [250, tr('Mente cosmica')],
  ];

  void _alBenvenuto() => Navigator.of(context).pushAndRemoveUntil(rottaBenvenuto(g), (_) => false);

  /// Solo chi ha un account sceglie il nickname; l'ospite viene invitato a crearne uno.
  Future<void> _rinomina() async {
    if (!g.account.registrato) {
      _alBenvenuto();
      return;
    }
    var nome = g.account.nick;
    String? errore;
    var occupato = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, aggiorna) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
          scrollable: true,
          title: Text(tr('Il tuo nickname'), style: serif(20)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            TextFormField(
              initialValue: nome,
              onChanged: (v) => nome = v,
              readOnly: occupato,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => FocusScope.of(c).unfocus(),
              maxLength: 16,
              autofocus: true,
              autocorrect: false,
              decoration: InputDecoration(
                prefixText: '@',
                helperMaxLines: 4,
                helperText: tr('Lettere minuscole, numeri, _ e .'),
                filled: true,
                fillColor: const Color(0xFF141832),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            if (errore != null) Text(errore!, style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 13)),
          ]),
          actions: [
            TextButton(onPressed: occupato ? null : () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
            SizedBox(
              width: 110,
              child: PulsanteOro(occupato ? '…' : tr('Salva'), altezza: 42, dimensione: 15, onTap: occupato
                  ? null
                  : () async {
                      if (occupato) return;
                      aggiorna(() {
                        occupato = true;
                        errore = null;
                      });
                      String? e;
                      try {
                        e = await g.account.cambiaNick(nome);
                      } catch (_) {
                        e = tr('Errore del server.');
                      }
                      if (!c.mounted || ModalRoute.of(c)?.isCurrent != true) {
                        if (mounted && e == null) setState(() {});
                        return;
                      }
                      if (e == null) {
                        Navigator.pop(c, true);
                      } else {
                        aggiorna(() {
                          occupato = false;
                          errore = e;
                        });
                      }
                    }),
            ),
          ],
        ),
      ),
    );
    if (ok == true && mounted) setState(() {});
  }

  SfondoProfilo get _sfondoProfilo => sfondiProfilo.firstWhere((x) => x.id == pr.sfondoProfilo, orElse: () => sfondiProfilo.first);

  /// Sfondo creato dallo Studio (fase 2), se è quello scelto ed è tuo.
  PremioRemoto? get _sfondoStudio {
    final x = StudioRemoto.premio(pr.sfondoProfilo);
    return x != null && x.tipo == 'sfondo' && x.vinto(pr) ? x : null;
  }

  Widget _sezione(String t) => TitoloIllustrato(t, arte: {
    tr('Statistiche'): 'passaporto', tr('Medaglie'): 'trofei',
    tr('Personalizza profilo'): 'avatar', tr('Account'): 'osservatorio',
  }[t] ?? 'atlante');


  @override
  Widget build(BuildContext context) {
    final fermo = movimentoRidotto(context);
    final trovate = pr.risolti.length;
    final sfondo = _sfondoStudio?.immagine ?? _sfondoProfilo.immagine;
    final latoAstro = (MediaQuery.sizeOf(context).width * .58).clamp(180.0, 270.0);
    final fiammella = _scheda == 1 ? emblemaSerie(pr.recordSerie) : null;
    final statistiche = [
      [tr('Parole trovate'), '$trovate', Icons.auto_awesome],
      [tr('Partite giocate'), '${pr.partite}', Icons.sports_esports_outlined],
      [tr('Vittorie'), '${pr.percentualeVittorie}%', Icons.emoji_events_outlined],
      [tr('Media tentativi'), pr.mediaTentativi == 0 ? '—' : Lingua.decimale(pr.mediaTentativi, 1), Icons.ads_click],
      [tr('Al primo colpo'), '${pr.perfetti}', Icons.bolt],
      [tr('Serie Daily'), tr('{serieDaily} · rec. {recordSerie}', {'serieDaily': pr.serieDaily, 'recordSerie': pr.recordSerie}), Icons.local_fire_department_outlined],
    ];
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'profilo', lettura: true,
        intensitaNebulosa: .38,
        accento: kViola,
        child: SafeArea(
          child: LarghezzaPc(massima: 1100, child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Profilo')),
            Expanded(
              child: ListView(padding: const EdgeInsets.fromLTRB(16, 6, 16, 24), children: [
                Center(child: SizedBox(height: latoAstro, child: Stack(alignment: Alignment.center, children: [
                  // lo sfondo scelto dal giocatore si vede dentro l'astrolabio, dietro al ritratto
                  Container(width: latoAstro * .83, height: latoAstro * .83, clipBehavior: Clip.antiAlias, decoration: const BoxDecoration(shape: BoxShape.circle),
                    foregroundDecoration: const BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [Color(0x00090C21), Color(0x66090C21), Color(0xE6090C21)], stops: [.3, .72, 1])),
                    child: _sfondoStudio?.video == null || fermo
                        ? Image.asset(sfondo, fit: BoxFit.cover, excludeFromSemantics: true)
                        : SfondoAnimato(impronta: _sfondoStudio!.video, immagine: Image.asset(sfondo, fit: BoxFit.cover))),
                  AstrolabioCeleste(lato: latoAstro, child: AuraCosmetica(
                    aura: fermo ? null : sceltaCosmetica(pr, 'aure'),
                    dimensione: latoAstro * .56,
                    child: Stack(clipBehavior: Clip.none, children: [
                      AvatarDiProfilo(key: ValueKey(pr.ritratto), cornice: pr.cornice,
                        ritratto: pr.ritratto, dimensione: latoAstro * .56),
                      // cornice con stemma (negozio del club)
                      if (clubSalvato(g) case final cl? when (cl['acquisti'] as List? ?? const []).contains('cornice_stemma'))
                        Positioned(
                            left: -6,
                            bottom: -6,
                            child: Stemma(dati: cl['stemma'] as Map?, dimensione: 40, animato: !fermo && (cl['acquisti'] as List).contains('stemma_animato'))),
                    ]),
                  )),
                  Positioned(right: latoAstro * .17, top: latoAstro * .13,
                    child: PulsanteModello3D(percorso: Ritratto.per(pr.ritratto).immagine)),
                  Positioned(right: latoAstro * .17, bottom: latoAstro * .13, child: IconButton(
                    tooltip: tr('Personalizza profilo'),
                    onPressed: () => setState(() => _scheda = 2),
                    style: IconButton.styleFrom(backgroundColor: const Color(0xF2141832), foregroundColor: kOroVivo,
                      side: const BorderSide(color: kFiletto), minimumSize: const Size.square(44)),
                    icon: const Icon(Icons.palette_outlined, size: 19))),
                ]))),
                Semantics(
                  button: true, hint: g.account.registrato ? tr('Modifica') : tr('Accedi o crea account'),
                  child: GestureDetector(
                    onTap: _rinomina,
                    behavior: HitTestBehavior.opaque,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Flexible(
                              child: Text(g.account.registrato ? '@${g.account.nick}' : tr('Ospite'),
                                  maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
                                  style: serif(32, color: kAvorio).copyWith(height: 1.05))),
                          const SizedBox(width: 7),
                          Icon(g.account.registrato ? Icons.edit_outlined : Icons.person_add_alt, size: 17, color: kOroVivo),
                        ]),
                        if (!g.account.registrato)
                          ExcludeSemantics(child: Text(tr('Accedi o crea account'),
                              style: const TextStyle(color: kOroVivo, fontSize: 14, fontWeight: FontWeight.w700))),
                      ]),
                    ),
                  ),
                ),
                if (g.account.registrato && _frasi.isNotEmpty)
                  Center(child: TextButton(
                    onPressed: _salvataggioStato ? null : _scegliStato,
                    child: Text(_frasi[_stato] ?? tr('Scegli uno stato pubblico'), textAlign: TextAlign.center),
                  )),
                if (pr.titolo.isNotEmpty) Text(pr.titolo, textAlign: TextAlign.center, style: TextStyle(color: coloreTitolo(pr.titolo) ?? kAcqua, fontSize: 14)),
                const SizedBox(height: 4),
                GradoProfilo(progressi: pr),
                Wrap(alignment: WrapAlignment.spaceBetween, spacing: 12, runSpacing: 4, children: [
                  Text('${Lingua.numero(pr.punti)} XP', style: const TextStyle(color: kAcqua, fontWeight: FontWeight.w700, fontSize: 13.5)),
                  if (pr.livello < 99) Text(tr('{puntiAlProssimo} XP al livello {livello}', {'puntiAlProssimo': pr.puntiAlProssimo, 'livello': pr.livello + 1}), style: const TextStyle(color: kAvorio, fontSize: 13.5)),
                ]),
                const SizedBox(height: 4),
                BarraDiLuce(pr.livello >= 99 ? 1.0 : pr.progressoLivello),
                if (pr.provaDisponibile)
                  Center(child: TextButton(
                    onPressed: () async {
                      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataProva(gioco: g)));
                      if (mounted) setState(() {});
                    },
                    child: Text(tr('Prova per {prossimoGrado} disponibile ›', {'prossimoGrado': pr.prossimoGrado}), textAlign: TextAlign.center),
                  ))
                else if (pr.prossimoGrado != null)
                  Padding(padding: const EdgeInsets.only(top: 6), child: Text(
                      pr.prontoPerProva
                          ? tr('Prova per {prossimoGrado}: riprovi domani', {'prossimoGrado': pr.prossimoGrado})
                          : pr.partiteMancantiProva > 0
                              ? tr('Prova per {prossimoGrado}: servono altre partite per misurare la tua bravura ({n})', {'prossimoGrado': pr.prossimoGrado, 'n': pr.partiteMancantiProva})
                              : tr('Prova per {prossimoGrado} con livello onesto {eloProssimoGrado} (ora {livelloOnesto})', {'prossimoGrado': pr.prossimoGrado, 'eloProssimoGrado': pr.eloProssimoGrado, 'livelloOnesto': pr.livelloOnesto}),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kNebbia, fontSize: 13, height: 1.35))),
                const SizedBox(height: 14),
                NumeriCelesti([
                  ('${pr.partite}', tr('Partite giocate')),
                  ('${pr.percentualeVittorie}%', tr('Vittorie')),
                  ('${pr.recordSerie}', tr('record serie')),
                ]),
                const SizedBox(height: 10),
                LinguetteCelesti(voci: [tr('Panoramica'), tr('Statistiche'), tr('Collezione')], scelta: _scheda,
                  onScelta: (i) => setState(() => _scheda = i)),
                if (_scheda == 0) ...[
                SezioneCeleste(tr('Medaglie'), azione: tr('Vedi tutte'), onAzione: () => setState(() => _scheda = 2)),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (final i in _inMostra(_medaglie, trovate)) Expanded(child: _MedagliaAperta(
                    immagine: 'assets/grafica/medaglie/medaglia_${i + 1}.png', nome: _medaglie[i][1] as String,
                    soglia: _medaglie[i][0] as int, trovate: trovate)),
                ]),
                const SizedBox(height: 16),
                PulsanteNotte(tr('Personalizza profilo'), icona: Icons.auto_awesome, onTap: () => setState(() => _scheda = 2)),
                const SizedBox(height: 14),
                CartaDestinazione(
                  titolo: tr('La tua costellazione'),
                  // G5: chi ha appena installato non vede «0 parole trovate» ma un invito a giocare
                  descrizione: pr.risolti.isEmpty
                      ? tr('Il cielo è ancora buio. Trova la tua prima parola e si accende la prima stella.')
                      : tr('{risolti} parole trovate, una stella per ciascuna.', {'risolti': pr.risolti.length}),
                  arte: kImgArte('atlante'), icona: Icons.auto_awesome_rounded,
                  accento: kCiano, azione: pr.risolti.isEmpty ? tr('Gioca il primo enigma') : tr('Esplora le tue stelle'),
                  onTap: pr.risolti.isEmpty
                      ? () => Navigator.of(context).popUntil((r) => r.isFirst)
                      : () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => SchermataRaccolta(gioco: g))),
                ),
                const SizedBox(height: 11),
                RigaCeleste(icona: Icons.history_rounded, titolo: tr('Storico partite'),
                  testo: pr.storico.isEmpty ? tr('Ancora nessuna partita') : trN(pr.storico.length, '{n} partita registrata', '{n} partite registrate'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataStorico(gioco: g)))),
                RigaCeleste(icona: Icons.tune_rounded, titolo: tr('Impostazioni e account'),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataImpostazioni(gioco: g)))),
                ],
                if (_scheda == 1) ...[
                _sezione(tr('Statistiche')),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: _Capsula(figlio: Monete(pr.monete, dimensione: 16), etichetta: tr('monete'),
                      immagine3D: percorsoRicompensa(Bottino.moneta))),
                  const SizedBox(width: 8),
                  Expanded(child: _Capsula(figlio: Text('${pr.perfetti}', style: serif(18, spacing: 0)), etichetta: tr('perfetti'))),
                  const SizedBox(width: 8),
                  Expanded(child: _Capsula(figlio: Row(mainAxisSize: MainAxisSize.min, children: [
                    // grafica nuova: emblema della serie più lunga raggiunta
                    if (fiammella != null) ...[
                      Miniatura3D(percorso: fiammella, lato: 22, alternativa: Image.asset(fiammella, width: 22, height: 22)),
                      const SizedBox(width: 4),
                    ],
                    Text('${pr.recordSerie}', style: serif(18, spacing: 0)),
                  ]), etichetta: tr('record serie'), immagine3D: fiammella)),
                ]),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: _Capsula(
                      figlio: Row(mainAxisSize: MainAxisSize.min, children: [
                        const IconaRicompensa(Bottino.gettone, ripiego: Icons.confirmation_number_outlined, colore: kCiano, lato: 18),
                        const SizedBox(width: 6),
                        Text('${pr.gettoni}', style: serif(18, spacing: 0)),
                      ]),
                      etichetta: tr('gettoni indizio'), immagine3D: percorsoRicompensa(Bottino.gettone))),
                  const SizedBox(width: 8),
                  Expanded(child: _Capsula(
                      figlio: Row(mainAxisSize: MainAxisSize.min, children: [
                        const IconaRicompensa(Bottino.scudo, ripiego: Icons.shield_outlined, colore: Color(0xFFFF9E40), lato: 18),
                        const SizedBox(width: 6),
                        Text('${pr.scudi}', style: serif(18, spacing: 0)),
                      ]),
                      etichetta: tr('scudi serie'), immagine3D: percorsoRicompensa(Bottino.scudo))),
                  const SizedBox(width: 8),
                  Expanded(child: _Capsula(
                      figlio: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.insights, color: kOro, size: 18),
                        const SizedBox(width: 6),
                        Text('${pr.livelloOnesto}', style: serif(18, spacing: 0)),
                      ]),
                      etichetta: tr('abilità enigmi'))),
                ]),
                const SizedBox(height: 8),
                GridView.count(
                  crossAxisCount: LarghezzaPc.colonne(context, MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(12) > 16 ? 1 : 2, pc: 3),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  // col testo grande le etichette lunghe (tedesco) vanno su due righe: la casella si alza
                  mainAxisExtent: (MediaQuery.textScalerOf(context).scale(1) > 1.05 ? 100 : 82) * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0),
                  children: [
                    for (final s in statistiche)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(15),
                          gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                            colors: [Color(0xC9342A64), Color(0xED141832), Color(0xF20F102A)]),
                          border: Border.all(color: const Color(0x55D8B978), width: .9),
                        ),
                        child: Row(children: [
                          IconaAffinity(s[2] as IconData, colore: switch (s[2]) {
                            Icons.emoji_events_outlined || Icons.local_fire_department_outlined => kOro,
                            Icons.auto_awesome || Icons.bolt => const Color(0xFFCAB5FF),
                            _ => kCiano,
                          }),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                              FittedBox(fit: BoxFit.scaleDown, child: Text(s[1] as String, style: serif(18, color: kOroTitolo, spacing: 0)
                                .copyWith(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
                              ParoleIntere(s[0] as String, righe: 2, allineamento: TextAlign.start, stile: const TextStyle(color: kSmorto, fontSize: 12)),
                            ]),
                          ),
                        ]),
                      ),
                  ],
                ),
                _sezione(tr('I tuoi allenamenti')),
                ProgressiAllenamento(gioco: g),
                ],
                if (_scheda == 2) ...[
                _sezione(tr('Medaglie')),
                GridView.count(
                  crossAxisCount: LarghezzaPc.colonne(context, MediaQuery.sizeOf(context).width < 370 || MediaQuery.textScalerOf(context).scale(12) > 15 ? 2 : 3, pc: 6),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 78 + MediaQuery.textScalerOf(context).scale(64),
                  children: [
                    for (var i = 0; i < _medaglie.length; i++)
                      _Medaglia(
                        immagine: 'assets/grafica/medaglie/medaglia_${i + 1}.png',
                        nome: _medaglie[i][1] as String,
                        soglia: _medaglie[i][0] as int,
                        trovate: trovate,
                      ),
                  ],
                ),
                _sezione(tr('Collezione Allusive')),
                _CartaCollezione(
                  p: pr,
                  onTap: () async {
                    await Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataBacheca(gioco: g)));
                    if (mounted) setState(() {});
                  },
                ),
                MemorieEspansioni(gioco: g),
                _sezione(tr('Personalizza profilo')),
                _Personalizza(p: pr, onCambia: () async {
                  applicaAspetto(pr);
                  await pr.salva();
                  if (mounted) setState(() {});
                }),
                _sezione(tr('Bacheca · coppe e traguardi')),
                GridView.count(
                  crossAxisCount: LarghezzaPc.colonne(context, MediaQuery.sizeOf(context).width < 370 || MediaQuery.textScalerOf(context).scale(12) > 15 ? 2 : 3, pc: 6),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 8,
                  crossAxisSpacing: 8,
                  mainAxisExtent: 84 + MediaQuery.textScalerOf(context).scale(72),
                  children: [for (final t in Trofeo.tutti) _CartaTrofeo(t: t, vinto: t.vinto(pr))],
                ),
                // coach personali (13/12/2026): i personaggi diventano la scelta del proprio coach
                if (CoachGioco.attivo) ...[
                  _sezione(CoachGioco.testo('coach.titolo', 'Il tuo coach')),
                  SceltaCoach(prefs: g.prefs, risolti: trovate),
                ] else ...[
                _sezione(tr('Personaggi')),
                SizedBox(
                  height: 132,
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final p in Personaggio.tutti)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: _CartaPersonaggio(p: p, sbloccato: trovate >= p.sblocco),
                      ),
                  ]),
                ),
                ],
                if (pr.ultime.isNotEmpty) ...[
                  _sezione(tr('Ultime parole trovate')),
                  Wrap(spacing: 8, runSpacing: 8, children: [
                    for (final w in pr.ultime)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(99),
                          color: const Color(0xFF141832),
                          border: Border.all(color: const Color(0x59E1C287)),
                        ),
                        child: Text(w, style: const TextStyle(color: kTesto, fontSize: 14)),
                      ),
                  ]),
                ],
                const SizedBox(height: 18),
                PulsanteOro(tr('Vai al negozio'), onTap: () async {
                  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataNegozio(gioco: g)));
                  if (mounted) setState(() {});
                }),
                ],
              ]),
            ),
          ])),
        ),
      ),
    );
  }
}

/// Il gesto è locale al profilo. La cornice, il saldo e i dati pubblici
/// restano invariati. Nessun comando apparente se il visore non è pronto.
class AvatarDiProfilo extends StatefulWidget {
  final String ritratto, cornice;
  final double dimensione;
  const AvatarDiProfilo({super.key, required this.ritratto, required this.cornice, required this.dimensione});

  @override
  State<AvatarDiProfilo> createState() => _AvatarDiProfiloState();
}

class _AvatarDiProfiloState extends State<AvatarDiProfilo> {
  static final _condizioni = Listenable.merge([
    GraficaVfx.qualita, GraficaVfx.riserva, GraficaVfx.protezione, AspettoRemoto.versione,
  ]);
  int _impulso = 0;
  bool _pronto = false;

  @override
  void didUpdateWidget(AvatarDiProfilo oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.ritratto != widget.ritratto) {
      _pronto = false;
      _impulso = 0;
    }
  }

  void _abilita(bool pronto) {
    if (mounted && _pronto != pronto) setState(() => _pronto = pronto);
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: _condizioni,
    builder: (context, _) {
      final volto = Ritratto.per(widget.ritratto);
      final vivo = !movimentoRidotto(context) && !GraficaVfx.riserva.value && GraficaVfx.protezione.value == null;
      final attivo = _pronto && vivo && AspettoRemoto.funzione('collezione_3d') &&
          AspettoRemoto.funzione('gesti_ritratto') && haModello3D(volto.immagine) &&
          AspettoRemoto.funzione('sculture_3d') && AspettoRemoto.immagine(volto.immagine) == null;
      return Semantics(
        label: tr('Ritratto {nome}', {'nome': volto.nome}),
        button: attivo, image: !attivo,
        hint: attivo ? tr('Tocca per vedere') : null,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: attivo ? () => setState(() => _impulso++) : null,
            child: ExcludeSemantics(child: AvatarCornice(
              cornice: widget.cornice, ritratto: widget.ritratto, dimensione: widget.dimensione,
              vivo: vivo, primoPiano: true, impulso: _impulso, onPronto: _abilita,
              reazione: _impulso == 0 ? Reazione3D.saluto :
                  Reazione3D.values[(_impulso - 1) % Reazione3D.values.length],
            )),
          ),
        ),
      );
    },
  );
}

class _Capsula extends StatelessWidget {
  final Widget figlio;
  final String etichetta;
  final String? immagine3D;
  const _Capsula({required this.figlio, required this.etichetta, this.immagine3D});
  @override
  Widget build(BuildContext context) {
    final percorso = immagine3D;
    final disponibile = percorso != null && haModello3D(percorso);
    final tessera = Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF272345), Color(0xFF12122B)],
          ),
          border: Border.all(color: kOro.withValues(alpha: .28)),
        ),
        child: Column(children: [
          FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
            figlio,
            if (disponibile) ...[
              const SizedBox(width: 4),
              const Icon(Icons.view_in_ar_outlined, size: 14, color: kOroChiaro),
            ],
          ])),
          const SizedBox(height: 3),
          ParoleIntere(etichetta, righe: 2, stile: const TextStyle(color: kSmorto, fontSize: 12)),
        ]),
      );
    if (!disponibile) return tessera;
    // È selezionabile tutta la tessera, non soltanto il piccolo simbolo 3D.
    return Semantics(
      button: true, hint: tr('Guarda in 3D'),
      child: SuperficieTattile(
        borderRadius: BorderRadius.circular(12),
        onTap: () => apriCollezione3D(context, percorso: percorso),
        child: tessera,
      ),
    );
  }
}

class _CartaTrofeo extends StatelessWidget {
  final Trofeo t;
  final bool vinto;
  const _CartaTrofeo({required this.t, required this.vinto});
  @override
  Widget build(BuildContext context) {
    final disegno = Image.asset(t.immagine, fit: BoxFit.contain);
    final apribile = vinto && haModello3D(t.immagine);
    final carta = Container(
        padding: const EdgeInsets.all(8),
        decoration: tecaPremio(vinto, kOro),
        child: Column(children: [
          Expanded(
            child: Opacity(
              opacity: vinto ? 1 : .48,
              child: ColorFiltered(
                colorFilter: vinto
                    ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                    : const ColorFilter.matrix([.33, .33, .33, 0, 0, .33, .33, .33, 0, 0, .33, .33, .33, 0, 0, 0, 0, 0, 1, 0]),
                child: apribile ? Miniatura3D(percorso: t.immagine, alternativa: disegno) : disegno,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(t.nome, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: TextStyle(color: vinto ? kTesto : kSmorto, fontSize: 11.5, fontWeight: FontWeight.w600)),
          Text(vinto ? (t.coppa ? tr('vinta') : tr('ottenuta')) : t.come,
              maxLines: 2, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center,
              style: TextStyle(color: vinto ? kOro : const Color(0xFFA39DC6), fontSize: Scala.minima, height: 1.2)),
        ]),
      );
    if (!apribile) return carta;
    return Semantics(
      button: true, hint: tr('Guarda in 3D'),
      child: SuperficieTattile(
        onTap: () => apriCollezione3D(context, percorso: t.immagine),
        borderRadius: BorderRadius.circular(16), child: carta,
      ),
    );
  }
}

/// Le tre medaglie della panoramica: le ultime conquistate e la prossima da raggiungere.
List<int> _inMostra(List<List<Object>> medaglie, int trovate) {
  final prese = medaglie.where((m) => trovate >= (m[0] as int)).length;
  final da = (prese - 2).clamp(0, medaglie.length - 3);
  return [da, da + 1, da + 2];
}

class _MedagliaAperta extends StatelessWidget {
  final String immagine, nome;
  final int soglia, trovate;
  const _MedagliaAperta({required this.immagine, required this.nome, required this.soglia, required this.trovate});
  @override
  Widget build(BuildContext context) {
    final presa = trovate >= soglia;
    return MergeSemantics(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(children: [
      Opacity(opacity: presa ? 1 : .42, child: Image.asset(immagine, height: 84, fit: BoxFit.contain, excludeFromSemantics: true)),
      const SizedBox(height: 4),
      ParoleIntere(nome, righe: 2, stile: const TextStyle(color: kAvorio, fontSize: 13.5, height: 1.25)),
      Text(presa ? tr('ottenuta') : '$trovate/$soglia', style: TextStyle(color: presa ? kOroVivo : kNebbia, fontSize: 12.5)),
    ])));
  }
}

class _Medaglia extends StatelessWidget {
  final String immagine, nome;
  final int soglia, trovate;
  const _Medaglia({required this.immagine, required this.nome, required this.soglia, required this.trovate});
  @override
  Widget build(BuildContext context) {
    final presa = trovate >= soglia;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: tecaPremio(presa, kOro),
      child: Column(children: [
        Expanded(
          child: Opacity(
            opacity: presa ? 1 : .48,
            child: ColorFiltered(
              colorFilter: presa
                  ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                  : const ColorFilter.matrix([.33, .33, .33, 0, 0, .33, .33, .33, 0, 0, .33, .33, .33, 0, 0, 0, 0, 0, 1, 0]),
              child: Image.asset(immagine, fit: BoxFit.contain),
            ),
          ),
        ),
        SizedBox(height: 4, child: Center(child: FractionallySizedBox(widthFactor: .72,
          child: ExcludeSemantics(child: LinearProgressIndicator(
            minHeight: 2, borderRadius: BorderRadius.circular(2),
            value: presa ? 1 : trovate / soglia, color: presa ? kOro : kViola,
            backgroundColor: const Color(0xFF393657)))))),
        Text(nome, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(color: presa ? kTesto : kSmorto, fontSize: 11.5)),
        Text(presa ? tr('ottenuta') : '$trovate/$soglia', style: TextStyle(color: presa ? kOro : const Color(0xFFA39DC6), fontSize: 11)),
      ]),
    );
  }
}

class _CartaPersonaggio extends StatelessWidget {
  final Personaggio p;
  final bool sbloccato;
  const _CartaPersonaggio({required this.p, required this.sbloccato});
  @override
  Widget build(BuildContext context) => Container(
        width: 96,
        padding: const EdgeInsets.fromLTRB(6, 6, 6, 8),
        decoration: tecaPremio(sbloccato, kOro),
        child: Column(children: [
          Expanded(
            child: Stack(alignment: Alignment.center, children: [
              Opacity(opacity: sbloccato ? 1 : .25, child: Image.asset(kImgPersonaggio(p.id, 'base'), fit: BoxFit.contain)),
              if (!sbloccato) const Icon(Icons.lock_outline, color: kSmorto),
            ]),
          ),
          Text(p.nome, style: serif(13, color: sbloccato ? kOro : kSmorto, spacing: .1)),
          Text(sbloccato ? tr(p.campo.isEmpty ? p.carattere.split(',').first : p.campo) : tr('a {sblocco} parole', {'sblocco': p.sblocco}),
              maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kSmorto, fontSize: Scala.minima)),
        ]),
      );
}


/// Riquadro che apre la bacheca: quanti premi hai e gli ultimi vinti.
class _CartaCollezione extends StatelessWidget {
  final Progressi p;
  final VoidCallback onTap;
  const _CartaCollezione({required this.p, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final vinti = [for (final x in premiBacheca) if (x.vinto(p)) x];
    final ultimi = [...vinti]..sort((a, b) => (p.premiStudio?[b.id] ?? 0).compareTo(p.premiStudio?[a.id] ?? 0));
    final mostra = ultimi.isEmpty ? premiBacheca.take(4).toList() : ultimi.take(4).toList();
    return GestureDetector(
      onTap: onTap,
      child: Pannello(
        child: Row(children: [
          for (final x in mostra)
            Padding(padding: const EdgeInsets.only(right: 4), child: ImmaginePremio(x: x, vinto: x.vinto(p), dimensione: 48)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              FittedBox(fit: BoxFit.scaleDown, child: Text(rapportoBacheca(p, trofeiBacheca()), style: serif(22))),
              Text(tr('badge, medaglie e trofei'), style: TextStyle(color: kSmorto, fontSize: 12)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: kOro),
        ]),
      ),
    );
  }
}

/// Titoli, sfondi del profilo ed effetti di vittoria: si sbloccano salendo di livello.
class _Personalizza extends StatelessWidget {
  final Progressi p;
  final VoidCallback onCambia;
  const _Personalizza({required this.p, required this.onCambia});

  Widget _riga(List<Widget> figli, double altezza) => SizedBox(
        height: altezza,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: figli.length,
          separatorBuilder: (_, __) => const SizedBox(width: 8),
          itemBuilder: (_, i) => figli[i],
        ),
      );

  void _bloccato(BuildContext context, int livello) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(tr('Si sblocca al livello {livello} (ora sei al {livello2})', {'livello': livello, 'livello2': p.livello}))));

  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(tr('Sfondo del profilo'), style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 6),
        _riga([
          // sfondi dello Studio comprati o vinti (fase 2: creati con l'IA, alcuni animati)
          for (final s in StudioRemoto.di('sfondi', p))
            if (s.vinto(p))
              GestureDetector(
                onTap: () {
                  p.sfondoProfilo = s.id;
                  onCambia();
                },
                child: Container(
                  width: 62,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: p.sfondoProfilo == s.id ? kCiano : s.colore.withValues(alpha: .5), width: p.sfondoProfilo == s.id ? 2 : 1),
                    image: DecorationImage(image: AssetImage(s.immagine), fit: BoxFit.cover),
                  ),
                  alignment: Alignment.bottomCenter,
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('${s.video != null ? '▶ ' : ''}${s.nome}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: Scala.minima)),
                ),
              ),
          for (final s in [...sfondiProfilo]..sort((a, b) => a.livello.compareTo(b.livello)))
            GestureDetector(
              onTap: () {
                if (p.livello < s.livello) return _bloccato(context, s.livello);
                p.sfondoProfilo = s.id;
                onCambia();
              },
              child: Container(
                width: 62,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: p.sfondoProfilo == s.id ? kCiano : s.colore.withValues(alpha: .5), width: p.sfondoProfilo == s.id ? 2 : 1),
                  image: DecorationImage(image: AssetImage(s.immagine), fit: BoxFit.cover),
                ),
                alignment: Alignment.bottomCenter,
                padding: const EdgeInsets.only(bottom: 4),
                child: p.livello < s.livello
                    ? Text(tr('Liv. {livello}', {'livello': s.livello}), style: const TextStyle(color: kSmorto, fontSize: Scala.minima))
                    : Text(s.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: Scala.minima)),
              ),
            ),
        ], 100),
        const SizedBox(height: 12),
        Text(tr('Effetto di vittoria'), style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 6),
        _riga([
          for (final e in cosmetici['effetti']!)
            _Pillola(
              testo: p.livello < e.livello ? tr('Liv. {livello}', {'livello': e.livello}) : e.nome,
              colore: e.colore,
              scelto: cosmetico('effetti', p.effetto).id == e.id,
              bloccato: p.livello < e.livello,
              onTap: () {
                if (p.livello < e.livello) return _bloccato(context, e.livello);
                p.effetto = e.id;
                onCambia();
                _anteprima(context, e, 'effetti');
              },
            ),
        ], 36),
        for (final (cat, nome) in _categorie) ...[
          const SizedBox(height: 12),
          Text(nome, style: const TextStyle(color: kSmorto, fontSize: 13)),
          const SizedBox(height: 6),
          _riga([
            _Pillola(
              testo: tr('Nessuna'),
              colore: kSmorto,
              scelto: p.cosmetiche[cat] == null,
              bloccato: false,
              onTap: () {
                p.cosmetiche = {...p.cosmetiche}..remove(cat);
                onCambia();
              },
            ),
            for (final c in cosmetici[cat]!)
              _Pillola(
                testo: p.livello < c.livello ? tr('Liv. {livello}', {'livello': c.livello}) : c.nome,
                colore: c.colore,
                scelto: p.cosmetiche[cat] == c.id,
                bloccato: p.livello < c.livello,
                onTap: () {
                  if (p.livello < c.livello) return _bloccato(context, c.livello);
                  p.cosmetiche = {...p.cosmetiche, cat: c.id};
                  onCambia();
                  _anteprima(context, c, cat);
                },
              ),
          ], 36),
        ],
        // titoli di merito (8/12/2026: non più nello Shop, arrivano da soli giocando)
        const SizedBox(height: 12),
        Text(tr('Titoli meritati giocando'), style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in [...Titolo.premi.where((t) => p.posseduti.contains(t.id)), ...Titolo.tutti])
            _Pillola(
              testo: t.sbloccato(p) ? t.testo : '${t.testo} · ${(t.avanzamento(p) * 100).round()}%',
              colore: kOro,
              scelto: p.titolo == t.testo,
              bloccato: !t.sbloccato(p),
              onTap: () {
                if (!t.sbloccato(p)) {
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('{come} per meritare questo titolo', {'come': t.come}))));
                  return;
                }
                p.titolo = p.titolo == t.testo ? '' : t.testo;
                onCambia();
              },
            ),
        ]),
        const SizedBox(height: 12),
        Text(tr('Titoli del cammino'), style: TextStyle(color: kSmorto, fontSize: 13)),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final t in cosmetici['titoli']!)
            _Pillola(
              testo: p.livello < t.livello ? tr('{nome} · liv. {livello}', {'nome': t.nome, 'livello': t.livello}) : t.nome,
              colore: t.colore,
              scelto: p.titolo == t.nome,
              bloccato: p.livello < t.livello,
              onTap: () {
                if (p.livello < t.livello) return _bloccato(context, t.livello);
                p.titolo = p.titolo == t.nome ? '' : t.nome;
                onCambia();
              },
            ),
        ]),
        if (Modi(p).costellazioniComplete.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(tr('Titoli delle costellazioni'), style: TextStyle(color: kSmorto, fontSize: 13)),
          const SizedBox(height: 6),
          Wrap(spacing: 6, runSpacing: 6, children: [
            for (final t in Modi(p).costellazioniComplete.map(Modi.titoloCostellazione))
              _Pillola(
                testo: t,
                colore: kCiano,
                scelto: p.titolo == t,
                bloccato: false,
                onTap: () {
                  p.titolo = p.titolo == t ? '' : t;
                  onCambia();
                },
              ),
          ]),
        ],
      ]);

  static List<(String, String)> get _categorie => [
    ('aure', tr('Aura attorno all\'avatar')),
    ('vittorie', tr('Scritta di vittoria')),
    ('ingressi', tr('Ingresso in partita')),
    ('scie', tr('Scia del dito in partita')),
    ('sfere', tr('Colore dell\'orbe Gioca')),
    ('temi', tr('Tema del cosmo')),
  ];

  /// Un'anteprima veloce di quello che si è appena scelto.
  void _anteprima(BuildContext context, Cosmetico c, String cat) {
    if (cat == 'temi' || cat == 'sfere') return; // si vedono subito nella Home
    showDialog<void>(
      context: context,
      barrierColor: const Color(0x99000000),
      builder: (d) => GestureDetector(
        onTap: () => Navigator.pop(d),
        child: Material(
          color: Colors.transparent,
          child: Stack(fit: StackFit.expand, children: [
            Center(
              child: MediaQuery.disableAnimationsOf(d) ? Text(c.nome, style: serif(30, color: c.colore)) : switch (cat) {
                'aure' => AuraCosmetica(aura: c, dimensione: 120, child: AvatarCornice(cornice: p.cornice, ritratto: p.ritratto, dimensione: 120, vivo: true)),
                'vittorie' => TitoloVittoria(testo: tr('VITTORIA'), stile: serif(40), vittoria: c),
                'scie' => ScieDito(
                    scia: c,
                    child: Container(
                      width: 300,
                      height: 300,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(borderRadius: BorderRadius.circular(24), border: Border.all(color: c.colore.withValues(alpha: .6))),
                      child: Text(tr('Trascina il dito qui'), style: TextStyle(color: kTesto)),
                    )),
                _ => Text(c.nome, style: serif(30, color: c.colore)),
              },
            ),
            if (cat == 'effetti' && !MediaQuery.disableAnimationsOf(d)) Positioned.fill(child: EffettoVittoriaAnimato.di(c, centroY: .42)),
            if (cat == 'ingressi' && !MediaQuery.disableAnimationsOf(d)) IngressoCosmetico(ingresso: c),
            Positioned(
                left: 0, right: 0, bottom: 60, child: Text(tr('Tocca per chiudere'), textAlign: TextAlign.center, style: TextStyle(color: kSmorto))),
          ]),
        ),
      ),
    );
  }
}

class _Pillola extends StatelessWidget {
  final String testo;
  final Color colore;
  final bool scelto, bloccato;
  final VoidCallback onTap;
  const _Pillola({required this.testo, required this.colore, required this.scelto, required this.bloccato, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      selected: scelto,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: scelto ? colore.withValues(alpha: .25) : const Color(0xFF141832),
            border: Border.all(color: scelto ? colore : (bloccato ? const Color(0xFF3A3268) : colore.withValues(alpha: .5))),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            if (bloccato) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.lock_outline, size: 13, color: kSmorto)),
            Flexible(child: Text(testo, style: TextStyle(color: bloccato ? kSmorto : kTesto, fontSize: 12.5))),
          ]),
        ),
      ),
    );
}
