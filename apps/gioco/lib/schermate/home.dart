import '../servizi/notifiche.dart';
import '../servizi/eventi.dart';
import '../widget/striscia_eventi.dart';
import '../widget/pannello_account.dart' show InvitoOspite;
import '../servizi/enigma_consigliato.dart';
import '../widget/barra_grafica.dart';
import '../widget/scritta_stile.dart';
import 'sblocco_classificata.dart';
import 'tornei_online.dart' show SchermataTorneoOnline;
import '../servizi/ritmo.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/disponibilita_aethra.dart';
import '../servizi/effetti.dart';
import 'espansioni.dart' show SchermataStorie;
import '../widget/sigillo_stellare.dart';
import '../widget/marchio.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'dart:math' as math;
import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/regali.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart';
import '../servizi/serie.dart';
import 'archivio_daily.dart' show SchermataArchivioDaily;
import '../servizi/account.dart' show Regalo;
import '../servizi/missioni.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/orbi.dart';
import '../widget/vfx_cosmici.dart' show ApparizioneCosmica;
import 'admin.dart';
import 'negozio.dart';
import 'partita.dart';
import 'profilo.dart';
import 'prova.dart';
import 'amici.dart';
import 'detective.dart';
import '../servizi/copertine_casi.dart';
import 'modalita.dart';
import 'benvenuto.dart' show rottaBenvenuto;
import 'online.dart';
import 'ruota.dart';
import 'tutorial.dart';
import 'modalita_hub.dart';
import 'altre_modalita.dart';
import 'party_hub.dart';
import 'competizioni_hub.dart';
import 'club.dart';
import 'parla_aethra.dart';
import 'posta.dart';
import 'impostazioni.dart';
import 'evento.dart';
import '../servizi/posta.dart';
import '../servizi/novita.dart';
import '../servizi/sfida_diretta.dart';
import '../servizi/diagnostica.dart';
import '../servizi/parola_calda.dart';
import '../servizi/tema_festa.dart';
import '../widget/particelle_festa.dart';
import '../servizi/parola_settimana.dart';
import '../servizi/lingua.dart';
import '../servizi/frase_giorno.dart';
import '../widget/frase_giorno.dart';
import '../servizi/date_lingua.dart';
import '../servizi/parere.dart';

/// Home nello stile del gioco web: intestazione con monete e livello, hero con il
/// castello e la rete, il grande GIOCA, le schede illustrate e la barra in basso.
class SchermataHome extends StatefulWidget {
  final Gioco gioco;
  const SchermataHome({super.key, required this.gioco});
  @override
  State<SchermataHome> createState() => _SchermataHomeState();
}

class _SchermataHomeState extends State<SchermataHome> {
  Gioco get g => widget.gioco;
  late final _novita = LettoreNovita((via) async {
    final r = await g.server.get(via, attesa: const Duration(seconds: 6));
    return (stato: r.statusCode, dati: r.bodyBytes);
  });
  final _elenco = ScrollController();
  String? _percorsoInScena;

  void _sbloccaInHome() {
    final percorso = g.scenaClassificataInAttesa;
    if (!mounted || percorso == null || percorso == _percorsoInScena || ModalRoute.of(context)?.isCurrent != true) return;
    if (_elenco.hasClients) _elenco.jumpTo(0);
    setState(() => _percorsoInScena = percorso);
  }

  Future<void> _concludiSblocco(String percorso) async {
    await g.concludiScenaClassificata(percorso);
    if (mounted && _percorsoInScena == percorso) setState(() => _percorsoInScena = null);
  }

  /// Link affinity://amico/AFF-… (QR del profilo), affinity://enigma/<id> (enigmi condivisi),
  /// affinity://daily (widget Daily della Home dell'iPhone) e affinity://caso/caso-N
  /// (widget Detective: apre quel caso).
  StreamSubscription<Uri>? _link;
  String? _ultimoLink;

