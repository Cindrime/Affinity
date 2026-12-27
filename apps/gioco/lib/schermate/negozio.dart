import '../widget/home/sala_celeste.dart' show DidascaliaCeleste;
import '../widget/pc_largo.dart';
import '../widget/movimento.dart' show SuperficieTattile, movimentoRidotto;
import '../widget/piedistallo.dart';
import '../widget/filigrana_premio.dart';
import '../servizi/listino.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../servizi/disponibilita_aethra.dart';
import 'package:flutter/material.dart';
import '../servizi/effetti.dart';
import '../servizi/acquisti.dart';
import '../servizi/legale.dart';
import '../servizi/account.dart';
import '../servizi/dati.dart';
import '../servizi/premi.dart';
import '../tema.dart';
import '../widget/salone.dart';
import '../widget/vfx_cosmici.dart' show ApparizioneCosmica;
import '../widget/collezione.dart';
import '../widget/collezione_3d.dart';
import '../widget/scultura_3d.dart';
import '../widget/avatar.dart';
import '../widget/orbi.dart';
import '../widget/tastiera.dart';
import '../widget/negozio_studio.dart';
import '../widget/pubblicita_negozio.dart';
import 'espansioni.dart';
import '../servizi/lingua.dart';
import '../servizi/studio_remoto.dart';
import '../servizi/grafica_nuova.dart';
import '../widget/icona_ricompensa.dart';

/// Il negozio: monete gratis, offerta del giorno, aiuti (gettoni e scudi), pacchetti di monete,
/// cornici con rarità, ritratti e Allusive Plus (i titoli no: si meritano e si scelgono nel Profilo).
class SchermataNegozio extends StatefulWidget implements PaginaLargaPc {
  final Gioco gioco;
  const SchermataNegozio({super.key, required this.gioco});
  @override
  State<SchermataNegozio> createState() => _SchermataNegozioState();
}

class _SchermataNegozioState extends State<SchermataNegozio> {
  int get premioVideo => g.pubblicita.regole.value.videoMonete;
  /// Interruttore «Guadagni» del pannello admin: spento = niente pubblicità né soldi veri a schermo.
  bool get _guadagni => g.pubblicita.regole.value.guadagni;
  bool _occupato = false;
  @override
  void initState() {
    super.initState();
    g.acquistiPlus.carica();
    g.aggiornaServiziSurrexi().then((_) {
      if (mounted) setState(() {});
    });
  }

