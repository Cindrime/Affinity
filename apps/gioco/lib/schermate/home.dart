import '../widget/sfera_evolutiva.dart';
import '../servizi/modi.dart';
import '../servizi/notifiche.dart';
import '../servizi/eventi.dart';
import '../widget/striscia_eventi.dart';
import '../widget/pannello_account.dart' show InvitoOspite;
import '../servizi/enigma_consigliato.dart';
import '../widget/barra_grafica.dart';
import '../widget/carta_daily.dart';
import '../widget/scritta_stile.dart';
import 'sblocco_classificata.dart';
import 'tornei_online.dart' show SchermataTorneoOnline;
import '../servizi/ritmo.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/disponibilita_aethra.dart';
import '../servizi/effetti.dart';
import '../widget/movimento.dart' show IngressoOrbe, movimentoRidotto;
import 'espansioni.dart' show SchermataStorie;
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
import '../widget/home/sala_celeste.dart';
import '../servizi/contenuti_server.dart';
import '../servizi/dati.dart';
import '../servizi/serie.dart';
import 'archivio_daily.dart' show SchermataArchivioDaily, giocaDailyArchivio;
import '../servizi/account.dart' show Regalo;
import '../servizi/missioni.dart';
import '../tema.dart';
import '../widget/invito_duello.dart';
import '../widget/sfida_giorno.dart';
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
import 'stanze.dart';
import 'altre_modalita.dart';
import '../widget/pc_largo.dart';
import 'party_hub.dart';
import 'competizioni_hub.dart';
import 'club.dart';
import 'parla_aethra.dart';
import 'posta.dart';
import 'impostazioni.dart';
import 'novita.dart';
import 'diario.dart';
import 'infinito.dart';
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

part '../widget/home/scheda_arte.dart';
part '../widget/home/astrolabio.dart';
part '../widget/home/missioni_del_giorno.dart';
part '../widget/home/riquadri.dart';

/// Home nello stile del gioco web: intestazione con monete e livello, hero con il
/// castello e la rete, il grande GIOCA, le schede illustrate e la barra in basso.
class SchermataHome extends StatefulWidget implements PaginaLargaSempre {
  /// Le prove della Home di prima la spengono (test/flutter_test_config.dart); quelle Celestial la riaccendono.
  @visibleForTesting
  static bool salaCeleste = true;
  final Gioco gioco;
  final Stream<Uri>? link;
  const SchermataHome({super.key, required this.gioco, this.link});
  @override
  State<SchermataHome> createState() => _SchermataHomeState();
}

class _SchermataHomeState extends State<SchermataHome> {
  Gioco get g => widget.gioco;
  late final _novita = LettoreNovita((via) async {
    final r = await g.server.get(via, attesa: const Duration(seconds: 6));
    return (stato: r.statusCode, dati: r.bodyBytes);
  });
  static const _guidaBarra = 'affinity-guida-barra';
  bool _mostraGuida = false;
  bool _guidaEstesa = false;
  String? _percorsoInScena;

  void _sbloccaInHome() {
    final percorso = g.scenaClassificataInAttesa;
    if (!mounted || percorso == null || percorso == _percorsoInScena || ModalRoute.of(context)?.isCurrent != true) return;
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
  InvitoDaily? _dailyInAttesa;

  Future<void> _apriLink(Uri u) async {
    final testo = u.toString();
    // affinity://daily arriva dal widget della Home dell'iPhone: si può toccare più volte
    if (u.scheme == 'affinity' && u.host == 'daily') return _apriDailyDalWidget();
    if (invitoDaily(u) case final invito?) {
      // Lo stream web emette una sola volta, anche mentre il tutorial copre la Home.
      if (!_prontaPerNotifiche) {
        _dailyInAttesa = invito;
        return;
      }
      return _apriDailyDalWidget(invito);
    }
    if (u.path.startsWith('/daily/scheda/') || u.queryParameters.containsKey('daily')) {
      if (mounted && ModalRoute.isCurrentOf(context) == true) _avvisa(tr('Questo link di sfida è scaduto.'));
      return;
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
  Future<void> _apriDailyDalWidget([InvitoDaily? invito]) async {
    if (!mounted || _dailyInApertura) return;
    // se si è già dentro un'altra schermata (magari a metà partita) non la si chiude
    if (ModalRoute.of(context)?.isCurrent != true) return;
    // Un invito dà accesso solo al Daily verificato, senza sbloccare il percorso.
    if (invito == null && g.percorsoBloccato) { _avvisa(tr('Completa prima i dieci enigmi in Solo.')); return; }
    _dailyInApertura = true;
    try {
      final Enigma e;
      try {
        // Il server decide il giorno e serve la lingua scelta dal destinatario.
        e = await g.dailyDiOggi();
        if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
        if (invito != null) {
          final oggi = Progressi.giorno(g.oggiDaily);
          final data = invito.giorno;
          final eta = data == null ? null : Progressi.giorniTra(data, oggi);
          if (eta != null && (eta < 0 || eta > 30)) {
            _avvisa(tr('Questo link di sfida è scaduto.'));
            return;
          }
          if (e.id != invito.id || (data != null && data != oggi)) {
            // Le schede storiche senza data si recuperano per ID. Un link
            // datato non deve mai aprire lo stesso ID in una giornata diversa.
            if (data == oggi) {
              _avvisa(tr('Daily non disponibile in questo momento. Riprova tra poco.'));
              return;
            }
            final giorni = await g.archivioDaily();
            if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
            for (final (giorno, enigma) in giorni) {
              if (enigma.id != invito.id || (data != null && giorno != data)) continue;
              await giocaDailyArchivio(context, g, giorno, enigma, tr('Home'));
              if (mounted) setState(() {});
              return;
            }
            _avvisa(data == null ? tr('Questo link di sfida è scaduto.') :
                tr('Daily non disponibile in questo momento. Riprova tra poco.'));
            return;
          }
        }
      } on StateError {
        if (mounted && ModalRoute.isCurrentOf(context) == true) {
          _avvisa(tr('Daily non disponibile in questo momento. Riprova tra poco.'));
        }
        return;
      }
      if (!mounted || ModalRoute.isCurrentOf(context) != true) return;
      if (g.progressi.dailyFatta(g.oggiDaily)) {
        _avvisa(CartaDaily.avvisoCompletamento(g.progressi.serieDaily));
        return;
      }
      await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.daily, titolo: g.titoloDaily,
          unoSolo: true, etichettaUscita: tr('Home')),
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
    if (g.percorsoBloccato) { _avvisa(tr('Completa prima i dieci enigmi in Solo.')); return; }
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
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t), backgroundColor: const Color(0xFF141832)));
  }

  @override
  void dispose() {
    Notifiche.apertura.removeListener(_toccoLocale);
    AspettoRemoto.versione.removeListener(_aspettoCambiato);
    _link?.cancel();
    _inviti?.cancel();
    super.dispose();
  }

  /// Inviti a un duello dal vivo: si controllano ogni 8 secondi mentre la Home è aperta.
  Timer? _inviti;

  Future<void> _controllaInviti() async {
    if (_percorsoInScena != null || g.percorsoBloccato || !g.account.registrato || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
    // con l'app in sottofondo o lo schermo spento non si chiede niente al server
    if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) return;
    final codice = await chiediInvitoDuello(context, g.account,
        ammesso: () => mounted && _percorsoInScena == null && ModalRoute.of(context)?.isCurrent == true);
    if (codice != null && mounted) await _apri(SchermataDuello(gioco: g, codiceInvito: codice));
  }
  int _nuoviArrivati = 0;
  Map<String, dynamic>? _versioneNuova;
  int _daApprovare = 0, _inRevisione = 0;

