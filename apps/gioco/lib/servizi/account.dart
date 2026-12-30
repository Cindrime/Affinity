import 'diagnostica.dart' show Diagnostica;
import 'dart:async';
import 'dart:convert';
import 'package:aehtra_core/aehtra_core.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dati.dart';
import 'dati_account.dart';
import 'posta.dart';
import 'lingua.dart';
import 'messaggio_servizio.dart';

// Client ID OAuth di Google per il gioco Allusive (progetto Google Cloud/Firebase, bundle
// com.affinityla.affinity), tenuti volutamente separati da quelli di Aethra Lab.
// Da riempire con i client ID veri (Web e iOS) prima che il tasto Google compaia nel gioco.
const kGoogleWebClientId = '35793393749-5t2tdcm9to478h8kn50vk8h9tlpoan8r.apps.googleusercontent.com';
const kGoogleIosClientId = '35793393749-4i2ici3lrdvmfvk9urg3l8l2kncometa.apps.googleusercontent.com';

typedef RicevutaEco = ({int monete, int accantonate, int recuperate, int daRecuperare,
    int xp, Future<int?>? livello});

/// Account Allusive: registrazione, accesso, nickname e salvataggio dei progressi
/// sul server di Allusive (rotte /api/acc/ del worker, Durable Object «Utenti»).
/// Chi entra come ospite gioca solo sul telefono.
class Account {
  static const _k = 'affinity-account-v1';
  static final nickValido = RegExp(r'^[a-z0-9_.]{3,16}$');

  final SharedPreferences _p;
  final Server _s;
  final Progressi progressi;

  String? token;
  String nick = '', codice = '', email = '';
  bool admin = false;
  String? ultimoSalvataggio;

  /// Email confermata col codice (o account Apple/Google). null = il server non l'ha ancora detto (versione vecchia).
  bool? emailConfermata;

  /// Esito dell'invio del codice di conferma fatto dalla registrazione ({inviato, premio, errore}).
  Map<String, dynamic>? confermaDopoRegistrazione;

  /// Altri dati già presenti sull'account (per esempio quelli di un'altra versione del gioco): si conservano.
  Map<String, dynamic> _altri = {};
  Timer? _attesa;

  Account(this._p, this._s, this.progressi) {
    try {
      final j = jsonDecode(_p.getString(_k) ?? '{}') as Map<String, dynamic>;
      token = j['token'] as String?;
      nick = (j['nick'] as String?) ?? '';
      codice = (j['codice'] as String?) ?? '';
      email = (j['email'] as String?) ?? '';
      admin = j['admin'] == true;
      emailConfermata = j['emailConfermata'] as bool?;
      ultimoSalvataggio = j['ultimo'] as String?;
      _altri = (j['altri'] as Map<String, dynamic>?) ?? {};
    } catch (_) { Diagnostica.recuperoLocale('Lettura dello stato locale non riuscita'); }
    progressi.dopoSalvataggio = () {
      if (!registrato) return;
      _attesa?.cancel();
      _attesa = Timer(const Duration(seconds: 3), salvaSulServer);
    };
  }

  bool get registrato => token != null;

  /// Vero dopo aver creato un account nuovo (email, Google o Apple) su questo telefono, finché la prima
  /// partita guidata non è stata giocata: la Benvenuto la apre anche se il telefono l'ha già vista con un
  /// altro account. Resta salvato sul telefono (build 685: se l'app si chiudeva o veniva riaperta dopo la
  /// registrazione, per esempio per leggere il codice nella Mail, la guida si perdeva e si finiva in Home).
  bool get appenaCreato => registrato && codice.isNotEmpty && _p.getString(kGuidaDaFare) == codice;
  set appenaCreato(bool v) {
    if (v && codice.isNotEmpty) {
      _p.setString(kGuidaDaFare, codice);
    } else if (!v) {
      _p.remove(kGuidaDaFare);
    }
    _guidaInAttesa = v && codice.isEmpty;
  }

  /// Il codice dell'account arriva con il profilo, dopo il token: [appenaCreato] lo segna appena c'è.
  bool _guidaInAttesa = false;
  static const kGuidaDaFare = 'affinity-guida-account';

  /// La prima partita guidata è stata giocata (o saltata).
  Future<void> guidaFatta() async => _p.remove(kGuidaDaFare);

  // ---- economia sul server (dicembre 2026): quando il server la attiva, vale il suo saldo
  bool economiaAttiva = false;
  int? xpServer, ratingServer;
  static const _kCodaEco = 'affinity-coda-economia-v1';

  void _economia(Object? e) {
    if (e is! Map || e['monete'] is! num) return;
    economiaAttiva = true;
    progressi.monete = (e['monete'] as num).toInt();
    xpServer = (e['xp'] as num?)?.toInt();
    ratingServer = (e['rating'] as num?)?.toInt();
    if (xpServer != null && xpServer! > progressi.punti) progressi.punti = xpServer!;
  }

  /// Crea il saldo sul server (solo se il server ha attivato l'economia) dopo aver salvato i progressi.
  Future<void> avviaEconomia() async {
    if (!_profiloAttivo) return;
    final sessione = (token, codice);
    final (j, _) = await _chiama('economia-avvia', {});
    if (sessione != (token, codice) || !_profiloAttivo) return;
    if (j != null && j['attivo'] == true) {
      _economia(j['saldo']);
      await progressi.salva();
    }
  }

  void applicaSaldo(Object? saldo) {
    if (!economiaAttiva || saldo is! Map || saldo['monete'] is! num) return;
    _economia(saldo);
    progressi.salva();
  }

  /// Il saldo della ricevuta è valido anche durante il ripristino iniziale
  /// del profilo. La Ruota lo salva insieme al premio, mai separatamente.
  void applicaSaldoRuota(Map saldo) => _economia(saldo);

  /// La ricevuta del server è valida anche prima di economia-avvia. StoreKit
  /// deve poterla riconsegnare se il salvataggio fallisce o cambia il profilo.
  Future<bool> applicaSaldoAcquisto(Map saldo) async {
    if (!_profiloAttivo || saldo['monete'] is! int) return false;
    final sessione = (token, codice);
    _economia(saldo);
    await progressi.salva(verificaScrittura: true);
    return sessione == (token, codice) && _profiloAttivo;
  }

  static String nuovaChiave() {
    final r = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    return '$r-${(r.hashCode ^ identityHashCode(Object())).toUnsigned(32).toRadixString(36)}';
  }