  Future<void> _apriLink(Uri u) async {
    final testo = u.toString();
    // affinity://daily arriva dal widget della Home dell'iPhone: si può toccare più volte
    if ((u.scheme == 'affinity' && u.host == 'daily') || schedaDailyValida(u)) {
      return _apriDailyDalWidget();
    }
    // affinity://caso/caso-N e affinity://detective arrivano dal widget Detective
    if (u.host == 'caso' || u.host == 'detective') {
      return _apriDetectiveDalWidget(u.pathSegments.isNotEmpty ? Uri.decodeComponent(u.pathSegments.first) : null);
    }
    if (testo == _ultimoLink || !mounted) return;
    _ultimoLink = testo;
    var tipo = u.host;
    final valore = codiceAmicoDaLink(u);
    // link web: cindrime.eu/e/<id> e /a/<codice> (banner dell'App Store e link universali) e,
    // nel gioco dal browser, /gioco/?e=<id> (tasto «Gioca subito nel browser» della pagina sfida)
    if (u.scheme == 'http' || u.scheme == 'https') {
      final s = u.pathSegments;
      if (s.length >= 2 && (s[0] == 'e' || s[0] == 'a')) {
        tipo = s[0] == 'e' ? 'enigma' : 'amico';
      } else if ((u.queryParameters['e'] ?? '').isNotEmpty) {
        tipo = 'enigma';
      } else {
        return;
      }
    }
    if (tipo == 'amico' && valore != null) {
      if (!g.account.registrato) {
        _avvisa(tr('Crea un account dal profilo per aggiungere amici.'));
        return;
      }
      if (valore == g.account.codice) return;
      final (_, e) = await g.account.acc('amico-aggiungi', {'codice': valore});
      _avvisa(e ?? tr('Amicizia fatta! Lo trovi in Amici.'));
      _contaSfide();
    } else if (tipo == 'enigma') {
      final link = richiestaSfida(u);
      final e = link == null ? null : g.catalogo.perId(link.pathSegments.last);
      final esito = controllaSfida(u, DateTime.now(),
          presente: e != null && g.catalogo.liberi.any((x) => x.id == e.id));
      if (esito != EsitoLinkSfida.valido || e == null) {
        if (ModalRoute.of(context)?.isCurrent != true) return;
        final daily = await showDialog<bool>(
          context: context,
          builder: (c) => AlertDialog(
            scrollable: true,
            content: Text(esito == EsitoLinkSfida.scaduto
                ? tr('Questo link di sfida è scaduto.')
                : tr('Questo enigma non è sul dispositivo. Riconnettiti e aggiorna il gioco.')),
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Indietro'))),
              FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Gioca il Daily'))),
            ],
          ),
        );
        if (!mounted) return;
        if (_ultimoLink == testo) _ultimoLink = null;
        if (daily == true) await _apriDailyDalWidget();
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: e, modo: Modo.classic, titolo: tr('ENIGMA CONDIVISO')),
      ));
      if (mounted) setState(() {});
    }
  }

  /// Tocco sul widget Daily: apre la partita del Daily, se la Home è in primo piano.
  bool _dailyInApertura = false;
  Future<void> _apriDailyDalWidget() async {
    if (!mounted || _dailyInApertura) return;
    // se si è già dentro un'altra schermata (magari a metà partita) non la si chiude
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (g.prossimoSolo != null) { _avvisa(tr('Completa prima i dieci enigmi in Solo.')); return; }
    _dailyInApertura = true;
    try {
      final e = await g.dailyDiOggi();
      if (!mounted) return;
      if (g.progressi.dailyFatta(g.oggiDaily)) {
        _avvisa(tr('Daily di oggi già fatto · serie di {serieDaily} giorni. Torna domani!', {'serieDaily': g.progressi.serieDaily}));
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.daily, titolo: g.titoloDaily),
      ));
      if (mounted) setState(() {});
    } finally {
      _dailyInApertura = false;
    }
  }

  /// Tocco su una copertina del widget Detective: apre il Detective direttamente su quel caso
  /// (se è quello in corso si riprende da dove era rimasto).
  bool _detectiveInApertura = false;
  Future<void> _apriDetectiveDalWidget(String? id) async {
    if (!mounted || _detectiveInApertura) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;
    if (g.prossimoSolo != null) { _avvisa(tr('Completa prima i dieci enigmi in Solo.')); return; }
    _detectiveInApertura = true;
    try {
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SchermataDetective(gioco: g, apriCaso: CopertineCasi.valido(id) ? id : null),
      ));
      if (mounted) setState(() {});
    } finally {
      _detectiveInApertura = false;
    }
  }

  /// Scritte cambiate dal pannello admin: la Home si ridisegna con quelle nuove.
  void _aspettoCambiato() {
    if (mounted) setState(() {});
  }

  void _avvisa(String t) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), backgroundColor: const Color(0xFF241C3A)));
  }

  @override
  void dispose() {
    Notifiche.apertura.removeListener(_toccoLocale);
    AspettoRemoto.versione.removeListener(_aspettoCambiato);
    _elenco.dispose();
    _link?.cancel();
    _inviti?.cancel();
    super.dispose();
  }

  /// Inviti a un duello dal vivo: si controllano ogni 8 secondi mentre la Home è aperta.
  Timer? _inviti;
  final _invitiVisti = <String>{};
  bool _invitoAperto = false;

  Future<void> _controllaInviti() async {
    if (_percorsoInScena != null || g.prossimoSolo != null || !g.account.registrato || _invitoAperto || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
    // con l'app in sottofondo o lo schermo spento non si chiede niente al server
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    final (j, _) = await g.account.acc('duello-inviti');
    if (!mounted || j == null || _percorsoInScena != null || ModalRoute.of(context)?.isCurrent != true) return;
    for (final x in (j['inviti'] as List? ?? const [])) {
      final codice = (x as Map)['codice'].toString(), da = x['da'].toString();
      if (!_invitiVisti.add(codice)) continue;
      _invitoAperto = true;
      final si = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF1C1838),
          title: Text(tr('Duello dal vivo'), style: serif(22)),
          content: Text(tr('@{da} ti sfida a un duello: stesso enigma, vince chi trova prima la parola.', {'da': da}),
              style: const TextStyle(color: kTesto, height: 1.4)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Rifiuta'), style: TextStyle(color: kSmorto))),
            SizedBox(width: 120, child: PulsanteOro(tr('Accetta'), altezza: 42, dimensione: 15, onTap: () => Navigator.pop(c, true))),
          ],
        ),
      );
      _invitoAperto = false;
      if (!mounted) return;
      if (si == true) {
        await _apri(SchermataDuello(gioco: g, codiceInvito: codice));
      } else {
        g.account.acc('duello-rifiuta', {'codice': codice});
      }
      return;
    }
  }
  int _nuoviArrivati = 0;
  Map<String, dynamic>? _versioneNuova;
  int _daApprovare = 0, _inRevisione = 0;

  /// Solo per l'admin: quanti enigmi di Surrexi aspettano una decisione.
  Future<void> _contaRevisione() async {
    if (!g.account.admin) return;
    final (j, e) = await g.account.gestione('enigmi?filtro=nuovi');
    if (e != null || j == null || !mounted) return;
    final c = j['conta'] as Map? ?? const {};
    setState(() {
      _daApprovare = (c['nuovo'] as num? ?? 0).toInt();
      _inRevisione = (c['revisione'] as num? ?? 0).toInt();
    });
  }

  int _sfideDaGiocare = 0;

  Future<void> _contaSfide() async {
    if (!g.account.registrato) return;
    final (j, e) = await g.account.acc('sfide');
    if (e != null || j == null || !mounted) return;
    setState(() => _sfideDaGiocare = (j['sfide'] as List? ?? const []).where((x) => x is Map && x['mio'] == null).length);
  }

  /// Idea 92: calendario di 7 giorni con premi crescenti, forziere al 7°.
  /// Idea 18: il lunedì (o alla prima apertura della settimana) il riassunto della settimana passata.
  Future<void> _riepilogo() async {
    final oggi = DateTime.now();
    final lunedi = DateTime(oggi.year, oggi.month, oggi.day).subtract(Duration(days: oggi.weekday - 1));
    final chiave = Progressi.giorno(lunedi);
    if (g.prefs.getString('affinity-riepilogo') == chiave) return;
    final inizio = lunedi.subtract(const Duration(days: 7));
    final sett = [
      for (final x in g.progressi.storico)
        if (DateTime.tryParse('${x['q']}') case final d? when !d.isBefore(inizio) && d.isBefore(lunedi)) x
    ];
    await g.prefs.setString('affinity-riepilogo', chiave);
    if (sett.length < 3 || !mounted) return;
    final vinte = sett.where((x) => x['r'] == true).toList();
    final veloce = vinte.isEmpty ? null : (vinte..sort((a, b) => (a['s'] as num).compareTo(b['s'] as num))).first;
    final indizi = vinte.isEmpty ? 0.0 : vinte.map((x) => (x['i'] as num).toDouble()).reduce((a, b) => a + b) / vinte.length;
    final giorni = {for (final x in sett) '${x['q']}'.substring(0, 10)}.length;
    final frase = vinte.length >= sett.length * .7
        ? tr('Settimana da campione. Questa la metto nel diario.')
        : vinte.length >= sett.length * .4
            ? tr('Buon ritmo. Questa settimana proviamo a salire.')
            : tr('Le parole difficili ti stanno allenando. Si vede.');
    await Posta.aggiungi(
        g.prefs,
        Lettera(
          id: 'settimana-$chiave',
          tipo: 'settimana',
          titolo: tr('La tua settimana'),
          testo: [
            tr('🎮 {sett} partite in {giorni} giorni', {'sett': sett.length, 'giorni': giorni}),
            tr('🏆 {vinte} parole trovate ({length}%)', {'vinte': vinte.length, 'length': (100 * vinte.length / sett.length).round()}),
            if (vinte.isNotEmpty) tr('💡 {replaceAll} indizi in media', {'replaceAll': Lingua.decimale(indizi, 1)}),
            if (veloce != null) tr('⚡ La più veloce: «{p}» in {s} s', {'p': veloce['p'], 's': veloce['s']}),
            tr('Surrexi: «{frase}»', {'frase': frase}),
          ].join('\n'),
        ));
    if (mounted) setState(() {});
  }

  Future<void> _ritiraMissione(String id) async {
    final n = await Obiettivi.ritira(g.progressi, id);
    if (!mounted || n == 0) return;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: const Color(0xFF1E3A2C), content: Text(tr('Missione completata: +{n} monete', {'n': n}))));
  }

  Map? _torneoDaRiprendere;

  Future<void> _aggiornaTorneo() async {
    if (!g.account.registrato || g.prossimoSolo != null) return;
    final (j, _) = await g.account.acc('tornei');
    if (!mounted || j == null) return;
    final t = (j['tornei'] as List? ?? const []).whereType<Map>()
      .where((t) => t['stato'] == 'in_corso' && t['iscritto'] == true &&
        (t['formato'] == 'eliminazione'
          ? ((t['tabellone']?['sfide'] as List?)?.lastOrNull as List? ?? const []).whereType<Map>()
              .any((s) => s['vincitore'] == null && s['mia'] is Map)
          : (t['mio'] is Map && t['mio']['uscito'] != true &&
            ((t['mio']['enigmi'] as List?) ?? const []).whereType<Map>()
              .any((e) => e['stato'] == 'in_corso' || e['stato'] == 'da_aprire')))).firstOrNull;
    if (_torneoDaRiprendere?['id'] != t?['id']) setState(() => _torneoDaRiprendere = t);
  }

  Widget? _riprendiSolo() {
    final dati = g.prefs.getStringList(g.chiaveRivincitaSolo);
    if (dati == null || dati.length != 4) return null;
    final enigma = g.catalogo.perId(dati[0]);
    final da = DateTime.tryParse(dati[3]);
    final pct = double.tryParse(dati[2]);
    if (enigma == null || da == null || pct == null) return null;
    return Padding(padding:const EdgeInsets.only(bottom:10),child:Pannello(child:ListTile(
      leading:const Icon(Icons.star_border, color:kOroChiaro),
      title: Text(DateTime.now().isBefore(da) ? tr('Rivincita pronta domani') : tr('Riprendi il tuo enigma')),
      subtitle: Text(tr('Da superare · {dati} · {pct}', {'dati': dati[1], 'pct': formattaPct(pct)})),
      onTap: DateTime.now().isBefore(da) ? null : () async {
        await Navigator.of(context).push(MaterialPageRoute<bool>(
          builder: (_) => SchermataPartita(unoSolo: true, gioco:g,enigma:enigma,modo:Modo.classic,
            titolo:tr('ALLENAMENTO'),pistaAllenamento:Tentativo(dati[1],pct,0)),
        ));
        if (mounted) setState(() {});
      },
    )));
  }

  Future<void> _sfidaLoki(Enigma e) async {
    await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: e, modo: Modo.classic, titolo: tr('SFIDA DI LOKI')),
    ));
    if (!mounted) return;
    final vinta = await g.chiudiSfidaLoki(e);
    if (!mounted) return;
    setState(() {});
    if (vinta) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        backgroundColor: const Color(0xFF1E3A2C),
        content: Text(tr('LOKI: «Va bene, stavolta hai vinto tu.» +{premioLoki} monete', {'premioLoki': Gioco.premioLoki})),
      ));
    }
  }

  Future<void> _apriAdmin() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAdmin(gioco: g)));
    if (!mounted) return;
    setState(() {});
    _contaRevisione();
    g.scaricaEnigmiAehtra().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void initState() {
    super.initState();
    AspettoRemoto.versione.addListener(_aspettoCambiato);
    final sincronizzato = g.sincronizzaPercorso().then((_) { if (mounted) setState(() {}); });
    g.feedback.invia();
    Diagnostica.versioneNuova().then((v) {
      if (mounted && v != null) setState(() => _versioneNuova = v);
    });
    g.pubblicita.avvia();
    unawaited(g.aggiornaAffinitaPrivata());
    unawaited(g.aggiornaServiziSurrexi());
    Effetti.avviaMusica();
    g.scaricaEnigmiAehtra().then((n) {
      if (mounted) setState(() => _nuoviArrivati = n);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (g.account.registrato && g.prefs.getBool('affinity-prima-sfida') == true) {
        await sincronizzato;
        if (!mounted) return;
        await g.prefs.remove('affinity-prima-sfida');
        if (!mounted) return;
        if (g.prossimoSolo == null) await _apri(SchermataDuello(gioco: g, classificata: false, cercaSubito: true));
        if (!mounted) return;
      }
      if ((kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) && SchermataTutorial.daMostrare(g)) {
        await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataTutorial(gioco: g)));
        if (mounted) setState(() {});
      }
      if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) await _riepilogo();
      await sincronizzato;
      if (!mounted) return;
      _sbloccaInHome();
      Notifiche.apertura.addListener(_toccoLocale);
      _prontaPerNotifiche = true;
      _toccoLocale();
    });
    g.scaricaDifficolta();
    g.aggiornaCategorie();
    g.aggiornaEquivalenze();
    // percentuali aggiornate dal server senza build (non durante i test, che non hanno rete)
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(g.aggiornaArchivioAffinita());
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(g.aggiornaPunteggiMira());
    g.inviaSconosciute();
    g.scaricaModificheCatalogo();
    if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) {
      unawaited(_aggiornaTorneo());
      var giri = 0;
      _inviti = Timer.periodic(const Duration(seconds: 15), (_) {
        if (!Ritmo.inPrimoPiano) return; // niente richieste al server in secondo piano
        // telefono tiepido/caldo o in Risparmio energetico: una richiesta ogni 30 secondi invece di 15
        // (la radio del telefono si spegne tra una e l'altra e scalda meno)
        if ((++giri).isOdd && GraficaVfx.protezione.value != null) return;
        _controllaInviti();
        if (mounted && ModalRoute.of(context)?.isCurrent == true) unawaited(_aggiornaTorneo());
        // chi tiene l'app aperta (o in sottofondo) per giorni riceve lo stesso le percentuali nuove
        if (!kIsWeb) unawaited(g.aggiornaArchivioAffinita(seServe: true));
        if (!kIsWeb) unawaited(g.aggiornaPunteggiMira(seServe: true));
      });
    }
    if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        _link = AppLinks().uriLinkStream.listen(_apriLink, onError: (_) {});
      } catch (_) {}
      unawaited(g.segnaAvvio());
    }
    g.scaricaEvento().then((_) {
      if (mounted) setState(() {});
    });
    _contaSfide();
    g.dailyDiOggi().then((_) {
      if (mounted) setState(() {});
    });
    // widget Detective della Home dell'iPhone (solo iOS; ridisegnato solo se i casi cambiano)
    unawaited(CopertineCasi.aggiornaWidget(g));
    g.account.aggiorna().then((_) => _prendiRegali()).then((_) {
      if (mounted) _contaRevisione();
    });
  }

  Future<void> _gioca(Modo modo) async {
    Diagnostica.usa(modo.name);
    var prossimo = true;
    while (prossimo && mounted) {
      final Enigma? e = switch (modo) {
        Modo.daily => await g.dailyDiOggi(),
        Modo.aehtra => g.catalogo.nuovoAehtra(g.progressi.risolti),
        Modo.classic => g.enigmaDuello(),
        Modo.filo => g.enigmaPerTe(),
      };
      if (e == null) break;
      final r = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: modo, classica: modo == Modo.classic),
      ));
      prossimo = r == true && modo != Modo.daily;
      if (mounted) setState(() {});
    }
  }

  /// Salvaserie (13/12/2026): avviso sulla serie Daily, solo quando serve davvero (vedi servizi/serie.dart).
  List<Widget>? _avvisoSerie(bool iniziale) {
    if (iniziale || !SerieDaily.acceso) return null;
    final stato = g.progressi.statoSerie(Progressi.giorno(g.oggiDaily));
    if (!stato.avvisoHome(DateTime.now().hour)) return null;
    final (titolo, testo) = stato.avviso;
    return [
      Semantics(
        button: true,
        child: GestureDetector(
          onTap: () async {
            if (stato.tipo == TipoSerie.interrotta) {
              await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SchermataArchivioDaily(gioco: g)));
              if (mounted) setState(() {});
            } else {
              await _apriDailyDalWidget();
            }
          },
          child: _Avviso(icona: stato.tipo == TipoSerie.accesa ? Icons.local_fire_department_rounded : Icons.shield_rounded, titolo: titolo, testo: testo),
        ),
      ),
      const SizedBox(height: 10),
    ];
  }

  /// Una sola cosa in evidenza, la più importante del momento.
  List<Widget> _inEvidenza(Enigma? nuovo) {
    final pr = g.progressi;
    Widget? w;
    if (pr.provaDisponibile) {
      w = _SchedaProva(
        grado: pr.prossimoGrado!,
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataProva(gioco: g)));
          if (mounted) setState(() {});
        },
      );
    } else if (g.evento != null) {
      w = _Avviso(
          icona: g.evento!['tipo'] == 'punti' ? Icons.auto_awesome_rounded : Icons.monetization_on_rounded,
          titolo: g.evento!['titolo'].toString(),
          testo: tr('Fino a {evento}: ogni partita vale il doppio di {testo}!', {'evento': _finoA(g.evento!['fino'].toString()), 'testo': g.evento!['tipo'] == 'punti' ? 'punti' : 'monete'}));
    } else if (Gioco.festa() != null && g.enigmiFesta().isNotEmpty) {
      final f = Gioco.festa()!;
      w = GestureDetector(
        onTap: () async {
          final l = g.enigmiFesta();
          await Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: l.first, modo: Modo.aehtra, titolo: 'SPECIALE ${f.$2.toUpperCase()}')));
          if (mounted) setState(() {});
        },
        child: _Avviso(icona: Icons.celebration_rounded, titolo: tr('Speciale {f}', {'f': f.$2}), testo: tr('{enigmiFesta} enigmi a tema scritti da Surrexi: tocca per giocare', {'enigmiFesta': g.enigmiFesta().length})),
      );
    } else if ([DateTime.saturday, DateTime.sunday].contains(DateTime.now().weekday)) {
      w = GestureDetector(
        onTap: () => _apri(SchermataTorneo(gioco: g)),
        child: _Avviso(icona: Icons.emoji_events_rounded, titolo: tr('Torneo del weekend'), testo: tr('5 enigmi uguali per tutti: i primi 3 vincono la coppa. Tocca per giocare')),
      );
    } else if (g.sfidaLoki() case final loki?) {
      w = GestureDetector(
        onTap: () => _sfidaLoki(loki),
        child: Container(
          padding: const EdgeInsets.fromLTRB(10, 10, 14, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(colors: [Color(0xFF3A1430), Color(0xFF1B1738)]),
            border: Border.all(color: const Color(0xFFE0245E)),
          ),
          child: Row(children: [
            ClipOval(child: Image.asset(kImgPersonaggio('loki', 'base'), width: 52, height: 52, fit: BoxFit.cover)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('LOKI TI SFIDA'), style: serif(16, color: const Color(0xFFFF8FB1), spacing: .12)),
                Text(tr('«Una parola difficile, solo per te. Vediamo.»'),
                    style: TextStyle(color: kTesto, fontSize: 13, fontStyle: FontStyle.italic, height: 1.3)),
              ]),
            ),
            Monete(Gioco.premioLoki, dimensione: 14),
          ]),
        ),
      );
    } else if (nuovo != null && _nuoviArrivati > 0) {
      w = GestureDetector(
        onTap: () => _gioca(Modo.aehtra),
        child: _Avviso(icona: Icons.extension_rounded, titolo: tr('Nuovi enigmi'), testo: tr('{nuoviArrivati} enigmi appena creati da Surrexi: tocca per giocare', {'nuoviArrivati': _nuoviArrivati})),
      );
    } else if (ParolaCalda.pronta case final calda? when !g.progressi.risolti.contains(calda.id)) {
      // parola calda del giorno (dicembre 2026): risolverla la accende sulla mappa per tutti
      w = GestureDetector(
        onTap: () async {
          await Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => SchermataPartita(unoSolo: true, gioco: g, enigma: calda, modo: Modo.classic, titolo: tr('PAROLA CALDA'))));
          if (mounted) setState(() {});
        },
        child: _Avviso(icona: Icons.local_fire_department_rounded, titolo: tr('Parola calda del giorno'),
            testo: tr('Manca una sola scoperta per accenderla sulla mappa: risolvi il suo enigma e diventi il suo Scopritore')),
      );
    } else if (ParolaCalda.pronta == null && g.account.registrato) {
      ParolaCalda.di(g).then((e) { if (e != null && mounted) setState(() {}); });
    }
    return w == null ? const [] : [w, const SizedBox(height: 10)];
  }

  Future<void> _soloIniziale() async {
    while (mounted && g.prossimoSolo != null) {
      final e = g.prossimoSolo!;
      final numero = g.soloRisolti + 1;
      final altro = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, classica: true,
          percorsoSolo: true, titolo: 'SOLO · $numero/10')));
      if (!mounted) return;
      setState(() {});
      if (altro != true) break;
      if (g.prossimoSolo == null && e.id == g.catalogo.solo.last) {
        if (g.account.registrato) {
          await _apri(SchermataDuello(gioco: g, classificata: false, cercaSubito: true));
        } else {
          await g.prefs.setBool('affinity-prima-sfida', true);
          if (!mounted) return;
          await Navigator.of(context).pushAndRemoveUntil(rottaBenvenuto(g), (_) => false);
        }
        return;
      }
    }
    await g.sincronizzaPercorso();
    if (mounted) setState(() {});
  }

  Future<void> _evento(EventoHome evento, bool iniziale) async {
    final modo = await Navigator.push<String>(context, MaterialPageRoute(
      builder: (_) => SchermataEvento(evento,
        disponibile: evento.modo != 'Detective' || AspettoRemoto.funzione('detective')),
    ));
    if (!mounted || modo == null || modo != evento.modo || tempoEvento(evento, DateTime.now()) <= Duration.zero) return;
    if (iniziale && modo != 'Solo') {
      _avvisa(Gioco.avvisoPercorsoSolo);
      return;
    }
    switch (modo) {
      case 'Daily': await _apriDailyDalWidget();
      case 'Party': await _apri(SchermataPartyHub(gioco: g));
      case 'Solo': await (iniziale ? _soloIniziale() : _apri(SchermataModalita(gioco: g, soloFocus: true)));
      case 'Detective':
        if (AspettoRemoto.funzione('detective')) await _apriDetectiveDalWidget(null);
    }
  }

  Future<void> _apri(Widget pagina) async {
    Diagnostica.usa(pagina.runtimeType.toString().replaceFirst(tr('Schermata'), ''));
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => pagina));
    if (!mounted) return;
    _sbloccaInHome();
    setState(() {});
    await g.sincronizzaPercorso();
    if (!mounted) return;
    _sbloccaInHome();
    setState(() {});
    _contaSfide();
    if (pagina is! SchermataPosta) _prendiRegali();
  }

  /// Regali e premi arrivati dal server: accreditati in silenzio e messi nella Posta (niente finestre).
  Future<void> _prendiRegali() async {
    if (!g.account.registrato) return;
    final l = await g.account.ritiraRegali();
    final premi = <Regalo>[];
    for (final r in l) {
      if (r.monete > 0 || r.gettoni > 0 || r.scudi > 0 || r.punti > 0 || r.oggetto.isNotEmpty) {
        premi.add(r);
      } else {
        await Posta.aggiungi(g.prefs, letteraDaRegalo(r));
      }
    }
    if (mounted) setState(() {});
    if (premi.isNotEmpty && mounted && ModalRoute.of(context)?.isCurrent == true) {
      await mostraRegali(context, premi);
    }
  }

  void _profilo() => _apri(SchermataProfilo(gioco: g));

  void _voceMenu(String v) => switch (v) {
        'posta' => _apri(SchermataPosta(gioco: g)),
        'profilo' => _profilo(),
        'ruota' => _apri(SchermataRuota(gioco: g)),
        'classifica' => _apri(SchermataClassifica(gioco: g)),
        'amici' => _apri(SchermataAmici(gioco: g)),
        'impostazioni' => _apri(SchermataImpostazioni(gioco: g, novita: _novita)),
        'parere' => Parere.apri(context, g, dove: 'Menu'),
        'admin' => _apriAdmin(),
        _ => null,
      };
  void _negozio() => _apri(SchermataNegozio(gioco: g));

  bool _prontaPerNotifiche = false;

  void _toccoLocale() {
    if (mounted && Notifiche.apertura.value != null) setState(() {});
  }

  void _apriNotifica(Duration _) {
    if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
    final meta = Notifiche.apertura.value;
    if (meta == null) return;
    Notifiche.apertura.value = null;
    switch (meta) {
      case DestinazioneLocale.daily:
        unawaited(_apriDailyDalWidget());
      case DestinazioneLocale.serale:
        unawaited(_apri(SchermataTorneo(gioco: g)));
    }
  }

  @override
  Widget build(BuildContext context) {
    // Una partita aperta resta intatta. Al ritorno la Home ridiventa corrente.
    if (_prontaPerNotifiche && Notifiche.apertura.value != null &&
        ModalRoute.isCurrentOf(context) == true) {
      WidgetsBinding.instance.addPostFrameCallback(_apriNotifica);
    }
    final pr = g.progressi;
    final nuovo = g.catalogo.nuovoAehtra(pr.risolti);
    final iniziale = g.prossimoSolo != null;
    final riprendiSolo = _riprendiSolo();
    final evidenza = iniziale ? const <Widget>[] : _inEvidenza(nuovo);
    final festa = TemaFesta.attivo;
    return Scaffold(
      backgroundColor: kInchiostro,
      extendBody: true, // la barra è trasparente: lo sfondo prosegue sotto la targa, senza fascia nera
      // Surrexi spenta dall'admin: per i giocatori il tasto centrale non c'è proprio (nessun «in viaggio»);
      // l'admin lo vede sempre, per poterla provare.
      bottomNavigationBar: ValueListenableBuilder(valueListenable: serviziSurrexi, builder: (context, _, __) => _Dock(
        onHome: () {},
        onModes: () => _apri(SchermataAltreModalita(gioco: g)),
        onShop: _negozio,
        onClub: () => _apri(SchermataClub(gioco: g)),
        onAethra: aethraDisponibile || g.account.admin ? () => _apri(SchermataParlaAethra(gioco: g)) : null,
      )),
      body: Cosmo(scena: 'osservatorio', 
        intensitaNebulosa: .36,
        accento: festa?.accento ?? kViola,
        // tema delle feste: sfondo e luce fatti apposta (eco/temi_feste.js), poi neve o coriandoli sopra il cielo
        sfondo: festa?.immagine('scena_osservatorio'),
        luce: festa?.luce,
        child: Stack(fit: StackFit.expand, children: [
          if (festa != null && festa.effetto.isNotEmpty && !MediaQuery.disableAnimationsOf(context))
            Positioned.fill(child: ParticelleFesta(tipo: festa.effetto, colore: festa.colorePartic, accento: festa.accento)),
          // niente margine fisso sopra la barra: l'elenco scorre fin sotto la targa (che è trasparente ai lati)
          // e ha in fondo lo spazio della barra, così l'ultima voce non resta mai tagliata a metà.
          Padding(
          padding: EdgeInsets.zero,
          child: SafeArea(
          bottom: false,
          child: Column(children: [
            // intestazione: logo, monete e livello, menu
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
              child: Container(
                padding: const EdgeInsets.only(bottom: 8),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x45D5AF6A)))),
                child: Row(children: [
                  const MarchioAffinity(altezza: 43),
                  const SizedBox(width: 10),
                  const Expanded(child: Align(alignment: Alignment.centerLeft,
                    child: MarchioAffinity(altezza: 29, scritta: true))),
                  const SizedBox(width: 8),
                  Flexible(flex: 2, child: Semantics(
                    button: true, label: tr('Negozio'),
                    child: GestureDetector(
                      onTap: _negozio,
                      behavior: HitTestBehavior.opaque,
                      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44, minWidth: 44), child: Column(
                        mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        FittedBox(fit: BoxFit.scaleDown, child: Monete(pr.monete, dimensione: 15)),
                        const SizedBox(height: 2),
                        Text('LV ${pr.livello} · ${Lingua.numero(pr.punti)} XP',
                            textAlign: TextAlign.end, style: const TextStyle(color: Color(0xFFB9B2DF), fontSize: Scala.minima, letterSpacing: 1.2)),
                      ])),
                    ),
                  )),
                  const SizedBox(width: 10),
                  ContenutoDelGiorno<NovitaDelGiorno>(
                    carica: _novita.carica,
                    builder: (n) => _Menu(
                      novita: n?.daVedere(g.prefs) ?? false,
                      posta: Posta.nonLette(g.prefs) + (Obiettivi.accessoDiOggi(pr) != null ? 1 : 0),
                      admin: g.account.admin,
                      onScelta: _voceMenu,
                    ),
                  ),
                ]),
              ),
            ),
            Expanded(
              child: ListView(
                controller: _elenco,
                physics: _percorsoInScena == null ? null : const NeverScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(16, 12, 16, 18 + BarraInferiore.altezza(context, cinque: aethraDisponibile || g.account.admin)),
                children: [
                  FraseInHome(FraseGiorno(g.prefs, (via) async {
                    final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                    return (stato: r.statusCode, dati: r.bodyBytes);
                  })),
                  ContenutoDelGiorno<String>(
                    carica: (lingua, _) => parolaSettimana((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua),
                    builder: (parola) => parola == null ? const SizedBox.shrink() : Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Center(child: DecoratedBox(
                        decoration: BoxDecoration(color: const Color(0xE615122C),
                          borderRadius: BorderRadius.circular(18), border: Border.all(color: kBordoOro)),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          child: Text("${tr('Parola della settimana')} · $parola", textAlign: TextAlign.center,
                            style: const TextStyle(color: kOroChiaro, fontSize: 15, fontWeight: FontWeight.w600))),
                      )),
                    ),
                  ),
                  if (SchermataDuello.salvato(g) case final duello?)
                    Pannello(child:ListTile(leading:const Icon(Icons.bolt,color:kOroChiaro),
                      title:Text(tr('Rientra nel duello')),
                      subtitle:Text(duello['classificata'] == true ? tr('Classificata 1v1') : tr('Classica 1v1')),
                      onTap:() => _apri(SchermataDuello(gioco:g,riprendi:true,
                        classificata:duello['classificata'] == true,amichevole:duello['amichevole'] == true)))),
                  if (_torneoDaRiprendere case final torneo?)
                    Padding(padding:const EdgeInsets.only(bottom:10),child:Pannello(child:ListTile(
                      leading:const Icon(Icons.emoji_events,color:kOroChiaro), title:Text(tr('Rientra nel torneo')),
                      subtitle:Text(torneo['mondiale'] == true ? tr('Torneo mondiale') : tr('Sfida in corso')),
                      onTap:() => _apri(SchermataTorneoOnline(gioco:g,id:torneo['id'].toString())),
                    ))),
                  if (riprendiSolo != null) riprendiSolo,
                  ContenutoDelGiorno<String>(
                    carica: (lingua, ora) => enigmaConsigliato((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua, ora),
                    builder: (id) {
                      final e = id == null ? null : g.catalogo.perId(id);
                      if (e == null || !g.catalogo.liberi.any((x) => x.id == e.id)) {
                        return const SizedBox.shrink();
                      }
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Pannello(child: ListTile(
                          leading: const Icon(Icons.lightbulb_outline, color: kOroChiaro),
                          title: Text(tr('Enigma consigliato'), style: serif(17)),
                          trailing: const Icon(Icons.chevron_right, color: kOroChiaro),
                          onTap: () => _apri(SchermataPartita(unoSolo: true, gioco: g,
                            enigma: e, modo: Modo.classic, titolo: tr('Enigma consigliato'))),
                        )),
                      );
                    },
                  ),
                  ApparizioneCosmica(
                    child: _Hero(gioco: g,
                      vittorie: g.vittorieClassiche,
                      percorso: _percorsoInScena == g.scenaClassificataInAttesa ? _percorsoInScena : null,
                      inAttesa: g.scenaClassificataInAttesa != null,
                      concludi: _concludiSblocco,
                      enigmiSoloRisolti: iniziale ? g.soloRisolti : null,
                      totaleSolo: g.catalogo.solo.length,
                      onBloccato: () => _avvisa(Gioco.avvisoPercorsoSolo),
                      onClassificata: () => _apri(SchermataDuello(gioco: g, cercaSubito: true)),
                      onClassica: () => _apri(SchermataDuello(gioco: g, cercaSubito: true, classificata: false)),
                      onStorie: () => _apri(SchermataStorie(gioco: g)),
                      onSolo: iniziale ? _soloIniziale : () => _apri(SchermataModalita(gioco: g, soloFocus: true)),
                      onTornei: () => _apri(SchermataCompetizioni(gioco: g)),
                      onParty: () => _apri(SchermataPartyHub(gioco: g)),
                      onRuota: () => _apri(SchermataRuota(gioco: g)),
                      ruotaPronta: !iniziale && pr.ruotaGiorno != Progressi.giorno(DateTime.now()),
                    ),
                  ),
                  ContenutoDelGiorno<List<EventoHome>>(
                    carica: (lingua, ora) => eventiAttivi((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua, ora),
                    builder: (eventi) => StrisciaEventi(eventi ?? const [], apri: (e) => _evento(e, iniziale)),
                  ),
                  if (!g.account.registrato) InvitoOspite(g),
                  if (iniziale && !g.account.registrato)
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushAndRemoveUntil(rottaBenvenuto(g), (_) => false),
                      child: Text(tr('Accedi al tuo account')),
                    ),
                  const SizedBox(height: 14),
                  if (_versioneNuova != null) ...[
                    _Avviso(
                      icona: Icons.system_update_rounded,
                      titolo: tr('Versione {nome} disponibile', {'nome': _versioneNuova!['nome']}),
                      testo: (_versioneNuova!['note'] ?? '').toString().isEmpty
                          ? tr('Installa la nuova versione per avere le ultime correzioni.')
                          : tr('Novità: {note}', {'note': _versioneNuova!['note']}),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (g.account.admin && (_daApprovare > 0 || _inRevisione > 0)) ...[
                    GestureDetector(
                      onTap: _apriAdmin,
                      child: Container(
                        padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(colors: [Color(0xFF3B2A78), Color(0xFF241C4A)]),
                          border: Border.all(color: kViola),
                        ),
                        child: Row(children: [
                          const Text('🧩', style: TextStyle(fontSize: 26)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(_daApprovare > 0 ? tr('{daApprovare} enigmi da approvare', {'daApprovare': _daApprovare}) : tr('Nessun enigma da approvare'),
                                  style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700)),
                              Text(_inRevisione > 0
                                  ? tr('{inRevisione} da rivedere · tocca per aprire il pannello', {'inRevisione': _inRevisione})
                                  : tr('Revisioni e contenuti approvati'),
                                  style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                            ]),
                          ),
                          const Icon(Icons.chevron_right, color: kOroChiaro),
                        ]),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  // salvaserie: la serie Daily da difendere stasera, coperta da uno scudo o da ricucire dall'Archivio
                  ...?_avvisoSerie(iniziale),
                  if (evidenza.isNotEmpty) ...[
                    Row(children: [
                      const Icon(Icons.auto_awesome, color: kOroChiaro, size: 20),
                      const SizedBox(width: 8),
                      ScrittaStile(Scritte.t('home.cielo', tr('Dal cielo di oggi')), chiave: 'home.cielo', style: serif(18, color: kOroTitolo)),
                    ]),
                    const SizedBox(height: 8),
                    ...evidenza,
                  ],
                ],
              ),
            ),

          ]),
        )),
        ]),
      ),
    );
  }
}