  /// Solo per l'admin: quanti enigmi di Mira aspettano una decisione.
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
            tr('Mira: «{frase}»', {'frase': frase}),
          ].join('\n'),
        ));
    if (mounted) setState(() {});
  }

  Map? _torneoDaRiprendere;

  Future<void> _aggiornaTorneo() async {
    if (!g.account.registrato || g.percorsoBloccato) return;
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

  Widget? _riprendiSolo({BuildContext? foglio}) {
    final dati = g.prefs.getStringList(g.chiaveRivincitaSolo);
    if (dati == null || dati.length != 4) return null;
    final enigma = g.catalogo.perId(dati[0]);
    final da = DateTime.tryParse(dati[3]);
    final pct = double.tryParse(dati[2]);
    if (enigma == null || da == null || pct == null) return null;
    return Padding(padding:const EdgeInsets.only(bottom:10),child:Pannello(child:ListTile(
      leading: const MedaglioneCeleste(icona: Icons.star_border),
      title: Text(DateTime.now().isBefore(da) ? tr('Rivincita pronta domani') : tr('Riprendi il tuo enigma')),
      subtitle: Text(tr('Da superare · {dati} · {pct}', {'dati': dati[1], 'pct': formattaPct(pct)})),
      onTap: DateTime.now().isBefore(da) ? null : () async {
        final pista = Tentativo(dati[1], pct, 0);
        // Solo l'enigma corrente può far avanzare il percorso. Il foglio
        // va chiuso perché «Home» e lo sblocco ritornino alla schermata giusta.
        if (g.percorsoBloccato && g.prossimoSolo?.id == enigma.id) {
          if (foglio == null || ModalRoute.isCurrentOf(foglio) != true) return;
          Navigator.pop(foglio);
          await _soloIniziale(rivincita: pista);
          return;
        }
        await Navigator.of(context).push(MaterialPageRoute<bool>(
          builder: (_) => SchermataPartita(unoSolo: true, gioco:g,enigma:enigma,modo:Modo.classic,
            titolo:tr('ALLENAMENTO'),pistaAllenamento:pista),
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
    // tasti degli avvisi e delle pagine create dal pannello: aprono queste parti del gioco
    ContenutiServer.apri = (_, dove) => _apriDestinazione(dove);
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
        if (!g.percorsoBloccato) await _apri(SchermataDuello(gioco: g, classificata: false, cercaSubito: true));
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
      if (_dailyInAttesa case final invito?) {
        _dailyInAttesa = null;
        await _apriDailyDalWidget(invito);
        if (!mounted) return;
      }
      _toccoLocale();
      if (mounted && ModalRoute.of(context)?.isCurrent == true &&
          _percorsoInScena == null && g.prefs.getBool(_guidaBarra) != true) {
        setState(() => _mostraGuida = true);
      }
    });
    g.scaricaDifficolta();
    g.aggiornaCategorie();
    g.aggiornaEquivalenze();
    // percentuali aggiornate dal server senza build (non durante i test, che non hanno rete)
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(g.aggiornaArchivioAffinita());
    if (!kIsWeb && !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(g.aggiornaPunteggiMira());
    unawaited(g.aggiornaComposti());
    g.inviaSconosciute();
    g.scaricaModificheCatalogo();
    if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) {
      unawaited(_aggiornaTorneo());
      final dallUltima = Stopwatch()..start();
      _inviti = Timer.periodic(const Duration(seconds: 15), (_) {
        if (!Ritmo.inPrimoPiano) return; // niente richieste al server in secondo piano
        // 15/12/2026 (telefono bollente): una richiesta ogni 30 secondi invece di 15 (regola
        // rete.secondi_inviti), il doppio col telefono tiepido/caldo o in Risparmio energetico. La radio
        // del telefono resta accesa una decina di secondi dopo ogni richiesta: con 15 s non si spegneva mai.
        // La Home resta sotto anche durante le partite, quindi questo timer gira sempre.
        var ogni = AspettoRemoto.regola<int>('rete.secondi_inviti', 30).clamp(15, 600);
        if (GraficaVfx.protezione.value != null) ogni *= 2;
        if (dallUltima.elapsed.inSeconds + 1 < ogni) return;
        dallUltima.reset();
        _controllaInviti();
        if (mounted && ModalRoute.of(context)?.isCurrent == true) unawaited(_aggiornaTorneo());
        // chi tiene l'app aperta (o in sottofondo) per giorni riceve lo stesso le percentuali nuove
        if (!kIsWeb) unawaited(g.aggiornaArchivioAffinita(seServe: true));
        if (!kIsWeb) unawaited(g.aggiornaPunteggiMira(seServe: true));
      });
    }
    if (widget.link != null || kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) {
      try {
        _link = (widget.link ?? AppLinks().uriLinkStream).listen(_apriLink, onError: (_) {});
      } catch (_) { Diagnostica.recuperoLocale('Ascolto dei link non disponibile'); }
      if (widget.link == null) unawaited(g.segnaAvvio());
    }
    // La prima vista può usare l'evento già noto.
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await g.scaricaEvento();
      if (mounted) setState(() {});
    });
    unawaited(_preparaDaily());
    // widget Detective della Home dell'iPhone (solo iOS; ridisegnato solo se i casi cambiano)
    unawaited(CopertineCasi.aggiornaWidget(g));
    g.account.aggiorna().then((_) => _prendiRegali()).then((_) {
      if (mounted) _contaRevisione();
    });
  }

  Future<void> _preparaDaily() async {
    try {
      await g.dailyDiOggi();
      if (mounted) setState(() {});
    } on StateError {
      // Catalogo locale vuoto e server irraggiungibile. Si riprova al tocco.
    }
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
  List<Widget>? _avvisoSerie(bool iniziale, VoidCallback giocaDaily) {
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
              giocaDaily();
            }
          },
          child: _Avviso(icona: stato.tipo == TipoSerie.accesa ? Icons.local_fire_department_rounded : Icons.shield_rounded, titolo: titolo, testo: testo),
        ),
      ),
      const SizedBox(height: 10),
    ];
  }

  /// Le altre luci del giorno: grado, Mira, ruota, diario e novità, con lo stato vero di ciascuna.
  List<Widget> _ancheOggi(BuildContext ctx, bool iniziale) {
    final pr = g.progressi;
    Future<void> vai(Widget pagina) async {
      await _apri(pagina);
      if (ctx.mounted) (ctx as Element).markNeedsBuild();
    }
    return [
      if (!iniziale && pr.prossimoGrado != null && !pr.provaDisponibile)
        RigaCeleste(icona: Icons.emoji_events_outlined, titolo: tr('Prova di grado'),
          testo: pr.prontoPerProva
              ? tr('Prova per {prossimoGrado}: riprovi domani', {'prossimoGrado': pr.prossimoGrado})
              : tr('Tre enigmi per salire di grado'),
          onTap: () => vai(SchermataProfilo(gioco: g))),
      if (!iniziale)
        RigaCeleste(icona: Icons.auto_awesome_outlined, titolo: tr('Enigma infinito'), testo: tr('Scegli un tema e Mira scrive per te'),
          onTap: () => vai(SchermataInfinito(gioco: g))),
      RigaCeleste(icona: Icons.stars_outlined, titolo: tr('Ruota delle stelle'), testo: tr('Scopri il premio di oggi'),
        onTap: () => vai(SchermataRuota(gioco: g))),
      RigaCeleste(icona: Icons.auto_stories_outlined, titolo: tr('Diario di Mira'), testo: tr('I pensieri della tua guida'),
        onTap: () => vai(SchermataDiario(gioco: g))),
      RigaCeleste(icona: Icons.local_fire_department_outlined, titolo: tr('Novità'), testo: tr('Le ultime luci nel cielo'),
        onTap: () async {
          final n = await _novita.carica(Lingua.codice.value, DateTime.now());
          await n?.segnaViste(g.prefs);
          if (mounted) await vai(SchermataNovita(voci: n?.voci ?? const []));
        }),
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
        child: _Avviso(icona: Icons.celebration_rounded, titolo: tr('Speciale {f}', {'f': f.$2}), testo: tr('{enigmiFesta} enigmi a tema scritti da Mira: tocca per giocare', {'enigmiFesta': g.enigmiFesta().length})),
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
            gradient: const LinearGradient(colors: [Color(0xFF3A1430), Color(0xFF141832)]),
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
        child: _Avviso(icona: Icons.extension_rounded, titolo: tr('Nuovi enigmi'), testo: tr('{nuoviArrivati} enigmi appena creati da Mira: tocca per giocare', {'nuoviArrivati': _nuoviArrivati})),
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

  final _eroe = GlobalKey<_HeroState>();

  IngressoOrbe? _ingressoOrbe() {
    unawaited(Effetti.suono('tocco'));
    Effetti.vibra(1);
    if (movimentoRidotto(context)) return null;
    final sfera = _eroe.currentState?._centro.currentContext?.findRenderObject();
    final area = Navigator.of(context).overlay?.context.findRenderObject();
    if (sfera is! RenderBox || area is! RenderBox || !sfera.hasSize || !area.hasSize || area.size.isEmpty) return null;
    final centro = sfera.localToGlobal(sfera.size.center(Offset.zero), ancestor: area);
    return IngressoOrbe(
      Alignment(2 * centro.dx / area.size.width - 1, 2 * centro.dy / area.size.height - 1),
      sfera.size.height / 2.24 / area.size.shortestSide,
    );
  }

  Future<void> _soloIniziale({IngressoOrbe? ingresso, Tentativo? rivincita}) async {
    final idRivincita = rivincita == null ? null : g.prossimoSolo?.id;
    while (mounted && g.prossimoSolo != null) {
      final e = g.prossimoSolo!;
      final numero = g.soloRisolti + 1;
      final altro = await Navigator.of(context).push<bool>(MaterialPageRoute(
        settings: ingresso,
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, classica: true,
          percorsoSolo: true, pistaAllenamento: e.id == idRivincita ? rivincita : null,
          titolo: 'SOLO · $numero/${g.catalogo.solo.length}')));
      if (!mounted) return;
      setState(() {});
      ingresso = null;
      if (altro != true) break;
      if (g.prossimoSolo == null && e.id == g.catalogo.solo.last) {
        // 15/12/2026: anche chi non ha un account va subito al duello online, da ospite (Andrei: «non voglio
        // obbligare le persone a registrarsi per giocare»). Se l'interruttore admin è spento, come prima.
        if (g.account.registrato || !g.account.ospitiSpenti) {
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

  Future<void> _apri(Widget pagina, {IngressoOrbe? ingresso}) async {
    Diagnostica.usa(nomeSchermataDiagnostica(pagina));
    await Navigator.of(context).push(MaterialPageRoute(settings: ingresso, builder: (_) => pagina));
    if (!mounted) return;
    _sbloccaInHome();
    setState(() {});
    await g.sincronizzaPercorso();
    if (!mounted) return;
    _sbloccaInHome();
    setState(() {});
    if (pagina is! SchermataPosta) _prendiRegali();
    // un amico può aver mandato un invito mentre si era in un'altra pagina: vale solo tre minuti
    if (kIsWeb || !Platform.environment.containsKey('FLUTTER_TEST')) unawaited(_controllaInviti());
  }

  /// La Posta riceve i messaggi prima che il server li rimuova. La Home
  /// mostra i premi solo al profilo che li ha effettivamente ritirati.
  Future<void> _prendiRegali() async {
    if (!g.account.registrato) return;
    final sessione = (g.account.token, g.account.codice);
    final l = await g.account.ritiraRegali(lettera: letteraDaRegalo);
    if (!mounted || sessione != (g.account.token, g.account.codice)) return;
    final premi = <Regalo>[];
    for (final r in l) {
      if (r.monete > 0 || r.gettoni > 0 || r.scudi > 0 || r.punti > 0 || r.oggetto.isNotEmpty) {
        premi.add(r);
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

  /// Destinazioni dei tasti decisi dal server (elenco in [ContenutiServer.destinazioni]).
  void _apriDestinazione(String dove) {
    if (!mounted) return;
    switch (dove) {
      case 'modalita': _apri(SchermataAltreModalita(gioco: g, onSoloIniziale: _soloIniziale));
      case 'detective': if (AspettoRemoto.funzione('detective')) unawaited(_apriDetectiveDalWidget(null));
      case 'shop': _negozio();
      case 'club': _apri(SchermataClub(gioco: g));
      case 'tornei': _apri(SchermataCompetizioni(gioco: g));
      case 'party': _apri(SchermataPartyHub(gioco: g));
      case 'storie': _apri(SchermataStorie(gioco: g));
      default: _voceMenu(dove);
    }
  }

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

  Future<void> _apriOggi() async {
    final largo = LayoutPc.di(context);
    if (_mostraGuida && !largo) unawaited(g.prefs.setBool(_guidaBarra, true));
    // Celestial (22/12/2026): Oggi è una pagina intera, non più un foglio che sale dal basso.
    final gioca = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => StatefulBuilder(builder: (ctx, aggiorna) {
            // Al rientro da una partita aggiorna progressi e inviti.
            ModalRoute.isCurrentOf(ctx);
            final iniziale = g.percorsoBloccato;
            final riprendiSolo = _riprendiSolo(foglio: ctx);
            void apriDaily() => Navigator.of(ctx).pop(true);
            final prima = <Widget>[
                  if (SchermataDuello.salvato(g) case final duello?)
                    Pannello(child:ListTile(leading: const MedaglioneCeleste(icona: Icons.bolt),
                      title:Text(tr('Rientra nel duello')),
                      subtitle:Text(duello['classificata'] == true ? tr('Classificata 1v1') : tr('Classica 1v1')),
                      onTap:() => _apri(SchermataDuello(gioco:g,riprendi:true,
                        classificata:duello['classificata'] == true,amichevole:duello['amichevole'] == true)))),
                  if (SchermataStanze.salvata(g) case final stanza?)
                    Pannello(child:ListTile(leading: const MedaglioneCeleste(icona: Icons.groups),
                      title:Text(tr('Rientra nella stanza')),
                      subtitle:Text(tr('Codice {codice}', {'codice': stanza})),
                      onTap:() => _apri(SchermataStanze(gioco:g,codiceIniziale:stanza)))),
                  if (_torneoDaRiprendere case final torneo?)
                    Padding(padding:const EdgeInsets.only(bottom:10),child:Pannello(child:ListTile(
                      leading: const MedaglioneCeleste(icona: Icons.emoji_events), title:Text(tr('Rientra nel torneo')),
                      subtitle:Text(torneo['mondiale'] == true ? tr('Torneo mondiale') : tr('Sfida in corso')),
                      onTap:() => _apri(SchermataTorneoOnline(gioco:g,id:torneo['id'].toString())),
                    ))),
                  if (riprendiSolo != null) riprendiSolo,
                  if (_mostraGuida && !largo)
                    Material(
                      key: const ValueKey('guida-barra'),
                      color: const Color(0xCB12162F),
                      borderRadius: BorderRadius.circular(14),
                      child: Column(children: [
                        Row(children: [
                          Expanded(child: Semantics(
                            expanded: _guidaEstesa,
                            child: InkWell(
                              key: const ValueKey('guida-apri'),
                              borderRadius: BorderRadius.circular(14),
                              onTap: () => aggiorna(() => _guidaEstesa = !_guidaEstesa),
                              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                                child: Row(children: [
                                  const Icon(Icons.info_outline_rounded, size: 19, color: kOroChiaro),
                                  const SizedBox(width: 10),
                                  Flexible(child: Text(tr('Guida alla barra'),
                                    style: const TextStyle(fontSize: 14, color: kTesto, fontWeight: FontWeight.w600))),
                                  const SizedBox(width: 6),
                                  Icon(_guidaEstesa ? Icons.expand_less : Icons.expand_more,
                                    size: 20, color: kOroChiaro),
                                ])),
                            ),
                          )),
                          IconButton(
                            key: const ValueKey('guida-chiudi'),
                            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                            onPressed: () => aggiorna(() => _mostraGuida = false),
                            icon: const Icon(Icons.close, size: 18),
                          ),
                        ]),
                        if (_guidaEstesa) Padding(
                          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                          child: Text(tr('{home} per tornare qui, {modi} per scegliere come giocare, {shop} per gli acquisti e {club} per giocare insieme.', {
                            'home': tr('Home'), 'modi': tr('Modalità'),
                            'shop': tr('Shop'), 'club': tr('Club'),
                          }), style: const TextStyle(color: kTesto, height: 1.4)),
                        ),
                      ]),
                    ),
            ];
            final oggi = AspettoRemoto.ordina<Widget>('home_sopra', {
                  'avvisi': AvvisiHome(key: const ValueKey('home-avvisi'), prefs: g.prefs),
                  'frase': KeyedSubtree(key: const ValueKey('home-frase'), child: FraseInHome(FraseGiorno(g.prefs, (via) async {
                    final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                    return (stato: r.statusCode, dati: r.bodyBytes);
                  }))),
                  'sfida': SfidaGiornoHome(key: const ValueKey('home-sfida-giorno'), gioco: g),
                  'parola': // chiavi diverse: due ContenutoDelGiorno<String> uno dopo l'altro si scambiavano lo stato quando
                  // sopra compariva o spariva una riga, e la Parola della settimana mostrava l'id dell'Enigma consigliato
                  ContenutoDelGiorno<String>(
                    key: const ValueKey('parola-settimana'),
                    carica: (lingua, _) => parolaSettimana((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua),
                    builder: (parola) => parola == null ? const SizedBox.shrink() : RigaCeleste(
                      icona: Icons.menu_book_outlined, titolo: tr('Parola della settimana'), testo: parola),
                  ),
                  'consigliato': ContenutoDelGiorno<String>(
                    key: const ValueKey('enigma-consigliato'),
                    carica: (lingua, ora) => enigmaConsigliato((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua, ora),
                    builder: (id) {
                      final e = id == null ? null : g.catalogo.perId(id);
                      if (e == null || !g.catalogo.liberi.any((x) => x.id == e.id)) {
                        return const SizedBox.shrink();
                      }
                      return RigaCeleste(
                        icona: Icons.lightbulb_outline, titolo: tr('Enigma consigliato'), testo: tr('Una parola scelta per te'),
                        onTap: () => _apri(SchermataPartita(unoSolo: true, gioco: g,
                          enigma: e, modo: Modo.classic, titolo: tr('Enigma consigliato'))));
                    },
                  ),
                  });
            final dopo = <Widget>[
                  ...AspettoRemoto.ordina<Widget>('home_sotto', {
                  'eventi': ContenutoDelGiorno<List<EventoHome>>(
                    carica: (lingua, ora) => eventiAttivi((via) async {
                      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
                      return (stato: r.statusCode, dati: r.bodyBytes);
                    }, lingua, ora),
                    builder: (eventi) => StrisciaEventi(eventi ?? const [], apri: (e) => _evento(e, iniziale)),
                  ),
                  }),
                  if (!g.account.registrato) InvitoOspite(g),
                  if (iniziale && !g.account.registrato)
                    TextButton(
                      onPressed: () => Navigator.of(context)
                          .pushAndRemoveUntil(rottaBenvenuto(g), (_) => false),
                      child: Text(tr('Accedi al tuo account')),
                    ),
                  if (!g.account.registrato || _versioneNuova != null) const SizedBox(height: 10),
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
                    RigaCeleste(
                      margine: EdgeInsets.zero, icona: Icons.extension_outlined, tinta: kViola,
                      titolo: _daApprovare > 0 ? tr('{daApprovare} enigmi da approvare', {'daApprovare': _daApprovare}) : tr('Nessun enigma da approvare'),
                      testo: _inRevisione > 0
                          ? tr('{inRevisione} da rivedere · tocca per aprire il pannello', {'inRevisione': _inRevisione})
                          : tr('Revisioni e contenuti approvati'),
                      onTap: _apriAdmin),
                    const SizedBox(height: 12),
                  ],
                ];
            final daily = <Widget>[
                  ...?_avvisoSerie(iniziale, apriDaily),
                  CartaDaily(gioco: g, apri: apriDaily),
                  const SizedBox(height: 11),
                  if (!iniziale) ..._inEvidenza(g.catalogo.nuovoAehtra(g.progressi.risolti)),
                ];
            return Scaffold(
              backgroundColor: kInchiostro,
              body: Cosmo(scena: 'affinity_universo', child: SafeArea(child: Column(children: [
                Intestazione(gioco: g, titolo: tr('Oggi'), indietro: () => Navigator.pop(ctx)),
                Expanded(child: LarghezzaPc(massima: 760, child: ListView(
                  key: const ValueKey('pagina-oggi'),
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 28),
                  children: [
                    ...prima, if (prima.isNotEmpty) const SizedBox(height: 11),
                    ...daily, ...oggi, ..._ancheOggi(ctx, iniziale), ...dopo,
                  ],
                ))),
              ]))),
            );
          }),
        ),
      );
    if (gioca == true && mounted) await _apriDailyDalWidget();
    if (mounted) _sbloccaInHome();
  }

  @override
  Widget build(BuildContext context) {
    // Una partita aperta resta intatta. Al ritorno la Home ridiventa corrente.
    if (_prontaPerNotifiche && Notifiche.apertura.value != null &&
        ModalRoute.isCurrentOf(context) == true) {
      WidgetsBinding.instance.addPostFrameCallback(_apriNotifica);
    }
    final pr = g.progressi;
    final iniziale = g.percorsoBloccato;
    final riprendiSolo = _riprendiSolo();
    final festa = TemaFesta.attivo;
    final largo = LayoutPc.di(context);
    final monete = Semantics(
                    button: true, label: tr('Negozio'),
                    child: GestureDetector(
                      onTap: _negozio,
                      behavior: HitTestBehavior.opaque,
                      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44, minWidth: 44), child: Column(
                        mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                        FittedBox(fit: BoxFit.scaleDown, child: Monete(pr.monete, dimensione: 15)),
                        const SizedBox(height: 2),
                        FittedBox(fit: BoxFit.scaleDown, child: Text('LV ${pr.livello} · ${Lingua.numero(pr.punti)} XP',
                            textAlign: TextAlign.end, style: const TextStyle(color: Color(0xFFE0DBFF), fontSize: Scala.minima, letterSpacing: 1.2))),
                      ])),
                    ),
                  );
    final menu = ContenutoDelGiorno<NovitaDelGiorno>(
                    carica: _novita.carica,
                    builder: (n) => _Menu(
                      novita: n?.daVedere(g.prefs) ?? false,
                      posta: Posta.nonLette(g.prefs) + (Obiettivi.accessoDiOggi(pr) != null ? 1 : 0),
                      admin: g.account.admin,
                      onScelta: _voceMenu,
                    ),
);
    Widget eroe({double diametroMassimo = 326}) => ApparizioneCosmica(
                    key: const ValueKey('home-gioca'),
                    child: _Hero(key: _eroe, gioco: g, diametroMassimo: diametroMassimo,
                      vittorie: g.vittorieClassiche,
                      percorso: _percorsoInScena == g.scenaClassificataInAttesa ? _percorsoInScena : null,
                      inAttesa: g.scenaClassificataInAttesa != null,
                      concludi: _concludiSblocco,
                      enigmiSoloRisolti: iniziale ? g.soloRisolti : null,
                      totaleSolo: g.catalogo.solo.length,
                      onClassificata: () => _apri(SchermataDuello(gioco: g, cercaSubito: true), ingresso: _ingressoOrbe()),
                      onClassica: () => _apri(SchermataDuello(gioco: g, cercaSubito: true, classificata: false), ingresso: _ingressoOrbe()),
                      onStorie: () => _apri(SchermataStorie(gioco: g)),
                      onSolo: iniziale ? () => _soloIniziale(ingresso: _ingressoOrbe()) : () => _apri(SchermataModalita(gioco: g, soloFocus: true)),
                      onRuota: () => _apri(SchermataRuota(gioco: g)),
                      ruotaPronta: !iniziale && pr.ruotaGiorno != Progressi.giorno(DateTime.now()),
                    ),
                  );
    final cielo = _CieloOggi(
      onTap: _apriOggi,
      dettaglio: SchermataDuello.salvato(g) != null ? tr('Rientra nel duello')
          : SchermataStanze.salvata(g) != null ? tr('Rientra nella stanza')
          : _torneoDaRiprendere != null ? tr('Rientra nel torneo')
          : riprendiSolo != null ? tr('Solo Mode')
          : null,
    );
    // intestazione: logo, monete e livello, menu
    final intestazione = Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 0),
              child: Container(
                padding: const EdgeInsets.only(bottom: 10),
                decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x38D5AF6A)))),
                child: Row(children: [
                  const ExcludeSemantics(child: MarchioAffinity(altezza: 38)),
                  const SizedBox(width: 7),
                  const Expanded(flex: 6, child: Align(alignment: Alignment.centerLeft,
                    child: MarchioAffinity(altezza: 27, scritta: true))),
                  const SizedBox(width: 8),
                  // Expanded + Align a destra: prima (Flexible) restava uno spazio vuoto e il pulsante menu non arrivava al bordo destro
                  Expanded(flex: 5, child: Align(alignment: Alignment.centerRight, child: monete)),
                  Container(height: 27, width: 1, margin: const EdgeInsets.only(left: 14, right: 6),
                    color: const Color(0x48F5D29E)),
                  menu,
                ]),
              ),
            );
    final misura = MediaQuery.sizeOf(context);
    // in piedi la sala è a tutta altezza; su PC, tablet e telefono girato c'è la sua versione larga
    final celeste = _salaCeleste;
    final celesteLarga = celeste && (largo || misura.height <= misura.width * 1.2);
    return Scaffold(
      backgroundColor: largo ? Colors.transparent : kInchiostro,
      extendBody: true, // la barra è trasparente: lo sfondo prosegue sotto la targa, senza fascia nera
      // Mira spenta dall'admin: per i giocatori il tasto centrale non c'è proprio (nessun «in viaggio»);
      // l'admin lo vede sempre, per poterla provare.
      // PC largo: niente barra da telefono, le stesse voci stanno in alto (_MenuPc)
      bottomNavigationBar: largo ? null : ValueListenableBuilder(valueListenable: serviziSurrexi, builder: (context, _, __) => _Dock(
        onHome: () {},
        onModes: () => _apri(SchermataAltreModalita(gioco: g, onSoloIniziale: _soloIniziale)),
        onShop: _negozio,
        onClub: () => _apri(SchermataClub(gioco: g)),
        onAethra: aethraDisponibile || g.account.admin ? () => _apri(SchermataParlaAethra(gioco: g)) : null,
      )),
      body: celeste ? _corpoCeleste(festa: festa, iniziale: iniziale, larga: celesteLarga, intestazione: largo
            ? Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1640),
                child: Padding(padding: const EdgeInsets.fromLTRB(28, 12, 28, 0), child: _testataPc(monete: monete, menu: menu))))
            : intestazione)
          : largo ? _corpoPc(monete: monete, menu: menu, cielo: cielo, eroe: eroe(diametroMassimo: 356), festa: festa) : Cosmo(scena: 'osservatorio',
        // Una sola animazione di sfondo: la scena stagionale o la
        // nebulosa lenta, entrambe governate da Ritmo e dal profilo Eco.
        sfondoAnimato: festa?.effetto.isNotEmpty != true,
        intensitaNebulosa: .10,
        accento: festa?.accento ?? kViola,
        // tema delle feste: sfondo e luce fatti apposta (eco/temi_feste.js), poi neve o coriandoli sopra il cielo
        sfondo: festa?.immagine('scena_osservatorio'),
        luce: festa?.luce,
        child: Stack(fit: StackFit.expand, children: [
          if (festa != null && festa.effetto.isNotEmpty && !MediaQuery.disableAnimationsOf(context))
            Positioned.fill(child: ParticelleFesta(tipo: festa.effetto, colore: festa.colorePartic, accento: festa.accento)),
          const Positioned.fill(child: IgnorePointer(child: DecoratedBox(
            decoration: BoxDecoration(gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xDC090A21), Color(0x62090A21), Color(0x49090A21), Color(0xCE090A21)],
              stops: [0, .16, .55, 1],
            )),
          ))),
          // Con extendBody la SafeArea include la misura effettiva della
          // targa, anche quando compare il quinto pulsante. Solo il cielo
          // e le particelle continuano dietro la barra.
          SafeArea(child: Column(children: [
            intestazione,
            Expanded(child: LayoutBuilder(builder: (context, spazio) {
              final gioco = eroe();
              if (spazio.maxHeight < 300 && spazio.maxWidth > 440) {
                return Row(children: [
                  Expanded(flex: 3, child: gioco),
                  Expanded(flex: 2, child: Center(child: cielo)),
                ]);
              }
              return Column(children: [
                Expanded(child: gioco),
                Padding(padding: EdgeInsets.symmetric(horizontal: 18,
                  vertical: (spazio.maxHeight * .038).clamp(5.0, 26.0)), child: cielo),
              ]);
            })),
          ])),
        ]),
      ),
    );
  }

  /// Edizione Celestial: la sala dell'osservatorio (interruttore «Edizione Celestial»).
  /// Durante la cerimonia della Classificata resta la Home di prima.
  bool get _salaCeleste => SchermataHome.salaCeleste && AspettoRemoto.funzione('celestial') &&
      g.scenaClassificataInAttesa == null;
  bool _celesteClassificata = true;

  Widget _corpoCeleste({required Widget intestazione, required TemaFesta? festa, required bool iniziale, required bool larga}) {
    final pr = g.progressi;
    final vittorie = g.vittorieClassiche;
    final classificata = !iniziale && _celesteClassificata && vittorie >= 10;
    final titolo = iniziale ? tr('Gioca in Solo') : classificata ? tr('Classificata') : tr('Classica');
    final riprendi = SchermataDuello.salvato(g) != null ? tr('Rientra nel duello')
        : SchermataStanze.salvata(g) != null ? tr('Rientra nella stanza')
        : _torneoDaRiprendere != null ? tr('Rientra nel torneo')
        : _riprendiSolo() != null ? tr('Riprendi Solo Mode')
        : null;
    void gioca() {
      if (iniziale) {
        _soloIniziale(ingresso: _ingressoOrbe());
      } else {
        _apri(SchermataDuello(gioco: g, cercaSubito: true, classificata: classificata), ingresso: _ingressoOrbe());
      }
    }
    void bloccata() {
      final testo = g.account.registrato
          ? tr('Vinci in Classica 1v1 su 10 enigmi diversi per sbloccare la Classificata.')
          : tr('Accedi e vinci in Classica 1v1 su 10 enigmi diversi per sbloccare la Classificata.');
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(testo)));
    }
    final orbe = Aspetto.orbe == kImgSfondo ? null : Aspetto.orbe;
    final impulso = iniziale ? 0 : classificata ? 2 : 1;
    Widget nucleo(double orbita) => NucleoCeleste(
      key: const ValueKey('home-gioca'),
      orbita: orbita,
      evoluzione: AspettoRemoto.funzione('sfera_evolutiva') ?
        SferaEvolutiva(pr.risolti.length, Modi(pr).costellazioniComplete) : null,
      etichetta: iniziale ? tr('Gioca in Solo') : tr('Gioca {modalita}', {'modalita': titolo}),
      onTap: gioca,
    );
    final storie = PillolaCeleste(icona: Icons.auto_stories_rounded, testo: Scritte.t('home.storie', tr('Storie')), serifa: true,
      onTap: () => _apri(SchermataStorie(gioco: g)));
    final grado = PillolaCeleste(icona: Icons.auto_awesome, testo: pr.grado, coloreIcona: const Color(0xFF9DF2FA),
      onTap: () => _voceMenu('profilo'));
    final ruota = !iniziale && pr.ruotaGiorno != Progressi.giorno(DateTime.now())
        ? _PulsanteRuotaHome(onTap: () => _apri(SchermataRuota(gioco: g))) : null;
    final didascalia = iniziale ? tr('La prima costellazione') : tr('Duello online');
    final sotto = iniziale ? tr('Ancora {n} per la Classica', {'n': math.max(0, g.catalogo.solo.length - g.soloRisolti)}) : tr('1 contro 1');
    Widget nome(double corpo) => Text(titolo, textAlign: TextAlign.center,
      style: serif(corpo, color: const Color(0xFFFFF3DB), spacing: -.02)
        .copyWith(shadows: const [Shadow(color: Color(0xFF040A1D), blurRadius: 7, offset: Offset(0, 1)), Shadow(color: Color(0xFF04091E), blurRadius: 13)]));
    Widget riga(double corpo) => Text(sotto,
      style: TextStyle(fontFamily: 'AffinitySans', fontSize: corpo, color: const Color(0xFFE6E9FF), letterSpacing: .6,
        shadows: const [Shadow(color: Color(0xFF040A1D), blurRadius: 7)]));
    Widget scelta(double altezza) => SceltaCeleste(altezza: altezza, voci: [
      (testo: tr('Classica'), bloccata: false, scelta: !classificata,
        onTap: () => setState(() => _celesteClassificata = false)),
      (testo: tr('Classificata'), bloccata: vittorie < 10, scelta: classificata,
        onTap: () => vittorie >= 10 ? setState(() => _celesteClassificata = true) : bloccata()),
    ]);
    final oggi = RigaOggiCeleste(
      key: const ValueKey('home-oggi'),
      titolo: tr('Oggi'),
      dettaglio: riprendi ?? (pr.dailyFatta(g.oggiDaily) ? tr('Hai giocato il Daily · Scopri le sfide') : tr('La sfida del giorno ti aspetta')),
      onTap: _apriOggi,
    );
    if (larga) {
      return Stack(fit: StackFit.expand, children: [
        FondaleSalaLarga(orbe: orbe, impulso: impulso),
        if (festa != null && festa.effetto.isNotEmpty && !MediaQuery.disableAnimationsOf(context))
          Positioned.fill(child: IgnorePointer(child: ParticelleFesta(tipo: festa.effetto, colore: festa.colorePartic, accento: festa.accento))),
        LayoutBuilder(builder: (context, spazio) {
          final w = spazio.maxWidth, h = spazio.maxHeight;
          final sfera = FondaleSalaLarga.sfera(spazio.biggest);
          final basso = h < 560;
          // la colonna dei comandi, contando la tacca del telefono girato
          final tacca = MediaQuery.paddingOf(context);
          final destra = math.max(w * .03, tacca.right + 8);
          final colonna = math.min(430.0, w * .45 - destra);
          return Stack(children: [
            Positioned.fromRect(rect: Rect.fromCenter(center: sfera.center, width: sfera.width * .92, height: sfera.width * .92),
              child: nucleo(sfera.width * .92)),
            SafeArea(child: Column(children: [
              intestazione,
              Expanded(child: Padding(
                padding: EdgeInsets.fromLTRB(w * .55 - tacca.left, basso ? 6 : 14, destra - tacca.right, basso ? 6 : 22),
                child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: SizedBox(width: colonna, child: Column(
                  mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Row(children: [
                      Expanded(child: Align(alignment: Alignment.centerLeft, child: storie)),
                      // sul telefono girato il grado resta nel Profilo: qui verrebbe tagliato
                      if (!basso) Expanded(child: Align(alignment: Alignment.centerRight, child: grado)),
                      if (ruota != null) ...[const SizedBox(width: 10), ruota],
                    ]),
                    SizedBox(height: basso ? 4 : 38),
                    // telefono girato: poca altezza, il nome è già nella scelta d'oro e i comandi restano a misura di dito
                    if (!basso) DidascaliaCeleste(didascalia, dimensione: 12),
                    if (!basso || iniziale) ExcludeSemantics(child: GestureDetector(onTap: gioca, child: Padding(
                      padding: EdgeInsets.symmetric(vertical: basso ? 0 : 6),
                      child: Center(child: FittedBox(fit: BoxFit.scaleDown, child: nome(basso ? 32 : 58)))))),
                    if (!basso || iniziale) Center(child: GestureDetector(onTap: gioca, excludeFromSemantics: true, child: riga(basso ? 13 : 16))),
                    if (!iniziale) Padding(padding: EdgeInsets.only(top: basso ? 4 : 22), child: Center(child: scelta(44))),
                    if (!basso) Padding(padding: const EdgeInsets.only(top: 18),
                      child: PulsanteOro(tr('Gioca'), onTap: gioca)),
                    SizedBox(height: basso ? 8 : 30),
                    SizedBox(height: basso ? 52 : 74, child: oggi),
                  ]))))),
              ),
            ])),
          ]);
        }),
      ]);
    }
    return Stack(fit: StackFit.expand, children: [
      FondaleSalaCeleste(orbe: orbe, impulso: impulso),
      if (festa != null && festa.effetto.isNotEmpty && !MediaQuery.disableAnimationsOf(context))
        Positioned.fill(child: IgnorePointer(child: ParticelleFesta(tipo: festa.effetto, colore: festa.colorePartic, accento: festa.accento))),
      LayoutBuilder(builder: (context, spazio) {
        final h = spazio.maxHeight, w = spazio.maxWidth;
        final basso = h < 640;
        final orbita = math.min(h * .30, w * .62);
        // la barra in basso sta sopra la sala (extendBody): «Oggi» resta sempre sopra la sua targa
        final barra = MediaQuery.paddingOf(context).bottom;
        final altezzaOggi = (h * .084).clamp(52.0, 82.0);
        final altezzaScelta = (h * .045).clamp(44.0, 46.0);
        final oggiSopra = math.min(h * (basso ? .76 : .794), h - barra - 10 - altezzaOggi);
        return Stack(children: [
          Positioned(left: 0, right: 0, top: h * .375 - orbita / 2, child: Center(child: nucleo(orbita))),
          SafeArea(bottom: false, child: Column(children: [
            intestazione,
            if (!basso) Padding(
              padding: EdgeInsets.fromLTRB(w * .05, 10, w * .05, 0),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Flexible(child: Align(alignment: Alignment.centerLeft, child: storie)),
                const SizedBox(width: 12),
                Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                  Align(alignment: Alignment.centerRight, child: grado),
                  if (ruota != null) Padding(padding: const EdgeInsets.only(top: 8), child: ruota),
                ])),
              ]),
            ),
          ])),
          // tra la sfera e «Oggi»: con testi lunghi o ingranditi il blocco si rimpicciolisce invece di coprire «Oggi»
          Positioned(left: 0, right: 0, top: h * (basso ? .52 : .56), bottom: h - oggiSopra + 10 + (iniziale ? 0 : altezzaScelta + 18), child: FittedBox(
            fit: BoxFit.scaleDown, alignment: Alignment.topCenter,
            child: SizedBox(width: w, child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (!basso) DidascaliaCeleste(didascalia, dimensione: (h * .0125).clamp(9.0, 12.0)),
            ExcludeSemantics(child: GestureDetector(onTap: gioca, child: Padding(
              padding: EdgeInsets.only(top: h * .005, bottom: h * .0033),
              child: nome(basso ? 27 : (h * .0525).clamp(32.0, 53.0)),
            ))),
            // come l'astrolabio di prima: sul telefono resta scritto quanti enigmi mancano alla Classica
            if (!basso || iniziale) riga((h * .017).clamp(12.0, 16.0)),
          ])))),
          if (!iniziale) Positioned(left: w * .11, right: w * .11, top: oggiSopra - 10 - altezzaScelta - 10, child: Center(child: scelta(altezzaScelta))),
          Positioned(left: w * .06, right: w * .06, top: oggiSopra, height: altezzaOggi,
            child: oggi),
        ]);
      }),
    ]);
  }

  /// Testata da PC: logo, voci del menu, monete. La stessa nella sala Celestial e nella Home di prima.
  Widget _testataPc({required Widget monete, required Widget menu}) {
    final voci = ValueListenableBuilder(valueListenable: serviziSurrexi, builder: (context, _, __) {
      final surrexi = aethraDisponibile || g.account.admin;
      return LayoutBuilder(builder: (context, spazio) {
        final elenco = <({Widget icona, String titolo, VoidCallback onTap, bool attiva})>[
          (icona: _IconaVocePc.asset(1), titolo: tr('Home'), onTap: () {}, attiva: true),
          (icona: _IconaVocePc.asset(2), titolo: tr('Modalità'), onTap: () => _apri(SchermataAltreModalita(gioco: g, onSoloIniziale: _soloIniziale)), attiva: false),
          (icona: _IconaVocePc.asset(3), titolo: tr('Shop'), onTap: _negozio, attiva: false),
          (icona: _IconaVocePc.asset(4), titolo: tr('Club'), onTap: () => _apri(SchermataClub(gioco: g)), attiva: false),
          (icona: const _IconaVocePc(Icons.leaderboard_outlined), titolo: tr('Classifica'), onTap: () => _voceMenu('classifica'), attiva: false),
          (icona: const _IconaVocePc(Icons.person_outline), titolo: tr('Profilo'), onTap: () => _voceMenu('profilo'), attiva: false),
          if (surrexi)
            (icona: const _IconaVocePc(Icons.auto_awesome), titolo: tr('Mira'), onTap: () => _apri(SchermataParlaAethra(gioco: g)), attiva: false),
        ];
        // finestra stretta: solo le icone (il nome resta nel suggerimento al passaggio del mouse)
        final soloIcone = spazio.maxWidth < elenco.length * 152;
        return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          for (final v in elenco)
            Flexible(child: _VocePc(icona: v.icona, titolo: v.titolo, onTap: v.onTap, attiva: v.attiva, soloIcona: soloIcone)),
        ]);
      });
    });
    return Container(
      padding: const EdgeInsets.only(bottom: 10),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0x45D5AF6A)))),
      child: Row(children: [
        const MarchioAffinity(altezza: 46),
        const SizedBox(width: 10),
        const MarchioAffinity(altezza: 31, scritta: true),
        const SizedBox(width: 24),
        Expanded(child: voci),
        const SizedBox(width: 16),
        monete,
        const SizedBox(width: 14),
        menu,
      ]),
    );
  }

  Widget _corpoPc({required Widget monete, required Widget menu,
      required Widget eroe, required Widget cielo, required TemaFesta? festa}) {
    return SafeArea(child: Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1390),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(28, 12, 28, 0),
        child: Column(children: [
          _testataPc(monete: monete, menu: menu),
          const SizedBox(height: 16),
          Expanded(child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: ClipRRect(borderRadius: BorderRadius.circular(30),
              child: Cosmo(scena: 'osservatorio', sfondoAnimato: festa?.effetto.isNotEmpty != true,
                intensitaNebulosa: .10, accento: festa?.accento ?? kViola,
                sfondo: festa?.immagine('scena_osservatorio'), luce: festa?.luce,
                child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680),
                  child: Column(children: [
                    Expanded(child: eroe),
                    Padding(padding: const EdgeInsets.only(bottom: 12), child: cielo),
                  ]))),
              ),
            ),
          )),
        ]),
      ),
    )));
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
            MedaglioneCeleste(icona: i, lato: 34),
            const SizedBox(width: 12),
            Expanded(child: Text(t, style: const TextStyle(color: kAvorio, fontSize: 15.5, fontWeight: FontWeight.w600))),
            if (badge > 0) _Pallino(badge),
          ]),
        );
    return PopupMenuButton<String>(
      key: const ValueKey('menu-home'),
      tooltip: tr('Menu'),
      color: const Color(0xFF141832),
      // il menu si apre sotto il pulsante, allineato al suo bordo destro (non al centro dello schermo)
      position: PopupMenuPosition.under,
      offset: const Offset(0, 6),
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 260),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: kFiletto)),
      onSelected: onScelta,
      // ordine e voci nascoste decisi dal pannello (regole ordine.menu / nascosti.menu); Admin resta sempre in fondo
      itemBuilder: (_) => [
        ...AspettoRemoto.ordina<PopupMenuEntry<String>>('menu', {
          'posta': voce('posta', Icons.mail_outline, tr('Posta'), badge: posta),
          'profilo': voce('profilo', Icons.person_outline, tr('Profilo')),
          'ruota': voce('ruota', Icons.stars_outlined, tr('Ruota delle stelle')),
          'classifica': voce('classifica', Icons.leaderboard_outlined, tr('Classifica')),
          'amici': voce('amici', Icons.group_outlined, tr('Amici')),
          'impostazioni': voce('impostazioni', Icons.settings_outlined, tr('Impostazioni'), badge: novita ? 1 : 0),
          'parere': voce('parere', Icons.rate_review_outlined, tr('Invia un parere')),
        }),
        if (admin) voce('admin', Icons.admin_panel_settings_outlined, tr('Admin')),
      ],
      child: Stack(clipBehavior: Clip.none, children: [
        Container(
          width: 46,
          height: 46,
          alignment: Alignment.center,
          child: const Icon(Icons.menu_rounded, size: 26, color: kOroChiaro),
        ),
        if (novita) const Positioned(top: 0, left: 0, child: Badge(backgroundColor: kOro)),
        if (posta > 0) Positioned(top: -3, right: -4,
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
  final VoidCallback onClassificata, onClassica, onSolo, onRuota, onStorie;
  final int vittorie, totaleSolo;
  final String? percorso;
  final bool inAttesa;
  /// La ruota compare sulla Home solo quando il giro gratis del giorno è pronto.
  final bool ruotaPronta;
  final ValueChanged<String> concludi;
  final int? enigmiSoloRisolti;
  final Gioco gioco;
  final double diametroMassimo;
  const _Hero({super.key, required this.gioco, required this.diametroMassimo,
    required this.vittorie, required this.percorso, required this.inAttesa, required this.concludi,
    required this.enigmiSoloRisolti,
    required this.totaleSolo,
    required this.onClassificata,
    required this.onClassica,
    required this.onSolo,
    required this.onStorie,
    required this.onRuota,
    this.ruotaPronta = false,
  });
  @override
  State<_Hero> createState() => _HeroState();
}

class _HeroState extends State<_Hero> {
  bool _preferisceClassificata = true;
  final _campo = GlobalKey(), _centro = GlobalKey(), _titoloOrbe = GlobalKey();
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
      final scena = classificata && !trasformando ? 'anfiteatro'
          : TemaFesta.attivo == null ? 'atlante' : 'anfiteatro';
      return LayoutBuilder(builder: (context, spazio) {
        final basso = spazio.maxHeight < 300;
        return Stack(key: _campo, children: [
        Padding(padding: EdgeInsets.fromLTRB(6, basso ? 0 : 48, 6, 0), child: Column(children: [
          Expanded(child: LayoutBuilder(builder: (_, bounds) {
            final d = math.min(bounds.maxWidth * (basso ? .47 : .78),
                math.min(widget.diametroMassimo, bounds.maxHeight / 1.15));
            return Center(child: _PressioneHome(child: Stack(alignment: Alignment.center, children: [
              RepaintBoundary(child: OrbGioca(key: _centro,
                vetro3D: !trasformando, impulso3D: classificata ? 1 : 0,
                evoluzione: !trasformando && AspettoRemoto.funzione('sfera_evolutiva')
                    ? SferaEvolutiva(widget.gioco.progressi.risolti.length, Modi(widget.gioco.progressi).costellazioniComplete)
                    : null,
                dimensione: d,
                opacitaTitolo: trasformando ? 1 - faseOrbita(t, .35, 1.4) + faseOrbita(t, 13.78, 14.87) : 1,
                ombraNucleo: trasformando ? faseOrbita(t, 11.42, 12.19) * (1 - faseOrbita(t, 13.64, 14.86)) : 0,
                chiaveTitolo: _titoloOrbe,
                rivelazioneTitolo: trasformando && classificata ? fuocoSulTitolo(t) : null,
                chiaveScritta: _iniziale ? null : classificata ? 'home.orbe.classificata' : 'home.orbe.classica',
                titolo: _iniziale ? tr('Gioca in Solo').toUpperCase() : classificata ? Scritte.t('home.orbe.classificata', tr('CLASSIFICATA')) : Scritte.t('home.orbe.classica', tr('CLASSICA')),
                sotto: _iniziale ? tr('ENIGMA {numero} DI {totale}', {'numero': widget.enigmiSoloRisolti! + 1, 'totale': widget.totaleSolo}) : classificata ? '1V1' : Scritte.t('home.orbe.classica.sotto', tr('ONLINE · 1 CONTRO 1')),
                trama: Aspetto.orbe == kImgSfondo ? _scena(scena) : Aspetto.orbe,
                secondaTrama: trasformando && Aspetto.orbe == kImgSfondo ? _scena('anfiteatro') : null,
                targhetta: true,
                allineamentoTrama: allineamentoScena(Aspetto.orbe == kImgSfondo ? _scena(scena) : null),
                fusione: faseOrbita(t, 6.85, 13.65),
                carica: faseOrbita(t, 1.4, 5.2) * (1 - faseOrbita(t, 10.9, 14.7)),
                onTap: trasformando ? completa : _iniziale ? widget.onSolo : classificata ? widget.onClassificata : widget.onClassica,
              )),
              // I progressi sono statici durante l'animazione dell'orbe.
              if (!trasformando) Positioned.fill(child: IgnorePointer(
                child: RepaintBoundary(child: CustomPaint(painter: _Astrolabio(
                  d, widget.enigmiSoloRisolti ?? widget.vittorie, _iniziale ? widget.totaleSolo : 10))),
              )),
            ])));
          })),
          SizedBox(height: (spazio.maxHeight * .19).clamp(basso ? 42.0 : 68.0, 88.0),
            child: _iniziale
              ? _PrimaCostellazione(risolti: widget.enigmiSoloRisolti!, totale: widget.totaleSolo)
              : FittedBox(fit: BoxFit.scaleDown, child:
          IgnorePointer(ignoring: trasformando, child: Opacity(opacity: 1 - faseOrbita(t, 0, .85) * (1 - faseOrbita(t, 13, 14.7)), child: Container(padding: const EdgeInsets.all(4), decoration: BoxDecoration(
            color: const Color(0xF6100D26), borderRadius: BorderRadius.circular(20),
            border: Border.all(color: classificata ? kBordoOro : const Color(0x707EAACD))),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              _ModalitaHomeChip(testo: tr('Classica'), icona: Icons.public_rounded,
                selezionata: !classificata, onTap: () => setState(() => _preferisceClassificata = false)),
              _ModalitaHomeChip(classificata: true, testo: widget.vittorie >= 10 || !widget.gioco.account.registrato ? tr('Classificata') : tr('Classificata · {vittorie}/10', {'vittorie': widget.vittorie}),
                icona: widget.vittorie >= 10 ? Icons.emoji_events_rounded : Icons.lock_outline,
                selezionata: classificata, onTap: () {
                  if (widget.vittorie >= 10) { setState(() => _preferisceClassificata = true); return; }
                  final testo = widget.gioco.account.registrato
                      ? tr('Vinci in Classica 1v1 su 10 enigmi diversi per sbloccare la Classificata.')
                      : tr('Accedi e vinci in Classica 1v1 su 10 enigmi diversi per sbloccare la Classificata.');
                  ScaffoldMessenger.of(context)
                    ..hideCurrentSnackBar()
                    ..showSnackBar(SnackBar(content: Text(testo)));
                }),
            ])))))),
        ])),
        // Solo pittura: i satelliti non occupano spazio e non intercettano il tocco.
        if (trasformando) Positioned.fill(child: IgnorePointer(child: RepaintBoundary(child: CustomPaint(
          painter: OrbiteClassificate(t, _campo, _centro, _titoloOrbe))))),
        if (!trasformando)
          Positioned(top: 4, left: 12, child: SizedBox(width: spazio.maxWidth * .42, height: 48, child: FittedBox(alignment: Alignment.centerLeft, fit: BoxFit.scaleDown, child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(backgroundColor: const Color(0xE321183C),
            foregroundColor: kOroChiaro, side: const BorderSide(color: kBordoOro),
            minimumSize: const Size(88, 44)),
          icon: const Icon(Icons.auto_stories_rounded, size: 20), label: Text(Scritte.t('home.storie', tr('Storie')), style: serif(19)),
          onPressed: widget.onStorie)))),
        if (widget.ruotaPronta && !trasformando)
          Positioned(top: 4, right: 8, child: _PulsanteRuotaHome(onTap: widget.onRuota)),
      ]);
      });
    });
}