  /// Allusive Plus pagato con le monete (quando l'admin ha messo «Monete e Plus» su «monete»).
  Future<void> _plusConMonete() async {
    if (_occupato) return;
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        title: Text(tr('Allusive Plus per 30 giorni'), style: serif(20)),
        content: Text(tr('Costo: {plusMonetePrezzo} monete. Mira inclusa con 100 messaggi al giorno. Nessun rinnovo automatico.', {'plusMonetePrezzo': plusMonetePrezzo}),
            style: TextStyle(color: kTesto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Conferma'), style: TextStyle(color: kOroChiaro))),
        ],
      ),
    );
    if (si != true || !mounted) return;
    setState(() => _occupato = true);
    final (j, e) = await g.account.acc('plus-acquista', {'chiave': Account.nuovaChiave()});
    if (!mounted) return;
    setState(() => _occupato = false);
    if (j != null) g.account.applicaSaldo(j['saldo']);
    _avviso(e ?? tr('Allusive Plus è attivo.'));
    await g.acquistiPlus.carica();
  }

  Gioco get g => widget.gioco;
  Progressi get pr => g.progressi;

  void _avviso(String t, {Color? sblocco}) {
    if (!mounted) return;
    if (sblocco != null) {
      Effetti.suono('moneta');
      Effetti.vibra(2);
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      backgroundColor: const Color(0xFF141832),
      behavior: SnackBarBehavior.floating,
      shape: sblocco == null ? null : RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: sblocco.withValues(alpha: .8)),
      ),
      content: sblocco == null ? Text(t) : Row(children: [
        ExcludeSemantics(child: Icon(Icons.auto_awesome, color: Color.lerp(sblocco, kOroChiaro, .45), size: 20)),
        const SizedBox(width: 10),
        Expanded(child: Text(t, style: const TextStyle(color: kTesto))),
      ]),
    ));
  }

  Future<void> _video() async {
    if (_occupato || !g.videoDisponibile) return;
    setState(() => _occupato = true);
    final gioco = g;
    final sessione = gioco.account.token;
    final premio = premioVideo;
    try {
      var visto = false;
      try {
        visto = await gioco.guardaVideoPremio();
      } catch (_) {
        // Anche un errore del lettore permette di riprovare.
      }
      if (gioco.account.token != sessione) return;
      if (visto) {
        await gioco.progressi.aggiungiMonete(premio, 'video');
        if (!mounted || gioco.account.token != sessione) return;
        Effetti.vibra(2);
        Effetti.suono('moneta');
        _avviso(tr('+{premioVideo} monete!', {'premioVideo': premio}));
      } else if (mounted) {
        _avviso(tr('Nessun video disponibile in questo momento, riprova tra poco.'));
      }
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _compra(Pacchetto p) async {
    if (_occupato) return;
    final negozio = g.acquistiPlus;
    final prezzo = negozio.prezzoPacchetto(p.id);
    if (prezzo == null) {
      _avviso(tr('Questo acquisto non è ancora disponibile sull’App Store.'));
      return;
    }
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
        title: Text(trN(p.totale, '{n} moneta', '{n} monete'), style: serif(22)),
        content: Text(tr('Confermi l\'acquisto a {prezzo}?', {'prezzo': prezzo}), style: const TextStyle(color: kSmorto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          SizedBox(width: 120, child: PulsanteOro(tr('Compra'), altezza: 42, dimensione: 15, onTap: () => Navigator.pop(c, true))),
        ],
      ),
    );
    if (si != true || !mounted || _occupato || negozio.occupato) return;
    // il pagamento lo gestisce l'App Store; le monete arrivano dopo la verifica del server
    // (il messaggio «+N monete!» lo mostra AcquistiPlus quando la verifica è andata bene)
    setState(() => _occupato = true);
    try {
      final errore = await negozio.compraMonete(p.id);
      if (mounted && errore != null) _avviso(errore);
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _provaCosmetico({
    required String nome,
    required Widget scena,
    required Future<void> Function() usa,
    String? immagine3D,
    int? prezzo,
    String? requisito,
    String? rarita,
    Color tinta = kCiano,
  }) async {
    if (_occupato) return;
    final scelta = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text([tr('Anteprima'), if (rarita != null) tr(rarita)].join(' · '),
              textAlign: TextAlign.center, style: TextStyle(
                color: Color.lerp(tinta, kTesto, .3), letterSpacing: 1.1, fontWeight: FontWeight.w700)),
            const SizedBox(height: 5),
            Semantics(header: true, child: Text(nome, textAlign: TextAlign.center, style: serif(23))),
            const SizedBox(height: 12),
            // Il comando apre solo l'oggetto. Non conferma l'uso o l'acquisto.
            if (immagine3D != null && haModello3D(immagine3D))
              Stack(fit: StackFit.passthrough, children: [
                IgnorePointer(child: scena),
                PositionedDirectional(top: 8, end: 8, child: PulsanteModello3D(percorso: immagine3D)),
              ])
            else
              IgnorePointer(child: scena),
            const SizedBox(height: 12),
            if (requisito != null) Text(requisito, style: const TextStyle(color: kSmorto))
            else
              PulsanteOro(prezzo == null ? tr('Usa') : tr('Sblocca · {prezzo} monete', {'prezzo': prezzo}),
                onTap: prezzo == null || pr.monete >= prezzo ? () => Navigator.pop(context, true) : null,
                dimensione: 15),
            if (prezzo != null && pr.monete < prezzo)
              Text(tr('Ti mancano {monete} monete.', {'monete': prezzo - pr.monete}), style: const TextStyle(color: kSmorto)),
            TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Chiudi anteprima'))),
          ]),
        ),
      ),
    );
    if (!mounted || scelta != true || _occupato) return;
    _occupato = true;
    try {
      await usa();
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Widget _palco(Widget oggetto, Color tinta) => FiligranaPremio(
    tinta: tinta,
    child: DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Color.lerp(tinta, kOro, .4)!.withValues(alpha: .68)),
        image: DecorationImage(image: AssetImage(kImgArte('affinity_universo')), fit: BoxFit.cover,
          colorFilter: const ColorFilter.mode(Color(0x68120C2C), BlendMode.srcATop)),
      ),
      child: Padding(padding: const EdgeInsets.all(18), child: Center(child: oggetto)),
    ),
  );

  Widget _provaAvatar({required String cornice, required String ritratto, Color? tinta}) => _palco(
    Column(mainAxisSize: MainAxisSize.min, children: [
      Piedistallo(
        tinta: tinta ?? Cornice.per(cornice).coloreRarita,
        anteprima: true,
        child: Builder(builder: (c) => AvatarCornice(cornice: cornice, ritratto: ritratto, dimensione: 96,
          vivo: !movimentoRidotto(c), primoPiano: true)),
      ),
      const SizedBox(height: 10),
      Text(g.account.registrato ? '@${g.account.nick}' : tr('Ospite'),
        style: serif(21, color: kOroChiaro), textAlign: TextAlign.center),
    ]),
    tinta ?? Cornice.per(cornice).coloreRarita,
  );

  Widget _provaOrbe(SkinOrbe skin) => _palco(
    FittedBox(fit: BoxFit.scaleDown, child: Piedistallo(
      tinta: kViola, anteprima: true,
      child: OrbGioca(dimensione: 148, vetro3D: true, trama: skin.trama,
        titolo: tr('CLASSICA'), sotto: tr('ONLINE · 1 CONTRO 1'), onTap: null))),
    kViola,
  );

  Widget _provaSfondo(SfondoGioco sfondo) => ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(image: DecorationImage(image: AssetImage(sfondo.anteprima), fit: BoxFit.cover)),
          child: Tastiera(attiva: false, onLettera: (_) {}, onCancella: () {}, onInvio: () {}),
        ),
      );

  Future<void> _cornice(Cornice c) async {
    final pr = widget.gioco.progressi;
    if (pr.posseduti.contains(c.id) || c.prezzo == 0) {
      pr.cornice = c.id;
      await pr.salva();
    } else if (await pr.spendi(c.prezzo)) {
      pr.posseduti.add(c.id);
      pr.cornice = c.id;
      await pr.salva();
      _avviso(tr('Cornice «{nome}» sbloccata', {'nome': c.nome}), sblocco: c.coloreRarita);
    } else {
      _avviso(tr('Ti servono {monete} monete in più', {'monete': c.prezzo - pr.monete}));
    }
  }

  /// Cornici e ritratti Studio: tuoi col livello; i meno rari si possono anche comprare prima.
  Future<void> _studio(PremioStudio x, {required bool cornice}) async {
    final pr = widget.gioco.progressi;
    void usa() {
      if (cornice) {
        pr.cornice = x.id;
      } else {
        pr.ritratto = x.id;
      }
    }

    if (premioPosseduto(pr, x)) {
      usa();
      await pr.salva();
    } else if (prezzoPremio(x) case final prezzo?) {
      if (await pr.spendi(prezzo)) {
        pr.posseduti.add(x.id);
        usa();
        await pr.salva();
        _avviso(tr('«{nome}» sbloccato', {'nome': x.nome}), sblocco: x.colore);
      } else {
        _avviso(tr('Ti servono {monete} monete in più, o arriva al livello {soglia}', {'monete': prezzo - pr.monete, 'soglia': x.soglia}));
      }
    } else {
      _avviso(x.comeFisso != null ? x.come : tr('{rarita}: si sblocca solo al livello {soglia}', {'rarita': x.raritaNome, 'soglia': x.soglia}));
    }
  }

  String _statoStudio(PremioStudio x, bool inUso) {
    if (inUso) return tr('In uso');
    if (premioPosseduto(pr, x)) return tr('Usa');
    final prezzo = prezzoPremio(x);
    if (prezzo == null && x.comeFisso != null) return tr('Speciale');
    return prezzo == null ? tr('Liv. {soglia}', {'soglia': x.soglia}) : '$prezzo';
  }

  // I titoli non stanno nello Shop (scelta di Andrei, 8/12/2026): arrivano da soli quando
  // si soddisfa la condizione (avviso a fine partita) e si scelgono nel Profilo › Personalizza.

  /// Ritratto dello Studio (fase 2) già tuo: comprato, regalato o vinto con la sua regola.
  bool _ritrattoTuo(Ritratto r) => pr.posseduti.contains(r.id) || (StudioRemoto.premio(r.id)?.vinto(pr) ?? false);

  Future<void> _ritratto(Ritratto r) async {
    final pr = widget.gioco.progressi;
    final remoto = StudioRemoto.premio(r.id);
    if (remoto != null && !_ritrattoTuo(r) && (r.prezzo == 0 || !remoto.inPeriodo())) {
      _avviso(tr('{come} per avere questo ritratto', {'come': remoto.come}));
      return;
    }
    if ((remoto == null && r.prezzo == 0) || _ritrattoTuo(r)) {
      pr.ritratto = r.id;
      await pr.salva();
    } else if (await pr.spendi(r.prezzo)) {
      pr.posseduti.add(r.id);
      pr.ritratto = r.id;
      await pr.salva();
      _avviso(tr('Ritratto {nome} sbloccato', {'nome': r.nome}), sblocco: kViola);
    } else {
      _avviso(tr('Ti servono {monete} monete in più', {'monete': r.prezzo - pr.monete}));
    }
  }

  /// Skin dell'orbe e sfondi: si comprano una volta, poi si scelgono quando si vuole.
  Future<void> _aspetto(String id, int prezzo, String nome, void Function(Progressi) usa) async {
    final pr = widget.gioco.progressi;
    final nuovo = prezzo > 0 && !pr.posseduti.contains(id);
    if (nuovo) {
      if (!await pr.spendi(prezzo)) {
        _avviso(tr('Ti servono {monete} monete in più', {'monete': prezzo - pr.monete}));
        return;
      }
      pr.posseduti.add(id);
    }
    usa(pr);
    applicaAspetto(pr);
    await pr.salva();
    if (nuovo) _avviso(tr('«{nome}» sbloccato', {'nome': nome}), sblocco: kViola);
  }

  Widget _riga<T>(List<T> elementi, Widget Function(T) crea) => SizedBox(
        height: 90 + MediaQuery.textScalerOf(context).scale(80),
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          itemCount: elementi.length,
          itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(right: 10), child: crea(elementi[i])),
        ),
      );

  String _stato(String id, int prezzo, bool inUso) => inUso
      ? tr('In uso')
      : pr.posseduti.contains(id) || prezzo == 0
          ? tr('Usa')
          : '$prezzo';

  static const maxScudi = Progressi.maxScudi;

  // prezzi della scheda Aiuti: uguali a PREZZI_AIUTI in eco/config.js (il server rifiuta importi diversi)
  // prezzi cambiabili dal pannello (regola «listino», stessi numeri del server)
  static int get _prezzoGettoni3 => Listino.prezzo('aiuto-gettoni3', 75);
  static int get _prezzoGettoni10 => Listino.prezzo('aiuto-gettoni10', 200);
  static int get _prezzoScudo => Listino.prezzo('aiuto-scudo', 120);
  static int get _prezzoEsploratore => Listino.prezzo('esploratore', 250);

  // Protegge anche gli acquisti diretti, che non passano dall'anteprima.
  Future<void> _acquistoDiretto(Future<void> Function() acquista) async {
    if (_occupato) return;
    setState(() => _occupato = true);
    try {
      await acquista();
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _aiuto({int gettoni = 0, int scudi = 0, required int prezzo, required String voce}) async {
    if (scudi > 0 && pr.scudi + scudi > maxScudi) {
      _avviso(tr('Puoi tenere al massimo {maxScudi} scudi', {'maxScudi': maxScudi}));
      return;
    }
    if (!await pr.spendi(prezzo, voce)) {
      _avviso(tr('Ti servono {monete} monete in più', {'monete': prezzo - pr.monete}));
      return;
    }
    pr.gettoni += gettoni;
    pr.scudi += scudi;
    await pr.salva();
    if (!mounted) return;
    Effetti.vibra(2);
    Effetti.suono('moneta');
    _avviso(gettoni > 0 ? tr('+{gettoni} gettoni indizio', {'gettoni': gettoni}) : tr('Scudo serie pronto'));
  }

  static const _idEsploratore = 'pacchetto_esploratore';

  Future<void> _esploratore() async {
    if (pr.offerte.contains(_idEsploratore)) return;
    if (!await pr.spendi(_prezzoEsploratore, 'esploratore')) {
      _avviso(tr('Ti servono {monete} monete in più', {'monete': _prezzoEsploratore - pr.monete}));
      return;
    }
    pr.offerte.add(_idEsploratore);
    pr.gettoni += 5;
    pr.scudi = (pr.scudi + 1).clamp(0, maxScudi);
    pr.posseduti.add('aurora');
    await pr.salva();
    if (!mounted) return;
    Effetti.vibra(2);
    Effetti.suono('moneta');
    _avviso(tr('Pacchetto Esploratore sbloccato!'));
  }

  /// Offerta del giorno: una cornice che non hai, scontata del 40%, diversa ogni giorno.
  (Cornice, int)? get _offertaDelGiorno {
    final candidate = [for (final c in Cornice.tutte) if (c.prezzo > 0 && !pr.posseduti.contains(c.id)) c];
    if (candidate.isEmpty) return null;
    final oggi = DateTime.now();
    final n = DateTime(oggi.year, oggi.month, oggi.day).millisecondsSinceEpoch ~/ 86400000;
    final c = candidate[n % candidate.length];
    return (c, (c.prezzo * .6).round());
  }

  Future<void> _compraOfferta(Cornice c, int prezzo) async {
    final pr = widget.gioco.progressi;
    if (await pr.spendi(prezzo)) {
      pr.posseduti.add(c.id);
      pr.cornice = c.id;
      await pr.salva();
      _avviso(tr('Cornice «{nome}» sbloccata a {prezzo} monete', {'nome': c.nome, 'prezzo': prezzo}), sblocco: c.coloreRarita);
    } else {
      _avviso(tr('Ti servono {monete} monete in più', {'monete': prezzo - pr.monete}));
    }
  }

  Widget _rigaAiuto({required IconData icona, required List<Color> colori, required String titolo, required String testo, required int prezzo, required VoidCallback onTap, String? immagine}) =>
      Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [
            Color.alphaBlend(colori.first.withValues(alpha: .18), kPannello),
            kInchiostro,
          ]),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBordoTasto),
        ),
        child: Row(children: [
          if (immagine != null && GraficaNuova.c(immagine))
            Miniatura3D(percorso: immagine, lato: 48, alternativa: Image.asset(immagine, width: 48, height: 48, fit: BoxFit.contain))
          else
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), gradient: LinearGradient(colors: colori)),
              child: Icon(icona, color: Colors.white, size: 26),
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titolo, style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700)),
              Text(testo, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
            ]),
          ),
          const SizedBox(width: 8),
          Semantics(
            button: true, enabled: !_occupato, excludeSemantics: true, onTap: _occupato ? null : onTap,
            label: "$titolo · ${tr('Acquista · {costo} monete', {'costo': prezzo})}",
            child: GestureDetector(
              onTap: _occupato ? null : onTap,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: kPannello,
                  border: Border.all(color: kBordoOro),
                ),
                child: Center(widthFactor: 1, child: Monete(prezzo, dimensione: 14)),
              ),
            ),
          ),
        ]),
      );

  int _reparto = 0;
  int _orbeVetrina = 0;

  /// Celestial (20/12/2026): la vetrina in cima allo Shop è l'orbe, grande, da sfogliare.
  Widget _vetrinaOrbi() {
    final orbi = SkinOrbe.tutte.where((k) => k.id != 'classico').toList();
    if (orbi.isEmpty) return const SizedBox.shrink();
    final i = _orbeVetrina % orbi.length;
    final k = orbi[i];
    final posseduto = pr.posseduti.contains(k.id);
    final inUso = pr.skin == k.id;
    void sposta(int d) => setState(() => _orbeVetrina = (i + d + orbi.length) % orbi.length);
    final lato = (MediaQuery.sizeOf(context).width * .55).clamp(170.0, 260.0);
    Widget freccia(IconData icona, String aiuto, int d) => IconButton(
      tooltip: aiuto, onPressed: () => sposta(d),
      style: IconButton.styleFrom(backgroundColor: const Color(0xE826284A),
        shape: const CircleBorder(side: BorderSide(color: Color(0x59E1C287)))),
      icon: Icon(icona, color: kOroChiaro));
    return Padding(padding: const EdgeInsets.only(top: 8, bottom: 6), child: Column(children: [
      GestureDetector(
        onHorizontalDragEnd: (d) => sposta((d.primaryVelocity ?? 0) < 0 ? 1 : -1),
        child: Row(children: [
          freccia(Icons.chevron_left_rounded, tr('Indietro'), -1),
          Expanded(child: Center(child: Stack(children: [
            // Lo scorrimento sostituisce il soggetto nello stesso spazio. Una
            // dissolvenza fra due visori terrebbe vivi entrambi durante lo swipe.
            Container(
              width: lato, height: lato,
              decoration: const BoxDecoration(shape: BoxShape.circle, boxShadow: [BoxShadow(color: Color(0x40FFB75E), blurRadius: 40)]),
              child: Semantics(
                label: k.nome, image: true, excludeSemantics: true,
                child: Scultura3D(
                  key: ValueKey(k.id),
                  percorso: k.immagine, stile: Stile3D.orbe,
                  alternativa: Image.asset(k.immagine, fit: BoxFit.contain,
                      cacheWidth: (lato * MediaQuery.devicePixelRatioOf(context)).ceil()),
                ),
              ),
            ),
            PositionedDirectional(top: 0, end: 0, child: PulsanteModello3D(percorso: k.immagine)),
          ]))),
          freccia(Icons.chevron_right_rounded, tr('Avanti'), 1),
        ]),
      ),
      const SizedBox(height: 8),
      DidascaliaCeleste(tr('Aspetto dell’orbe'), dimensione: 10.5),
      const SizedBox(height: 4),
      Text(k.nome, style: serif(34, color: const Color(0xFFFFF3DB))),
      const SizedBox(height: 4),
      Text(tr('Una nuova luce per la tua sfera.'), textAlign: TextAlign.center,
        style: const TextStyle(color: Color(0xFFC5CCE6), fontSize: 14)),
      const SizedBox(height: 12),
      PulsanteOro(
        inUso ? tr('In uso') : posseduto ? tr('Usa') : tr('Acquista · {prezzo}', {'prezzo': k.prezzo}),
        onTap: inUso ? null : () => _provaCosmetico(
          nome: tr('Orbe {nome}', {'nome': k.nome}), scena: _provaOrbe(k), immagine3D: k.immagine,
          prezzo: k.prezzo > 0 && !posseduto ? k.prezzo : null,
          usa: () => _aspetto(k.id, k.prezzo, tr('Skin {nome}', {'nome': k.nome}), (pr) => pr.skin = k.id),
        )),
    ]));
  }

  Widget _sezione(String t) => TitoloIllustrato(t, arte: 'emporio');
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'emporio', 
        intensitaNebulosa: .58,
        accento: kViola,
        child: SafeArea(
          // PC largo: tutto centrato e più largo, griglie con il doppio delle colonne
          child: LarghezzaPc(child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Shop')),
            SingleChildScrollView(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(children: [
                for (final (i, nome) in [tr('Vetrina'), tr('Aiuti'), tr('Aspetto'), if (_guadagni) plusDisponibile ? tr('Monete e Plus') : tr('Monete') else if (plusDisponibile && serviziSurrexi.value.plus == 'monete') tr('Plus')].indexed)
                  Padding(padding: const EdgeInsets.only(right: 6), child: SceltaSalone(
                    testo: nome,
                    attiva: _reparto == i,
                    onTap: () => setState(() => _reparto = i))),
              ])),
            Expanded(
              child: ListView(key: PageStorageKey(_reparto), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
                if (_reparto == 0) ...[
                _vetrinaOrbi(),
                if (_offertaDelGiorno case (final c, final prezzo)) ...[
                  const SizedBox(height: 10),
                  ApparizioneCosmica(
                    child: Semantics(button: true, hint: tr('Anteprima'),
                      child: SuperficieTattile(
                        borderRadius: BorderRadius.circular(22),
                        onTap: () => _provaCosmetico(
                          rarita: c.rarita, tinta: c.coloreRarita,
                          nome: tr('Cornice {nome}', {'nome': c.nome}),
                          scena: _provaAvatar(cornice: c.id, ritratto: pr.ritratto),
                          prezzo: prezzo,
                          usa: () => _compraOfferta(c, prezzo),
                        ),
                        child: Ink(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: kOro.withValues(alpha: .74)),
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft, end: Alignment.centerRight,
                              colors: [const Color(0xFF12122A), const Color(0xFF1F1939),
                                Color.alphaBlend(c.coloreRarita.withValues(alpha: .35), kInchiostro)],
                            ),
                            image: DecorationImage(image: AssetImage(kImgArte('emporio')), fit: BoxFit.cover,
                              opacity: .14),
                            boxShadow: const [BoxShadow(color: Color(0x2AE9C88D), blurRadius: 19)],
                          ),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                            Row(children: [
                              const Icon(Icons.auto_awesome, color: kOro, size: 18),
                              const SizedBox(width: 8),
                              Expanded(child: Text(tr('Offerta del giorno'), style: serif(18, color: kOroChiaro))),
                              const Icon(Icons.chevron_right_rounded, color: kOroChiaro),
                            ]),
                            Padding(padding: const EdgeInsets.symmetric(vertical: 6.5),
                              child: DecoratedBox(
                                decoration: BoxDecoration(gradient: LinearGradient(
                                  colors: [kOro, c.coloreRarita, Colors.transparent])),
                                child: const SizedBox(height: 1))),
                            Row(children: [
                              Expanded(
                                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  Text(tr('Cornice {nome}', {'nome': c.nome}), style: serif(19, spacing: .02)),
                                  const SizedBox(height: 4),
                                  Text(tr('{rarita} · 40% di sconto', {'rarita': tr(c.rarita)}), style: const TextStyle(color: kTesto, fontSize: 13)),
                                  const SizedBox(height: 10),
                                  Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                                    Text('${c.prezzo}',
                                        style: const TextStyle(color: kSmorto, decoration: TextDecoration.lineThrough, decorationColor: kOro, fontSize: 14)),
                                    DecoratedBox(
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(16),
                                        gradient: const LinearGradient(colors: [Color(0xFF432C31), Color(0xFF281E36)]),
                                        border: Border.all(color: kBordoOro),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                        child: Monete(prezzo, dimensione: 17),
                                      ),
                                    ),
                                  ]),
                                ]),
                              ),
                              const SizedBox(width: 10),
                              Piedistallo(
                                tinta: c.coloreRarita,
                                child: AvatarCornice(cornice: c.id, ritratto: pr.ritratto, dimensione: MediaQuery.sizeOf(context).width < 370 ? 68 : 84),
                              ),
                            ]),
                        ]),
                        ),
                    )),
                  ),
                ],
                // dal pannello admin (catalogo Studio): bundle e premi in vendita a monete
                BundleStudio(pr: pr, cambiato: () => setState(() {})),
                PremiInVendita(pr: pr, cambiato: () => setState(() {})),
                SfondiStudio(pr: pr, cambiato: () => setState(() {})),
                EspansioniNegozio(gioco: g),
                // «Guadagni» spento dall'admin: nessun video, offerta o prezzo in euro, nemmeno in grigio
                if (!kIsWeb && _guadagni) ...[
                _sezione(tr('Premi')),
                Pannello(
                  child: Row(children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(14),
                        gradient: const LinearGradient(colors: [Color(0xFF8A5CFF), Color(0xFFB04DFF)]),
                      ),
                      child: const Icon(Icons.play_circle_outline, color: Colors.white, size: 30),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('Monete gratis'), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: kTesto)),
                        Text(tr('Guarda un video: +{premioVideo} monete · {videoRimasti} su {videoAlGiorno} oggi', {'premioVideo': premioVideo, 'videoRimasti': pr.videoRimasti, 'videoAlGiorno': Progressi.videoAlGiorno}),
                            style: const TextStyle(fontSize: 13, color: kSmorto)),
                      ]),
                    ),
                    SizedBox(
                      width: 84,
                      child: PulsanteOro(tr('Guarda'), altezza: 42, dimensione: 15, onTap: g.videoDisponibile && !_occupato ? _video : null),
                    ),
                  ]),
                ),
                // pubblicità gentili: uno scudo al giorno con un video e l'acquisto unico «Togli pubblicità»
                ScudoConVideo(gioco: g, cambiato: () => setState(() {})),
                OffertaSenzaPubblicita(gioco: g),
                ],
                ],
                if (_reparto == 1) ...[
                _sezione(tr('Aiuti')),
                if (!pr.offerte.contains(_idEsploratore))
                  GestureDetector(
                    onTap: _occupato ? null : () => _acquistoDiretto(_esploratore),
                    child: Container(
                      margin: const EdgeInsets.only(bottom: 5),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: kCiano.withValues(alpha: .7)),
                        gradient: const LinearGradient(colors: [Color(0xFF10324A), Color(0xFF141832)]),
                      ),
                      child: Row(children: [
                        if (GraficaNuova.se(percorsoRicompensa(Bottino.scrigno)) case final img?)
                          Miniatura3D(percorso: img, lato: 52, alternativa: Image.asset(img, width: 52, height: 52, fit: BoxFit.contain))
                        else
                          const Icon(Icons.explore_rounded, color: kOroChiaro, size: 38),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(tr('Pacchetto Esploratore'), style: serif(18, spacing: .02)),
                            Text(tr('5 gettoni indizio + 1 scudo serie + cornice Aurora · una volta sola'),
                                style: TextStyle(color: kSmorto, fontSize: 12.5)),
                          ]),
                        ),
                        Monete(_prezzoEsploratore, dimensione: 16),
                      ]),
                    ),
                  ),
                _rigaAiuto(
                  icona: Icons.confirmation_number_outlined,
                  colori: const [Color(0xFF2FC6E6), Color(0xFF3B6BFF)],
                  titolo: tr('3 gettoni indizio'),
                  testo: _guadagni ? tr('Un indizio extra senza video · ne hai {gettoni}', {'gettoni': pr.gettoni}) : tr('Un indizio extra · ne hai {gettoni}', {'gettoni': pr.gettoni}),
                  prezzo: _prezzoGettoni3,
                  immagine: 'assets/grafica/ricompense/gettone.png',
                  onTap: () => _acquistoDiretto(() => _aiuto(gettoni: 3, prezzo: _prezzoGettoni3, voce: 'aiuto-gettoni3')),
                ),
                _rigaAiuto(
                  icona: Icons.local_activity_outlined,
                  colori: const [Color(0xFF7A5CFF), Color(0xFF2FC6E6)],
                  titolo: tr('10 gettoni indizio'),
                  testo: tr('Il pacco grande: risparmi 50 monete'),
                  prezzo: _prezzoGettoni10,
                  immagine: 'assets/grafica/ricompense/gettoni_pacco.png',
                  onTap: () => _acquistoDiretto(() => _aiuto(gettoni: 10, prezzo: _prezzoGettoni10, voce: 'aiuto-gettoni10')),
                ),
                _rigaAiuto(
                  icona: Icons.shield_outlined,
                  colori: const [Color(0xFFFF9E40), Color(0xFFE2463B)],
                  titolo: tr('Scudo serie'),
                  testo: tr('Salva la serie Daily se salti un giorno · {scudi}/{maxScudi}', {'scudi': pr.scudi, 'maxScudi': maxScudi}),
                  prezzo: _prezzoScudo,
                  immagine: 'assets/grafica/ricompense/scudo_serie.png',
                  onTap: () => _acquistoDiretto(() => _aiuto(scudi: 1, prezzo: _prezzoScudo, voce: 'aiuto-scudo')),
                ),
                ],
                if (_reparto == 2) ...[
                SkinPersonaggi(pr: pr, cambiato: () => setState(() {})),
                _sezione(tr('Skin dell\'orbe')),
                _riga(SkinOrbe.tutte, (k) => _Oggetto(
                      anteprima: k.id == 'classico'
                          ? ClipOval(child: Image.asset(k.trama, width: 70, height: 70, fit: BoxFit.cover))
                          : Miniatura3D(
                              percorso: k.immagine, larghezza: 80, altezza: 70,
                              cacheWidth: (80 * MediaQuery.devicePixelRatioOf(context)).ceil(),
                              alternativa: Image.asset(k.immagine, width: 80, height: 70,
                                cacheWidth: (80 * MediaQuery.devicePixelRatioOf(context)).ceil(), fit: BoxFit.contain),
                            ),
                      nome: k.nome,
                      stato: _stato(k.id, k.prezzo, pr.skin == k.id),
                      prezzo: !pr.posseduti.contains(k.id) && k.prezzo > 0,
                      attivo: pr.skin == k.id,
                      onTap: () => _provaCosmetico(
                        nome: tr('Orbe {nome}', {'nome': k.nome}), scena: _provaOrbe(k), immagine3D: k.immagine,
                        prezzo: k.prezzo > 0 && !pr.posseduti.contains(k.id) ? k.prezzo : null,
                        usa: () => _aspetto(k.id, k.prezzo, tr('Skin {nome}', {'nome': k.nome}), (pr) => pr.skin = k.id),
                      ),
                    )),
                _sezione(tr('Sfondi')),
                _riga(SfondoGioco.tutti, (f) => _Oggetto(
                      anteprima: ClipRRect(
                          borderRadius: BorderRadius.circular(10), child: Image.asset(f.anteprima, width: 52, height: 76, fit: BoxFit.cover)),
                      nome: f.nome,
                      stato: _stato(f.id, f.prezzo, pr.sfondo == f.id),
                      prezzo: !pr.posseduti.contains(f.id) && f.prezzo > 0,
                      attivo: pr.sfondo == f.id,
                      onTap: () => _provaCosmetico(
                        nome: tr('Sfondo {nome}', {'nome': f.nome}), scena: _provaSfondo(f),
                        prezzo: f.prezzo > 0 && !pr.posseduti.contains(f.id) ? f.prezzo : null,
                        usa: () => _aspetto(f.id, f.prezzo, tr('Sfondo {nome}', {'nome': f.nome}), (pr) => pr.sfondo = f.id),
                      ),
                    )),
                _sezione(tr('Cornici avatar')),
                GridView.count(
                  crossAxisCount: colonneVetrina(context),
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  mainAxisExtent: 100 + MediaQuery.textScalerOf(context).scale(78),
                  children: [
                    for (final c in Cornice.tutte)
                      _Oggetto(
                        anteprima: AvatarCornice(cornice: c.id, ritratto: pr.ritratto, dimensione: 70),
                        nome: c.nome,
                        rarita: c.rarita,
                        coloreRarita: c.coloreRarita,
                        stato: pr.cornice == c.id
                            ? tr('In uso')
                            : pr.posseduti.contains(c.id) || c.prezzo == 0
                                ? tr('Indossa')
                                : '${c.prezzo}',
                        prezzo: !pr.posseduti.contains(c.id) && c.prezzo > 0,
                        attivo: pr.cornice == c.id,
                        onTap: () => _provaCosmetico(
                          rarita: c.rarita, tinta: c.coloreRarita,
                          nome: tr('Cornice {nome}', {'nome': c.nome}), scena: _provaAvatar(cornice: c.id, ritratto: pr.ritratto),
                          prezzo: c.prezzo > 0 && !pr.posseduti.contains(c.id) ? c.prezzo : null,
                          usa: () => _cornice(c),
                        ),
                      ),
                  ],
                ),
                _sezione(tr('Cornici Studio')),
                SizedBox(
                  height: 90 + MediaQuery.textScalerOf(context).scale(80),
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final x in premiCornici)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: _Oggetto(
                          anteprima: AvatarCornice(cornice: x.id, ritratto: pr.ritratto, dimensione: 64),
                          nome: x.nome,
                          rarita: x.rarita,
                          coloreRarita: x.colore,
                          stato: _statoStudio(x, pr.cornice == x.id),
                          prezzo: !premioPosseduto(pr, x) && prezzoPremio(x) != null,
                          attivo: pr.cornice == x.id,
                          onTap: () => _provaCosmetico(
                            rarita: x.rarita, tinta: x.colore,
                            nome: x.nome, scena: _provaAvatar(cornice: x.id, ritratto: pr.ritratto, tinta: x.colore),
                            prezzo: premioPosseduto(pr, x) ? null : prezzoPremio(x),
                            requisito: !premioPosseduto(pr, x) && prezzoPremio(x) == null ? requisitoPremio(x) : null,
                            usa: () => _studio(x, cornice: true),
                          ),
                        ),
                      ),
                  ]),
                ),
                _sezione(tr('Ritratti dei personaggi')),
                SizedBox(
                  height: 90 + MediaQuery.textScalerOf(context).scale(80),
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final x in premiRitratti)
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: _Oggetto(
                          anteprima: AvatarCornice(cornice: pr.cornice, ritratto: x.id, dimensione: 64),
                          nome: x.nome,
                          rarita: x.rarita,
                          coloreRarita: x.colore,
                          stato: _statoStudio(x, pr.ritratto == x.id),
                          prezzo: !premioPosseduto(pr, x) && prezzoPremio(x) != null,
                          attivo: pr.ritratto == x.id,
                          onTap: () => _provaCosmetico(
                            rarita: x.rarita, tinta: x.colore,
                            nome: x.nome, scena: _provaAvatar(cornice: pr.cornice, ritratto: x.id, tinta: x.colore),
                            prezzo: premioPosseduto(pr, x) ? null : prezzoPremio(x),
                            requisito: !premioPosseduto(pr, x) && prezzoPremio(x) == null ? requisitoPremio(x) : null,
                            usa: () => _studio(x, cornice: false),
                          ),
                        ),
                      ),
                  ]),
                ),
                _sezione(tr('Ritratti')),
                SizedBox(
                  height: 90 + MediaQuery.textScalerOf(context).scale(80),
                  child: ListView(scrollDirection: Axis.horizontal, children: [
                    for (final r in [
                      ...Ritratto.tutti,
                      // creati con l'IA dal pannello: si vedono se sono tuoi o ancora ottenibili
                      for (final x in Ritratto.remoti)
                        if (_ritrattoTuo(x) || (StudioRemoto.premio(x.id)?.inPeriodo() ?? false)) x,
                    ])
                      Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: _Oggetto(
                          anteprima: AvatarCornice(cornice: pr.cornice, ritratto: r.id, dimensione: 70),
                          nome: r.nome,
                          stato: pr.ritratto == r.id
                              ? tr('In uso')
                              : _ritrattoTuo(r) || (r.prezzo == 0 && StudioRemoto.premio(r.id) == null)
                                  ? tr('Usa')
                                  : r.prezzo == 0
                                      ? tr('Da vincere')
                                      : '${r.prezzo}',
                          prezzo: !_ritrattoTuo(r) && r.prezzo > 0,
                          attivo: pr.ritratto == r.id,
                          onTap: () => _provaCosmetico(
                            nome: r.nome, scena: _provaAvatar(cornice: pr.cornice, ritratto: r.id), immagine3D: r.immagine,
                            prezzo: r.prezzo > 0 && !_ritrattoTuo(r) ? r.prezzo : null,
                            requisito: !_ritrattoTuo(r) && r.prezzo == 0 ? StudioRemoto.premio(r.id)?.come : null,
                            usa: () => _ritratto(r),
                          ),
                        ),
                      ),
                  ]),
                ),
                ],
                if (_reparto == 3) ...[
                if (_guadagni) ...[
                _sezione(tr('Pacchetti di monete')),
                if (kIsWeb) Pannello(child: Text(tr('I pacchetti di monete si acquistano nell’app mobile. Con il tuo account puoi usare le stesse monete anche qui.'))) else ...[
                if (g.acquisti.modalitaProva)
                  Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: const Color(0x2271E1F4),
                      border: Border.all(color: const Color(0x6671E1F4)),
                    ),
                    child: Row(children: [
                      Icon(Icons.science_outlined, color: kCiano, size: 18),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(tr('Modalità prova: nessun pagamento reale finché Allusive non è sull\'App Store.'),
                            style: TextStyle(color: kCiano, fontSize: 12.5)),
                      ),
                    ]),
                  ),
                ListenableBuilder(
                  listenable: g.acquistiPlus,
                  builder: (context, _) => GridView.count(
                    crossAxisCount: LarghezzaPc.colonne(context, 2, pc: 4),
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    mainAxisExtent: 222 * MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0),
                    children: [
                      for (final p in Acquisti.pacchetti)
                        _CartaPacchetto(p: p, prezzoStore: g.acquistiPlus.prezzoPacchetto(p.id),
                          onTap: _occupato || g.acquistiPlus.occupato ? null : () => _compra(p)),
                    ],
                  ),
                ),
                ],
                ],
                if (plusDisponibile && (_guadagni || serviziSurrexi.value.plus == 'monete')) ...[
                _sezione(tr('Allusive Plus')),
                Pannello(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      const Icon(Icons.workspace_premium, color: kOro, size: 28),
                      const SizedBox(width: 10),
                      Expanded(child: Text(tr('Allusive Plus'), style: serif(22))),
                    ]),
                    const SizedBox(height: 10),
                    Row(children: [
                      Icon(Icons.check_circle, color: kCiano, size: 18),
                      SizedBox(width: 8),
                      Expanded(child: Text(tr('Mira inclusa con 100 messaggi al giorno'), style: TextStyle(color: kTesto, fontSize: 14.5))),
                    ]),
                    const SizedBox(height: 12),
                    ListenableBuilder(
                      listenable: g.acquistiPlus,
                      builder: (context, _) {
                        final plus = g.acquistiPlus;
                        final prodotto = plus.prodotto;
                        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                          if (plus.attivo)
                            Text(tr('Allusive Plus è attivo'), style: TextStyle(color: kCiano))
                          else if (serviziSurrexi.value.plus == 'monete') ...[
                            PulsanteOro(tr('Attiva per 30 giorni · {plusMonetePrezzo} 🪙', {'plusMonetePrezzo': plusMonetePrezzo}), dimensione: 14, onTap: _occupato ? null : _plusConMonete),
                            const SizedBox(height: 8),
                            Text(tr('Si paga con le monete del gioco. Nessun rinnovo automatico.'), style: TextStyle(color: kSmorto)),
                          ] else if (!serviziSurrexi.value.soldiPronti)
                            Text(tr('Non disponibile finché l’App Store non è pronto.'), style: TextStyle(color: kSmorto))
                          else if (plus.occupato)
                            Text(tr('In attesa della conferma…'), style: TextStyle(color: kSmorto))
                          else if (prodotto != null) ...[
                            PulsanteOro(tr('Abbonati · {price}/mese', {'price': prodotto.price}), dimensione: 14, onTap: plus.compra),
                            const SizedBox(height: 8),
                            Text(tr('Rinnovo mensile. Gestisci o annulla l’abbonamento dalle impostazioni dell’App Store.'),
                              style: TextStyle(color: kSmorto)),
                            // Apple 3.1.2: accanto all'abbonamento servono i link a termini d'uso e privacy
                            Wrap(spacing: 4, children: [
                              TextButton(onPressed: () => apriPaginaLegale('termini'), child: Text(tr('Termini d\'uso'))),
                              TextButton(onPressed: () => apriPaginaLegale('privacy'), child: Text(tr('Informativa privacy'))),
                            ]),
                          ] else
                            Text(tr('Disponibilità dell’abbonamento da App Store.'), style: TextStyle(color: kSmorto)),
                          if (plus.ripristinabile && !plus.attivo)
                            TextButton(onPressed: plus.occupato ? null : plus.ripristina, child: Text(tr('Ripristina acquisti'))),
                          if (plus.avviso case final avviso?)
                            Text(avviso, style: const TextStyle(color: kOroChiaro)),
                        ]);
                      },
                    ),
                  ]),
                ),
                ] else if (_guadagni)
                  ListenableBuilder(listenable: g.acquistiPlus, builder: (context, _) {
                    final plus = g.acquistiPlus;
                    if (!plus.ripristinabile) return const SizedBox.shrink();
                    return Column(children: [
                      TextButton(onPressed: plus.occupato ? null : plus.ripristina, child: Text(tr('Ripristina acquisti'))),
                      if (plus.avviso case final avviso?) Text(avviso),
                    ]);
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

class _CartaPacchetto extends StatelessWidget {
  final Pacchetto p;
  final VoidCallback? onTap;
  /// Prezzo dell'App Store nella valuta del giocatore; null = non ancora in vendita.
  final String? prezzoStore;
  const _CartaPacchetto({required this.p, required this.onTap, this.prezzoStore});
  @override
  Widget build(BuildContext context) {
    final acquista = prezzoStore == null ? null : onTap;
    return Semantics(
      button: true,
      enabled: acquista != null,
      excludeSemantics: true,
      label: [
        trN(p.totale, '{n} moneta', '{n} monete'),
        if (p.etichetta != null) p.etichetta!,
        prezzoStore ?? tr('Presto'),
      ].join(', '),
      onTap: acquista,
      child: SuperficieTattile(
        onTap: acquista,
        borderRadius: BorderRadius.circular(16),
        child: Ink(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: p.etichetta != null ? kOro : kBordoOro),
            gradient: const LinearGradient(
                begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xEB222041), Color(0xF2100E24), Color(0xE821153C)]),
          ),
          child: Column(children: [
            SizedBox(
              height: 18,
              child: p.etichetta == null
                  ? null
                  : FittedBox(fit: BoxFit.scaleDown, child: Text(p.etichetta!.toUpperCase(), style: const TextStyle(color: kCiano, fontSize: Scala.minima, letterSpacing: 1.5, fontWeight: FontWeight.w700))),
            ),
            const Spacer(),
            // grafica nuova: sacchetti e scrigni di monete dipinti, più ricchi a ogni pacchetto
            if (GraficaNuova.se('assets/grafica/ricompense/monete_pacchetto_${Acquisti.pacchetti.indexOf(p) + 1}.png') case final img?)
              Image.asset(img, width: 64, height: 64, fit: BoxFit.contain)
            else if (GraficaNuova.se(percorsoRicompensa(Bottino.moneta)) case final img?)
              Miniatura3D(percorso: img, lato: 48, alternativa: Image.asset(img, width: 48, height: 48, fit: BoxFit.contain))
            else
              const SizedBox.square(dimension: 40, child: CustomPaint(painter: MonetaCosmica())),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: Text(Lingua.numero(p.monete), style: serif(21, spacing: 0).copyWith(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
            FittedBox(fit: BoxFit.scaleDown, child: Text(p.bonus > 0 ? tr('+{bonus} in regalo', {'bonus': Lingua.numero(p.bonus)}) : tr('monete'),
                style: const TextStyle(color: kSmorto, fontSize: 12))),
            const Spacer(),
            if (prezzoStore == null)
              SizedBox(height: 40, child: Center(child: Text(tr('Presto'),
                style: const TextStyle(color: kSmorto, fontWeight: FontWeight.w700))))
            else
              ExcludeFocus(child: IgnorePointer(child: PulsanteOro(prezzoStore!,
                altezza: 40, dimensione: 15, onTap: acquista))),
          ]),
        ),
      ),
    );
  }
}