  /// Un movimento di monete già fatto sul telefono: con l'economia attiva lo conferma il server
  /// (fisso, a tetto o spesa: decide il server) e il saldo del server sostituisce quello del telefono.
  /// Senza rete resta in coda con la stessa chiave: un nuovo invio non conta mai due volte.
  Future<int?> movimento(String voce, int monete, {String? rif}) async {
    if (!economiaAttiva || !registrato) return null;
    final dati = {'voce': voce, 'monete': monete, if (rif != null) 'rif': rif, 'chiave': nuovaChiave()};
    return (await _inviaEco('movimento', dati))?.monete;
  }

  /// Partita finita: il server calcola monete e XP (una sola volta per enigma).
  Future<int?> partitaEsito(Map<String, dynamic> dati) async =>
      (await ricevutaPartita(dati))?.monete;

  Future<RicevutaEco?> ricevutaPartita(Map<String, dynamic> dati) async {
    if (!economiaAttiva || !registrato) return null;
    return _inviaEco('partita-esito', dati);
  }

  // Una sola fila per sessione. Le risposte di partita, Daily e livello
  // contengono saldi assoluti senza numero di sequenza.
  (String?, String)? _sessioneEco;
  Completer<bool>? _turnoEco;
  bool _cambioProfilo = false;

  bool get _profiloAttivo {
    final proprietario = DatiAccount.proprietario(_p);
    return registrato && !_uscendo && !_cambioProfilo &&
        (proprietario.isEmpty || proprietario == codice);
  }

  static const _maxCodaEco = 200;
  static const _riservaEco = 'affinity-coda-economia-riserva-v1';

  String _rigaEco(String rotta, Map<String, dynamic> dati) =>
      jsonEncode({'r': rotta, 'd': dati, 'profilo': codice, 'id': nuovaChiave()});

  Future<RicevutaEco?> _inviaEco(String rotta, Map<String, dynamic> dati) =>
      _filaEco(_rigaEco(rotta, dati));

  /// Un rifiuto definitivo non sblocca il bene. Senza risposta conserviamo
  /// la spesa offline solo se è rimasta in coda con la sua chiave originale.
  Future<bool> addebita(String voce, int n) async {
    if (!_profiloAttivo || !economiaAttiva || n <= 0 || progressi.monete < n) return false;
    final sessione = (token, codice);
    final riga = _rigaEco('movimento', {
      'voce': 'spesa:$voce', 'monete': n, 'chiave': nuovaChiave(),
    });
    final esito = await _filaEco(riga);
    if (!_profiloAttivo || sessione != (token, codice)) return false;
    if (esito != null) return esito.monete == -n;
    if (![_kCodaEco, _riservaEco].any((k) => _p.getStringList(k)?.contains(riga) == true)) return false;
    progressi.monete = (progressi.monete - n).clamp(0, progressi.monete);
    await progressi.salva();
    return _profiloAttivo && sessione == (token, codice);
  }

  // Le righe di vecchie versioni non hanno il campo profilo. Non inoltriamo
  // mai rotte arbitrarie, record corrotti o intestati a un altro account.
  (String, Map<String, dynamic>)? _leggiEco(String riga) {
    try {
      final m = jsonDecode(riga);
      if (m is Map && (m['profilo'] == null || m['profilo'] == codice)) {
        final d = m['d'];
        if (d is Map<String, dynamic>) {
          if (m['r'] == 'partita-esito' && d['partita'] is String) return ('partita-esito', d);
          if (m['r'] == 'movimento' && d['voce'] is String && d['monete'] is int) return ('movimento', d);
        }
      }
    } on FormatException {
      // Prosegui con la riga successiva.
    }
    Diagnostica.recuperoLocale('Movimento non valido o di un altro profilo ignorato');
    return null;
  }

  Future<void> svuotaCodaEconomia() async {
    final sessione = (token, codice);
    await _filaEco(null);
    // Un esito recuperato può aver aggiunto un bonus livello alla fila.
    if (_sessioneEco == sessione) await _turnoEco?.future;
  }

  Future<RicevutaEco?> _filaEco(String? nuova) async {
    if (!_profiloAttivo) return null;
    final sessione = (token, codice);
    final coda = _p.getStringList(_kCodaEco) ?? [];
    final riserva = _p.getStringList(_riservaEco) ?? [];
    if (nuova == null && coda.isEmpty && riserva.isEmpty) return null;
    final prima = _sessioneEco == sessione ? _turnoEco : null;
    final turno = Completer<bool>();
    _sessioneEco = sessione;
    _turnoEco = turno;
    bool corrente() => sessione == (token, codice) && _profiloAttivo;
    var prosegui = false;
    try {
      // La cache locale di SharedPreferences cambia prima dell'await. Una
      // seconda chiamata trova anche i movimenti ancora in attesa di rete.
      // Se la coda principale è piena, salviamo anche il 201° movimento
      // PRIMA del tentativo di rete. Svuotiamo in ordine senza spostare
      // righe tra le due chiavi (anche se il processo viene terminato).
      final inRiserva = coda.length >= _maxCodaEco || riserva.isNotEmpty;
      if (nuova != null) {
        final lista = inRiserva ? riserva : coda;
        lista.add(nuova);
        if (!await _p.setStringList(inRiserva ? _riservaEco : _kCodaEco, lista)) {
          Diagnostica.recuperoLocale('Movimento non confermato dal dispositivo');
          return null;
        }
      }
      if (prima != null && !await prima.future) return null;
      if (!corrente()) return null;

      // Una chiamata concorrente gestirà il proprio prefisso e la sua ricevuta.
      RicevutaEco? ricevuta;
      for (final (chiave, prefisso) in [(_kCodaEco, coda), (_riservaEco, riserva)]) {
        if (prefisso.isEmpty) continue;
        final attuali = _p.getStringList(chiave) ?? [];
        final fine = attuali.lastIndexOf(prefisso.last);
        for (final riga in attuali.take(fine + 1)) {
          if (!corrente()) return null;
          final movimento = _leggiEco(riga);
          if (movimento != null) {
            final spesa = movimento.$1 == 'movimento' &&
                '${movimento.$2['voce']}'.startsWith('spesa:');
            final (j, e) = await _chiama(movimento.$1, movimento.$2, recuperabile: true,
                erroreHttp: spesa ? (stato, corpo) {
                  // Il 402 restituisce il saldo come numero, senza XP e rating.
                  final saldo = corpo['saldo'];
                  if (corrente() && stato == 402 && saldo is int && saldo >= 0) {
                    progressi.monete = saldo;
                    unawaited(progressi.salva());
                  }
                } : null);
            if (!corrente() || _eSenzaRete(e)) return null;
            if (j != null) {
              applicaSaldo(j['saldo']);
              final duplicato = j['duplicato'] == true;
              final saldo = j['saldo'];
              final xp = duplicato ? j['xpOriginali'] : j['xp'];
              final dopo = duplicato ? j['xpDopo'] : saldo is Map ? saldo['xp'] : null;
              Future<int?>? premioLivello;
              if (movimento.$1 == 'partita-esito' && j['ok'] == true &&
                  xp is int && xp > 0 && dopo is int && dopo >= xp) {
                final livello = Progressi.livelloDi(dopo);
                if (livello > Progressi.livelloDi(dopo - xp)) {
                  // Paga solo la soglia attraversata da questa partita.
                  // La coda inserisce il bonus prima di togliere la partita.
                  // Non attenderlo qui: passa nello stesso canale seriale.
                  premioLivello = this.movimento('livello', Progressi.premioLivello(livello), rif: '$livello');
                }
              }
              if (riga == nuova && j['ok'] == true && (spesa || j['duplicato'] != true) &&
                  j['monete'] is int) {
                int quota(Object? n) => n is int && n > 0 ? n : 0;
                ricevuta = (xp: quota(xp), livello: premioLivello,
                    monete: j['monete'] as int, accantonate: quota(j['accantonate']),
                    recuperate: quota(j['recuperate']), daRecuperare: quota(j['daRecuperare']));
              }
            }
          }
          final restanti = _p.getStringList(chiave) ?? [];
          if (restanti.isEmpty || restanti.first != riga) return null;
          if (!await _p.setStringList(chiave, restanti.sublist(1))) return null;
        }
      }
      prosegui = corrente();
      return prosegui ? ricevuta : null;
    } catch (_) {
      Diagnostica.recuperoLocale('Invio dei movimenti monetari interrotto');
      return null;
    } finally {
      if (identical(_turnoEco, turno)) {
        _turnoEco = null;
        _sessioneEco = null;
      }
      turno.complete(prosegui);
    }
  }