/// Piccolo movimento iniziale quando il giro gratis è pronto.
class _PulsanteRuotaHome extends StatelessWidget {
  final VoidCallback onTap;
  const _PulsanteRuotaHome({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const lato = 58.0;
    return Semantics(button: true, label: tr('Ruota delle stelle: giro gratis pronto'),
      child: ValueListenableBuilder<QualitaVfx>(
        valueListenable: GraficaVfx.qualita,
        builder: (context, qualita, child) {
          if (MediaQuery.disableAnimationsOf(context) || qualita == QualitaVfx.eco) {
            return child!;
          }
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: -.18, end: 0),
            duration: const Duration(milliseconds: 1050),
            curve: Curves.easeOutCubic,
            builder: (_, angolo, ruota) => Transform.rotate(angle: angolo, child: ruota),
            child: child,
          );
        },
        child: _PressioneHome(child: RepaintBoundary(child: Stack(clipBehavior: Clip.none, children: [
          Material(type: MaterialType.transparency, child: Ink.image(
            image: const AssetImage('assets/grafica/arte/ruota_astrale.webp'), fit: BoxFit.contain, width: lato, height: lato,
            child: InkWell(customBorder: const CircleBorder(), onTap: onTap,
              highlightColor: const Color(0x25FFE7A8), splashFactory: NoSplash.splashFactory))),
          Positioned(top: 1, right: 1, child: IgnorePointer(child: Container(width: 11, height: 11,
            decoration: BoxDecoration(color: kOroChiaro, shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFF2A1F52), width: 2))))),
        ]))),
      ));
  }
}

