import '../servizi/r8_locale.dart';
import '../widget/filo_di_luce.dart';
import '../widget/movimento.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:share_plus/share_plus.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati_account.dart';
import '../servizi/notifiche.dart';
import '../servizi/novita.dart';
import '../widget/frase_giorno.dart';
import 'novita.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/qualita_vfx.dart';
import '../tema.dart';
import '../widget/salone.dart';
import '../servizi/coach.dart';
import '../widget/coach_scelte.dart';
import 'tutorial.dart';
import 'crediti.dart';
import '../servizi/diagnostica.dart';
import '../servizi/legale.dart';
import '../servizi/parere.dart';
import '../servizi/eta.dart';
import '../servizi/lingua.dart';
import '../widget/pannello_account.dart';

/// Idea 96, 76, 79: suoni, vibrazioni, musica ambient e la notifica giornaliera.
class SchermataImpostazioni extends StatefulWidget {
  final Gioco gioco;
  final LettoreNovita? novita;
  const SchermataImpostazioni({super.key, required this.gioco, this.novita});
  @override
  State<SchermataImpostazioni> createState() => _SchermataImpostazioniState();
}

class _SchermataImpostazioniState extends State<SchermataImpostazioni> {
  late final _novita = widget.novita ?? LettoreNovita((via) async {
    final r = await widget.gioco.server.get(via, attesa: const Duration(seconds: 6));
    return (stato: r.statusCode, dati: r.bodyBytes);
  });


  Timer? _fineProva;
  bool? _vibrazioniPrima;

  void _terminaProva() {
    _fineProva?.cancel();
    _fineProva = null;
    final prima = _vibrazioniPrima;
    if (prima != null) Effetti.vibrazioni = prima;
    _vibrazioniPrima = null;
  }

  @override
  void dispose() {
    _terminaProva();
    super.dispose();
  }

  bool _esportazione = false;