  Map<String, String> get auth => token == null ? const {} : {'authorization': 'Bearer $token'};

  Future<void> _ricorda() => _p.setString(
      _k,
      jsonEncode({
        'token': token,
        'nick': nick,
        'codice': codice,
        'email': email,
        'admin': admin,
        'emailConfermata': emailConfermata,
        'ultimo': ultimoSalvataggio,
        'altri': _altri,
      }));

  /// Risposta del server, oppure un errore leggibile.
  /// Ogni chiamata con dati porta la lingua del giocatore (7/12/2026): duelli, tornei, lega e club
  /// mandano indizi e accettano la risposta in quella lingua.
  /// Dal PC (sito su Windows, Mac, Linux) si dice al server che i dieci enigmi di Solo non servono
  /// (interruttore «funzioni.pc_senza_percorso»): senza, il server rifiutava duelli e tornei (18/12/2026).
  Future<(Map<String, dynamic>?, String?)> _chiama(String rotta, Map<String, dynamic>? dati, {bool recuperabile = false,
          void Function(int, Map<String, dynamic>)? erroreHttp}) =>
      _richiesta('/api/acc/$rotta', dati == null ? null : {'lingua': Lingua.codice.value, if (Gioco.pcSenzaPercorso) 'pc': true, ...dati},
          recuperabile: recuperabile, erroreHttp: erroreHttp);

  /// Rotte dell'account (amici, sfide, inviti, lega…): /api/acc/...
  Future<(Map<String, dynamic>?, String?)> acc(String rotta, [Map<String, dynamic>? dati]) => _chiama(rotta, dati);

  // ---- duello online senza account (15/12/2026, Andrei: «non voglio obbligare le persone a registrarsi»)
  // Chi non ha un account riceve dal server un'identità temporanea da ospite (codice segreto + nome tipo
  // «ospite_1234») che vale SOLO per il duello classico online: niente rating, classifiche né premi sul server.
  static const _kOspite = 'affinity-ospite-online-v1';
  String? _tokenOspite;
  String _nickOspite = '';

  /// Il server ha detto che il duello senza account è spento (interruttore admin): serve l'account.
  bool ospitiSpenti = false;

  /// Il nome con cui il giocatore compare online: il suo nickname, o quello da ospite.
  String get nickOnline {
    if (registrato) return nick;
    _leggiOspite();
    return _nickOspite;
  }

  void _leggiOspite() {
    if (_tokenOspite != null) return;
    try {
      final j = jsonDecode(_p.getString(_kOspite) ?? '{}') as Map<String, dynamic>;
      _tokenOspite = j['token'] as String?;
      _nickOspite = (j['nick'] as String?) ?? '';
    } catch (_) {}
  }

  /// Prepara l'identità da ospite (una volta sola: poi resta sul telefono o nel browser). null = pronta.
  Future<String?> preparaOspite({bool nuova = false}) async {
    if (registrato) return null;
    _leggiOspite();
    if (_tokenOspite != null && !nuova) return null;
    final (j, e) = await _richiesta('/api/acc/ospite', {'lingua': Lingua.codice.value});
    if (e != null || j?['token'] is! String) return e ?? tr('Errore del server.');
    ospitiSpenti = false;
    _tokenOspite = j!['token'] as String;
    _nickOspite = (j['nick'] ?? '').toString();
    await _p.setString(_kOspite, jsonEncode({'token': _tokenOspite, 'nick': _nickOspite}));
    return null;
  }

  /// Come [acc], ma chi non ha un account gioca da ospite (solo le rotte del duello classico online).
  Future<(Map<String, dynamic>?, String?)> accOnline(String rotta, [Map<String, dynamic>? dati]) async {
    if (registrato) return acc(rotta, dati);
    for (var giro = 0; giro < 2; giro++) {
      final e = await preparaOspite(nuova: giro > 0);
      if (e != null) return (null, e);
      final r = await _richiesta('/api/acc/$rotta', dati == null ? null : {'lingua': Lingua.codice.value, ...dati},
          extra: {'authorization': 'Bearer $_tokenOspite'});
      // identità scaduta (30 giorni senza giocare): se ne chiede una nuova e si riprova una volta
      if (r.$2 != null && r.$2!.startsWith('Sessione scaduta')) continue;
      return r;
    }
    return (null, tr('Sessione scaduta: riprova.'));
  }

  static const _kCoda = 'affinity-coda-v1';
  static String get _senzaRete => tr('Nessuna connessione con il server. Riprova tra poco.');