class _Oggetto extends StatelessWidget {
  final Widget anteprima;
  final String nome, stato;
  final String? rarita;
  final Color? coloreRarita;
  final bool prezzo, attivo;
  final VoidCallback onTap;
  const _Oggetto(
      {required this.anteprima,
      required this.nome,
      required this.stato,
      required this.prezzo,
      required this.attivo,
      required this.onTap,
      this.rarita,
      this.coloreRarita});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: attivo,
        excludeSemantics: true,
        label: [
          nome,
          if (rarita != null) tr(rarita!),
          if (prezzo && int.tryParse(stato) != null)
            trN(int.parse(stato), '{n} moneta', '{n} monete')
          else
            stato,
        ].join(', '),
        onTap: onTap,
        child: SuperficieTattile(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Ink(
            width: 108,
            padding: const EdgeInsets.fromLTRB(8, 12, 8, 10),
            decoration: tecaVetrina(coloreRarita ?? kViola, attivo),
            child: Column(children: [
              Expanded(child: FittedBox(fit: BoxFit.scaleDown,
                child: Piedistallo(tinta: coloreRarita ?? kViola, child: anteprima))),
              if (rarita != null)
                FittedBox(fit: BoxFit.scaleDown, child: Text(tr(rarita!).toUpperCase(), maxLines: 1,
                    style: TextStyle(color: Color.lerp(coloreRarita ?? kViola, kTesto, .25), fontSize: Scala.minima, letterSpacing: .5, fontWeight: FontWeight.w700))),
              Text(nome, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 13)),
              const SizedBox(height: 4),
              FittedBox(fit: BoxFit.scaleDown, child: prezzo
                  ? Monete(int.tryParse(stato) ?? 0, dimensione: 13)
                  : Text(stato, style: TextStyle(color: attivo ? kOro : kCiano, fontSize: 13, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      );
}

/// Intestazione comune: «Indietro», titolo e monete.
class Intestazione extends StatelessWidget {
  final Gioco gioco;
  final String titolo;
  final VoidCallback? indietro;
  /// Pulsanti propri della pagina, prima del saldo.
  final List<Widget> azioni;
  const Intestazione({super.key, required this.gioco, required this.titolo, this.indietro, this.azioni = const []});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TestataScena(arte: context.findAncestorWidgetOfExactType<Cosmo>()?.scena ?? 'osservatorio',
      child: Row(children: [
        IconButton(tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: indietro ?? () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_rounded, color: Color(0xFFFFEBC5), size: 21)),
        Expanded(child: Padding(padding: const EdgeInsets.symmetric(vertical: 4),
          child: Semantics(header: true, child: ParoleIntere(titolo, righe: 2, allineamento: TextAlign.start,
            stile: serif(24, color: kAvorio).copyWith(height: 1.04))))),
        ...azioni,
        Padding(padding: EdgeInsets.symmetric(horizontal: MediaQuery.sizeOf(context).width < 360 ? 4 : 12),
          // il saldo segue ogni guadagno e ogni spesa, anche quando la pagina non si ridisegna
          child: ValueListenableBuilder(valueListenable: gioco.progressi.saldo, builder: (context, monete, _) => Tooltip(
            message: trN(monete, '{n} moneta', '{n} monete'),
            child: ExcludeSemantics(child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .35),
              child: FittedBox(fit: BoxFit.scaleDown,
                  child: Monete(monete, dimensione: 15)),
            )),
          ))),
      ]),
    ),
  );
}