/// Il menu a tendina in alto: Posta (col pallino delle novità), Profilo, Classifica, Amici, Impostazioni.
class _Menu extends StatelessWidget {
  final int posta;
  final bool novita;
  final bool admin;
  final void Function(String) onScelta;
  const _Menu({required this.novita, required this.posta, required this.admin, required this.onScelta});
  @override
  Widget build(BuildContext context) {
    PopupMenuItem<String> voce(String v, IconData i, String t, {int badge = 0}) => PopupMenuItem(
          value: v,
          child: Row(children: [
            Icon(i, color: kOro, size: 22),
            const SizedBox(width: 12),
            Expanded(child: Text(t, style: const TextStyle(color: kTesto, fontSize: 15.5))),
            if (badge > 0) _Pallino(badge),
          ]),
        );
    return PopupMenuButton<String>(
      key: const ValueKey('menu-home'),
      tooltip: tr('Menu'),
      color: const Color(0xFF1C1838),
      offset: const Offset(0, 54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF6E5DB0))),
      onSelected: onScelta,
      itemBuilder: (_) => [
        voce('posta', Icons.mail_outline, tr('Posta'), badge: posta),
        voce('profilo', Icons.person_outline, tr('Profilo')),
        voce('ruota', Icons.stars_outlined, tr('Ruota delle stelle')),
        voce('classifica', Icons.leaderboard_outlined, tr('Classifica')),
        voce('amici', Icons.group_outlined, tr('Amici')),
        voce('impostazioni', Icons.settings_outlined, tr('Impostazioni'), badge: novita ? 1 : 0),
        voce('parere', Icons.rate_review_outlined, tr('Invia un parere')),
        if (admin) voce('admin', Icons.admin_panel_settings_outlined, tr('Admin')),
      ],
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 52,
          height: 48,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            color: const Color(0xFF3A2E6E),
            border: Border.all(color: const Color(0xFF6E5DB0)),
          ),
          child: const Icon(Icons.menu, color: kOro),
        ),
        if (novita) const Positioned(top: 0, left: 0, child: Badge(backgroundColor: kOro)),
        if (posta > 0) Positioned(top: -5, right: -5,
          child: Semantics(label: "${tr('Posta')} · $posta", excludeSemantics: true, child: _Pallino(posta))),
      ]),
    );
  }
}