  /// L'esito riguarda questa partita, mai il totale di settimana né la
  /// ricevuta di un invio precedente. I server meno recenti non lo espongono.
  Future<EsitoLega?> esitoLega(Map<String, dynamic> dati) async {
    final j = await _inviaInCoda('lega-partita', dati);
    if (j == null || j['ok'] != true || j['contata'] is! bool) return null;
    final guadagno = j['guadagno'];
    if (guadagno is! int || guadagno < 0) return null;
    if (j['contata'] == false) {
      return (guadagno: 0, posizionePrima: null, posizioneDopo: null);
    }
    int? posizione(Object? n) => n is int && n > 0 ? n : null;
    return (guadagno: guadagno, posizionePrima: posizione(j['posizionePrima']),
        posizioneDopo: posizione(j['posizioneDopo']));
  }

  Future<void> accInCoda(String rotta, Map<String, dynamic> dati) async {
    await _inviaInCoda(rotta, dati);
  }

  Future<Map<String, dynamic>?> _inviaInCoda(String rotta, Map<String, dynamic> dati) =>
      _filaRichieste(jsonEncode({'r': rotta, 'profilo': codice, 'id': nuovaChiave(),
        'd': {'quando': DateTime.now().toUtc().toIso8601String(), ...dati}}));

  Future<int> svuotaCoda() async {
    await _filaRichieste(null);
    return _p.getStringList(_kCoda)?.length ?? 0;
  }

  (String?, String)? _sessioneCoda;
  Completer<void>? _turnoCoda;

  /// Salva prima di partire in rete. Ogni chiamata invia solo fino alla
  /// propria riga, anche se la partita successiva finisce durante l'attesa.
  Future<Map<String, dynamic>?> _filaRichieste(String? nuova) async {
    if (!_profiloAttivo) return null;
    final sessione = (token, codice);
    bool corrente() => sessione == (token, codice) && _profiloAttivo;
    final coda = _p.getStringList(_kCoda) ?? [];
    if (nuova == null && coda.isEmpty) return null;
    final precedente = _sessioneCoda == sessione ? _turnoCoda : null;
    final turno = Completer<void>();
    _sessioneCoda = sessione;
    _turnoCoda = turno;
    try {
      if (nuova != null) {
        coda.add(nuova);
        if (!await _p.setStringList(_kCoda, coda)) {
          Diagnostica.recuperoLocale('Richiesta non confermata dal dispositivo');
        }
      }
      if (precedente != null) await precedente.future;
      if (!corrente()) return null;

      final attuali = _p.getStringList(_kCoda) ?? [];
      final fine = attuali.lastIndexOf(coda.last);
      for (final riga in attuali.take(fine + 1)) {
        if (!corrente()) return null;
        Object? m;
        try {
          m = jsonDecode(riga);
        } on FormatException {
          Diagnostica.recuperoLocale('Richiesta non leggibile ignorata');
        }
        Map<String, dynamic>? risposta;
        if (m is Map && (m['profilo'] == null || m['profilo'] == codice) &&
            const {'lega-partita', 'espansione-tappa', 'posta-cancellate'}.contains(m['r']) &&
            m['d'] is Map<String, dynamic>) {
          final rotta = m['r'] as String;
          final (j, e) = await _chiama(rotta, m['d'], recuperabile: rotta == 'lega-partita');
          if (!corrente()) return null;
          if (_eSenzaRete(e)) {
            final rimaste = _p.getStringList(_kCoda) ?? [];
            if (rimaste.length > 60) await _p.setStringList(_kCoda, rimaste.sublist(rimaste.length - 60));
            return null;
          }
          risposta = j;
        }
        final rimaste = _p.getStringList(_kCoda) ?? [];
        if (rimaste.isEmpty || rimaste.first != riga) return null;
        if (!await _p.setStringList(_kCoda, rimaste.sublist(1))) return null;
        if (riga == nuova && corrente()) return risposta;
      }
    } catch (_) {
      Diagnostica.recuperoLocale('Invio delle richieste in coda interrotto');
    } finally {
      if (identical(turno, _turnoCoda)) {
        _turnoCoda = null;
        _sessioneCoda = null;
      }
      turno.complete();
    }
    return null;
  }

  /// Idea 97: chiede il codice per una password nuova (arriva per email).
  Future<String?> recupera(String email) async => (await _chiama('recupera', {'email': email.trim()})).$2;

  /// Imposta la password nuova con il codice ricevuto, ed entra.
  Future<String?> reimposta({required String email, required String codice, required String password}) async {
    final (j, e) = await _chiama('reimposta', {'email': email.trim(), 'codice': codice.trim(), 'password': password});
    if (e != null) return e;
    token = j!['token'] as String;
    _profilo(j['profilo'] as Map<String, dynamic>);
    await _diventa();
    _riprendi(j['salvataggio']);
    await _ricorda();
    await progressi.salva();
    return null;
  }

  /// Conferma dell'email (dicembre 2026): manda il codice di 6 cifre. Restituisce (monete del premio, errore).
  Future<(int?, String?)> mandaCodiceEmail() async {
    final (j, e) = await _chiama('email-codice', {});
    if (e != null) return (null, e);
    return ((j!['premio'] as num?)?.toInt() ?? 0, null);
  }

  /// Conferma l'email con il codice: il premio (una volta per account) arriva nella Posta.
  Future<(int?, String?)> confermaEmail(String codice) async {
    final (j, e) = await _chiama('email-conferma', {'codice': codice.replaceAll(RegExp(r'\s'), '')});
    if (e != null) return (null, e);
    if (j!['profilo'] is Map<String, dynamic>) _profilo(j['profilo'] as Map<String, dynamic>);
    if (j['confermata'] == true) emailConfermata = true;
    applicaSaldo(j['saldo']);
    await _ricorda();
    return ((j['premio'] as num?)?.toInt() ?? 0, null);
  }

  /// Stato della conferma dal server: (da confermare, premio in monete). null se il server non risponde.
  Future<(bool, int)?> statoEmail() async {
    final (j, e) = await _chiama('email-stato', null);
    if (e != null || j == null) return null;
    if (j['confermata'] is bool) {
      emailConfermata = j['confermata'] as bool;
      await _ricorda();
    }
    return (j['daConfermare'] == true, (j['premio'] as num?)?.toInt() ?? 0);
  }

  /// Pannello admin dell'app (solo account con il ruolo admin): /api/gestione/...
  Future<(Map<String, dynamic>?, String?)> gestione(String rotta, [Map<String, dynamic>? dati, Duration attesa = const Duration(seconds: 20)]) =>
      _richiesta('/api/gestione/$rotta', dati, attesa: attesa);