class _CieloOggi extends StatelessWidget {
  final VoidCallback onTap;
  final String? dettaglio;
  const _CieloOggi({required this.onTap, this.dettaglio});

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 440),
    child: Material(
      key: const ValueKey('home-oggi'),
      clipBehavior: Clip.antiAlias,
      color: const Color(0xFF191735),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: Color(0xBBE5C28A))),
      child: InkWell(onTap: onTap, child: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .084).clamp(52.0, 76.0),
        child: Stack(fit: StackFit.expand, children: [
          Ink.image(image: AssetImage(kImgArte('orizzonte')), fit: BoxFit.cover),
          IgnorePointer(child: DecoratedBox(decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0x8811112A), Color(0xE8171330), Color(0xAD171330)])),
            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(children: [
                const Icon(Icons.auto_awesome, color: kOroChiaro, size: 25),
                const SizedBox(width: 12),
                Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ScrittaStile(Scritte.t('home.cielo', tr('Dal cielo di oggi')), chiave: 'home.cielo', style: serif(21, color: kOroTitolo)),
                  if (dettaglio != null) Text(dettaglio!, style: const TextStyle(color: kTesto)),
                ]))),
                const Icon(Icons.chevron_right, color: kOroChiaro),
              ]),
            ),
          )),
        ]),
      )),
    ),
  );
}