class _Pallino extends StatelessWidget {
  final int n;
  const _Pallino(this.n);
  @override
  Widget build(BuildContext context) => Container(
        constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
        padding: const EdgeInsets.symmetric(horizontal: 5),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: const Color(0xFFBD164A), borderRadius: BorderRadius.circular(10)),
        child: Text(n > 9 ? '9+' : '$n', semanticsLabel: '$n', style: const TextStyle(color: Colors.white, fontSize: Scala.minima, fontWeight: FontWeight.w800)),
      );
}

/// Hub principale: una sola grande orbe online, con accessi rapidi alle attività.
class _Hero extends StatefulWidget {
  final VoidCallback onClassificata, onClassica, onSolo, onTornei, onParty, onRuota, onStorie;
  final int vittorie, totaleSolo;
  final String? percorso;
  final bool inAttesa;
  /// La ruota compare sulla Home solo quando il giro gratis del giorno è pronto.
  final bool ruotaPronta;
  final ValueChanged<String> concludi;
  final int? enigmiSoloRisolti;
  final VoidCallback onBloccato;
  final Gioco gioco;
  const _Hero({required this.gioco,
    required this.vittorie, required this.percorso, required this.inAttesa, required this.concludi,
    required this.enigmiSoloRisolti,
    required this.totaleSolo,
    required this.onBloccato,
    required this.onClassificata,
    required this.onClassica,
    required this.onSolo,
    required this.onTornei,
    required this.onParty, required this.onStorie,
    required this.onRuota,
    this.ruotaPronta = false,
  });
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  bool _preferisceClassificata = true;
  final _campo = GlobalKey(), _centro = GlobalKey(), _titoloOrbe = GlobalKey();
  final _sedi = List.generate(3, (_) => GlobalKey());
  @override
  void didUpdateWidget(_Hero old) {
    super.didUpdateWidget(old);
    if (widget.percorso != null && widget.percorso != old.percorso) _preferisceClassificata = true;
  }
  bool get _classificata => _preferisceClassificata && widget.vittorie >= 10;
  bool get _iniziale => widget.enigmiSoloRisolti != null;
  static String _scena(String nome) => TemaFesta.scena(nome, kImgArte(nome));
  @override
  // Nessuno sfondo proprio: orbe e accessi stanno direttamente sul cielo della home,
  // senza il riquadro con immagine che stonava col resto.
  Widget build(BuildContext context) => SbloccoClassificata(percorso: widget.percorso,
    concludi: widget.concludi, builder: (context, tempo, completa) {
      final evoluta = widget.vittorie >= 10 && (!widget.inAttesa || tempo != null);
      final trasformando = tempo != null;
      final t = tempo ?? 15;
      final classificata = _classificata && evoluta && t >= 11.4;
      return Stack(key: _campo, children: [
        Padding(padding: const EdgeInsets.fromLTRB(6, 48, 6, 16), child: Column(children: [
          LayoutBuilder(builder: (_, bounds) => OrbGioca(key: _centro,
            dimensione: math.min(bounds.maxWidth * .82, math.min(308, MediaQuery.sizeOf(context).height * .38)),
            opacitaTitolo: trasformando ? 1 - faseOrbita(t, .35, 1.4) + faseOrbita(t, 13.78, 14.87) : 1,
            ombraNucleo: trasformando ? faseOrbita(t, 11.42, 12.19) * (1 - faseOrbita(t, 13.64, 14.86)) : 0,
            chiaveTitolo: _titoloOrbe,
            rivelazioneTitolo: trasformando && classificata ? fuocoSulTitolo(t) : null,
            chiaveScritta: _iniziale ? null : classificata ? 'home.orbe.classificata' : 'home.orbe.classica',
            titolo: _iniziale ? 'SOLO' : classificata ? Scritte.t('home.orbe.classificata', tr('CLASSIFICATA')) : Scritte.t('home.orbe.classica', tr('CLASSICA')),
            sotto: _iniziale ? tr('ENIGMA {numero} DI {totale}', {'numero': widget.enigmiSoloRisolti! + 1, 'totale': widget.totaleSolo}) : classificata ? '1V1' : Scritte.t('home.orbe.classica.sotto', tr('ONLINE · 1 CONTRO 1')),
            trama: Aspetto.orbe == kImgSfondo ? _scena(!_iniziale && classificata && !trasformando ? 'anfiteatro' : 'osservatorio') : Aspetto.orbe,
            secondaTrama: trasformando && Aspetto.orbe == kImgSfondo ? _scena('anfiteatro') : null,
            targhetta: Aspetto.orbe == kImgSfondo && TemaFesta.attivo != null,
            allineamentoTrama: allineamentoScena(Aspetto.orbe == kImgSfondo ? _scena(!_iniziale && classificata && !trasformando ? 'anfiteatro' : 'osservatorio') : null),
            fusione: faseOrbita(t, 6.85, 13.65),
            carica: faseOrbita(t, 1.4, 5.2) * (1 - faseOrbita(t, 10.9, 14.7)),
            onTap: trasformando ? completa : _iniziale ? widget.onSolo : classificata ? widget.onClassificata : widget.onClassica)),
          if (_iniziale) ...[
            ScrittaStile(Scritte.t('home.prima', tr('La tua prima costellazione')), chiave: 'home.prima', textAlign: TextAlign.center, style: serif(22, color: kOroTitolo)),
            const SizedBox(height: 4),
            Text(tr('{enigmiSoloRisolti}/{totaleSolo} risolti · Sblocca la Classica 1v1', {'enigmiSoloRisolti': widget.enigmiSoloRisolti, 'totaleSolo': widget.totaleSolo}),
              textAlign: TextAlign.center, style: const TextStyle(color: kTesto)),
            const SizedBox(height: 10),
          ],
          IgnorePointer(ignoring: trasformando, child: Opacity(opacity: 1 - .93 * faseOrbita(t, 0, 1.1) * (1 - faseOrbita(t, 13, 14.7)), child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(
            color: const Color(0xEB110D25), borderRadius: BorderRadius.circular(28),
            border: Border.all(color: kBordoOro)),
            child: Wrap(alignment: WrapAlignment.center, children: [
              _ModalitaHomeChip(testo: _iniziale || widget.vittorie >= 10 ? tr('Classificata') : tr('Classificata · {vittorie}/10', {'vittorie': widget.vittorie}),
                icona: !_iniziale && widget.vittorie >= 10 ? Icons.emoji_events_rounded : Icons.lock_outline,
                selezionata: !_iniziale && classificata, onTap: () {
                  if (_iniziale) return widget.onBloccato();
                  if (widget.vittorie >= 10) { setState(() => _preferisceClassificata = true); return; }
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Vinci 10 partite in Classica 1v1 per sbloccare la Classificata.'))));
                }),
              _ModalitaHomeChip(testo: tr('Classica'), icona: _iniziale ? Icons.lock_outline : Icons.public_rounded,
                selezionata: !_iniziale && !classificata, onTap: _iniziale ? widget.onBloccato
                  : () => setState(() => _preferisceClassificata = false)),
            ])))),
          const SizedBox(height: 16),
          EvidenzaSettimana(gioco: widget.gioco, builder: (scelta) => Row(children: [
            Expanded(child: _OrbeAccessoHome(sede: _sedi[0], gruppo: 0, tempo: tempo, evoluta: evoluta, chiave: 'home.competizioni', titolo: Scritte.t('home.competizioni', tr('Competizioni')), sotto: Scritte.t('home.competizioni.sotto', tr('Tornei e leghe')),
              icona: Icons.emoji_events_rounded, colore: kOroChiaro, bloccata: _iniziale,
              onTap: _iniziale ? widget.onBloccato : widget.onTornei)),
            Expanded(child: evidenziaCarta(scelta, 'solo', _OrbeAccessoHome(sede: _sedi[1], gruppo: 1, tempo: tempo, evoluta: evoluta, chiave: 'home.solo', titolo: Scritte.t('home.solo', tr('Solo Mode')), sotto: Scritte.t('home.solo.sotto', tr('In singolo')),
              icona: Icons.person_rounded, colore: kViola, onTap: widget.onSolo))),
            Expanded(child: evidenziaCarta(_iniziale ? null : scelta, 'party', _OrbeAccessoHome(sede: _sedi[2], gruppo: 2, tempo: tempo, evoluta: evoluta, chiave: 'home.party', titolo: Scritte.t('home.party', tr('Party Mode')), sotto: Scritte.t('home.party.sotto', tr('Con gli amici')),
              icona: Icons.groups_rounded, colore: const Color(0xFFFF9ACD), bloccata: _iniziale,
              onTap: _iniziale ? widget.onBloccato : widget.onParty))),
          ])),
        ])),
        if (trasformando) Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(
          painter: OrbiteClassificate(t, _campo, _centro, _sedi, _titoloOrbe))))),
        Positioned(top: 4, left: 4, child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(backgroundColor: const Color(0xE321183C),
            foregroundColor: kOroChiaro, side: const BorderSide(color: kBordoOro),
            minimumSize: const Size(88, 44)),
          icon: const Icon(Icons.auto_stories_rounded, size: 20), label: Text(Scritte.t('home.storie', tr('Storie')), style: serif(19)),
          onPressed: widget.onStorie)),
        if (widget.ruotaPronta && !trasformando)
          Positioned(top: 4, right: 8, child: _PulsanteRuotaHome(onTap: widget.onRuota)),
      ]);
    });
}