  /// Idea 1: un enigma scritto dal giocatore va all'admin (se approvato entra nel gioco, +50 monete all'autore).
  /// Si può proporre in italiano, inglese, spagnolo, portoghese, francese o tedesco: il server prepara le altre lingue.
  Future<(Map<String, dynamic>?, String?)> proponiEnigma(String parola, List<String> indizi, {String lingua = 'it'}) =>
      _richiesta('/api/enigma-proponi', {'parola': parola, 'indizi': indizi, 'lingua': lingua});

  /// Una rotta del server fuori da /api/acc/ (con la sessione dell'account), per esempio la chat con Mira.
  Future<(Map<String, dynamic>?, String?)> richiestaLibera(String percorso, Map<String, dynamic>? dati) => _richiesta(percorso, dati);

  /// Soltanto i rifiuti espliciti chiudono un tentativo. Per un errore
  /// temporaneo o una risposta illeggibile occorre verificare la ricevuta.
  Future<({Map<String, dynamic>? risposta, String? errore, bool rifiutato, Map? saldoRifiuto})>
      richiestaRuota(Map<String, dynamic> dati) async {
    var rifiutato = false;
    Map? saldoRifiuto;
    final (j, e) = await _richiesta('/api/acc/ruota-gira',
        {'lingua': Lingua.codice.value, ...dati},
        erroreHttp: (stato, corpo) {
          rifiutato = const {400, 402, 409, 429}.contains(stato);
          if (stato == 402 && corpo['saldo'] is Map) saldoRifiuto = corpo['saldo'] as Map;
        });
    return (risposta: j, errore: e, rifiutato: rifiutato, saldoRifiuto: saldoRifiuto);
  }

  Future<(Map<String, dynamic>?, String?)> _richiesta(String percorso, Map<String, dynamic>? dati,
      {Map<String, String> extra = const {}, Duration attesa = const Duration(seconds: 20),
      bool recuperabile = false, void Function(int, Map<String, dynamic>)? erroreHttp}) async {
    int? stato;
    try {
      final h = {...auth, ...extra};
      final r = dati == null
          ? await _s.get(percorso, intestazioni: h, attesa: attesa)
          : await _s.post(percorso, dati, intestazioni: h, attesa: attesa);
      stato = r.statusCode;
      if (recuperabile && (stato >= 500 || stato == 408 || stato == 429)) return (null, _senzaRete);
      final j = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      if (r.statusCode == 401 && token != null && h['authorization'] == 'Bearer $token' && '${j['errore']}'.startsWith('Sessione scaduta')) {
        // il server non riconosce più questo accesso (scaduto, password cambiata, Esci da un altro telefono…):
        // il telefono torna ospite SUBITO, così nessuna schermata resta a metà (bug Ruota build 685, 13/12/2026)
        await _sessioneScaduta();
        return (null, tr('Sessione scaduta: accedi di nuovo.'));
      }
      if (j['serveAccount'] == true || j['spento'] == true) ospitiSpenti = true;
      if (r.statusCode >= 400 && j['errore'] is String) erroreHttp?.call(r.statusCode, j);
      if (r.statusCode >= 400 || j['errore'] != null) return (null, messaggioServizio(j['errore']));
      return (j, null);
    } catch (e) {
      // Il corpo della risposta può contenere dati privati. Conserviamo
      // soltanto la categoria di errore per la diagnostica interna.
      ultimoErroreRete = '$percorso · ${stato == null ? '' : 'HTTP $stato · '}${e.runtimeType}';
      return (null, stato == null || (recuperabile && stato < 400) ? _senzaRete : tr('Errore del server.'));
    }
  }

  bool _uscendo = false;

  /// Accesso non più valido sul server: una sola uscita anche se più chiamate tornano 401 insieme.
  Future<void> _sessioneScaduta() async {
    if (_uscendo || token == null) return;
    _uscendo = true;
    try {
      await _tornaOspite();
    } finally {
      _uscendo = false;
    }
  }

  /// Ultimo errore di rete visto (percorso e dettaglio tecnico), anche per la Diagnostica.
  static String? ultimoErroreRete;

  static bool _eSenzaRete(String? e) => e != null && e.startsWith(_senzaRete);

  void _profilo(Map<String, dynamic> p) {
    nick = (p['nick'] ?? '').toString();
    codice = (p['codice'] ?? '').toString();
    email = (p['email'] ?? '').toString();
    admin = p['admin'] == true;
    if (p['emailConfermata'] is bool) emailConfermata = p['emailConfermata'] as bool;
    progressi.nome = nick;
    if (_guidaInAttesa && codice.isNotEmpty) appenaCreato = true;
  }

  /// Controlla se un nickname è libero. Restituisce null se va bene, altrimenti il motivo.
  Future<String?> controllaNick(String n) async {
    n = n.trim().toLowerCase();
    if (!nickValido.hasMatch(n)) return tr('Da 3 a 16 caratteri: lettere minuscole, numeri, _ e .');
    final (j, e) = await _chiama('nick?n=${Uri.encodeQueryComponent(n)}', null);
    if (e != null) return e;
    return j!['libero'] == true ? null : tr('Nickname già preso, scegline un altro.');
  }

  /// Crea un account nuovo. I progressi fatti da ospite passano all'account.
  Future<String?> registra({required String email, required String password, required String nick, String invito = ''}) async {
    final n = nick.trim().toLowerCase();
    final (j, e) =
        await _chiama('registra', {'email': email.trim(), 'password': password, 'nick': n, 'nome': n, if (invito.trim().isNotEmpty) 'invito': invito.trim(), 'conferma': true});
    if (e != null) return e;
    token = j!['token'] as String;
    appenaCreato = true;
    _altri = {};
    confermaDopoRegistrazione = j['confermaEmail'] is Map ? Map<String, dynamic>.from(j['confermaEmail'] as Map) : null;
    _profilo(j['profilo'] as Map<String, dynamic>);
    await _diventa();
    await _ricorda();
    await progressi.salva();
    await salvaSulServer();
    return null;
  }

  /// Entra con email (o nickname) e password, e riprende i progressi salvati sull'account.
  Future<String?> entra({required String chi, required String password}) async {
    final (j, e) = await _chiama('entra', {'chi': chi.trim(), 'password': password});
    if (e != null) return e;
    token = j!['token'] as String;
    appenaCreato = false;
    _profilo(j['profilo'] as Map<String, dynamic>);
    await _diventa();
    _riprendi(j['salvataggio']);
    await _ricorda();
    await progressi.salva();
    return null;
  }