  Future<void> _scarica(BuildContext tasto) async {
    final account = widget.gioco.account;
    final sessione = account.token;
    if (_esportazione || sessione == null) return;
    setState(() => _esportazione = true);
    bool valida() => mounted && tasto.mounted && sessione == account.token &&
        AspettoRemoto.funzione('esporta_dati');
    try {
      final json = await esportaDatiPersonali(leggi: (via) => account.acc(via), stessaSessione: valida);
      if (!valida()) return;
      if (json == null) throw const FormatException();
      const nome = 'allusive.json';
      final file = XFile.fromData(Uint8List.fromList(utf8.encode(json)), mimeType: 'application/json', name: nome);
      if (!tasto.mounted) return;
      final box = tasto.findRenderObject() as RenderBox;
      await Share.shareXFiles([file], fileNameOverrides: [nome],
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size);
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('Esportazione non riuscita. Riprova.'))));
    } finally {
      if (mounted) setState(() => _esportazione = false);
    }
  }

  bool get _spazioRidotto => MediaQuery.sizeOf(context).width < 360 || MediaQuery.textScalerOf(context).scale(16) > 20;

  Widget _interruttore(String titolo, String testo, IconData icona, bool valore, ValueChanged<bool> cambia) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TargaSalone(
          attiva: valore,
          child: SwitchListTile(
          value: valore,
          onChanged: cambia,
          secondary: _spazioRidotto ? null : IconaAffinity(icona, colore: valore ? kOro : kSmorto, lato: 30),
          title: Text(titolo, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
          subtitle: Text(testo, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          ),
        ),
      );

  /// Lingue (dicembre 2026): la lingua del gioco. All'inizio segue quella del telefono.
  Widget _lingua() => TargaSalone(
        tinta: kCiano,
        child: ListTile(
          leading: _spazioRidotto ? null : const IconaAffinity(Icons.translate, lato: 30),
          title: Text(tr('Lingua'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
          // la lingua scelta sta sotto il titolo, non a destra: con nomi lunghi («Português (Brasil)»)
          // e testo grande la colonna del titolo restava larga una lettera (prova 320 pt, dicembre 2026)
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Lingua.nomi[Lingua.codice.value]!, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w600)),
            Text(
              Lingua.sceltaAMano ? tr('Menu, enigmi e parole in questa lingua') : tr('Come il telefono: menu, enigmi e parole in questa lingua'),
              style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          ]),
          trailing: const SegnoComando(SegnoCeleste.avanti, colore: kSmorto),
          onTap: _scegliLingua,
        ),
      );

  Future<void> _scegliLingua() async {
    final scelta = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      sheetAnimationStyle: movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
      backgroundColor: const Color(0xFF15122E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: ColonnaFinestra(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 8, 8, 4), child: Row(children: [
            Expanded(child: Text(tr('Lingua'), style: serif(20))),
            IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                tooltip: tr('Chiudi'), onPressed: () => Navigator.pop(c),
                icon: const SegnoComando(SegnoCeleste.chiudi)),
          ])),
          for (final l in Lingua.supportate)
            ListTile(
              selected: l == Lingua.codice.value,
              selectedTileColor: const Color(0x1CFFD890),
              title: Text(Lingua.nomi[l]!, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
              subtitle: Lingua.beta.contains(l) ? const Text('beta', style: TextStyle(color: kSmorto, fontSize: 13, height: 1.35)) : null,
              trailing: l == Lingua.codice.value ? const SegnoComando(SegnoCeleste.conferma, colore: kOro) : null,
              onTap: () => Navigator.pop(c, l),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (scelta == null || scelta == Lingua.codice.value) return;
    await Lingua.scegli(scelta);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'carte',
          intensitaNebulosa: .14,
          child: SafeArea(
            child: Center(child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 660),
              child: Column(children: [
                Padding(padding: const EdgeInsets.fromLTRB(14, 4, 14, 6), child:
              TestataScena(arte: 'osservatorio', child: Row(children: [
                IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Impostazioni'), style: serif(22, spacing: .025)))),
              ]))),
                Expanded(child: ListView(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 24), children: [
              if (R8Locale.interno) ProvaR8(widget.gioco),
              _lingua(),
              const SizedBox(height: 14),
              _titoloPreferenza(tr('Account'), Icons.person_outline_rounded),
              const SizedBox(height: 6),
              PannelloAccount(gioco: widget.gioco),
              if (widget.gioco.account.registrato && AspettoRemoto.funzione('esporta_dati'))
                Builder(builder: (tasto) => ListTile(
                  leading: const MedaglioneCeleste(icona: Icons.download_outlined),
                  title: Text(tr('Scarica i miei dati'), style: const TextStyle(color: kTesto)),
                  trailing: _esportazione ? Semantics(
                    liveRegion: true, label: tr('Caricamento…'), excludeSemantics: true,
                    child: movimentoRidotto(context)
                        ? const Icon(Icons.hourglass_top_rounded, color: kOro)
                        : const SizedBox.square(dimension: 20,
                            child: AttesaCeleste(colore: kOro)),
                  ) : null,
                  onTap: _esportazione ? null : () => _scarica(tasto),
                )),
              const SizedBox(height: 10),
              Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                _titoloPreferenza(tr('Qualità grafica'), Icons.auto_awesome_outlined),
                const SizedBox(height: 6),
                ValueListenableBuilder<QualitaVfx>(
                  valueListenable: GraficaVfx.scelta,
                  // griglia fissa 2×2 con tasti della stessa misura: con le «chip» la spunta allargava il tasto
                  // scelto e l'ultimo andava a capo, quindi tutto il riquadro saltava a ogni tocco (build 685)
                  builder: (context, q, _) {
                    final scelte = [(QualitaVfx.eco, tr('Eco')), (QualitaVfx.standard, tr('Standard')), (QualitaVfx.ultra, tr('Ultra')), (QualitaVfx.cinematic, tr('Cinematic'))];
                    Widget tasto((QualitaVfx, String) x) {
                      final (valore, titolo) = x;
                      final scelto = q == valore;
                      return Expanded(child: Semantics(selected: scelto, button: true, child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          backgroundColor: scelto ? const Color(0xFFF6CE83) : const Color(0xCC1B1F3E),
                          foregroundColor: scelto ? const Color(0xFF23172A) : kTesto,
                          side: BorderSide(color: scelto ? const Color(0xFFFFE8B4) : kFiletto),
                          shape: const StadiumBorder(),
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                        ),
                        onPressed: () => GraficaVfx.imposta(valore),
                        child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
                          if (scelto && !_spazioRidotto) ...[
                            const SegnoComando(SegnoCeleste.conferma, colore: kInchiostro, lato: 16),
                            const SizedBox(width: 4),
                          ],
                          Text(titolo, maxLines: 1,
                          style: TextStyle(fontFamily: 'AffinitySans', fontWeight: scelto ? FontWeight.w700 : FontWeight.w500)),
                        ])),
                      )));
                    }
                    return Column(children: [
                      Row(children: [tasto(scelte[0]), const SizedBox(width: 8), tasto(scelte[1])]),
                      const SizedBox(height: 8),
                      Row(children: [tasto(scelte[2]), const SizedBox(width: 8), tasto(scelte[3])]),
                    ]);
                  },
                ),
                const SizedBox(height: 10),
                Text(tr('Standard è la scelta consigliata. Eco ferma le animazioni di sfondo per ridurre i consumi. Ultra e Cinematic aggiungono più particelle. Allusive rispetta la funzione Riduci movimento del dispositivo.'), style: TextStyle(color: kTesto, fontSize: 13.5, height: 1.35)),
                ListenableBuilder(
                  listenable: Listenable.merge([GraficaVfx.protezione, GraficaVfx.qualita]),
                  builder: (context, _) {
                    final motivo = GraficaVfx.protezione.value;
                    if (motivo == null) return const SizedBox.shrink();
                    final livello = GraficaVfx.qualita.value == QualitaVfx.eco ? tr('Eco') : tr('Standard');
                    return Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Semantics(liveRegion: true, child: Row(children: [
                        const Icon(Icons.energy_savings_leaf_outlined, color: kCiano, size: 20),
                        const SizedBox(width: 8),
                        Expanded(child: Text(tr('Grafica temporanea · {qualita} ({motivo}). La tua scelta verrà ripristinata automaticamente.',
                          {'qualita': livello, 'motivo': motivo}),
                          style: const TextStyle(color: kOroChiaro, fontSize: 13.5, height: 1.35))),
                      ])),
                    );
                  },
                ),
              ])),
              const SizedBox(height: 10),
              ListenableBuilder(
                listenable: Effetti.sessione,
                builder: (_, __) => Effetti.sessione.ripresaManuale
                    ? TextButton.icon(
                        onPressed: Effetti.sessione.riprendi,
                        icon: const Icon(Icons.volume_up_rounded),
                        label: Text(tr('Riattiva audio')),
                      )
                    : const SizedBox.shrink(),
              ),
              _interruttore(tr('Suoni'), tr('Tentativi, parola trovata, monete'), Icons.volume_up_outlined, Effetti.suoni, (v) async {
                await Effetti.imposta(suoni: v);
                if (v) Effetti.suono('trovata');
                if (mounted) setState(() {});
              }),
              if (Lingua.codice.value == 'it' && AspettoRemoto.funzione('mira_personale') && CoachGioco.attivo)
                _interruttore(tr('Voce di Mira'), tr('Ascolta i commenti a fine partita toccando l’altoparlante.'),
                    Icons.record_voice_over_outlined, Effetti.voceMira, (v) async {
                  await Effetti.imposta(voceMira: v);
                  if (mounted) setState(() {});
                }),
              _interruttore(tr('Vibrazioni'), tr('Leggera se lontano, doppia se vicino, tripla alla soluzione'), Icons.vibration, Effetti.vibrazioni, (v) async {
                _terminaProva();
                await Effetti.imposta(vibrazioni: v);
                if (v) Effetti.provaVibrazioni();
                if (mounted) setState(() {});
              }),
              Padding(
                padding: const EdgeInsets.only(bottom: 10, left: 4, right: 4),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Text(
                      tr('Se non senti nulla: sul telefono controlla «Feedback aptico» nelle impostazioni di sistema e spegni il risparmio energetico.'),
                      style: const TextStyle(color: kSmorto, fontSize: 13, height: 1.35),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    // la prova funziona anche con l'interruttore spento: così si capisce se è il telefono a bloccare
                    onPressed: () {
                      _fineProva?.cancel();
                      _vibrazioniPrima ??= Effetti.vibrazioni;
                      Effetti.vibrazioni = true;
                      Effetti.provaVibrazioni();
                      _fineProva = Timer(const Duration(milliseconds: 1600), _terminaProva);
                    },
                    icon: const Icon(Icons.vibration, color: kOro, size: 18),
                    label: Text(tr('Prova'), style: const TextStyle(color: kOro)),
                  ),
                ]),
              ),
              _interruttore(tr('Musica ambient'), tr('Cosmica, si scalda quando sei vicino alla parola'), Icons.music_note_outlined, Effetti.musica, (v) async {
                await Effetti.imposta(musica: v);
                if (mounted) setState(() {});
              }),
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                    color: const Color(0xFF141832), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0x59E1C287))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.nightlight_round, color: kOro),
                    SizedBox(width: 14),
                    Expanded(child: Text(tr('Modalità notte'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600, fontSize: 16))),
                  ]),
                  Padding(
                    padding: EdgeInsets.only(left: _spazioRidotto ? 0 : 38, top: 2, bottom: 8),
                    child: Text(tr('Colori più caldi e meno luce blu, per giocare a letto'), style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                  ),
                  Padding(
                    padding: EdgeInsets.only(left: _spazioRidotto ? 0 : 38),
                    child: Wrap(spacing: 8, children: [
                      for (final (v, t) in [('spenta', tr('Spenta')), ('auto', tr('Dalle 22 alle 7')), ('accesa', tr('Sempre'))])
                        SceltaSalone(
                          testo: t,
                          attiva: Notte.modo.value == v,
                          onTap: () async {
                            await Notte.imposta(v);
                            if (mounted) setState(() {});
                          },
                        ),
                    ]),
                  ),
                ]),
              ),
              // coach personali (13/12/2026): quanto può provocare Loki
              if (CoachGioco.attivo) SceltaTonoLoki(prefs: widget.gioco.prefs),
              if (widget.gioco.account.registrato)
                _PreferenzeNotifiche(key: ValueKey(widget.gioco.account.codice), gioco: widget.gioco),
              Material(
                color: const Color(0xFF141832),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  leading: const MedaglioneCeleste(icona: Icons.school_outlined),
                  trailing: _spazioRidotto ? null : const SegnoComando(SegnoCeleste.avanti),
                  title: Text(tr('Rivedi il tutorial con Mira'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataTutorial(gioco: widget.gioco))),
                ),
              ),
              // fascia d'età (13/12/2026): si vede se l'admin ha acceso la domanda o se il giocatore ha già risposto
              if (Eta.attiva || Eta.fascia(widget.gioco.prefs) != FasciaEta.sconosciuta) ...[
                const SizedBox(height: 12),
                Material(
                  color: const Color(0xFF141832),
                  borderRadius: BorderRadius.circular(16),
                  child: ListTile(
                    key: const ValueKey('impostazioni-eta'),
                    leading: const MedaglioneCeleste(icona: Icons.cake_outlined),
                    title: Text(tr('La tua età'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(Eta.fascia(widget.gioco.prefs).nome, style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    trailing: const SegnoComando(SegnoCeleste.avanti, colore: kSmorto),
                    onTap: () async {
                      await Eta.chiedi(context, widget.gioco, daImpostazioni: true);
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Material(
                color: const Color(0xFF141832),
                borderRadius: BorderRadius.circular(16),
                child: Column(children: [
                  if (widget.gioco.pubblicita.regole.value.guadagni) ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.campaign_outlined),
                    title: Text(tr('Preferenze sulla pubblicità'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Il consenso per i video con premio'), style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    onTap: () async {
                      final p = widget.gioco.pubblicita;
                      if (await p.puoiCambiareConsenso()) {
                        await p.cambiaConsenso();
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Nel tuo paese non ci sono scelte da fare sulla pubblicità.'))));
                      }
                    },
                  ),
                  ContenutoDelGiorno<NovitaDelGiorno>(
                    carica: _novita.carica,
                    builder: (n) => n == null ? const SizedBox.shrink() : ListTile(
                      leading: Badge(
                        isLabelVisible: n.daVedere(widget.gioco.prefs),
                        backgroundColor: kOro,
                        child: const Icon(Icons.newspaper, color: kOro),
                      ),
                      title: Text(tr('Novità'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                      trailing: const SegnoComando(SegnoCeleste.avanti),
                      onTap: () async {
                        final pagina = Navigator.push(context, MaterialPageRoute(
                          builder: (_) => SchermataNovita(voci: n.voci)));
                        await n.segnaViste(widget.gioco.prefs);
                        if (mounted) setState(() {});
                        await pagina;
                      },
                    ),
                  ),
                  ListTile(
                    key: const ValueKey('impostazioni-parere'),
                    leading: const MedaglioneCeleste(icona: Icons.rate_review_outlined),
                    title: Text(tr('Invia un parere'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Stelle, due parole e, se vuoi, una foto della schermata'), style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    onTap: () => Parere.apri(context, widget.gioco, dove: 'Impostazioni'),
                  ),
                  ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.bug_report_outlined),
                    title: Text(tr('Segnala un problema'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Arriva direttamente agli sviluppatori'), style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    onTap: () => segnalaProblema(context, widget.gioco, dove: 'Impostazioni'),
                  ),
                  const SizedBox(height: 10, child: Center(child: SizedBox(width: 108, child: FittedBox(child: SizedBox(width: 180, child: FiloDiLuce()))))),
                  ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.privacy_tip_outlined),
                    title: Text(tr('Informativa privacy'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    onTap: () => apriPaginaLegale('privacy'),
                  ),
                  ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.gavel_outlined),
                    title: Text(tr('Termini d\'uso'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    onTap: () => apriPaginaLegale('termini'),
                  ),
                  ListTile(
                    leading: const MedaglioneCeleste(icona: Icons.copyright_outlined),
                    title: Text(tr('Crediti e licenze'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Dati, modelli e componenti usati da Allusive'), style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SchermataCrediti())),
                  ),
                ]),
              ),
            ])),
          ]))),
          ),
        ),
      );
}

class _PreferenzeNotifiche extends StatefulWidget {
  final Gioco gioco;
  const _PreferenzeNotifiche({super.key, required this.gioco});
  @override
  State<_PreferenzeNotifiche> createState() => _PreferenzeNotificheState();
}

class _PreferenzeNotificheState extends State<_PreferenzeNotifiche> with WidgetsBindingObserver {
  late final _servizio = PreferenzePush(widget.gioco.account.richiestaLibera);
  Map<String,bool>? _valori;
  bool _occupato = false, _spente = false;

  @override
  void initState(){
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _leggi();
    _permesso();
  }

  @override
  void dispose(){
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state){
    if(state==AppLifecycleState.resumed) _permesso();
  }

  Future<void> _permesso() async {
    final spente = await PreferenzePush.disattivate();
    if(mounted) setState(()=>_spente=spente);
  }

  Future<void> _leggi([Map<String,bool>? modifica]) async {
    if(_occupato || !widget.gioco.account.registrato) return;
    setState(()=>_occupato=true);
    final valori = await _servizio.leggi(modifica);
    if(!mounted) return;
    setState((){
      _occupato=false;
      if(valori!=null) _valori=valori;
    });
    if(valori==null && modifica!=null){
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Nessuna connessione con il server. Riprova tra poco.'))));
    }
  }

  @override
  Widget build(BuildContext context){
    final valori = _valori;
    if(valori==null || !widget.gioco.account.registrato) return const SizedBox.shrink();
    return Padding(padding:const EdgeInsets.only(bottom:12),child:Pannello(child:Column(children:[
      _titoloPreferenza(tr('Notifiche'), Icons.notifications_none_rounded),
      if(_spente) ListTile(
        title:Text(tr('Le notifiche sono disattivate sul telefono.')),
        trailing:const Icon(Icons.settings),
        onTap:()async{
          if(!await PreferenzePush.apriImpostazioni() && context.mounted){
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(tr('Apri le impostazioni del telefono e seleziona Allusive › Notifiche.'))));
          }
        },
      ),
      for(final voce in {'daily':tr('Daily'),'tornei':tr('Tornei'),'amici':tr('Amici')}.entries)
        SwitchListTile(title:Text(voce.value),value:valori[voce.key]!,
          onChanged:_occupato?null:(v)=>_leggi({voce.key:v})),
    ])));
  }
}


Widget _titoloPreferenza(String testo, IconData icona) => Semantics(
  header: true,
  child: Row(children: [
    IconaAffinity(icona, lato: 24),
    const SizedBox(width: 8),
    Expanded(child: Text(testo, style: serif(18, spacing: .025))),
  ]),
);