/// Ruota piccola sulla Home: entra girando quando il giro gratis è pronto, con un bagliore dorato
/// leggero e un pallino; dopo il giro sparisce (resta sempre nel menu).
class _PulsanteRuotaHome extends StatefulWidget {
  final VoidCallback onTap;
  const _PulsanteRuotaHome({required this.onTap});
  @override
  State<_PulsanteRuotaHome> createState() => _PulsanteRuotaHomeState();
}

class _PulsanteRuotaHomeState extends State<_PulsanteRuotaHome> {
  // Batte col Ritmo comune (13/12/2026, iPhone caldo): prima era un AnimationController che girava a ogni
  // fotogramma dello schermo per tutto il tempo in cui il giro gratis era pronto, anche col telefono fermo
  // sul tavolo, e ridisegnava l'ombra sfocata 60 volte al secondo. Ora 30 al secondo, a riposo dopo 15
  // secondi senza tocchi, fermo in secondo piano, con la grafica Eco e sotto altre schermate.
  late final CicloRitmo _respiro = CicloRitmo(2.4);
  @override
  void initState() {
    super.initState();
    GraficaVfx.qualita.addListener(_aggiorna);
  }
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _aggiorna();
  }
  void _aggiorna() {
    if (!mounted) return;
    if (MediaQuery.disableAnimationsOf(context) || GraficaVfx.qualita.value == QualitaVfx.eco) {
      _respiro.stop();
    } else if (!_respiro.isAnimating) {
      _respiro.repeat(reverse: true);
    }
  }
  @override
  void dispose() {
    GraficaVfx.qualita.removeListener(_aggiorna);
    _respiro.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final fermo = MediaQuery.disableAnimationsOf(context);
    const lato = 58.0;
    return Semantics(button: true, label: tr('Ruota delle stelle: giro gratis pronto'),
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: Duration(milliseconds: fermo ? 1 : 900),
        curve: Curves.easeOutBack,
        builder: (_, v, child) => Opacity(opacity: v.clamp(0, 1).toDouble(),
          child: Transform.rotate(angle: (1 - v) * -math.pi, child: Transform.scale(scale: .4 + .6 * v, child: child))),
        child: Stack(clipBehavior: Clip.none, children: [
          RepaintBoundary(child: AnimatedBuilder(animation: TickerMode.of(context) ? _respiro : kAlwaysDismissedAnimation,
            builder: (_, child) => Container(
              decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: [
                BoxShadow(color: kOro.withValues(alpha: .22 + .22 * _respiro.value), blurRadius: 10 + 8 * _respiro.value, spreadRadius: 1),
              ]),
              child: child),
            child: InkWell(customBorder: const CircleBorder(), onTap: widget.onTap,
              child: Image.asset('assets/grafica/arte/ruota_astrale.webp', width: lato, height: lato)))),
          Positioned(top: 1, right: 1, child: IgnorePointer(child: Container(width: 13, height: 13,
            decoration: BoxDecoration(color: kOroChiaro, shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2A1F52), width: 2),
              boxShadow: const [BoxShadow(color: Color(0x99FFE7A8), blurRadius: 6)])))),
        ]),
      ));
  }
}