  /// Accesso/registrazione con Google: verifica l'id_token sul server (rotta /api/acc/google),
  /// che crea l'account al primo accesso o collega quello già esistente con la stessa email.
  Future<String?> accediConGoogle() async {
    final google = GoogleSignIn(
      scopes: const ['email'],
      clientId: kGoogleIosClientId.isNotEmpty ? kGoogleIosClientId : null,
      serverClientId: kGoogleWebClientId.isNotEmpty ? kGoogleWebClientId : null,
    );
    GoogleSignInAccount? conto;
    try {
      conto = await google.signIn();
    } catch (_) {
      return tr('Accesso con Google non riuscito.');
    }
    if (conto == null) return null; // annullato dall'utente
    final auth = await conto.authentication;
    final idToken = auth.idToken;
    if (idToken == null) return tr('Accesso con Google non riuscito.');
    return accediConTokenGoogle(idToken);
  }

  /// Accedi con Apple (solo iPhone): il server verifica l'identityToken con le chiavi pubbliche di
  /// Apple (rotta /api/acc/apple), crea l'account al primo accesso o riprende quello già legato.
  /// Apple manda nome ed email solo la prima volta: li passiamo al server insieme al token.
  Future<String?> accediConApple() async {
    AuthorizationCredentialAppleID c;
    try {
      c = await SignInWithApple.getAppleIDCredential(scopes: const [AppleIDAuthorizationScopes.email, AppleIDAuthorizationScopes.fullName]);
    } on SignInWithAppleAuthorizationException catch (e) {
      if (e.code == AuthorizationErrorCode.canceled) return null; // annullato dall'utente
      return tr('Accesso con Apple non riuscito.');
    } catch (_) {
      return tr('Accesso con Apple non riuscito.');
    }
    final token = c.identityToken;
    if (token == null) return tr('Accesso con Apple non riuscito.');
    final nome = [c.givenName, c.familyName].whereType<String>().join(' ').trim();
    return _entraConToken('apple', {'credential': token, if (nome.isNotEmpty) 'nome': nome});
  }

  Future<String?> accediConTokenGoogle(String idToken) => _entraConToken('google', {'credential': idToken});

  Future<String?> _entraConToken(String via, Map<String, dynamic> dati) async {
    final (j, e) = await _chiama(via, dati);
    if (e != null) return e;
    token = j!['token'] as String;
    appenaCreato = j['nuovo'] == true;
    _profilo(j['profilo'] as Map<String, dynamic>);
    await _diventa();
    if (j['nuovo'] == true) {
      // account nuovo: i progressi da ospite sul telefono migrano sul nuovo account.
      _altri = {};
      await _ricorda();
      await progressi.salva();
      await salvaSulServer();
    } else {
      _riprendi(j['salvataggio']);
      await _ricorda();
      await progressi.salva();
    }
    return null;
  }

  /// I dati del telefono passano all'account appena entrato: quelli di un altro account vengono messi
  /// da parte (Posta, riepilogo, regali, code…), quelli già conservati per questo account tornano.
  /// L'ospite che entra si porta dietro i suoi (migrazione ospite → account).
  Future<void> _diventa() async {
    if (codice.isEmpty) return;
    final vecchio = DatiAccount.proprietario(_p);
    final altro = vecchio.isNotEmpty && vecchio != codice;
    final suoi = await DatiAccount.passaA(_p, codice, progressi: altro ? progressi.toJson() : null);
    if (altro) {
      // sul telefono c'erano i progressi di un ALTRO account: non devono finire in questo
      progressi.applica({});
      progressi.nome = nick;
    }
    if (suoi != null) {
      // i progressi lasciati qui all'uscita (anche senza rete): valgono se sono più avanti di quelli sul telefono
      final piuAvanti = ((suoi['aggiornato'] ?? 0) as num) > progressi.aggiornato || ((suoi['punti'] ?? 0) as num) > progressi.punti;
      progressi.ripristinaProfilo(suoi, usaCopia: piuAvanti);
      if (piuAvanti) progressi.nome = nick;
    }
  }

  /// Usa i progressi dell'account se sono più avanti di quelli sul telefono.
  /// Solo per le prove: come al login, applica un salvataggio dell'account.
  void riprendiPerProva(Object? salvataggio) => _riprendi(salvataggio);

  void _riprendi(Object? salvataggio) {
    if (salvataggio is! Map) return;
    final d = salvataggio['dati'];
    if (d is! Map) return;
    _altri = Map<String, dynamic>.from(d)..remove('nativa');
    final n = d['nativa'];
    if (n is Map<String, dynamic>) {
      // vale la copia più recente: così un salvataggio vecchio sull'account non riporta indietro
      // il telefono (per esempio il premio dei 7 giorni appena ritirato)
      final suo = (n['aggiornato'] as num? ?? 0).toInt();
      // …oppure quella più avanti nel gioco: l'esperienza non cala mai, quindi più punti = copia più avanzata.
      // (QA 7/12: dopo Esci il telefono vuoto risultava «più recente» e al nuovo accesso azzerava l'account.)
      final piuRecente = (suo > 0 && suo > progressi.aggiornato) || ((n['punti'] ?? 0) as num) > progressi.punti;
      if (piuRecente || _p.getBool('allusive-web-ripristino') == true) {
        final mio = nick;
        final accesso = progressi.accessoUltimo, serie = progressi.accessoSerie, daily = progressi.ultimaDaily;
        progressi.ripristinaProfilo(n, usaCopia: true);
        progressi.nome = mio;
        // i giorni già ritirati/giocati non si perdono mai
        if (accesso != null && (progressi.accessoUltimo == null || accesso.compareTo(progressi.accessoUltimo!) > 0)) {
          progressi.accessoUltimo = accesso;
          progressi.accessoSerie = serie;
        }
        if (daily != null && (progressi.ultimaDaily == null || daily.compareTo(progressi.ultimaDaily!) > 0)) progressi.ultimaDaily = daily;
      } else {
        progressi.ripristinaProfilo(n, usaCopia: false);
      }
    }
    ultimoSalvataggio = salvataggio['quando']?.toString();
  }

  /// Aggiorna profilo e progressi dal server (all'avvio).
  Future<void> aggiorna() async {
    if (!registrato) return;
    final sessione = (token, codice);
    bool stessaSessione() => sessione == (token, codice) && _profiloAttivo;
    final (j, e) = await _chiama('io', null);
    if (!stessaSessione()) return;
    // sessione non più valida: ci pensa già _richiesta (il telefono torna ospite)
    if (e != null) return;
    if (j == null || j['profilo'] is! Map<String, dynamic>) return;
    _profilo(j['profilo'] as Map<String, dynamic>);
    await _unisciCancellate(j['postaCancellate'], manda: true);
    if (!stessaSessione()) return;
    _riprendi(j['salvataggio']);
    _economia(j['economia']);
    unawaited(svuotaCoda());
    await _ricorda();
    if (_p.containsKey('allusive-web-ripristino')) await _p.remove('allusive-web-ripristino');
    await progressi.salva();
    if (!economiaAttiva) {
      await salvaSulServer();
      await avviaEconomia();
    } else {
      await svuotaCodaEconomia();
    }
  }