class _ModalitaHomeChip extends StatelessWidget {
  final String testo;
  final IconData icona;
  final bool selezionata, classificata;
  final VoidCallback onTap;
  const _ModalitaHomeChip({this.classificata = false, required this.testo, required this.icona, required this.selezionata, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true, selected: selezionata, label: testo, excludeSemantics: true, onTap: onTap,
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: selezionata ? LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: classificata
                    ? const [Color(0xFFFFE7AB), Color(0xFFE5AD68)]
                    : const [Color(0xFFCAF4FF), Color(0xFF83C5EF)]) : null,
            ),
            child: InkWell(
            borderRadius: BorderRadius.circular(16), onTap: onTap,
            splashFactory: NoSplash.splashFactory,
            highlightColor: selezionata ? const Color(0x30201832) : const Color(0x2BF7D6A9),
            // almeno 44 punti di altezza, la misura minima di un tasto consigliata da Apple
            child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44), child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icona, size: 17, color: selezionata ? const Color(0xFF181C30) : classificata ? kOroChiaro : kCiano),
              const SizedBox(width: 6),
              Flexible(child: Text(testo, textAlign: TextAlign.center, style: TextStyle(
                color: selezionata ? const Color(0xFF181C30) : kTesto,
                fontSize: 13, fontWeight: selezionata ? FontWeight.w800 : FontWeight.w600))),
            ]))),
          )),
        ),
      );
}