class _OrbeAccessoHome extends StatelessWidget {
  final String titolo, sotto;
  final IconData icona;
  final Color colore;
  final VoidCallback onTap;
  final bool bloccata, evoluta;
  final Key sede;
  final int gruppo;
  final double? tempo;
  const _OrbeAccessoHome({required this.sede, required this.gruppo, required this.tempo, required this.titolo, required this.sotto, required this.icona, required this.colore,
    required this.onTap, this.evoluta = false, this.bloccata = false, this.chiave});
  final String? chiave;
  @override
  Widget build(BuildContext context) {
    final (scena, segno, posto) = switch (icona) {
      Icons.groups_rounded => ('lanterne', Emblema.festa, 'party'),
      Icons.emoji_events_rounded => ('anfiteatro', Emblema.arena, 'competizioni'),
      _ => ('atlante', Emblema.atlante, 'solo'),
    };
    return Semantics(button: true, child: InkWell(onTap: tempo == null ? onTap : null,
      borderRadius: BorderRadius.circular(20),
      child: Column(children: [
        SizedBox(key: sede, height: 76, width: double.infinity,
          child: OrbeInFormazione(tempo: tempo, gruppo: gruppo, evoluta: evoluta,
            scena: scena, segno: segno, colore: colore, medaglione: TemaFesta.medaglione(posto))),
        const SizedBox(height: 7),
        // la Home non scorre: col testo grande le scritte sotto gli orbi crescono al massimo del 15%
        // e vanno a capo solo tra le parole («Tournamen-ts» su iPhone SE, prova di dicembre 2026)
        MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15, child: Column(children: [
          // un filo di spazio tra le tre scritte: «Wettbewerbe» e «Solo-Modus» non si toccano
          Padding(padding: const EdgeInsets.symmetric(horizontal: 4),
            child: FittedBox(fit: BoxFit.scaleDown, child: ScrittaStile(titolo, chiave: chiave, style: serif(17, spacing: 0)))),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 2),
            child: ParoleIntere(bloccata ? Scritte.t('home.bloccata', tr('Dopo il Solo')) : sotto, righe: 2,
              stile: TextStyle(fontSize: 12, height: 1.15, color: bloccata ? kOroChiaro : kTesto))),
        ])),
      ])));
  }
}