  /// Lettere della Posta cancellate: l'elenco sta anche sull'account (bug 14/12/2026, build 692: con la memoria
  /// del telefono ripartita da zero le lettere cancellate tornavano come NUOVA con l'ora del momento).
  /// [dalServer]: l'elenco arrivato con «io» o «regali» (null = server vecchio, non si fa nulla).
  /// [manda]: quelle cancellate su questo telefono che il server non ha ancora (anche da prima di questa versione) partono.
  Future<void> _unisciCancellate(Object? dalServer, {bool manda = false}) async {
    if (dalServer is! List) return;
    final server = {for (final x in dalServer) '$x'};
    await Posta.unisciCancellate(_p, server);
    if (!manda) return;
    final mancano = [for (final x in Posta.cancellate(_p)) if (!server.contains(x)) x];
    if (mancano.isEmpty) return;
    await accInCoda('posta-cancellate', {'ids': mancano.length > 200 ? mancano.sublist(mancano.length - 200) : mancano});
  }

  /// Cancella una lettera della Posta: sul telefono subito, sull'account appena c'è rete.
  Future<void> cancellaLettera(String id) async {
    await Posta.elimina(_p, id);
    if (registrato) await accInCoda('posta-cancellate', {'ids': [id]});
  }

  /// Ritira i regali mandati dalla pagina admin (monete, cornici, titoli) e li aggiunge ai progressi.
  static const _kRitirati = 'affinity-regali-ritirati';
  final _ritiriInCorso = <(String?, String)>{};

  Future<List<Regalo>> ritiraRegali({Lettera Function(Regalo)? lettera}) async {
    final sessione = (token, codice);
    if (!_profiloAttivo || !_ritiriInCorso.add(sessione)) return const [];
    bool corrente() => sessione == (token, codice) && _profiloAttivo;
    try {
      final (j, e) = await _chiama('regali', const {'badgeDaily': true});
      if (!corrente() || e != null || j == null || j['regali'] is! List) return const [];
      await _unisciCancellate(j['cancellate']);
      if (!corrente()) return const [];
      final tolte = Posta.cancellate(_p);
      final tutti = <String, Regalo>{};
      for (final x in j['regali'] as List) {
        if (x is! Map || x['id'] == null) continue;
        try {
          final r = Regalo.daJson(Map<String, dynamic>.from(x));
          if (r.id.isNotEmpty) tutti.putIfAbsent(r.id, () => r);
        } catch (_) { /* Un regalo illeggibile resta sul server. */ }
      }
      if (tutti.isEmpty) return const [];
      final ritirati = {...?_p.getStringList(_kRitirati), ...progressi.regaliRitirati};
      final nuovi = [for (final r in tutti.values)
        if (!ritirati.contains(r.id) && !tolte.contains('regalo-${r.id}')) r];
      if (lettera != null) {
        for (final r in nuovi) {
          if (r.monete == 0 && r.gettoni == 0 && r.scudi == 0 && r.punti == 0 && r.oggetto.isEmpty) {
            await Posta.aggiungi(_p, lettera(r));
            if (!corrente()) return const [];
          }
        }
      }
      for (final r in nuovi) {
        if (!r.accreditato) progressi.monete += r.monete;
        progressi.punti += r.punti;
        progressi.gettoni += r.gettoni;
        progressi.scudi = (progressi.scudi + r.scudi).clamp(0, Progressi.maxScudi);
        if (r.oggetto.isNotEmpty) progressi.posseduti.add(r.oggetto);
      }
      // I tentativi di conferma rinnovano la posizione degli ID. Su un
      // riavvio tra i due salvataggi bastano gli ID del JSON dei progressi.
      ritirati..removeAll(tutti.keys)..addAll(tutti.keys);
      progressi.regaliRitirati = ritirati.skip(ritirati.length > 300 ? ritirati.length - 300 : 0).toSet();
      await progressi.salva(verificaScrittura: true);
      if (!corrente()) return const [];
      await _p.setStringList(_kRitirati, progressi.regaliRitirati.toList());
      if (!corrente()) return const [];
      // regali-ok cancella la lettera. Lasciamola sul server finché anche
      // la copia dell'account non contiene premio e identificativo.
      if (await salvaSulServer() && corrente()) {
        await _chiama('regali-ok', {'ids': tutti.keys.toList()});
      }
      return corrente() ? nuovi : const [];
    } catch (_) {
      Diagnostica.recuperoLocale('Ritiro regali da completare');
      return const [];
    } finally {
      _ritiriInCorso.remove(sessione);
    }
  }

  /// Manda i progressi all'account.
  Future<bool> salvaSulServer() async {
    if (_p.getBool('allusive-web-ripristino') == true) return false;
    _attesa?.cancel();
    if (!registrato) return false;
    final sessione = (token, codice);
    final (salvato, e) = await _richiesta('/api/acc/salva', {
      'unisciProgressi': true,
      'dati': {..._altri, 'nativa': progressi.toJson()}
    }, extra: economiaAttiva ? const {'x-economia': '2'} : const {});
    if (e != null || salvato?['superato'] == true || sessione != (token, codice)) return false;
    ultimoSalvataggio = DateTime.now().toUtc().toIso8601String();
    await _ricorda();
    return true;
  }

  /// Cambia nickname (solo per gli account registrati).
  Future<String?> cambiaNick(String n) async {
    n = n.trim().toLowerCase();
    if (!nickValido.hasMatch(n)) return tr('Da 3 a 16 caratteri: lettere minuscole, numeri, _ e .');
    final (j, e) = await _chiama('profilo', {'nick': n, 'nome': n});
    if (e != null) return e;
    _profilo(j!['profilo'] as Map<String, dynamic>);
    await _ricorda();
    await progressi.salva();
    return null;
  }

  /// Esce dall'account: i progressi restano salvati sul server, il telefono torna ospite.
  Future<void> esci() async {
    appenaCreato = false;
    await salvaSulServer();
    await _chiama('esci', {});
    await _tornaOspite();
  }