/// Accessi principali della Home.
class _Dock extends StatelessWidget {
  final VoidCallback onHome, onModes, onShop, onClub;
  /// null = Mira spenta per questo giocatore: il tasto centrale sparisce e le altre 4 voci si dividono la barra.
  final VoidCallback? onAethra;
  const _Dock({required this.onHome, required this.onModes, required this.onAethra, required this.onShop, required this.onClub});

  @override
  Widget build(BuildContext context) {
    VoceBarra v(int n, String titolo, VoidCallback onTap, {bool attiva = false}) => VoceBarra(
      icona: 'assets/grafica/icone/I${n * 2 - 1}.png', iconaAttiva: 'assets/grafica/icone/I${n * 2}.png',
      titolo: titolo, onTap: onTap, attiva: attiva);
    // grafica nuova (9/12/2026): targa dorata a 4 voci; con Mira accesa il cammeo sta al centro (targa a 5 voci)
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
    label: aethraDisponibile ? tr('Parla con Mira') : tr('Mira è in viaggio'),
    onTap: onTap,
    excludeSemantics: true,
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const _RitrattoDock(),
          // niente scritta «Mira» sotto il ritratto: nel cerchio della targa non c'è posto (come le altre voci)
        ]),
      ),
    ),
  ));
}

class _RitrattoDock extends StatelessWidget {
  const _RitrattoDock();