class _PolvereCosmicaHome extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    for (var i = 0; i < 68; i++) {
      final x = ((i * 97 + 31) % 997) / 997 * size.width;
      final y = ((i * 193 + 17) % 991) / 991 * size.height;
      final radius = i % 11 == 0 ? 1.5 : .65;
      final color = i % 5 == 0 ? const Color(0xFFFFD894) : const Color(0xFFB9DFFF);
      canvas.drawCircle(Offset(x, y), radius, Paint()..color = color.withValues(alpha: i % 3 == 0 ? .8 : .38));
    }
  }
  @override
  bool shouldRepaint(_PolvereCosmicaHome old) => false;
}

class _ModalitaHomeChip extends StatelessWidget {
  final String testo;
  final IconData icona;
  final bool selezionata;
  final VoidCallback onTap;
  const _ModalitaHomeChip({required this.testo, required this.icona, required this.selezionata, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true, selected: selezionata, label: testo,
        child: Material(
          color: selezionata ? const Color(0xFFE9C88D) : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20), onTap: onTap,
            // almeno 44 punti di altezza, la misura minima di un tasto consigliata da Apple
            child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icona, size: 15, color: selezionata ? const Color(0xFF28183C) : kCiano),
              const SizedBox(width: 5),
              Text(testo, style: TextStyle(color: selezionata ? const Color(0xFF28183C) : kTesto, fontSize: 12, fontWeight: FontWeight.w800)),
            ]))),
          ),
        ),
      );
}

/// Scheda illustrata (modecard del web) con titolo in Georgia.
class _SchedaArte extends StatelessWidget {
  final String arte, titolo, testo;
  final Color? bordo;
  final double altezza;
  final VoidCallback? onTap;
  const _SchedaArte(
      {required this.arte, required this.titolo, required this.testo, this.bordo, this.altezza = 128, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: onTap == null ? .65 : 1,
          child: Container(
            height: altezza,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: bordo ?? kBordoOro, width: bordo == null ? 1 : 1.4),
              image: DecorationImage(image: AssetImage(kImgArte(arte)), fit: BoxFit.cover),
            ),
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 12, 12),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x000D0B20), Color(0xB80D0B20), Color(0xFF151027)],
                  stops: [0, .5, .95],
                ),
              ),
              child: Column(mainAxisAlignment: MainAxisAlignment.end, crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                  Flexible(
                    child: Text(titolo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: serif(21, color: const Color(0xFFFFF1CD), spacing: .04)
                            .copyWith(shadows: const [Shadow(color: Colors.black, blurRadius: 5, offset: Offset(0, 2))])),
                  ),
                ]),
                const SizedBox(height: 3),
                Text(testo, style: const TextStyle(fontSize: 13.5, color: Color(0xFFDDD4EF), fontWeight: FontWeight.w500)),
              ]),
            ),
          ),
        ),
      );
}

/// Accessi principali della Home.
class _Dock extends StatelessWidget {
  final VoidCallback onHome, onModes, onShop, onClub;
  /// null = Surrexi spenta per questo giocatore: il tasto centrale sparisce e le altre 4 voci si dividono la barra.
  final VoidCallback? onAethra;
  const _Dock({required this.onHome, required this.onModes, required this.onAethra, required this.onShop, required this.onClub});

  @override
  Widget build(BuildContext context) {
    VoceBarra v(int n, String titolo, VoidCallback onTap, {bool attiva = false}) => VoceBarra(
      icona: 'assets/grafica/icone/I${n * 2 - 1}.png', iconaAttiva: 'assets/grafica/icone/I${n * 2}.png',
      titolo: titolo, onTap: onTap, attiva: attiva);
    // grafica nuova (9/12/2026): targa dorata a 4 voci; con Surrexi accesa il cammeo sta al centro (targa a 5 voci)
    return BarraInferiore(
      centro: onAethra == null ? null : SizedBox(height: 62, child: FittedBox(fit: BoxFit.scaleDown, child: _AccessoAethra(onTap: onAethra!))),
      voci: [
        v(1, tr('Home'), onHome, attiva: true),
        v(2, tr('Modalità'), onModes),
        v(3, tr('Shop'), onShop),
        v(4, tr('Club'), onClub),
      ],
    );
  }
}

/// Il ritratto a cammeo identifica l'ingresso alla conversazione.
class _AccessoAethra extends StatelessWidget {
  final VoidCallback onTap;
  const _AccessoAethra({required this.onTap});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(valueListenable: serviziSurrexi, builder: (context, _, __) => Semantics(
    button: true,
    label: aethraDisponibile ? tr('Parla con Surrexi') : tr('Surrexi è in viaggio'),
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          FittedBox(fit: BoxFit.scaleDown, child: SizedBox(
            width: 72, height: 55,
            child: Stack(alignment: Alignment.center, children: [
              Container(width: 46, height: 51, padding: const EdgeInsets.all(1.6),
                decoration: BoxDecoration(
                  borderRadius: _voltaAethra,
                  gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                    colors: [Color(0xFFFFF3CE), Color(0xFFA58762), Color(0xFFFFD98A), Color(0xFF986687)]),
                  boxShadow: const [BoxShadow(color: Color(0x665D499A), blurRadius: 12)],
                ),
                child: ClipRRect(borderRadius: _voltaAethra, child: ColoredBox(
                  color: const Color(0xFF302443),
                  child: Transform.scale(scale: 1.32, alignment: Alignment.topCenter,
                    child: Image.asset('assets/studio/vivo/aehtra.webp',
                      fit: BoxFit.cover, alignment: Alignment.topCenter)),
                ))),
              const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _FiligranaAethra()))),
            ]),
          )),
          // niente scritta «Surrexi» sotto il ritratto: nel cerchio della targa non c'è posto (come le altre voci)
        ]),
      ),
    ),
  ));
}

const _voltaAethra = BorderRadius.vertical(top: Radius.circular(24), bottom: Radius.circular(12));

class _FiligranaAethra extends CustomPainter {
  const _FiligranaAethra();