  /// Il telefono torna ospite: i dati dell'account (Posta, riepilogo, regali, code, progressi) vengono
  /// messi da parte per quando rientra, così chi entra dopo con un altro account non li vede.
  /// Vale anche quando la sessione scade o l'account viene tolto dal server.
  Future<void> _tornaOspite() async {
    _cambioProfilo = true;
    try {
      await DatiAccount.allinea(_p, codice);
      await DatiAccount.passaA(_p, '', progressi: progressi.toJson());
      await _dimentica();
    } finally {
      _cambioProfilo = false;
    }
    progressi.applica({});
    progressi.nome = tr('Ospite');
    // il telefono vuoto non deve mai sembrare più nuovo del salvataggio dell'account
    await progressi.salva(vuoto: true);
  }

  /// Cancella l'account dal server (e i progressi del telefono): non si può annullare.
  Future<String?> eliminaAccount() async {
    final (_, e) = await _chiama('elimina-account', {'conferma': 'ELIMINA'});
    if (e != null) return e;
    for (final suffisso in ['solo','vittorie','risposte']) {
      await _p.remove('affinity-percorso-$codice-$suffisso');
    }
    await DatiAccount.cancella(_p, codice);
    await _dimentica();
    await _p.remove(_kCoda);
    await _p.remove(_kCodaEco);
    progressi.applica({});
    progressi.nome = tr('Ospite');
    await progressi.salva();
    return null;
  }

  Future<void> _dimentica() async {
    token = null;
    // senza account niente saldo del server: Ruota, Forziere e partite tornano a usare il telefono
    economiaAttiva = false;
    xpServer = ratingServer = null;
    nick = codice = email = '';
    admin = false;
    emailConfermata = null;
    confermaDopoRegistrazione = null;
    // l'economia sul server è dell'account: da ospite si torna alle monete del telefono
    // (build 685: dopo «Esci» restava accesa e il forziere chiedeva al server senza sessione)
    economiaAttiva = false;
    xpServer = ratingServer = null;
    _altri = {};
    ultimoSalvataggio = null;
    await _p.remove(_k);
    if (_p.containsKey('allusive-web-ripristino')) await _p.remove('allusive-web-ripristino');
  }
}

/// Un regalo arrivato dalla pagina admin.
class Regalo {
  final String id, oggetto, messaggio;
  final int monete, gettoni, scudi, punti;

  /// Monete già messe nel saldo del server: il telefono non le aggiunge una seconda volta.
  final bool accreditato;

  /// Quando il server l'ha messo in posta (null se non lo dice): la Posta mostra quest'ora, non quella del ritiro.
  final DateTime? quando;
  const Regalo(this.id, this.monete, this.oggetto, this.messaggio, {this.gettoni = 0, this.scudi = 0, this.punti = 0, this.accreditato = false, this.quando});
  factory Regalo.daJson(Map<String, dynamic> j) => Regalo(
        j['id'].toString(),
        (j['monete'] as num? ?? 0).toInt(),
        (j['oggetto'] ?? '').toString(),
        (j['messaggio'] ?? '').toString(),
        gettoni: (j['gettoni'] as num? ?? 0).toInt(),
        scudi: (j['scudi'] as num? ?? 0).toInt(),
        punti: (j['punti'] as num? ?? 0).toInt(),
        accreditato: j['accreditato'] == true,
        quando: DateTime.tryParse('${j['quando'] ?? ''}'),
      );
}

/// Restituisce null se l'operazione è annullata, la lista del server in caso di successo.
Future<List<Map<String, dynamic>>?> rimuoviAmico(String nick, {
  required bool Function() abilitato,
  required Future<bool> Function() conferma,
  required Future<(Map<String, dynamic>?, String?)> Function(String, Map<String, dynamic>) invia,
}) async {
  if (nick.trim().isEmpty || !abilitato() || !await conferma() || !abilitato()) return null;
  final (j, errore) = await invia('amico-togli', {'nick': nick});
  if (!abilitato()) return null;
  final lista = j?['amici'];
  if (errore != null || j?['ok'] != true || lista is! List ||
      lista.any((x) => x is! Map<String, dynamic> || x['nick'] is! String ||
          (x['nick'] as String).toLowerCase() == nick.toLowerCase())) {
    throw StateError('amico-togli');
  }
  return lista.cast<Map<String, dynamic>>();
}

typedef ApiStato = Future<(Map<String, dynamic>?, String?)> Function(
    String rotta, Map<String, dynamic>? dati);

Future<Map<String,String>> frasiProfilo(ApiStato api, String lingua) async {
  final (j, errore) = await api('stati-profilo', null);
  return _catalogoLingua(j, errore, 'frasi', lingua);
}

Map<String,String> _catalogoLingua(Map<String,dynamic>? j, String? errore, String campo, String lingua) {
  final frasi = j?[campo];
  if (errore != null || j?['attivo'] == false || j?['errore'] != null || frasi is! Map) return const {};
  final elenco = <String,String>{};
  for (final voce in frasi.entries) {
    final v = voce.value;
    final testo = v is Map ? v[lingua == 'pt' ? 'pt-BR' : lingua] : v;
    if (voce.key is String && voce.key.isNotEmpty && testo is String && testo.trim().isNotEmpty) {
      elenco[voce.key] = testo.trim();
    }
  }
  return elenco;
}

Future<bool> impostaStato(ApiStato api, String? id) async {
  final (j, errore) = await api('profilo', {'statoId': id});
  final profilo = j?['profilo'];
  return errore == null && j?['attivo'] != false && j?['errore'] == null &&
      profilo is Map && profilo['statoId'] == id;
}

class ReazioniSfide {
  Map<String, String> testi = const {};
  final _inCorso = <String>{};
  final _inviate = <String, String>{};

  Future<void> carica(ApiStato api, String lingua) async {
    final (j, errore) = await api('sfida-reazioni', null);
    testi = _catalogoLingua(j, errore, 'reazioni', lingua);
  }

  bool possibile(Map s, Set<String> amici) {
    final id = s['id'];
    return testi.isNotEmpty && id is String && id.isNotEmpty &&
        !_inCorso.contains(id) && !_inviate.containsKey(id) &&
        s['reazione'] == null && amici.contains(s['avversario']) &&
        s['mio'] is Map && s['suo'] is Map &&
        const {'vinta', 'persa', 'pari'}.contains(s['esito']);
  }

  Future<bool> invia(ApiStato api, Map s, Set<String> amici, String scelta) async {
    if (!possibile(s, amici) || !testi.containsKey(scelta)) return false;
    final id = s['id'] as String;
    _inCorso.add(id);
    try {
      final (j, errore) = await api('sfida-reagisci', {'id': id, 'reazione': scelta});
      if (errore != null || j?['ok'] != true || j?['attivo'] == false || j?['errore'] != null) return false;
      _inviate[id] = scelta;
      return true;
    } finally {
      _inCorso.remove(id);
    }
  }
}