  @override
  Widget build(BuildContext context) =>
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
            gradient: const LinearGradient(colors: [Color(0xFF3A2A12), Color(0xFF141832)]),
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

/// Icona di una voce del menu in alto su PC: le stesse icone dorate della barra del telefono.
class _IconaVocePc extends StatelessWidget {
  final IconData? icona;
  final int? numero;
  const _IconaVocePc(IconData this.icona) : numero = null;
  const _IconaVocePc.asset(int this.numero) : icona = null;
  @override
  Widget build(BuildContext context) => SizedBox(width: 30, height: 30, child: numero != null
      ? Image.asset('assets/grafica/icone/I${numero! * 2 - 1}.png', fit: BoxFit.contain,
          errorBuilder: (_, __, ___) => const Icon(Icons.circle_outlined, color: kOro))
      : Icon(icona, color: kOroChiaro, size: 26));
}

/// Voce del menu in alto della Home larga su PC (cursore a manina e luce al passaggio del mouse).
class _VocePc extends StatelessWidget {
  final Widget icona;
  final String titolo;
  final VoidCallback onTap;
  final bool attiva, soloIcona;
  const _VocePc({required this.icona, required this.titolo, required this.onTap, required this.attiva, required this.soloIcona});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: Tooltip(
      message: soloIcona ? titolo : '',
      child: Material(
        color: attiva ? const Color(0xCC2D2358) : const Color(0x8C141029),
        shape: StadiumBorder(side: BorderSide(color: attiva ? kOro : const Color(0x55D5AF6A))),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          mouseCursor: SystemMouseCursors.click,
          hoverColor: const Color(0x33D5AF6A),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: soloIcona ? 10 : 14, vertical: 7),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              icona,
              if (!soloIcona) ...[
                const SizedBox(width: 8),
                Flexible(child: Text(titolo, maxLines: 1, overflow: TextOverflow.fade, softWrap: false,
                    style: serif(18, color: attiva ? kOroChiaro : kTesto))),
              ],
            ]),
          ),
        ),
      ),
    ),
  );
}