  @override
  void paint(Canvas canvas, Size size) {
    final argento = Paint()..color = const Color(0xFFCAB8E6)..style = PaintingStyle.stroke..strokeWidth = 1;
    final oro = Paint()..color = kOroChiaro;
    for (final lato in [-1, 1]) {
      canvas.save();
      canvas.translate(size.width / 2, 0);
      canvas.scale(lato.toDouble(), 1);
      canvas.drawPath(Path()..moveTo(13, 51)..quadraticBezierTo(31, 44, 32, 24)
        ..quadraticBezierTo(27, 38, 22, 38), argento);
      canvas.drawCircle(const Offset(32, 22), 1.2, oro);
      canvas.restore();
    }
    final x = size.width / 2;
    canvas.drawPath(Path()..moveTo(x, 47)..lineTo(x + 3.5, 50.5)
      ..lineTo(x, 55)..lineTo(x - 3.5, 50.5)..close(), oro);
  }

  @override
  bool shouldRepaint(_FiligranaAethra oldDelegate) => false;
}

/// Idea 91: le 3 missioni del giorno con il pulsante per ritirare il premio.
class _MissioniDelGiorno extends StatelessWidget {
  final List<Map<String, dynamic>> lista;
  final void Function(String id) onRitira;
  const _MissioniDelGiorno({required this.lista, required this.onRitira});
  @override
  Widget build(BuildContext context) => Pannello(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.flag_circle_outlined, color: kOro, size: 22),
            const SizedBox(width: 8),
            Text(tr('Missioni del giorno'), style: serif(17)),
            const Spacer(),
            Text('${lista.where((x) => x['ritirata'] == true).length}/${lista.length}', style: const TextStyle(color: kSmorto, fontSize: 13)),
          ]),
          const SizedBox(height: 6),
          for (final x in lista)
            Builder(builder: (_) {
              final m = Missione.per(x['id'] as String);
              final prog = x['prog'] as int;
              final fatta = prog >= m.obiettivo, ritirata = x['ritirata'] == true;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(children: [
                  Icon(ritirata ? Icons.check_circle : Icons.radio_button_unchecked,
                      color: ritirata ? const Color(0xFF7BE0A0) : (fatta ? kOro : kSmorto), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(m.testo,
                          style: TextStyle(
                              color: ritirata ? kSmorto : kTesto,
                              fontSize: 14,
                              decoration: ritirata ? TextDecoration.lineThrough : null)),
                      if (m.obiettivo > 1 && !ritirata)
                        Padding(
                          padding: const EdgeInsets.only(top: 3),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: LinearProgressIndicator(
                                value: prog / m.obiettivo, minHeight: 5, color: kCiano, backgroundColor: const Color(0x22FFFFFF)),
                          ),
                        ),
                    ]),
                  ),
                  const SizedBox(width: 8),
                  if (fatta && !ritirata)
                    SizedBox(width: 92, child: PulsanteOro(tr('Ritira {premio}', {'premio': m.premio}), altezza: 34, dimensione: 13, onTap: () => onRitira(m.id)))
                  else
                    Opacity(opacity: ritirata ? .4 : 1, child: Monete(m.premio, dimensione: 13)),
                ]),
              );
            }),
        ]),
      );
}

/// Idea 18: quando il livello basta, il grado nuovo si conquista con una prova.
class _SchedaProva extends StatelessWidget {
  final String grado;
  final VoidCallback onTap;
  const _SchedaProva({required this.grado, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(colors: [Color(0xFF3A2A12), Color(0xFF1B1738)]),
            border: Border.all(color: kOro),
            boxShadow: const [BoxShadow(color: Color(0x40E9C88D), blurRadius: 14)],
          ),
          child: Row(children: [
            const Icon(Icons.workspace_premium_outlined, color: kOro, size: 32),
            const SizedBox(width: 12),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Prova di grado: {grado}', {'grado': grado}), style: const TextStyle(color: kOroChiaro, fontSize: 15.5, fontWeight: FontWeight.w700)),
                Text(tr('3 enigmi un po\' sopra il tuo livello: risolvili tutti per salire'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
              ]),
            ),
            const Icon(Icons.chevron_right, color: kOroChiaro),
          ]),
        ),
      );
}

String _finoA(String iso) {
  final d = DateTime.tryParse(iso)?.toLocal();
  if (d == null) return tr('presto');
  return tr('{weekday} alle {hour}:{padLeft}', {'weekday': DateLingua.giorno(d.weekday), 'hour': d.hour, 'padLeft': d.minute.toString().padLeft(2, '0')});
}

/// Riquadro in evidenza in Home (eventi a tempo, speciali delle feste).
class _Avviso extends StatelessWidget {
  final IconData icona;
  final String titolo, testo;
  const _Avviso({required this.icona, required this.titolo, required this.testo});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: const LinearGradient(colors: [Color(0x55E9C88D), Color(0x22714BD8)]),
          border: Border.all(color: kOro),
        ),
        child: Row(children: [
          switch (icona) {
            Icons.shield_rounded => IconaRicompensa(Bottino.scudo, ripiego: icona, colore: kOroChiaro, lato: 30),
            Icons.monetization_on_rounded => IconaRicompensa(Bottino.moneta, ripiego: icona, colore: kOroChiaro, lato: 30),
            Icons.emoji_events_rounded => IconaRicompensa(Bottino.coppa, ripiego: icona, colore: kOroChiaro, lato: 30),
            _ => Icon(icona, size: 30, color: kOroChiaro),
          },
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(titolo.toUpperCase(), style: serif(17, spacing: .08)),
              Text(testo, style: const TextStyle(color: kTesto, fontSize: 13.5, height: 1.3)),
            ]),
          ),
        ]),
      );
}

class _Tessera extends StatelessWidget {
  final IconData icona;
  final String titolo, testo;
  final bool evidenza;
  final VoidCallback onTap;
  /// Banner del pacchetto Studio dietro alla tessera (classica, party, infinity, …).
  final String? banner;
  const _Tessera({required this.icona, required this.titolo, required this.testo, required this.onTap, this.evidenza = false, this.banner});
  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF4A357E), Color(0xFF241A49)]),
            image: banner == null
                ? null
                : DecorationImage(image: AssetImage('assets/studio/banner/$banner.webp'), fit: BoxFit.cover, alignment: const Alignment(.7, 0)),
            border: Border.all(color: evidenza ? kCiano : const Color(0xFF4E4392)),
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icona, color: evidenza ? kCiano : kOro, size: 28),
            const SizedBox(height: 6),
            Text(titolo, style: serif(15, spacing: .02), maxLines: 1, overflow: TextOverflow.ellipsis),
            Text(testo,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: evidenza ? kCiano : kSmorto, fontSize: 11.5, fontWeight: evidenza ? FontWeight.w700 : FontWeight.w400)),
          ]),
        ),
      );
}



/// Una riga di modalità con il suo titolo, che scorre di lato.
class _Sezione extends StatefulWidget {
  final String titolo;
  final List<Widget> tessere;
  const _Sezione({required this.titolo, required this.tessere});
  @override
  State<_Sezione> createState() => _SezioneState();
}

class _SezioneState extends State<_Sezione> with TickerProviderStateMixin {
  bool _aperta = false;

  IconData get _icona => {
        tr('Da solo'): Icons.auto_awesome,
        tr('Con gli amici'): Icons.people_alt_outlined,
        tr('Competizioni'): Icons.emoji_events_outlined,
        tr('Minigiochi'): Icons.casino_outlined,
      }[widget.titolo] ?? Icons.collections_bookmark_outlined;

  @override
  Widget build(BuildContext context) {
    final righe = (widget.tessere.length / 3).ceil();
    final altezza = righe * 104.0 + (righe - 1).clamp(0, 1000) * 9.0;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Material(
        color: const Color(0xDD1B1738),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF5F4BA0))),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          InkWell(
            onTap: () => setState(() => _aperta = !_aperta),
            child: Padding(padding: const EdgeInsets.fromLTRB(14, 12, 14, 12), child: Row(children: [
              Icon(_icona, color: kCiano, size: 22),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(widget.titolo, style: serif(18, color: kOroTitolo)),
                Text(tr('{tessere} attività', {'tessere': widget.tessere.length}), style: const TextStyle(color: kSmorto, fontSize: 12)),
              ])),
              AnimatedRotation(turns: _aperta ? .5 : 0, duration: const Duration(milliseconds: 220),
                child: const Icon(Icons.keyboard_arrow_down_rounded, color: kOroChiaro, size: 27)),
            ])),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260), curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _aperta
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 14),
                    child: SizedBox(
                      height: altezza,
                      child: GridView.builder(
                        padding: EdgeInsets.zero,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: widget.tessere.length,
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3, mainAxisExtent: 104, crossAxisSpacing: 8, mainAxisSpacing: 9,
                        ),
                        itemBuilder: (_, i) => widget.tessere[i],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity, height: 0),
          ),
        ]),
      ),
    );
  }
}

/// Pulsante piccolo dei giri del giorno (Per te, Ruota, Rivincita/Amici): acceso quando c'è qualcosa da fare.
class _Rapido extends StatelessWidget {
  final IconData icona;
  final String titolo;
  final bool acceso;
  final VoidCallback onTap;
  const _Rapido({required this.icona, required this.titolo, required this.acceso, required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: acceso ? const Color(0xFF254572) : const Color(0xFF35275F),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: acceso ? kCiano : kViola.withValues(alpha: .7))),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icona, color: acceso ? kCiano : kSmorto, size: 20),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(titolo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: acceso ? kTesto : kSmorto, fontWeight: FontWeight.w600, fontSize: 14))),
              if (acceso) ...[const SizedBox(width: 4), Container(width: 7, height: 7, decoration: const BoxDecoration(color: kCiano, shape: BoxShape.circle))],
            ]),
          ),
        ),
      );
}