/// Nome leggibile e STABILE di una schermata per le statistiche d'uso. Non si usa runtimeType:
/// nella versione web (compilata «minificata») i nomi diventano sigle come minifiedCi.
String nomeSchermataDiagnostica(Widget p) {
  if (p is SchermataAltreModalita) return 'Altre modalità';
  if (p is SchermataAmici) return 'Amici';
  if (p is SchermataClassifica) return 'Classifica';
  if (p is SchermataClub) return 'Club';
  if (p is SchermataCompetizioni) return 'Competizioni';
  if (p is SchermataDuello) return 'Duello';
  if (p is SchermataImpostazioni) return 'Impostazioni';
  if (p is SchermataModalita) return 'Modalità';
  if (p is SchermataNegozio) return 'Negozio';
  if (p is SchermataParlaAethra) return 'Parla con Mira';
  if (p is SchermataPartita) return 'Partita';
  if (p is SchermataPartyHub) return 'Party';
  if (p is SchermataPosta) return 'Posta';
  if (p is SchermataProfilo) return 'Profilo';
  if (p is SchermataRuota) return 'Ruota';
  if (p is SchermataStanze) return 'Stanze';
  if (p is SchermataStorie) return 'Storie';
  if (p is SchermataTorneoOnline) return 'Torneo online';
  if (p is SchermataTorneo) return 'Torneo';
  return 'Altra schermata';
}
