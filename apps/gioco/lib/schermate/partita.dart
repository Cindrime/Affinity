import '../servizi/r8_locale.dart';
import '../widget/scena_musica.dart';
import '../widget/pc_largo.dart';
import '../servizi/disponibilita_aethra.dart';
import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart' show kDoubleTapTimeout;
import 'package:flutter/semantics.dart' show SemanticsService;
import '../servizi/voci_classica.dart';
import '../servizi/regia_surrexi.dart';
import '../servizi/coach.dart';
import '../widget/cosmetici.dart';
import '../widget/costellazione_tentativi.dart';
import '../widget/partita/aurora.dart';
import '../widget/scia_record.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/aehtra_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../servizi/effetti.dart';
import '../servizi/qualita_vfx.dart';
import '../tema.dart';
import '../versione.dart';
import '../widget/ritratto_vivo.dart';
import '../widget/sigillo_stellare.dart';
import '../widget/avatar.dart';
import '../widget/orbi.dart';
import '../widget/vfx_cosmici.dart';
import '../widget/tastiera.dart';
import '../widget/voto_enigma.dart';
import 'fine.dart';
import 'sblocco_classica.dart';
import '../servizi/lingua.dart';
import '../servizi/aiuti_extra.dart';
import '../servizi/diagnostica.dart';

import '../widget/home/sala_celeste.dart' show DidascaliaCeleste;
part '../widget/partita/indizio.dart';
part '../widget/partita/nastro.dart';

/// L’indizio attivo e la cronologia dei tentativi condividono la schermata di gioco.
class SchermataPartita extends StatefulWidget implements PaginaLargaPc {
  /// Partita a tutto schermo (1/12/2026): misura l'altezza libera e rimpicciolisce, in quest'ordine,
  /// orbe, nastro dei personaggi e tasti, finché indizi e tentativi hanno sempre almeno 2 righe.
  /// Restituisce (diametro dell'orbe, altezza del nastro o 0 se nascosto, altezza massima di un tasto).
  static (double, double, double) misurePartita(double h, bool conTentativi) {
    double fisso(double d, double n, double k) =>
        24 + d * 1.05 + 8 + (conTentativi ? 22 : 0) + 17 + 6 + n + 6 + 6 + 50 + 8 + Tastiera.righeTasti * (k + 10) + 11 + 52;
    const minimoLista = 96.0;
    // Celestial: sui telefoni alti la sfera cresce fino a 200 (prima si fermava a 112 e restava un vuoto)
    final passi = <(double, double, double)>[
      (200, 70, 48), (176, 70, 48), (150, 70, 48), (130, 70, 48),
      (112, 70, 48), (112, 70, 44), (90, 70, 44), (90, 57, 44), (72, 57, 42), (72, 57, 40),
      (72, 0, 40), (58, 0, 38), (58, 0, 36), (50, 0, 34), (44, 0, 32), (40, 0, 30),
    ];
    for (final p in passi) {
      if (fisso(p.$1, p.$2, p.$3) + minimoLista <= h) return p;
    }
    return passi.last;
  }

  final Gioco gioco;
  final bool percorsoSolo;
  final bool libera;
  final Tentativo? pistaAllenamento;
  final bool allenamentoOffline;
  final Enigma enigma;
  final Modo modo;

  /// Titolo da mostrare al posto di quello della modalità (es. «FILO · 2/5», «SFIDA DI LOKI»).
  final String? titolo;
  final String? etichettaUscita, etichettaContinua;
  final bool avventura, classica;
  /// Partita singola: chi la apre non ha un enigma dopo (Enigma della settimana, Sfida di Loki…), quindi
  /// la fine partita mostra solo «Continua» e non un «Prossimo enigma» che in realtà farebbe uscire.
  final bool unoSolo;
  final ValueNotifier<bool>? fineRound;
  final ValueNotifier<int>? secondiStanza;
  final Widget? inviiStanza;

  /// Chiamato a fine partita con il risultato (sfide tra amici, Detective…).
  final void Function(Partita p)? onFine;
  /// Modalità con stelle proprie (Avventura): il riepilogo mostra queste, non quelle della partita.
  final int Function(Partita p)? stelleDi;
  final ({bool completato, int stelle, int mancanti, bool apreBoss}) Function()? mondo;
  final String? regolaStelle;
  final int Function(int indizi)? stelleConIndizi;
  final String? chiaveBozzaDuello;

  /// Lampo: tempo massimo; allo scadere l'enigma si chiude da solo.
  final Duration? limite;

  /// Dopo ogni tentativo (duello dal vivo: si manda il progresso all'avversario).
  final void Function(Partita p)? onMossa;

  /// Riquadro in più sotto il titolo (es. l'avversario del duello che gioca in diretta).
  final Widget? sopra;
  final Map<String,dynamic>? ripresaDuello;
  final void Function(Partita p)? salvaDuello;
  final ValueNotifier<bool>? duelloConcluso;
  const SchermataPartita(
      {super.key,
      required this.gioco, this.percorsoSolo = false, this.libera = false, this.pistaAllenamento, this.allenamentoOffline = false,
      required this.enigma,
      required this.modo,
      this.titolo, this.etichettaUscita, this.etichettaContinua, this.avventura = false, this.classica = false, this.unoSolo = false, this.fineRound,
      this.onFine,
      this.stelleDi, this.mondo,
      this.regolaStelle, this.stelleConIndizi, this.chiaveBozzaDuello,
      this.limite, this.secondiStanza, this.inviiStanza,
      this.onMossa,
      this.ripresaDuello, this.salvaDuello, this.duelloConcluso, this.sopra});
  @override
  State<SchermataPartita> createState() => _SchermataPartitaState();
}

class _SchermataPartitaState extends State<SchermataPartita> with ScenaMusica<SchermataPartita> {
  @override
  String get scenaMusica => widget.avventura ? 'avventura' : widget.classica || widget.duelloConcluso != null ? 'duello' : 'solo';

  late final Partita _p = Partita(widget.enigma, widget.gioco.sasd, modo: widget.modo, difficolta: widget.gioco.difficoltaDi(widget.enigma),
      fabbricaExtra: (p) => aiutiExtra(p, linguaMotore: widget.gioco.linguaMotore));
  final Map<int, bool> _voti = {};
  final _input = ValueNotifier<({String testo, String? avviso, String? correzione, String? sconosciuta})>(
    (testo: '', avviso: null, correzione: null, sconosciuta: null),
  );
  /// Parola sconosciuta: «Forse intendevi…?» con le parole vicine da toccare (mai la soluzione).
  final _suggerimenti = ValueNotifier<List<String>>(const []);
  // Solo il campo segue l'attesa della risposta, senza ridisegnare l'orbe
  // e la tastiera. I tentativi istantanei non fanno lampeggiare l'indicatore.
  final _attesaRisposta = ValueNotifier<bool>(false);
  Timer? _timerRisposta;
  final _cronologia = ScrollController(keepScrollOffset: false);
  final _parolaRecord = GlobalKey();
  final _stellaRecord = GlobalKey();
  final _campoPartita = GlobalKey();
  final _scorrimentoCompatto = ScrollController();
  bool _scorrimentoPrevisto = false;

  // In modalità compatta il campo è in fondo alla lista, dopo gli indizi.
  // Attendi il layout anche quando un errore aumenta l’altezza del campo.
  void _mostraInput() {
    if (_scorrimentoPrevisto || !_scorrimentoCompatto.hasClients) return;
    _scorrimentoPrevisto = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scorrimentoPrevisto = false;
      if (!mounted || !_scorrimentoCompatto.hasClients) return;
      final fine = _scorrimentoCompatto.position.maxScrollExtent;
      if (_scorrimentoCompatto.offset == fine) return;
      if (MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context) ||
          GraficaVfx.qualita.value == QualitaVfx.eco) {
        _scorrimentoCompatto.jumpTo(fine);
      } else {
        _scorrimentoCompatto.animateTo(fine,
            duration: const Duration(milliseconds: 160), curve: Curves.easeOut);
      }
    });
  }
  double? _saltoRecord;
  int? _recordInScena;
  int? _ultimoInScena;
  String? _motivoRecord, _originale;
  final _giaViste = <String,Tentativo>{};
  AppLifecycleListener? _pausaBozza;
  static const _bozza = 'partita-bozza-v1';
  late final String _identita;

  // Una sola bozza locale, mai scritture a ogni tasto. Una partita nuova
  // non eredita testo da un altro account, lingua, stanza o rivincita.
  void _ricordaBozza() {
    final prefs = widget.gioco.prefs;
    if (_input.value.testo.isEmpty || _p.finita || _conclusioneAvviata ||
        widget.duelloConcluso?.value == true || widget.fineRound?.value == true) {
      if (prefs.getStringList(_bozza)?.firstOrNull == _identita) {
        unawaited(prefs.remove(_bozza));
      }
      return;
    }
    unawaited(prefs.setStringList(_bozza, [_identita,
      DateTime.now().millisecondsSinceEpoch.toString(), _input.value.testo]));
  }

  void _ripristinaBozza() {
    _identita = [
      widget.gioco.account.codice, Lingua.codice.value, widget.enigma.id,
      widget.chiaveBozzaDuello ?? (widget.percorsoSolo ? 'solo' : 'classica'),
    ].join('|');
    final prefs = widget.gioco.prefs;
    final dati = prefs.getStringList(_bozza);
    if (dati != null) {
      unawaited(prefs.remove(_bozza));
      if (dati.length == 3 && dati.first == _identita && dati.last.length <= 30) {
        final tempo = DateTime.now().millisecondsSinceEpoch - (int.tryParse(dati[1]) ?? 0);
        if (tempo >= 0 && tempo < const Duration(minutes: 10).inMilliseconds) {
          _input.value = (testo: dati.last, avviso: null, correzione: null, sconosciuta: null);
        }
      }
    }
    _pausaBozza = AppLifecycleListener(onHide: _ricordaBozza, onResume: () {
      if (prefs.getStringList(_bozza)?.firstOrNull == _identita) unawaited(prefs.remove(_bozza));
    });
  }
  Timer? _timerRecord;
  EventoVfx? _eventoVfx;
  int _sequenzaVfx = 0;
  void _impulso(EventoVfx e) { _eventoVfx = e; _sequenzaVfx++; }

  bool _sbloccoInCorso = false;
  Timer? _pausaIndizio;
  /// Conferma leggera: il primo tocco "arma" il pulsante per qualche secondo, il secondo tocco agisce.
  /// Sostituisce le finestre di conferma su Indizio e "Chiedi a Mira".
  String? _armato;
  Timer? _timerArmato;
  static const _attesaConferma = Duration(seconds: 3);
  final _vociClassica = VociClassica();
  final _segnalate = <String>{};


  /// Idea 16: indizi personali chiesti a Mira (30 monete l'uno).
  final List<String> _sussurri = [];
  bool _chiedendo = false, _aehtraCommenta = false;
  Commento? _commento;

  /// Dopo qualche secondo la battuta resta nel nastro ma più tenue, finché non arriva la prossima.
  bool _spento = false;
  static Commento get _benvenuto => Commento(Personaggio.nova, tr('Leggi l\'indizio e prova una parola: ti dico quanto sei vicino.'));
  int _chiaveCommento = 0;

  Regista get _regista => widget.gioco.regista;
  /// Coach personali: il profilo del giocatore a inizio partita (null = funzione spenta).
  ProfiloCoach? _profiloCoach;
  int get _risolti => widget.gioco.progressi.risolti.length;

  /// Frasi di Mira che partono dai tentativi sbagliati (idea 2): (tentativo, frase).
  final List<(String, String)> _ponti = [];
  static int _partiteAperte = 0;

  /// Lampo: secondi rimasti (null se la partita non ha un limite).
  ValueNotifier<int>? _restano;
  Timer? _orologio;
  late final MusicaPartita _musica;

  @override
  void initState() {
    super.initState();
    if (widget.chiaveBozzaDuello != null ||
        (widget.classica && widget.duelloConcluso == null && widget.fineRound == null && widget.limite == null)) {
      _ripristinaBozza();
    }
    _input.addListener(_mostraInput);
    // legami di affinità dell'enigma dal server (tutti, anche i deboli): si chiedono subito, in sottofondo
    unawaited(widget.gioco.preparaLegamiDalServer(widget.enigma, attesa: const Duration(seconds: 10)));
    final ripresa = widget.ripresaDuello;
    if (ripresa != null) {
      for (final t in (ripresa['parole'] as List? ?? const []).whereType<Map>()) {
        final parola = t['parola'], pct = t['affinita'];
        if (parola is String && pct is num && pct >= 0 && pct < 100) {
          _p.prova(parola, valutazione: Affinita(pct.toDouble(), parola));
        }
      }
      final indizi = (ripresa['indizi'] as int? ?? 1).clamp(1, _p.indiziTotali);
      while (_p.indiziVisibili < indizi) { _p.mostraIndizio(); }
      _p.extraSvelati = (ripresa['extra'] as int? ?? 0).clamp(0, _p.indiziExtra.length);
    }
    widget.duelloConcluso?.addListener(_esitoRemoto);
    widget.fineRound?.addListener(_esitoRemoto);
    if (widget.secondiStanza case final tempo?) {
      _restano = ValueNotifier(tempo.value);
      tempo.addListener(_sincronizzaStanza);
    } else if (widget.limite != null) {
      final restano = _restano = ValueNotifier(widget.limite!.inSeconds);
      final scadenza = DateTime.now().add(widget.limite!);
      _orologio = Timer.periodic(const Duration(seconds: 1), (t) async {
        if (!mounted || _p.finita) {
          t.cancel();
          return;
        }
        // Il conteggio cambia solo nella barra. La partita si ricostruisce
        // allo scadere, quando vanno disattivati anche i comandi.
        restano.value = widget.fineRound == null
            ? restano.value - 1
            : math.max(0, (scadenza.difference(DateTime.now()).inMilliseconds / 1000).ceil());
        _musica.tempo(restano.value);
        if (restano.value <= 5 && restano.value > 0 &&
            WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
          Effetti.vibra(1);
        }
        if (restano.value <= 0) {
          t.cancel();
          _p.arrenditi();
          setState(() {});
          await _concludi();
        }
      });
    }
    _musica = Effetti.iniziaPartita(migliore: _p.migliore, secondi: _restano?.value);
    Effetti.avviaMusica();
    // Il server può aver chiuso il turno mentre si apriva la pagina.
    // Un ValueNotifier non ripete l'ultimo evento ai nuovi ascoltatori.
    if (widget.duelloConcluso?.value == true || widget.fineRound?.value == true ||
        widget.secondiStanza?.value == 0) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _esitoRemoto();
        if (widget.secondiStanza?.value == 0) _sincronizzaStanza();
      });
    }
    // coach personali (13/12/2026): quello che il coach sa del giocatore va preso PRIMA della partita
    for (final t in _p.tentativi) {
      _giaViste[t.parola.toLowerCase()] = t;
    }
    if (CoachGioco.attivo && widget.ripresaDuello == null) _profiloCoach = CoachGioco.profilo(widget.gioco, widget.enigma, widget.modo);
    if (widget.classica || widget.fineRound != null) return;
    _partiteAperte++;
    // idea 28: se la parola è del campo di un personaggio, è lui a presentarsi e a guidare la partita
    final spec = _regista.inizia(widget.gioco.temaDi(widget.enigma), _risolti);
    if (_profiloCoach case final profilo?) {
      // apertura per «momento» (primo giorno, ritorno, serie, tema debole/forte, ieri…); se non c'è niente di vero, silenzio
      Future<void>.delayed(const Duration(milliseconds: 1400), () async {
        if (!mounted || _uscendo || _conclusioneAvviata || _p.tentativi.isNotEmpty) return;
        final f = await CoachGioco.apertura(widget.gioco, widget.enigma, profilo, specialista: _regista.specialista);
        if (f != null && mounted && _p.tentativi.isEmpty) unawaited(_mostraConPrioritaAethra(f));
      });
    } else if (spec != null) {
      Future<void>.delayed(const Duration(milliseconds: 1400), () {
        if (mounted && _p.tentativi.isEmpty) unawaited(_mostraConPrioritaAethra(spec));
      });
    } else if (_partiteAperte % 3 == 1) {
      // i personaggi ricordano le partite passate (idea 7): un saluto ogni tanto, non sempre
      Future<void>.delayed(const Duration(milliseconds: 1400), () {
        if (mounted && _p.tentativi.isEmpty) {
          final saluto = _saluto();
          if (saluto != null) unawaited(_mostraConPrioritaAethra(saluto));
        }
      });
    }
  }

  void _sincronizzaStanza() {
    if (!mounted || _uscendo || _p.finita || widget.fineRound?.value == true) return;
    final secondi = widget.secondiStanza!.value;
    final prima = _restano!.value;
    _restano!.value = secondi;
    _musica.tempo(secondi);
    if (secondi < prima && secondi <= 5 && secondi > 0 &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      Effetti.vibra(1);
    }
    _orologio?.cancel();
    if (secondi == 0) {
      // Il server può correggere il tempo o inviare il prossimo turno.
      // Se manca la rete si torna alla stanza senza dichiarare una resa.
      _orologio = Timer(const Duration(seconds: 5), () {
        if (!mounted || _uscendo || _p.finita || widget.secondiStanza?.value != 0) return;
        final rotta = ModalRoute.of(context);
        if (rotta == null || !rotta.isActive) return;
        Navigator.of(context).popUntil((r) => r == rotta);
        _chiudi();
      });
    }
  }

  void _esitoRemoto() {
    if (!mounted || _uscendo || _p.finita || (widget.duelloConcluso?.value != true && widget.fineRound?.value != true)) return;
    final rotta = ModalRoute.of(context);
    if (rotta == null || !rotta.isActive) return;
    Navigator.of(context).popUntil((r) => r == rotta);
    _chiudi();
  }

  Commento? _saluto() {
    final pr = widget.gioco.progressi;
    final r = pr.ricordi.where((x) => x['parola'] != widget.enigma.parola).firstOrNull;
    if (r == null) return null;
    final w = r['parola'], n = r['tentativi'] as int? ?? 0;
    final quando = r['quando'] == Progressi.giorno(DateTime.now()) ? tr('Poco fa') : tr('L\'ultima volta');
    if (r['risolta'] != true) {
      return Commento(Personaggio.loki, tr('{quando} «{w}» ti ha battuto. Vediamo se questa la trovi.', {'quando': quando, 'w': w}));
    }
    if (n <= 3) return Commento(Personaggio.nova, tr('{quando} hai trovato «{w}» in {n} tentativi. Stesso passo?', {'quando': quando, 'w': w, 'n': n}));
    if (n >= 10) return Commento(Personaggio.atlas, tr('«{w}» ti chiese {n} tentativi. Oggi guarda bene gli indizi.', {'w': w, 'n': n}));
    if (pr.serieDaily >= 3) return Commento(Personaggio.nova, tr('Serie di {serieDaily} giorni: si vede che ci tieni.', {'serieDaily': pr.serieDaily}));
    return Commento(Personaggio.atlas, tr('{quando}: «{w}» in {n} tentativi. Ricomincio a contare.', {'quando': quando, 'w': w, 'n': n}));
  }

  @override
  void dispose() {
    _timerRisposta?.cancel();
    if (_pausaBozza != null) {
      _ricordaBozza();
      _pausaBozza!.dispose();
    }
    _attesaRisposta.dispose();
    _cronologia.dispose();
    _timerRecord?.cancel();
    widget.duelloConcluso?.removeListener(_esitoRemoto);
    widget.fineRound?.removeListener(_esitoRemoto);
    widget.secondiStanza?.removeListener(_sincronizzaStanza);
    _musica.concludi();
    _orologio?.cancel();
    _restano?.dispose();
    _timerCommento?.cancel();
    _pausaIndizio?.cancel();
    _timerArmato?.cancel();
    _scorrimentoCompatto.dispose();
    _input.dispose();
    _suggerimenti.dispose();
    super.dispose();
  }

  Future<void> _sussurro() async {
    final g = widget.gioco, pr = g.progressi, e = widget.enigma;
    if (_chiedendo || _p.finita || _uscendo || widget.secondiStanza?.value == 0) return;
    final sessione = (g.account.token, g.account.codice);
    if (pr.monete < 30) {
      _avvisaInput(tr('Servono 30 monete per un indizio di Mira'));
      return;
    }
    if (widget.classica && !_confermato('surrexi')) return;
    setState(() => _chiedendo = true);
    final visti = [for (var i = 0; i < _p.indiziVisibili; i++) e.indizi[i], ..._sussurri];
    final tentati = [for (final t in _p.classifica.take(5)) t.parola];
    String? t = await g.aehtra.chiedi(
        tr('Sei Mira e conduci un gioco di parole. Il giocatore deve indovinare la parola «{parola}». Indizi già visti: {visti}. Parole già provate: {tentati}. Scrivi UN indizio nuovo e diverso, al massimo 14 parole, in italiano, senza scrivere la parola né parole con la stessa radice. Rispondi solo con l\'indizio.', {'parola': e.parola, 'visti': visti.join(' / '), 'tentati': tentati.join(', ')}),
        massimo: 60,
        attesa: const Duration(seconds: 10),
        temperatura: .7);
    // La richiesta può durare dieci secondi. Nessun addebito per un
    // indizio arrivato fuori tempo o destinato al profilo precedente.
    if (!mounted || _uscendo || _p.finita || ModalRoute.of(context)?.isActive == false) return;
    if (widget.secondiStanza?.value == 0 || sessione != (g.account.token, g.account.codice)) {
      setState(() => _chiedendo = false);
      return;
    }
    if (pr.monete < 30) {
      setState(() => _chiedendo = false);
      _avvisaInput(tr('Servono 30 monete per un indizio di Mira'));
      return;
    }
    if (t != null) t = testoDellaGuida(t);
    if (t != null && !AehtraGioco.nonSvela(t, e.parola, e.forme)) t = null;
    if (t == null && tentati.isNotEmpty) {
      // senza Mira: una parola ponte calcolata dal gioco tra il tentativo migliore e la soluzione
      final ponte = g.sasd.ponte(tentati.first, e.parola, escludi: {...tentati});
      if (ponte != null) t = tr('Da «{first}» passa per «{ponte}».', {'first': tentati.first, 'ponte': ponte});
    }
    if (!mounted) return;
    setState(() {
      _chiedendo = false;
      if (t == null) {
        _avvisaInput(tr('Mira ora non risponde: nessuna moneta spesa'));
      } else {
        pr.monete -= 30;
        pr.movimentoMonete?.call('spesa:indizio-aethra', 30, null);
        _sussurri.add(t);
        _impulso(EventoVfx.indizio);
      }
    });
    if (t != null) {
      // L'indizio richiesto precede sempre i commenti automatici.
      _riscontroIndizio(t, guida: true);
      _codaCommenti.clear();
      _visualizzaCommento(Commento(Personaggio.aehtra, t), indizio: true);
      await pr.salva();
    }
  }

  final _regia = RegiaSurrexi();
  final List<Commento> _codaCommenti = [];
  StatoVivo _umore = StatoVivo.parla;
  Timer? _timerCommento;

  /// Un solo personaggio parla alla volta. Mira può prendere il turno e gli altri
  /// commenti attendono in coda, così le battute non si coprono a vicenda.
  /// Mira ha due secondi per rispondere, con il backoff già gestito dal servizio.
  /// Le risposte relative a un tentativo o a indizi superati vengono scartate.
  Future<void> _mostraConPrioritaAethra(Commento fallback, [Esito? esito]) async {
    if (!mounted || _uscendo || _chiedendo || _conclusioneAvviata) return;
    if (esito == null && (_p.indiziUsati > 1 || _sussurri.isNotEmpty)) return;
    if (esito?.tipo == TipoEsito.risolto) {
      _codaCommenti.clear();
      _visualizzaCommento(fallback);
      return;
    }
    final aehtra = widget.gioco.aehtra;
    if (!aethraDisponibile || widget.allenamentoOffline || !aehtra.forseAccesa || _aehtraCommenta) {
      _mostra(fallback);
      return;
    }
    _aehtraCommenta = true;
    final turno = _p.tentativi.length, indizi = _p.indiziVisibili, aiuti = _sussurri.length;
    String? frase;
    try {
      final tentativo = esito?.tentativo;
      frase = await aehtra.chiedi(
        tr('Sei Mira, guida del gioco Allusive. Rispondi con una sola battuta naturale in italiano, massimo 14 parole. {testo} Indizi già visibili: {indiziVisibili}. {testo2} Non nominare la soluzione, non rivelare la risposta, non usare frasi generiche ripetute.', {'testo': tentativo == null ? tr("La partita sta iniziando: invitalo a leggere gli indizi.") : tr("Ha provato «{parola}» con affinità {percentuale}.", {'parola': tentativo.parola, 'percentuale': formattaPct(tentativo.percentuale)}), 'indiziVisibili': widget.enigma.indizi.take(_p.indiziVisibili).join(' / '), 'testo2': esito?.tipo == TipoEsito.risolto ? tr('Ha trovato la parola: congratulati con una frase personale.') : tr('Commenta la direzione o incoraggialo con un suggerimento indiretto.')}),
        massimo: 64,
        attesa: const Duration(seconds: 2),
        temperatura: .65,
      );
    } catch (_) {
      frase = null;
    } finally {
      _aehtraCommenta = false;
    }
    if (!mounted || _uscendo || _conclusioneAvviata || _chiedendo || aiuti != _sussurri.length ||
        turno != _p.tentativi.length || indizi != _p.indiziVisibili) return;
    if (frase != null) frase = testoDellaGuida(frase);
    if (frase != null && frase.isNotEmpty && frase.runes.length <= 135 && _regia.nuova(frase) &&
        AehtraGioco.nonSvela(frase, widget.enigma.parola, widget.enigma.forme)) {
      _mostra(Commento(Personaggio.aehtra, frase));
    } else {
      _mostra(fallback);
    }
  }

  void _mostra(Commento? c) {
    if (c == null || !mounted || _uscendo || !_regia.nuova(c.frase)) return;
    if (!AehtraGioco.nonSvela(c.frase, widget.enigma.parola, widget.enigma.forme)) return;
    _codaCommenti.removeWhere((m) => m.chi.id == c.chi.id);
    if (_commento != null && !_spento) {
      // Finisci la frase corrente. Le risposte di Mira precedono gli altri bot.
      if (c.chi.id == 'aehtra') {
        final primoBot = _codaCommenti.indexWhere((m) => m.chi.id != 'aehtra');
        _codaCommenti.insert(primoBot < 0 ? _codaCommenti.length : primoBot, c);
      } else {
        _codaCommenti.add(c);
      }
      return;
    }
    _visualizzaCommento(c);
  }

  void _visualizzaCommento(Commento c, {bool indizio = false}) {
    _regia.ricorda(c.frase);
    final ultimo = _p.tentativi.lastOrNull;
    final positivo = _p.risolta || _saltoRecord != null ||
        (ultimo != null && ultimo.percentuale >= 70 && ultimo.percentuale == _p.migliore);
    setState(() {
      _umore = indizio ? StatoVivo.pensa : positivo ? StatoVivo.felice :
          c.frase.endsWith('?') ? StatoVivo.pensa : StatoVivo.parla;
      _commento = c;
      _spento = false;
      _chiaveCommento++;
    });
    final chiave = _chiaveCommento;
    _timerCommento?.cancel();
    final lettura = RegiaSurrexi.letturaMs(c.frase);
    _timerCommento = Timer(Duration(milliseconds: lettura), () {
      if (!mounted || _uscendo || chiave != _chiaveCommento) return;
      if (_codaCommenti.isNotEmpty) {
        final prossimo = _codaCommenti.removeAt(0);
        _visualizzaCommento(prossimo);
      } else {
        setState(() => _spento = true);
      }
    });
  }

  /// VoiceOver legge l'esito senza che il giocatore debba cercarlo sullo schermo.
  void _annuncia(String testo) {
    if (!mounted) return;
    SemanticsService.sendAnnouncement(View.of(context), testo, Directionality.of(context));
  }

  void _avvisaInput(String avviso) {
    _annuncia(avviso);
    final (:testo, :correzione, avviso: _, sconosciuta: _) = _input.value;
    _input.value = (testo: testo, avviso: avviso, correzione: correzione, sconosciuta: null);
  }

  void _lettera(String lettera) {
    if (_p.finita) return;
    final testo = _input.value.testo;
    _input.value = (testo: testo.length < 40 ? testo + lettera : testo, avviso: null, correzione: null, sconosciuta: null);
    if (_suggerimenti.value.isNotEmpty) _suggerimenti.value = const [];
  }

  /// Tocco su un suggerimento: vale come se il giocatore l'avesse scritta e inviata.
  void _usaSuggerimento(String parola) {
    if (_p.finita || _valutando) return;
    _suggerimenti.value = const [];
    _input.value = (testo: parola, avviso: null, correzione: null, sconosciuta: null);
    _prova();
  }

  void _cancella() {
    if (_p.finita) return;
    final (:testo, :correzione, avviso: _, sconosciuta: _) = _input.value;
    _input.value = (testo: testo.isEmpty ? testo : testo.substring(0, testo.length - 1), avviso: null, correzione: correzione, sconosciuta: null);
    if (_suggerimenti.value.isNotEmpty) _suggerimenti.value = const [];
  }

  String? _sessioneAffinita;
  bool _taraturaStorica = false;

  late final bool _soloR8 = R8Locale.attivo && widget.percorsoSolo && widget.classica &&
      widget.modo == Modo.classic && !widget.allenamentoOffline && !widget.avventura &&
      widget.pistaAllenamento == null && widget.onMossa == null && widget.onFine == null &&
      widget.fineRound == null && widget.duelloConcluso == null && widget.chiaveBozzaDuello == null &&
      !(widget.gioco.affinitaPrivataAttiva && widget.gioco.account.registrato &&
        widget.gioco.linguaMotore == 'it');

  final _rapportiR8 = <String Function()>[];
  Future<Affinita> _valutaTentativo(String parola, MisuraSoloR8? misura) async {
    final base = await _valutaBase(parola);
    if (!mounted || misura == null || _sessioneAffinita != null ||
        (widget.gioco.affinitaPrivataAttiva && widget.gioco.account.registrato &&
          widget.gioco.linguaMotore == 'it')) return base;
    return R8Locale.solo(widget.gioco, widget.enigma, base, misura);
  }

  Future<Affinita> _valutaBase(String parola) async {
    final g = widget.gioco;
    if (widget.allenamentoOffline || widget.pistaAllenamento != null) {
      if (g.sasd.daCercare(parola, widget.enigma)) await g.cercaParola(parola, widget.enigma);
      return Partita.rispostaConSegni(widget.enigma, parola) ?? g.sasd.valuta(widget.enigma, parola);
    }
    // La taratura privata del server conosce solo le parole italiane: nelle altre lingue decide il motore della lingua.
    if (!g.affinitaPrivataAttiva || !g.account.registrato || Lingua.codice.value != 'it' || g.linguaMotore != 'it' ||
        widget.modo != Modo.classic || !(g.catalogo.base.any((e) => e.id == widget.enigma.id) ||
          g.catalogo.extra.any((e) => e.id == widget.enigma.id)) ||
        _taraturaStorica) return g.valutaEnigma(widget.enigma, parola);
    // errori di battitura: al server va la parola che il giocatore voleva scrivere (dicembre 2026)
    if (g.sasd.daCercare(parola, widget.enigma)) await g.cercaParola(parola, widget.enigma);
    final r = g.sasd.riconosci(widget.enigma, parola);
    final daMandare = r.parola ?? parola;
    final enigma = widget.enigma;
    final (j, errore) = await g.account.acc('affinita-tentativo', {
      'enigma':enigma.id,'parola':daMandare,
      if (_sessioneAffinita != null) 'sessione':_sessioneAffinita,
    });
    if (j?['privata'] == true) {
      _sessioneAffinita = j!['sessione'] as String?;
      final punteggio = (j['punteggio'] as num?)?.toDouble();
      return Affinita(punteggio, daMandare.toLowerCase(), esatta:j['esatta'] == true,
          correttaDa: punteggio == null ? null : r.correttaDa, suggerimenti: punteggio == null ? r.suggerimenti : const []);
    }
    if (j?['privata'] == false) {
      _taraturaStorica = true;
      return g.valutaEnigma(enigma, parola);
    }
    // Il server non risponde (rete, limite, errore): la partita continua con il motore del telefono, che ha
    // le percentuali degli enigmi del catalogo, fino alla fine (così le percentuali restano coerenti fra loro).
    // Prima ogni tentativo diceva «Percentuali non disponibili» e nessuna parola valeva (2 contro 2, build 639).
    Diagnostica.errore('affinita-tentativo ${enigma.id}: ${errore ?? 'risposta senza esito'}', null);
    _taraturaStorica = true;
    _sessioneAffinita = null;
    return g.valutaEnigma(enigma, parola);
  }

  bool _valutando = false;
  Future<void> _prova() async {
    if (_uscendo || widget.secondiStanza?.value == 0) return;
    final inviato = _input.value;
    final t = inviato.testo.trim();
    if (t.isEmpty || _valutando || _p.finita) return;
    final misura = _soloR8 ? MisuraSoloR8() : null;
    _valutando = true;
    _timerRisposta = Timer(const Duration(milliseconds: 220), () {
      if (mounted && !_p.finita) _attesaRisposta.value = true;
    });
    final Affinita a;
    try {
      a = await _valutaTentativo(t, misura);
    } finally {
      _timerRisposta?.cancel();
      _valutando = false;
      if (mounted) _attesaRisposta.value = false;
    }
    if (!mounted || _p.finita) return;
    if (_uscendo || widget.secondiStanza?.value == 0) return;
    if (a.datiMancanti) {
      if (_input.value == inviato) _avvisaInput(tr('Percentuali non disponibili per questa parola. Riprova tra poco.'));
      return;
    }
    final precedente = _p.tentativi.isEmpty ? null :
        _p.tentativi.reduce((a,b) => b.percentuale > a.percentuale ? b : a);
    final recordPrima = precedente?.percentuale;
    final e = _p.prova(t, valutazione: a);
    if (misura != null) {
      final valido = e.tipo == TipoEsito.valido && e.tentativo != null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        misura.tempo.stop();
        misura.frameMs = misura.tempo.elapsedMilliseconds;
      });
      setState(() {
        _rapportiR8.add(() => misura.rapporto(valido));
        if (_rapportiR8.length > 8) _rapportiR8.removeAt(0);
      });
    }
    if (e.tipo == TipoEsito.valido || e.tipo == TipoEsito.risolto) _codaCommenti.clear();
    if (e.tipo == TipoEsito.sconosciuta) widget.gioco.segnaSconosciuta(t);
    if (e.tentativo case final tentativo?) {
      _giaViste[tentativo.parola.toLowerCase()] = tentativo;
    }
    if (_p.finita || _input.value == inviato) {
      _originale = e.correttaDa == null ? null : t;
      final correzione = e.correttaDa != null && e.tentativo != null
          ? '${Lingua.cita(e.correttaDa!)} → ${e.tentativo!.parola}' : null;
      final sconosciuta = e.tipo == TipoEsito.sconosciuta ? t : null;
      final avviso = switch (e.tipo) {
        TipoEsito.ripetuto => "${tr('«{parola}» l\'hai già provata', {'parola': e.tentativo!.parola})} · ${formattaPct(e.tentativo!.percentuale)}",
        TipoEsito.sconosciuta => tr('Non conosco «{t}»: prova un\'altra parola', {'t': t}),
        _ => null,
      };
      _input.value = (testo: '', avviso: avviso, correzione: correzione, sconosciuta: sconosciuta);
      _suggerimenti.value = e.tipo == TipoEsito.sconosciuta ? e.suggerimenti : const [];
      if (avviso != null) _annuncia(avviso);
    }
    if (e.tentativo case final tentativo? when e.tipo == TipoEsito.valido || e.tipo == TipoEsito.risolto) {
      final delta = recordPrima == null ? null : tentativo.percentuale - recordPrima;
      // Anche dopo essere scorsi indietro, il nuovo tentativo e la partenza
      // della scia devono essere visibili subito.
      if (_cronologia.hasClients && _cronologia.offset != 0) _cronologia.jumpTo(0);
      _timerRecord?.cancel();
      setState(() {
        _saltoRecord = delta != null && delta > 0 ? delta : null;
        _motivoRecord = _p.risolta ? null : _saltoRecord != null
            ? a.legame ?? a.motivo ?? tr('Nuovo record')
            : recordPrima == null ? a.legame : null;
        _ultimoInScena = tentativo.ordine;
        _recordInScena = _saltoRecord != null || _p.risolta ? tentativo.ordine : null;
        if (_p.risolta) {
          _impulso(_p.tentativi.length == 1 && _p.indiziUsati == 1 ? EventoVfx.perfetto : EventoVfx.soluzione);
        } else if (_saltoRecord != null) {
          _impulso(EventoVfx.vicino);
        }
      });
      final n = _p.tentativi.length;
      _annuncia(_p.risolta
          ? tr('Trovata! La parola era {parola}', {'parola': tentativo.parola})
          : fraseTentativo(tentativo, n >= 2 ? _p.tentativi[n - 2].percentuale : null, record: _saltoRecord != null));
      if (_motivoRecord != null || _saltoRecord != null) {
        void chiudiRecord() {
          if (mounted) setState(() { _motivoRecord = null; _saltoRecord = null; });
        }
        // Mantieni prima il motivo del legame, poi usa la stessa riga per
        // il confronto, lasciando intatte le dimensioni dell'orbe.
        if (widget.classica && _saltoRecord != null && precedente != null && !_p.finita) {
          _timerRecord = Timer(const Duration(milliseconds: 1700), () {
            if (!mounted || _p.finita) return;
            setState(() => _motivoRecord = tr('Supera «{parola}»', {'parola': precedente.parola}));
            _timerRecord = Timer(const Duration(seconds: 2), chiudiRecord);
          });
        } else {
          _timerRecord = Timer(const Duration(seconds: 3), chiudiRecord);
        }
      }
    }
    if (e.tipo == TipoEsito.risolto) {
      Effetti.vibraSoluzione();
      Effetti.suono(_p.tentativi.length == 1 && _p.indiziUsati == 1 ? 'primo_colpo' : 'trovata');
    } else if (e.tipo == TipoEsito.valido) {
      Effetti.tentativo(e.tentativo!.percentuale, record: _saltoRecord != null);
    }
    if (e.tipo == TipoEsito.valido && !_p.finita) _musica.tentativo(_p.migliore);
    if (widget.classica) {
      final voce = _vociClassica.dopo(_p, e);
      if (voce != null) _visualizzaCommento(voce);
    } else if (e.tipo == TipoEsito.valido || e.tipo == TipoEsito.risolto) {
      final intervento = _regista.dopo(_p, e, risolti: _risolti);
      if (intervento != null) unawaited(_mostraConPrioritaAethra(intervento, e));
    }
    if (e.tipo == TipoEsito.valido || e.tipo == TipoEsito.risolto) {
      widget.salvaDuello?.call(_p);
      widget.onMossa?.call(_p);
    }
    if (_p.finita) await _concludi();
  }

  Ricompensa? _premioSblocco;

  bool get _contaPerPubblicita =>
      widget.modo != Modo.daily && widget.onFine == null && widget.onMossa == null && widget.duelloConcluso == null &&
      widget.salvaDuello == null && widget.ripresaDuello == null && widget.pistaAllenamento == null && !widget.allenamentoOffline;
  bool _conclusioneAvviata = false;
  bool _esitoStanza = false;

  Future<void> _concludi({bool mostraFine = true}) async {
    if (_conclusioneAvviata) return;
    _conclusioneAvviata = true;
    // Alla scadenza può esserci ancora una conferma (Rivela, Salta…).
    // Lasciarla sotto al riepilogo intercetterebbe il ritorno alla mappa.
    final partita = ModalRoute.of(context);
    void chiudiFinestre() {
      if (partita != null && partita.isActive && !partita.isCurrent) {
        Navigator.of(context).popUntil((r) => r == partita || r is! PopupRoute);
      }
    }
    chiudiFinestre();
    if (_pausaBozza != null) _ricordaBozza();
    _musica.concludi(vittoria: _p.risolta);
    _orologio?.cancel();
    _timerCommento?.cancel();
    _codaCommenti.clear();
    // La rotta può chiudersi mentre viene salvato il risultato.
    final pagina = widget;
    final gioco = pagina.gioco;
    final sessione = (gioco.account.token, gioco.account.codice);
    final sbloccata = pagina.percorsoSolo && _p.risolta &&
        await gioco.risoltoInSolo(_p.enigma, _p.tentativi.last.parola, tentativi: _p.tentativi);
    if (pagina.pistaAllenamento != null && !pagina.percorsoSolo && _p.risolta) {
      await gioco.archiviaRivincitaSolo(_p.enigma.id);
    }
    final r = pagina.pistaAllenamento != null || pagina.allenamentoOffline ? const Ricompensa() :
        await gioco.fine(_p, avventura: pagina.avventura, libera: pagina.libera);
    // Il catalogo può riproporre una parola già risolta. Conta l'esito di
    // questa partita, non il fatto che l'ID sia nuovo. Indietro non passa
    // da _concludi e non interrompe la serie.
    Future<void>? attesaEsito;
    ({int vittorie, int recordPrima, int bonus})? serie;
    if (pagina.libera && pagina.classica && pagina.modo == Modo.classic &&
        !pagina.allenamentoOffline && pagina.pistaAllenamento == null &&
        sessione == (gioco.account.token, gioco.account.codice)) {
      final modi = Modi(gioco.progressi);
      final recordPrima = modi.recordClassica;
      // La ricevuta del bonus può arrivare durante la consueta animazione.
      if (mostraFine) attesaEsito = Future<void>.delayed(const Duration(milliseconds: 900));
      final (vittorie, bonus) = await modi.registraClassica(_p.risolta,
          saldoServer: gioco.account.registrato && gioco.account.economiaAttiva);
      serie = (vittorie: vittorie, recordPrima: recordPrima, bonus: bonus);
    }
    pagina.onFine?.call(_p);
    if (mounted && !_p.risolta) Effetti.suono('persa');
    if (!mounted) return;
    if (!mostraFine || widget.duelloConcluso != null) {
      await _chiudi(true);
      return;
    }
    // La stanza continua sul server. Lascia spazio al prossimo round senza
    // bloccare gli altri con domande, condivisioni o richieste di recensione.
    if (widget.fineRound != null) {
      final rotta = ModalRoute.of(context);
      if (rotta == null || !rotta.isActive) return;
      Navigator.of(context).popUntil((r) => r == rotta);
      setState(() => _esitoStanza = true);
      await Future<void>.delayed(const Duration(milliseconds: 2200));
      if (mounted && rotta.isCurrent) await _chiudi(true);
      return;
    }
    if (sbloccata) {
      setState(() => _premioSblocco = r);
      return;
    }
    await (attesaEsito ?? Future<void>.delayed(const Duration(milliseconds: 900)));
    if (!mounted) return;
    // coach: il commento finale si lega alla partita e la fine partita lo mostra al posto di quello fisso
    if (_profiloCoach case final prima?) {
      await CoachGioco.preparaFinale(widget.gioco, _p, prima, r,
          specialista: Personaggio.specialista(widget.gioco.temaDi(widget.enigma), prima.risolti));
      if (!mounted) return;
    }
    // Anche la cronologia può essere aperta durante l'animazione finale.
    chiudiFinestre();
    if (partita?.isCurrent != true) return;
    final prossimo = await mostraFineGioco(context, _p, widget.gioco, r, libera: widget.libera, uscita: widget.etichettaUscita, restano: _restano?.value,
        continua: widget.percorsoSolo && !_p.risolta ? tr('Riprova') : widget.etichettaContinua,
        commento: widget.classica ? VociClassica.finale(_p) : null, percorsoSolo: widget.percorsoSolo, unoSolo: widget.unoSolo,
        senzaDomande: widget.limite != null || widget.onFine != null || widget.onMossa != null || widget.duelloConcluso != null,
        senzaPremi: widget.pistaAllenamento != null || widget.allenamentoOffline,
        stelle: widget.stelleDi?.call(_p), regolaStelle: widget.regolaStelle,
        serie: serie, mondo: widget.mondo?.call(),
        salvaRivincita: !widget.allenamentoOffline && widget.pistaAllenamento == null &&
            widget.modo == Modo.classic && widget.onFine == null);
    if (!mounted) return;
    // pubblicità gentili: a partita chiusa e riepilogo già lasciato, mai nel Daily, in Classificata, duelli,
    // sfide o tornei (onFine/onMossa) né in allenamento. Le regole (1 ogni N partite, minuti, giorni) sono in Pubblicita.
    if (_contaPerPubblicita) await widget.gioco.pubblicita.dopoPartita();
    if (!mounted) return;
    await _chiudi(prossimo);
  }

  // Nei ripassi resta il punteggio della manche. I premi di serie o
  // recupero sono separati e dipendono dalla conferma del server.
  bool get _soloPunteggio => widget.allenamentoOffline || widget.pistaAllenamento != null ||
      widget.gioco.progressi.risolti.contains(_p.enigma.id);

  /// Sul pulsante Indizio della Classica: come cambia il premio base se lo chiedi (due righe brevi).
  String get _anteprimaIndizio {
    if (_soloPunteggio) return _costoIndizio;
    final prima = _p.anteprimaPremio(), dopo = _p.anteprimaPremio(indiziInPiu: 1);
    return tr('{punti} → {punti2} punti\n{monete} → {monete2} monete', {'punti': prima.punti, 'punti2': dopo.punti, 'monete': prima.monete * Progressi.moltMonete, 'monete2': dopo.monete * Progressi.moltMonete});
  }

  /// Mostrato sul pulsante armato: quanto costa in premio il prossimo indizio.
  String? get _cambioStelle {
    final stelle = widget.stelleConIndizi;
    if (stelle == null || !_p.altriIndizi || _p.finita) return null;
    final prima = stelle(_p.indiziUsati), dopo = stelle(_p.indiziUsati + 1);
    return prima == dopo ? null : tr('Stelle · {prima} → {dopo}', {'prima': prima, 'dopo': dopo});
  }

  String get _costoIndizio {
    final prima = _p.anteprimaPremio(), dopo = _p.anteprimaPremio(indiziInPiu: 1);
    return tr('{punti} → {punti2} punti', {'punti': prima.punti, 'punti2': dopo.punti});
  }

  String _effettoPremio({bool extra = false}) {
    final prima = _p.anteprimaPremio();
    final dopo = _p.anteprimaPremio(indiziInPiu: extra ? 0 : 1, extraInPiu: extra ? 1 : 0);
    if (_soloPunteggio) return tr('{punti} → {punti2} punti', {'punti': prima.punti, 'punti2': dopo.punti});
    return tr('Se trovi la parola al prossimo tentativo, il premio base passa da {punti} a {punti2} punti e da {monete} a {monete2} monete.', {'punti': prima.punti, 'punti2': dopo.punti, 'monete': prima.monete * Progressi.moltMonete, 'monete2': dopo.monete * Progressi.moltMonete});
  }

  void _riscontroIndizio(String testo, {bool guida = false}) {
    _musica.indizio();
    Effetti.vibra(1);
    Effetti.suono(guida ? 'surrexi' : 'indizio');
    _annuncia(testo);
  }

  Future<void> _indizio() async {
    if (!_p.altriIndizi || _p.finita || _sbloccoInCorso) return;
    if (widget.classica) {
      _sbloccoInCorso = true;
      _pausaIndizio = Timer(kDoubleTapTimeout, () => _sbloccoInCorso = false);
      _vociClassica.nuovoIndizio();
      setState(() {
        _p.mostraIndizio();
        widget.salvaDuello?.call(_p);
        _impulso(EventoVfx.indizio);
      });
      if (widget.duelloConcluso != null) _mostraInput();
      _riscontroIndizio(widget.enigma.indizi[_p.indiziVisibili - 1]);
      return;
    }
    if (!_confermato('indizio')) return;
    _sbloccoInCorso = true;
    try {
      setState(() {
        _p.mostraIndizio();
        widget.salvaDuello?.call(_p);
        _impulso(EventoVfx.indizio);
      });
      if (widget.duelloConcluso != null) _mostraInput();
      _riscontroIndizio(widget.enigma.indizi[_p.indiziVisibili - 1]);
      _codaCommenti.clear();
      _mostra(_regista.indizio(_p.indiziVisibili));
      _ponteDalTentativo();
    } finally {
      _sbloccoInCorso = false;
    }
  }

  /// Primo tocco: arma il pulsante e restituisce false. Secondo tocco entro [_attesaConferma]: true.
  bool _confermato(String quale) {
    _timerArmato?.cancel();
    if (_armato == quale) {
      setState(() => _armato = null);
      return true;
    }
    setState(() => _armato = quale);
    Effetti.vibra(0);
    Effetti.suono('tocco');
    _timerArmato = Timer(_attesaConferma, () {
      if (mounted) setState(() => _armato = null);
    });
    return false;
  }

  Future<void> _segnalaTentativo(String parola, double? percentuale) async {
    final account = widget.gioco.account, sessione = account.token;
    if (!account.registrato) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Accedi per inviare una segnalazione.'))));
      return;
    }
    final valutazione = percentuale == null ? tr('Parola sconosciuta') : formattaPct(percentuale);
    if (_segnalate.contains(parola)) return;
    final confermato = await _conferma(tr('Segnala valutazione'), '${Lingua.cita(parola)} · $valutazione', tr('Invia'));
    if (!mounted || !confermato || !_segnalate.add(parola)) return;
    try {
      final versione = await VersioneApp.installata;
      if (!mounted || account.token != sessione) {
        _segnalate.remove(parola);
        return;
      }
      final (_, errore) = await account.acc('segnala-problema', {
        'testo': tr('Valutazione Allusive. Enigma {id}. Tentativo: «{parola}». Esito: {valutazione}.', {'id': widget.enigma.id, 'parola': parola, 'valutazione': valutazione}),
        'dove': tr('Affinità in partita'),
        'versione': versione?.completa ?? '',
      });
      if (errore != null) _segnalate.remove(parola);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore ?? tr('Segnalazione inviata.'))));
    } catch (_) {
      _segnalate.remove(parola);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Invio non riuscito. Riprova.'))));
    }
  }

  void _mostraTentativi({Tentativo? evidenzia}) {
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .78,
        child: SafeArea(
          top: false,
          child: Column(children: [
            ListTile(
              title: Text(tr('Tentativi ({tentativi})', {'tentativi': _p.tentativi.length}), style: serif(22)),
              trailing: IconButton(tooltip: tr('Chiudi'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                children: [
                  for (final t in [if (evidenzia != null) evidenzia, ..._p.tentativi.reversed.where((t) => t != evidenzia)])
                    _RigaTentativo(
                      pista: evidenzia == t,
                      t: t,
                      ultimo: t == _p.tentativi.last,
                      onSegnala: () {
                        Navigator.pop(context);
                        _segnalaTentativo(t.parola, t.percentuale);
                      },
                    ),
                ],
              ),
            ),
          ]),
        ),
      ),
    );
  }

  /// Idea 2: Mira scrive una frase che parte dal tuo ultimo tentativo sbagliato
  /// e ti orienta verso la parola, senza svelarla.
  Future<void> _ponteDalTentativo() async {
    // con moderazione: al massimo 2 per partita, solo dal 2° tentativo e solo se il tentativo è a metà strada.
    // La parola-ponte la calcola il gioco con i suoi vettori (non la inventa Mira): è sempre una parola vera
    // vicina sia al tentativo sia alla soluzione.
    if (_p.tentativi.length < 2 || _ponti.length >= 2) return;
    final t = _p.tentativi.last;
    if (_ponti.any((x) => x.$1 == t.parola) || t.percentuale < 12 || t.percentuale > 85) return;
    final e = widget.enigma;
    final escludi = {...e.forme, for (final x in _p.tentativi) x.parola};
    final w = widget.gioco.sasd.ponte(t.parola, e.parola, escludi: escludi);
    if (w == null || !mounted || _p.finita) return;
    if (!AehtraGioco.nonSvela(w, e.parola, e.forme) || !AehtraGioco.pulito(w)) return;
    final frase = t.percentuale >= 50
        ? tr('«{parola}» è vicinissima. Pensa a «{w}»: sei a un passo.', {'parola': t.parola, 'w': w})
        : tr('Da «{parola}» passa per «{w}»: la strada è quella.', {'parola': t.parola, 'w': w});
    setState(() => _ponti.add((t.parola, frase)));
  }

  void _votaPonte(String tentativo, String frase, bool buono) {
    widget.gioco.feedback.aggiungi({
      'tipo': 'ponte_voto',
      'enigma': widget.enigma.id,
      'parola': widget.enigma.parola,
      'tentativo': tentativo,
      'frase': frase,
      'voto': buono ? 1 : -1,
    });
    if (!buono) setState(() => _ponti.removeWhere((x) => x.$1 == tentativo));
  }

  static const prezzoExtra = 30;

  /// Indizio extra oltre al quinto: con un gettone, un video (mai nel Daily) o con le monete.
  Future<void> _extra() async {
    if (!_p.altriExtra || _sbloccoInCorso) return;
    _sbloccoInCorso = true;
    try {
    final pr = widget.gioco.progressi;
    final daily = widget.modo == Modo.daily;
    final scelta = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 22,
          child: ColonnaFinestra(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('Indizio extra'), style: serif(22)),
            const SizedBox(height: 4),
            Text(tr('Hai già tutti e 5 gli indizi. Sblocca un aiuto in più ({extraSvelati} di {indiziExtra}).', {'extraSvelati': _p.extraSvelati + 1, 'indiziExtra': _p.indiziExtra.length}),
                style: const TextStyle(color: kSmorto)),
            const SizedBox(height: 8),
            if (daily) ...[
              Text(tr('A parità di indizi, vince chi usa meno extra. Poi contano i tentativi.'),
                  style: const TextStyle(color: kTesto)),
              const SizedBox(height: 8),
            ],
            Text(_effettoPremio(extra: true), style: const TextStyle(color: kTesto)),
            const SizedBox(height: 14),
            if (!daily && widget.gioco.pubblicita.regole.value.premioIndizio && widget.gioco.videoDisponibile) ...[
              PulsanteOro(tr('▶  Guarda un video'), onTap: () => Navigator.pop(c, 'video')),
              const SizedBox(height: 10),
            ],
            if (pr.gettoni > 0) ...[
              PulsanteOro(tr('🎟  Usa un gettone (ne hai {gettoni})', {'gettoni': pr.gettoni}), onTap: () => Navigator.pop(c, 'gettone')),
              const SizedBox(height: 10),
            ],
            PulsanteScuro(
              icona: Icons.stars_rounded,
              testo: tr('Usa {prezzoExtra} monete (ne hai {monete})', {'prezzoExtra': prezzoExtra, 'monete': pr.monete}),
              onTap: pr.monete >= prezzoExtra ? () => Navigator.pop(c, 'monete') : null,
            ),
          ]),
        ),
      ),
    );
    if (!mounted || scelta == null || !_p.altriExtra) return;
    var ok = false;
    if (scelta == 'video') {
      ok = await widget.gioco.guardaVideoPremio();
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text(tr('Nessun video disponibile in questo momento, riprova tra poco.')), backgroundColor: Color(0xFF141832)));
      }
    } else if (scelta == 'gettone') {
      ok = await pr.usaGettone();
    } else {
      ok = await pr.spendi(prezzoExtra);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pr.avvisoSpesa(prezzoExtra))));
      }
    }
    if (ok && mounted && _p.altriExtra) {
      setState(() {
        _p.mostraExtra();
        _impulso(EventoVfx.indizio);
        widget.salvaDuello?.call(_p);
      });
      _riscontroIndizio(_p.indiziExtra[_p.extraSvelati - 1]);
    }
    } finally {
      _sbloccoInCorso = false;
    }
  }

  Future<bool> _conferma(String titolo, String testo, String si) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF141832),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
          title: Text(titolo, style: serif(20)),
          content: Text(testo, style: const TextStyle(color: kSmorto)),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
            SizedBox(width: 110, child: PulsanteOro(si, altezza: 48, dimensione: 15, onTap: () => Navigator.pop(c, true))),
          ],
        ),
      ) ??
      false;

  Future<void> _rivela() async {
    if (_p.finita) return;
    final duello = widget.duelloConcluso != null;
    final ok = await _conferma(duello ? tr('Abbandonare il duello?') : tr('Rivelare la parola?'),
      duello ? tr('Con la resa concedi il duello all’avversario. Vedrai la soluzione quando il server confermerà il risultato.')
             : tr('La parola verrà rivelata e la partita non darà punti.'), duello ? tr('Abbandona') : tr('Rivela'));
    if (ok && mounted && !_uscendo && !_p.finita) {
      setState(_p.arrenditi);
      await _concludi();
    }
  }

  bool _uscendo = false;
  bool _votoProposto = false;
  bool get _daVotare =>
      !_votoProposto && !_uscendo && !_p.finita && _p.tentativi.isNotEmpty &&
      widget.fineRound == null && widget.limite == null && widget.duelloConcluso == null &&
      !widget.gioco.progressi.votiEnigmi.containsKey(widget.enigma.id);

  /// Il primo tentativo valido sblocca un solo invito per partita. Anche
  /// chi sceglie «Resta» può poi tornare indietro senza la stessa domanda.
  Future<bool> _votoUscita({String? esci}) {
    setState(() => _votoProposto = true);
    return chiediVotoUscita(context, widget.gioco, widget.enigma, esci: esci);
  }

  Future<void> _esci() async {
    if (_daVotare && !await _votoUscita()) return;
    await _chiudi();
  }

  /// Esce dalla schermata: prima ricostruisce, così il blocco dell'uscita (PopScope) sa che si può.
  Future<void> _chiudi([Object? risultato]) async {
    if (!mounted || _uscendo) return;
    _uscendo = true;
    _orologio?.cancel();
    setState(() {});
    await WidgetsBinding.instance.endOfFrame;
    if (mounted && ModalRoute.of(context)?.isCurrent == true) {
      Navigator.of(context).pop(risultato);
    }
  }

  Future<void> _salta() async {
    if (_p.finita) return;
    final ok = _daVotare
        ? await _votoUscita(esci: tr('Salta'))
        : await _conferma(tr('Saltare l\'enigma?'), tr('Passi al prossimo senza scoprire la parola.'), tr('Salta'));
    if (ok && mounted && !_p.finita && !_uscendo) {
      _p.arrenditi();
      await _concludi(mostraFine: false);
    }
  }

  void _vota(int i, bool buono) {
    if (_voti[i] == buono) return;
    setState(() => _voti[i] = buono);
    widget.gioco.feedback.aggiungi({
      'tipo': 'indizio_voto',
      'enigma': widget.enigma.id,
      'indizio': i + 1,
      'testo': widget.enigma.indizi[i],
      'parola': widget.enigma.parola,
      'lingua': Lingua.codice.value,
      'voto': buono ? 1 : -1,
    });
  }

  String get _titolo => widget.titolo ?? switch (widget.modo) {
        Modo.filo => tr('FILO TEMATICO'),
        Modo.daily => 'DAILY',
        Modo.aehtra => tr('NUOVO ENIGMA'),
        Modo.classic => tr('CLASSICA · {numero}', {'numero': _risolti + 1}),
      };

  /// Telefono: il gioco occupa tutto (la tastiera è nella barra in basso). PC largo: colonna del gioco con la
  /// tastiera sotto e, a destra, tutte le parole provate dalla più calda (comodo anche per chi guarda la diretta).
  Widget _impaginaPc(bool largo, Widget tastiera, Tentativo? migliore, Tentativo? ultimo, Widget gioco) {
    if (!largo) return Column(children: [Expanded(child: gioco)]);
    final ordinati = [..._p.tentativi]..sort((a, b) => b.percentuale.compareTo(a.percentuale));
    return Center(child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 1320),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Expanded(child: Column(children: [Expanded(child: gioco), tastiera])),
          const SizedBox(width: 26),
          SizedBox(width: 380, child: Padding(
            padding: const EdgeInsets.only(top: 6, bottom: 18),
            child: Pannello(
              padding: const EdgeInsets.fromLTRB(14, 12, 8, 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(tr('Tentativi ({tentativi})', {'tentativi': _p.tentativi.length}), style: serif(22, color: kOroTitolo)),
                const SizedBox(height: 8),
                Expanded(child: ListView(children: [
                  for (final t in ordinati)
                    _RigaTentativo(t: t, pista: t == migliore, ultimo: t == ultimo,
                        onSegnala: () => _segnalaTentativo(t.parola, t.percentuale)),
                ])),
              ]),
            ),
          )),
        ]),
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final anima = !MediaQuery.disableAnimationsOf(context) &&
        !MediaQuery.accessibleNavigationOf(context) && GraficaVfx.qualita.value != QualitaVfx.eco;
    if (_esitoStanza) {
      final accento = _p.risolta ? kOroChiaro : kCiano;
      return PopScope(
        canPop: _uscendo,
        child: Scaffold(
          backgroundColor: kInchiostro,
          body: Cosmo(
            scena: 'anfiteatro', sfondoAnimato: false, intensitaNebulosa: .1,
            child: SafeArea(child: Center(child: SingleChildScrollView(
              padding: const EdgeInsets.all(18),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 450),
                child: Pannello(
                  raggio: 24,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 22),
                  child: Semantics(liveRegion: true, child: Column(mainAxisSize: MainAxisSize.min, children: [
                    ExcludeSemantics(child: TweenAnimationBuilder<double>(
                      duration: anima ? const Duration(milliseconds: 320) : Duration.zero,
                      tween: Tween(begin: anima ? .78 : 1.0, end: 1.0),
                      curve: Curves.easeOutBack,
                      builder: (_, scala, disco) => Transform.scale(scale: scala, child: disco),
                      child: SigilloStellare(_p.risolta ? Emblema.arena : Emblema.atlante, accento, 62),
                    )),
                    const SizedBox(height: 12),
                    Text(_p.risolta ? tr('Hai trovato la parola') : tr('La parola era'),
                        textAlign: TextAlign.center, style: serif(21, color: kTesto)),
                    const SizedBox(height: 8),
                    Semantics(header: true, child: Text(widget.enigma.parola.toUpperCase(),
                        textAlign: TextAlign.center, style: serif(34, color: accento))),
                    const SizedBox(height: 20),
                    if (widget.inviiStanza != null) widget.inviiStanza!,
                    // La barra scandisce il passaggio al turno successivo. Non
                    // deve interrompere l'annuncio della soluzione a ogni frame.
                    ExcludeSemantics(child: SizedBox(width: 144, child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: anima ? 0.0 : 1.0, end: 1.0),
                      duration: anima ? const Duration(milliseconds: 2100) : Duration.zero,
                      builder: (_, v, __) => LinearProgressIndicator(value: v, color: accento,
                          backgroundColor: Colors.white12, minHeight: 2),
                    ))),
                  ])),
                ),
              ),
            ))),
          ),
        ),
      );
    }
    final premio = _premioSblocco;
    if (premio != null) {
      final g = widget.gioco;
      return SbloccoClassica(
        parole: g.semiCostellazioniSolo,
        onCerca: () => _chiudi(true),
        onHome: () => _chiudi(false),
        onRiepilogo: () async {
          final cerca = await mostraFineGioco(context, _p, g, premio, continua: tr('Cerca un avversario'),
              percorsoSolo: true, senzaPremi: widget.pistaAllenamento != null);
          if (mounted) await _chiudi(cerca);
        },
      );
    }
    final ultimo = _p.tentativi.isEmpty ? null : _p.tentativi.last;
    final pr = widget.gioco.progressi;
    final migliore = _p.tentativi.isEmpty ? null : _p.tentativi.reduce(
      (record, t) => t.percentuale > record.percentuale ? t : record,
    );
    final tentativiInVista = [
      if (ultimo != null) ultimo,
      if (migliore != null && migliore != ultimo) migliore,
      ..._p.tentativi.reversed.where((t) => t != migliore && t != ultimo),
    ];
    final schermo = MediaQuery.sizeOf(context);
    final compatta = schermo.height < 700;
    final duello = widget.duelloConcluso != null;
    // con gli avversari in cima (duello, battaglia, 2 contro 2) l'indizio sta fermo sopra i comandi:
    // deve restare sempre in vista, quindi la sfera lascia altro spazio. Da soli, dopo la prima parola,
    // record e parole usate occupano due righe in più: senza questo margine l'indizio finiva tagliato
    final indizioFermo = duello || widget.sopra != null;
    final misure = SchermataPartita.misurePartita(
      schermo.height - MediaQuery.paddingOf(context).vertical - (indizioFermo ? 150 : ultimo != null ? 100 : 40), ultimo != null);
    final diametroMassimo = math.min(compatta || schermo.width < 365 ? 82.0 : math.min(200.0, schermo.width * .47), misure.$1);
    final indizi = [
      for (var i = 0; i < _p.indiziVisibili; i++)
        _Indizio(numero: i + 1, testo: widget.enigma.indizi[i], recente: i == _p.indiziVisibili - 1 && _p.extraSvelati == 0,
          voto: _voti[i], onVoto: (b) => _vota(i, b)),
      for (var i = 0; i < _p.extraSvelati; i++)
        _Indizio(numero: _p.indiziTotali + i + 1, testo: _p.indiziExtra[i], recente: i == _p.extraSvelati - 1, extra: true),
    ];
    final tastiera = RepaintBoundary(child: Tastiera(
                        aFondo: true,
                        margineBasso: MediaQuery.paddingOf(context).bottom,
                        ampia: !compatta,
                        altezzaTasto: misure.$3,
                        attiva: !_p.finita,
                        onLettera: _lettera,
                        onCancella: _cancella,
                        onInvio: _prova,
                        onDettata: (parola) {
                          if (!mounted || _p.finita) return false;
                          if (!_valutando) {
                            _input.value = (testo: parola, avviso: null, correzione: null, sconosciuta: null);
                            _prova();
                          }
                          return true;
                        },
                      ));
    final largo = LayoutPc.di(context);
    return PopScope(
      canPop: !_daVotare,
      onPopInvokedWithResult: (fatto, _) {
        if (!fatto) _esci();
      },
      child: Scaffold(
        backgroundColor: kInchiostro,
        // nella barra in basso del Scaffold: così gli avvisi (SnackBar) compaiono sopra la tastiera, non sopra «Invia»
        // PC largo: la tastiera sta sotto la colonna del gioco, a destra le parole provate
        bottomNavigationBar: largo ? null : tastiera,
        body: ScieDito(
          scia: anima ? sceltaCosmetica(pr, 'scie') : null,
          child: Stack(key: _campoPartita, fit: StackFit.expand, children: [
            Cosmo(scena: widget.modo == Modo.daily ? 'daily' : 'osservatorio', lettura: true, intensitaNebulosa: .1, sfondoAnimato: false,
              child: SafeArea(
                bottom: false,
                // la tastiera sta attaccata al fondo come quella dell'iPhone (bottomNavigationBar); tutto il resto sopra
                child: _impaginaPc(largo, tastiera, migliore, ultimo, Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: LayoutBuilder(builder: (context, box) {
                    // La tastiera è già esclusa da box. Anche sui telefoni bassi
                    // teniamo i comandi fermi e facciamo scorrere solo il centro.
                    final testoGrande = MediaQuery.textScalerOf(context).scale(14) > 21;
                    final comandiCompatti = !indizioFermo && !testoGrande && box.maxWidth >= 300 &&
                        box.maxHeight >= 320 && box.maxHeight < 460;
                    final pocoSpazio = comandiCompatti && box.maxHeight < 390;
                    final diametroOrbe = pocoSpazio ? math.min(56.0, diametroMassimo) : diametroMassimo;
                    final campi = [
                      Row(children: [
                        if (box.maxWidth < 380)
                          IconButton(tooltip: tr('Indietro'), onPressed: _esci,
                            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
                            icon: const Icon(Icons.arrow_back, color: kOroChiaro))
                        else
                          Flexible(child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 44, minWidth: 44), child: _Indietro(onTap: _esci))),
                        const SizedBox(width: 8),
                        // titolo corto («CLASSICA · 13»): su una riga, si stringe col testo grande invece di mandare a capo il numero;
                        // titolo lungo («DAILY · 🎄 SETTIMANA DI NATALE»): più piccolo su due righe, prima finiva tagliato coi puntini
                        Expanded(child: _titolo.length <= 22
                            ? FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
                                child: Text(_titolo, style: serif(17, color: kOro), maxLines: 1))
                            : Text(_titolo, style: serif(13.5, color: kOro, spacing: .02), maxLines: 2, overflow: TextOverflow.ellipsis)),
                        const SizedBox(width: 8),
                        if (_rapportiR8.isNotEmpty)
                          IconButton(key: const Key('r8-solo'), tooltip: 'Tempi R9 Solo',
                            icon: const Icon(Icons.speed, color: kOroChiaro),
                            onPressed: () => R8Locale.mostraSolo(context, _rapportiR8.map((r) => r()).toList())),
                        if (_restano case final restano?)
                          RepaintBoundary(child: ValueListenableBuilder<int>(
                            valueListenable: restano,
                            builder: (_, secondi, __) {
                              if (secondi == 0 && widget.secondiStanza != null) {
                                return Text(tr('In attesa…'), style: const TextStyle(color: kOroChiaro));
                              }
                              final tinta = secondi <= 10 ? const Color(0xFFFF7A7A) : kOroChiaro;
                              return Row(mainAxisSize: MainAxisSize.min, children: [
                                Icon(Icons.timer_outlined, size: 17, color: tinta),
                                const SizedBox(width: 4),
                                Text('${secondi ~/ 60}:${(secondi % 60).toString().padLeft(2, '0')}',
                                  style: TextStyle(color: tinta, fontWeight: FontWeight.w800,
                                    fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                              ]);
                            },
                          ))
                        else
                          Monete(pr.monete, dimensione: 15),
                      ]),
                      if (widget.sopra != null) widget.sopra!,
                      if (widget.inviiStanza != null) widget.inviiStanza!,
                      const SizedBox(height: 6),
                      Stack(children: [
                        if (migliore != null && ultimo != null)
                          Positioned.fill(child: AuroraTentativo(
                            record: migliore.percentuale, ultimo: ultimo.percentuale,
                            diametro: diametroOrbe, impulso: _ultimoInScena, risolta: _p.risolta,
                          )),
                        RiquadroAffinita(
                          diametro: diametroOrbe,
                          tentativi: _p.tentativi,
                          impulso: _ultimoInScena,
                          salto: _saltoRecord,
                          ancoraRecord: _stellaRecord,
                          risolta: _p.risolta,
                          orbe: Stack(alignment:Alignment.center,children:[
                            OrbAffinita(percentuale: migliore?.percentuale ?? 0, parola: migliore?.parola,
                              ultimoTentativo: ultimo?.ordine, affinitaTentativo: ultimo?.percentuale,
                              dimensione: diametroOrbe, evento: _eventoVfx, sequenza: _sequenzaVfx,
                              nucleoAnimato: false),
                            if (_saltoRecord case final delta?)
                              Positioned(bottom: 1, child: _Variazione(key: ValueKey(_recordInScena), delta: delta)),
                          ]),
                        ),
                      ]),
                      if (migliore != null) _CaldoFreddo(motivo: _motivoRecord, migliore: migliore, apri: () => _mostraTentativi(evidenzia: migliore)),
                      if (widget.pistaAllenamento case final pista?)
                        Text(tr('☆ Da superare · {testo} · {percentuale}', {'testo': pista.parola.isEmpty ? tr('Prima prova') : pista.parola, 'percentuale': formattaPct(pista.percentuale)}),
                          style: const TextStyle(color:kSmorto), maxLines:1, overflow:TextOverflow.ellipsis),
                      const SizedBox(height: 4),
                      if (!indizioFermo && indizi.isNotEmpty) _FasciaIndizi(indizi: indizi, compatta: pocoSpazio,
                          restanti: _p.finita ? 0 : _p.indiziTotali - _p.indiziVisibili),
                      if (!indizioFermo) _Gemme(totali: _p.indiziTotali, accese: _p.indiziVisibili),
                      if ((duello || comandiCompatti) && widget.classica && !_p.finita && !_spento && _commento != null)
                        _Nastro(commento: _commento!, chiave: _chiaveCommento, spento: false,
                            compatto: compatta, umore: _umore),
                      if (!widget.classica && !_spento)
                        _Nastro(
                          commento: _commento ?? _benvenuto, chiave: _chiaveCommento,
                          spento: _spento, compatto: compatta,
                          umore: _commento != null && !_spento ? _umore : _p.risolta ? StatoVivo.felice : ultimo == null ? StatoVivo.riposo : StatoVivo.pensa,
                        ),
                      if (_sussurri.isNotEmpty || _ponti.isNotEmpty)
                        ExpansionTile(
                          title: Text(tr('Suggerimenti raccolti'), style: TextStyle(color: kCiano, fontSize: 13)),
                          children: [
                            for (final t in _sussurri.reversed) _Sussurro(testo: t),
                            for (final (tentato, frase) in _ponti.reversed)
                              _Ponte(tentativo: tentato, frase: frase, onVoto: (b) => _votaPonte(tentato, frase, b)),
                          ],
                        ),
                      if (aethraDisponibile && !_p.finita && _p.tentativi.length >= 3)
                        TextButton.icon(
                          onPressed: _chiedendo ? null : _sussurro,
                          icon: const Icon(Icons.auto_awesome, color: kCiano, size: 18),
                          label: Text(_chiedendo
                              ? tr('Mira ci pensa…')
                              : _armato == 'surrexi'
                                  ? tr('Tocca ancora per chiedere · 30 🪙')
                                  : tr('Chiedi un indizio a Mira · 30 🪙')),
                        ),
                    ];
                    final comandi = [
                      if (widget.classica && !duello && !comandiCompatti)
                        SizedBox(
                          height: math.max(compatta ? 57.0 : 70.0, MediaQuery.textScalerOf(context).scale(16) * 3.6 + 8),
                          child: !_p.finita && !_spento && _commento != null
                            ? _Nastro(commento: _commento!, chiave: _chiaveCommento, spento: false,
                                compatto: compatta, umore: _umore)
                            : null,
                        ),
                      // i rombi stanno sopra l'indizio fermo, mai dietro
                      if (indizioFermo) _Gemme(totali: _p.indiziTotali, accese: _p.indiziVisibili),
                      if (indizioFermo && indizi.isNotEmpty) _FasciaIndizi(indizi: indizi, restanti: _p.finita ? 0 : _p.indiziTotali - _p.indiziVisibili),
                      Padding(padding: const EdgeInsets.only(bottom: 6), child: Row(children: [
                      Expanded(
                          flex: widget.classica ? 2 : 1,
                          child: _p.altriIndizi || !_p.altriExtra
                              ? _Azione(
                                  icona: Icons.lightbulb_outline,
                                  testo: _armato == 'indizio' ? tr('Tocca ancora') : tr('Indizio'),
                                  dettaglio: _armato == 'indizio'
                                      ? [_costoIndizio, if (_cambioStelle != null) _cambioStelle!].join('\n')
                                      : _cambioStelle ?? (_p.altriIndizi && !_p.finita && widget.classica ? _anteprimaIndizio : null),
                                  evidenziato: _p.altriIndizi,
                                  onTap: _p.altriIndizi && !_p.finita ? _indizio : null)
                              : _Azione(
                                  icona: Icons.add_circle_outline,
                                  testo: pr.gettoni > 0 ? tr('Extra · 🎟{gettoni}', {'gettoni': pr.gettoni}) : tr('Extra'),
                                  evidenziato: true,
                                  onTap: !_p.finita ? _extra : null)),
                      const SizedBox(width: 6),
                      Expanded(child: _Azione(icona: duello ? Icons.logout_rounded : Icons.visibility_outlined, testo: duello ? tr('Abbandona') : tr('Rivela'), onTap: _p.finita ? null : _rivela)),
                      // I dieci enigmi iniziali sono in ordine obbligato.
                      if (widget.modo != Modo.daily && !duello && !widget.percorsoSolo && widget.pistaAllenamento == null) ...[
                        const SizedBox(width: 6),
                        Expanded(child: _Azione(icona: Icons.skip_next_outlined, testo: tr('Salta'), onTap: _p.finita ? null : _salta)),
                      ],
                    ])),
                      if (ultimo != null)
                        Row(children: [
                          Expanded(child: SizedBox(height: 40, child: ListView.separated(
                            controller: _cronologia,
                            scrollDirection: Axis.horizontal,
                            itemCount: _p.tentativi.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 6),
                            itemBuilder: (_, index) {
                              final t = tentativiInVista[index];
                              return Center(child: Tooltip(
                                message: t == migliore ? tr('Migliore parola') : t == ultimo ? tr('Ultima parola') : tr('Tentativo {ordine}', {'ordine': t.ordine}),
                                child: Material(
                                  key: t == migliore ? _parolaRecord : null,
                                  color: t == migliore ? const Color(0xFF3B3046) : const Color(0xFF1B1932),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                                    side: BorderSide(color: t == migliore ? kOro : t == ultimo ? temperaturaAffinita(t.percentuale).$2 : coloreAffinita(t.percentuale),
                                      width: t == ultimo ? 1 : .6)),
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: () => _mostraTentativi(evidenzia: t),
                                    child: Padding(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                                        if (t == migliore) ...[
                                          const Icon(Icons.star_rounded, color: kOro, size: 15),
                                          const SizedBox(width: 4),
                                        ],
                                        if (t == ultimo)
                                          _UltimoTentativo(ultimo: t,
                                            precedente: _p.tentativi.length >= 2 ? _p.tentativi[_p.tentativi.length - 2].percentuale : null)
                                        else
                                          Text('${t.parola} · ${formattaPct(t.percentuale)}',
                                            style: const TextStyle(color: kTesto, fontSize: 13)),
                                      ])),
                                  ),
                                ),
                              ));
                            },
                          ))),
                          IconButton(onPressed: _mostraTentativi, tooltip: tr('Tutte le parole usate'),
                            icon: const Icon(Icons.history, color: kOroChiaro)),
                        ]),
                      RepaintBoundary(child: ListenableBuilder(
                        listenable: Listenable.merge([_input, _suggerimenti, _attesaRisposta]),
                        builder: (context, _) {
                          final (:testo, :avviso, :correzione, :sconosciuta) = _input.value;
                          final suggerimenti = testo.isEmpty ? _suggerimenti.value : const <String>[];
                          final mostraCorrezione = testo.isEmpty && correzione != null;
                          final messaggio = avviso ?? (mostraCorrezione
                              ? tr('Corretta: {correzione}', {'correzione': correzione}) : null);
                          final scrivendo = testo.isNotEmpty && messaggio == null;
                          final gia = scrivendo ? _giaViste[testo.trim().toLowerCase()] : null;
                          return Row(children: [
                            Expanded(child: Semantics(
                              container: true,
                              label: tr('Parola scritta'),
                              value: messaggio ?? (testo.isEmpty ? tr('vuota') : testo),
                              excludeSemantics: suggerimenti.isEmpty,
                              child: Container(
                              constraints: const BoxConstraints(minHeight: 44),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              alignment: Alignment.centerLeft,
                              decoration: BoxDecoration(
                                color: const Color(0xFF16142D),
                                gradient: scrivendo ? const LinearGradient(
                                  colors: [Color(0xFF223550), Color(0xFF131C34)]) : null,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: avviso != null ? kArancio : scrivendo ? kCiano : kBordoOro),
                              ),
                              child: suggerimenti.isNotEmpty
                                  ? _ForseIntendevi(scritta: sconosciuta ?? '', parole: suggerimenti, onScegli: _usaSuggerimento)
                                  : scrivendo
                                      // Mantiene in vista l'ultima lettera senza cambiare
                                      // l'altezza del campo o ridurre i caratteri ingranditi.
                                      ? SingleChildScrollView(
                                          reverse: true,
                                          scrollDirection: Axis.horizontal,
                                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                                            Text(testo, style: const TextStyle(
                                              fontSize: 18, fontWeight: FontWeight.w600, color: kTesto)),
                                            const SizedBox(width: 3),
                                            const SizedBox(width: 2, height: 19, child: ColoredBox(color: kCiano)),
                                          ]),
                                        )
                                      : Text(
                                          messaggio ?? tr('Inserisci una parola…'),
                                          style: TextStyle(
                                            fontSize: messaggio == null ? 16 : 14,
                                            color: avviso != null ? kArancio : mostraCorrezione ? kCiano : kSmorto,
                                          ),
                                        ),
                            ))),
                            if (gia != null)
                              Tooltip(message: tr('Tentativo {ordine}', {'ordine': gia.ordine}),
                                child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6),
                                  child: Text('↺ ${formattaPct(gia.percentuale)}',
                                    style: const TextStyle(fontSize: 13, color: kOroChiaro)))),
                            if (mostraCorrezione && _originale != null && !_p.finita)
                              IconButton(
                                tooltip: tr('Ripristina «{parola}»', {'parola': _originale!}),
                                onPressed: () {
                                  if (_valutando || _input.value.testo.isNotEmpty || _originale == null) return;
                                  _input.value = (testo: _originale!, avviso: null, correzione: null, sconosciuta: null);
                                  _originale = null;
                                },
                                icon: const Icon(Icons.undo_rounded, color: kCiano),
                              ),
                            if (_attesaRisposta.value && !_p.finita)
                              Semantics(liveRegion: true, label: tr('Controllo…'), child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                child: anima
                                  ? const SizedBox.square(dimension: 18, child: AttesaCeleste(lato: 18, colore: kCiano))
                                  : const Icon(Icons.hourglass_top_rounded, color: kCiano, size: 18),
                              )),
                            if (sconosciuta != null)
                              IconButton(
                                tooltip: tr('Segnala parola sconosciuta'),
                                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                                onPressed: () => _segnalaTentativo(sconosciuta, null),
                                icon: const Icon(Icons.flag_outlined),
                              ),
                          ]);
                        },
                      )),
                    ];
                    // Con gli avversari in cima l'indizio è tra i comandi. Se lo spazio non basta
                    // o il testo è molto ingrandito, resta la pagina scorrevole. Vale anche per un
                    // indizio lungo: meglio scorrere che tagliarlo.
                    final lungo = indizioFermo && indizi.isNotEmpty ? math.max(0, indizi.last.testo.length - 120) : 0;
                    if (testoGrande || (box.maxHeight < 460 && !comandiCompatti) || (lungo > 0 && box.maxHeight < 460 + lungo * .6)) {
                      return RawScrollbar(
                        controller: _scorrimentoCompatto,
                        thumbVisibility: true, interactive: false,
                        thumbColor: kOroChiaro.withValues(alpha: .8),
                        thickness: 3, radius: const Radius.circular(3),
                        child: SingleChildScrollView(
                          controller: _scorrimentoCompatto,
                          child: Column(children: [...campi, ...comandi]),
                        ),
                      );
                    }
                    // Celestial: intestazione in alto, sfera e indizio al centro dello spazio libero
                    return Column(children: [
                      campi.first,
                      Expanded(child: LayoutBuilder(builder: (context, libero) => SingleChildScrollView(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minHeight: math.max(0, libero.maxHeight - 6)),
                          child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: campi.skip(1).toList()),
                        ),
                      ))),
                      ...comandi,
                    ]);
                  }),
                )),
              ),
            ),
            if (_saltoRecord != null && !_p.finita)
              Positioned.fill(child: SciaRecord(
                key: ValueKey(_recordInScena), campo: _campoPartita,
                parola: _parolaRecord, stella: _stellaRecord, salto: _saltoRecord!,
              )),
            if (_p.tentativi.isEmpty && anima)
              IngressoCosmetico(ingresso: sceltaCosmetica(pr, 'ingressi')),
          ]),
        ),
      ),
    );
  }
}

class _Indietro extends StatelessWidget {
  final VoidCallback onTap;
  const _Indietro({required this.onTap});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              color: const Color(0x88100F25),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.arrow_back, color: kOroChiaro, size: 18),
              SizedBox(width: 6),
              Flexible(child: Text(tr('Indietro'), style: const TextStyle(color: kOroChiaro, fontSize: 14, fontWeight: FontWeight.w600))),
            ]),
          ),
        ),
      );
}

/// Le gemme a rombo degli indizi (hintgems del web).
class _Gemme extends StatelessWidget {
  final int totali, accese;
  const _Gemme({required this.totali, required this.accese});
  @override
  Widget build(BuildContext context) => Semantics(
      label: trN(accese, '{n} indizio scoperto su {totali}', '{n} indizi scoperti su {totali}', {'totali': totali}),
      excludeSemantics: true,
      child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < totali; i++)
          Padding(
            // il rombo ruotato sporge di qualche punto sopra e sotto
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
            child: Transform.rotate(
              angle: math.pi / 4,
              child: Container(
                width: 11,
                height: 11,
                decoration: BoxDecoration(
                  color: i < accese ? null : const Color(0xFF201C38),
                  gradient: i < accese ? const LinearGradient(colors: [Color(0xFFB9A0FF), Color(0xFF5334A4)]) : null,
                  border: Border.all(color: i < accese ? const Color(0xFFE0CEFF) : const Color(0xFF8D7BA8)),
                  boxShadow: i < accese ? const [BoxShadow(color: Color(0xFFA581FF), blurRadius: 9)] : null,
                ),
              ),
            ),
          ),
      ]));
}

/// Frase di Mira che parte da un tentativo sbagliato (idea 2).
class _Ponte extends StatelessWidget {
  final String tentativo, frase;
  final void Function(bool) onVoto;
  const _Ponte({required this.tentativo, required this.frase, required this.onVoto});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0x2271E1F4),
          border: Border.all(color: kCiano.withValues(alpha: .6)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text('${tr('Suggerimenti raccolti')} · «${tentativo.toUpperCase()}»', style: const TextStyle(color: kCiano, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Row(children: [
            Expanded(child: Text(frase, textAlign: TextAlign.right, style: const TextStyle(color: kTesto, fontSize: 15.5, height: 1.3, fontStyle: FontStyle.italic))),
            _Pollice(icona: Icons.thumb_up_alt_outlined, scelto: false, onTap: () => onVoto(true)),
            const SizedBox(width: 4),
            _Pollice(icona: Icons.thumb_down_alt_outlined, scelto: false, onTap: () => onVoto(false)),
          ]),
        ]),
      );
}

class _Sussurro extends StatelessWidget {
  final String testo;
  const _Sussurro({required this.testo});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0x22B04DFF),
          border: Border.all(color: const Color(0x99C9A0FF)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(tr('MIRA TI SUSSURRA'), style: TextStyle(color: Color(0xFFC9A0FF), fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w700)),
          const SizedBox(height: 3),
          Text(testo, textAlign: TextAlign.right, style: const TextStyle(color: kTesto, fontSize: 15.5, height: 1.3, fontStyle: FontStyle.italic)),
        ]),
      );
}

class _FasciaIndizi extends StatelessWidget {
  final List<_Indizio> indizi;
  /// Indizi ancora da scoprire (si mostrano come righe chiuse nel libro).
  final int restanti;
  final bool compatta;
  const _FasciaIndizi({required this.indizi, this.restanti = 0, this.compatta = false});

  void apriLibro(BuildContext context) => showModalBottomSheet<void>(
        context: context, showDragHandle: true, isScrollControlled: true,
        backgroundColor: const Color(0xFF16142E),
        builder: (context) => SafeArea(child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .75),
          child: ListView(shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            children: [
              Row(children: [
                ExcludeSemantics(child: SigilloStellare(Emblema.atlante, kOroChiaro, 34)),
                const SizedBox(width: 10),
                Expanded(child: Semantics(header: true, child: Text(tr('Indizi già letti'), style: serif(22)))),
              ]),
              const SizedBox(height: 6),
              ...indizi.reversed,
              if (restanti > 0)
                Padding(padding: const EdgeInsets.only(top: 8),
                  child: Text(trN(restanti, 'Resta {n} indizio da scoprire', 'Restano {n} indizi da scoprire'),
                    style: const TextStyle(color: kSmorto, fontSize: 14))),
            ])),
        ),
      );

  static Widget _transizione(Widget child, Animation<double> animazione) => AnimatedBuilder(
      animation: animazione, child: child,
      builder: (_, faccia) {
        final uscente = animazione.status == AnimationStatus.reverse;
        final angolo = (1 - animazione.value) * (uscente ? -1 : 1) * math.pi / 2;
        return IgnorePointer(ignoring: uscente, child: ExcludeSemantics(excluding: uscente,
          child: Transform(alignment: uscente ? Alignment.topCenter : Alignment.bottomCenter,
            transform: Matrix4.identity()..setEntry(3, 2, .002)..rotateX(angolo),
            child: FractionalTranslation(
              translation: Offset(0, (uscente ? -1 : 1) * (1 - animazione.value) * .55),
              child: faccia))));
      });

  @override
  Widget build(BuildContext context) {
    final ultimo = indizi.last;
    final statico = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context) || GraficaVfx.qualita.value == QualitaVfx.eco;
    // Celestial (20/12/2026): l'ultimo indizio in un pannello notte, centrato e in serif,
    // con «INDIZIO n DI totale» sopra; il libro degli indizi letti resta nell'angolo.
    final totale = indizi.where((i) => !i.extra).length + restanti;
    final scheda = Semantics(
      label: ultimo.extra ? tr('Indizio extra {numero}', {'numero': ultimo.numero}) : tr('Indizio {numero}', {'numero': ultimo.numero}),
      hint: ultimo.onVoto == null ? null : tr('Tocca per leggere e valutare'),
      child: Material(
        color: const Color(0xED141832),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: ultimo.extra ? kBordoOro : const Color(0x59E1C287))),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: ultimo.onVoto == null ? null : () => ultimo._valuta(context),
          child: Padding(padding: compatta ? const EdgeInsets.fromLTRB(44, 6, 44, 8) : const EdgeInsets.fromLTRB(44, 12, 44, 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
            ExcludeSemantics(child: DidascaliaCeleste(ultimo.extra
                ? tr('Indizio extra')
                : tr('Indizio {numero} di {totale}', {'numero': ultimo.numero, 'totale': totale}), dimensione: 10.5)),
            SizedBox(height: compatta ? 4 : 8),
            Text(ultimo.testo, textAlign: TextAlign.center,
              // gli indizi possono essere lunghi (nessun limite di parole): si stringe il carattere, mai il testo
              style: serif(ultimo.testo.length <= 120 ? 21 : ultimo.testo.length <= 200 ? 18 : 16.5, color: const Color(0xFFFFF3DB), spacing: 0, weight: FontWeight.w600).copyWith(height: 1.2)),
            if (ultimo.voto != null) Padding(padding: const EdgeInsets.only(top: 4), child: Icon(
              ultimo.voto! ? Icons.thumb_up_alt_rounded : Icons.thumb_down_alt_rounded, size: 16, color: kCiano)),
          ])),
        ),
      ),
    );
    return Stack(children: [
      ClipRect(child: AnimatedSwitcher(
        duration: statico ? Duration.zero : const Duration(milliseconds: 250),
        transitionBuilder: _transizione,
        child: KeyedSubtree(key: ValueKey(ultimo.numero), child: scheda),
      )),
      // Il libro si apre sempre (dicembre 2026: con un solo indizio era spento e sembrava rotto):
      // tutti gli indizi letti, dal più recente, e quanti ne restano.
      Positioned(top: 0, right: 0, child: IconButton(tooltip: tr('Indizi già letti'), iconSize: 26,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        icon: SigilloStellare(Emblema.atlante, kOroChiaro, 24),
        onPressed: () => apriLibro(context))),
    ]);
  }
}

class _Pollice extends StatelessWidget {
  final IconData icona;
  final bool scelto;
  final VoidCallback onTap;
  const _Pollice({required this.icona, required this.scelto, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true, selected: scelto, excludeSemantics: true, onTap: onTap,
        label: icona == Icons.thumb_up_alt_outlined ? tr('Mi piace') : tr('Non mi piace'),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: scelto ? kOro : const Color(0xFF3F3578)),
              color: scelto ? const Color(0x33E9C88D) : const Color(0xFF141832),
            ),
            child: Icon(icona, size: 17, color: scelto ? kOro : const Color(0xFFF6C76C)),
          ),
        ),
      );
}

class _RigaTentativo extends StatelessWidget {
  final Tentativo t;
  final bool ultimo, pista;
  final VoidCallback onSegnala;
  const _RigaTentativo({required this.t, required this.ultimo, this.pista = false, required this.onSegnala});
  @override
  Widget build(BuildContext context) {
    final col = coloreAffinita(t.percentuale);
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2.5),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: pista ? const Color(0x885B4930) : ultimo ? const Color(0x553B2E7A) : const Color(0x33161230),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: ultimo ? col.withValues(alpha: .8) : const Color(0x403F3578)),
      ),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Wrap(alignment: WrapAlignment.spaceBetween, crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8, runSpacing: 4, children: [
            Row(mainAxisSize: MainAxisSize.min, children: [
              if (pista) const Padding(padding: EdgeInsets.only(right: 4),
                  child: Icon(Icons.star_rounded, color: kOro, size: 18)),
              Flexible(child: Text(t.parola, style: const TextStyle(fontSize: 17, color: kTesto))),
            ]),
            Text(formattaPct(t.percentuale), style: TextStyle(color: col, fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
          ]),
          const SizedBox(height: 6),
          ExcludeSemantics(child: LinearProgressIndicator(
              value: (t.percentuale / 100).clamp(0, 1), color: col,
              backgroundColor: Colors.white12, minHeight: 3)),
        ])),
        IconButton(tooltip: tr('Segnala valutazione'), onPressed: onSegnala, icon: const Icon(Icons.flag_outlined, size: 19)),
      ]),
    );
  }
}

/// Sotto la percentuale: quanto si scotta (freddo → bollente) e il miglior tentativo finora.
class _CaldoFreddo extends StatelessWidget {
  final Tentativo migliore;
  final VoidCallback apri;
  final String? motivo;
  const _CaldoFreddo({this.motivo, required this.migliore, required this.apri});
  @override
  Widget build(BuildContext context) {
    final (t, c) = temperaturaAffinita(migliore.percentuale);
    final messaggio = motivo == null
        ? tr('Record · {parola} · {percentuale} · {t}', {'parola': migliore.parola, 'percentuale': formattaPct(migliore.percentuale), 't': t})
        : '${migliore.parola} · $motivo';
    return SizedBox(height: math.max(30, MediaQuery.textScalerOf(context).scale(13) * 1.5),
      child: Semantics(liveRegion: motivo != null, child: TextButton(
        style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap),
        onPressed: apri, child: Text(messaggio, maxLines: 1, overflow: TextOverflow.ellipsis,
          style: TextStyle(color: motivo != null ? kOroChiaro : c, fontWeight: FontWeight.w700, fontSize: 13,
            shadows: const [Shadow(color: Colors.black, blurRadius: 4), Shadow(color: kInchiostro, blurRadius: 8)])),
      )));

  }
}

/// Direzione dell'ultima parola rispetto alla precedente: più vicina, più lontana o uguale.
enum DirezioneTentativo { su, giu, uguale, primo }

DirezioneTentativo direzioneTentativo(double ultimo, double? precedente) =>
    precedente == null ? DirezioneTentativo.primo
        : ultimo > precedente ? DirezioneTentativo.su
        : ultimo < precedente ? DirezioneTentativo.giu
        : DirezioneTentativo.uguale;

/// Frase letta da VoiceOver dopo ogni parola: parola, percentuale, se si è avvicinati e quanto fa caldo.
String fraseTentativo(Tentativo t, double? precedente, {bool record = false}) {
  final (temperatura, _) = temperaturaAffinita(t.percentuale);
  final direzione = switch (direzioneTentativo(t.percentuale, precedente)) {
    DirezioneTentativo.su => tr('più vicina della precedente'),
    DirezioneTentativo.giu => tr('più lontana della precedente'),
    DirezioneTentativo.uguale => tr('uguale alla precedente'),
    DirezioneTentativo.primo => null,
  };
  return [
    '${t.parola}, ${formattaPct(t.percentuale)}',
    if (direzione != null) direzione,
    temperatura,
    if (record) tr('Nuovo record'),
  ].join(', ');
}

/// L'ultima parola nella fila delle parole: freccia su/giù rispetto alla parola prima (nel colore
/// della temperatura), il numero piccolo accanto, la parola e quanto fa caldo.
class _UltimoTentativo extends StatelessWidget {
  final Tentativo ultimo;
  final double? precedente;
  const _UltimoTentativo({required this.ultimo, required this.precedente});
  @override
  Widget build(BuildContext context) {
    final (temperatura, colore) = temperaturaAffinita(ultimo.percentuale);
    final icona = switch (direzioneTentativo(ultimo.percentuale, precedente)) {
      DirezioneTentativo.su => Icons.arrow_upward_rounded,
      DirezioneTentativo.giu => Icons.arrow_downward_rounded,
      DirezioneTentativo.uguale => Icons.drag_handle_rounded,
      DirezioneTentativo.primo => null,
    };
    return Semantics(
      label: '${tr('Ultima parola')}: ${fraseTentativo(ultimo, precedente)}',
      excludeSemantics: true,
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        if (icona != null) Icon(icona, size: 17, color: colore),
        Text(Lingua.decimale(ultimo.percentuale, 2), maxLines: 1,
          style: TextStyle(color: colore, fontWeight: FontWeight.w700, fontSize: Scala.minima,
            fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
        const SizedBox(width: 5),
        Text(ultimo.parola, maxLines: 1, style: const TextStyle(color: kTesto, fontSize: 13, fontWeight: FontWeight.w700)),
        Text(' · $temperatura', maxLines: 1, style: TextStyle(color: colore, fontSize: Scala.minima)),
      ]),
    );
  }
}

class _Variazione extends StatelessWidget {
  final double delta;
  const _Variazione({super.key,required this.delta});
  @override
  Widget build(BuildContext context) {
    final etichetta = DecoratedBox(
      decoration: BoxDecoration(color: kInchiostro, borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          tr('+{replaceAll} punti', {'replaceAll': Lingua.decimale(delta, 2)}),
          style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.bold, fontSize: 11),
        ),
      ),
    );
    if (MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context) ||
        GraficaVfx.qualita.value == QualitaVfx.eco) return etichetta;
    // L'etichetta prende luce all'arrivo della scia. Il timer del record
    // la toglie dopo tre secondi senza animare tutti i frame intermedi.
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: .84, end: 1.0),
      duration: const Duration(milliseconds: 350),
      curve: Curves.easeOutBack,
      builder: (_, v, child) => Transform.scale(scale: v, child: child),
      child: etichetta,
    );
  }
}

/// Comando della partita in una fila bassa sopra la tastiera (Indizio, Rivela, Salta…): icona e testo
/// sulla stessa riga e, se serve, una riga piccola sotto (quanto costa l'indizio).
class _Azione extends StatelessWidget {
  final IconData icona;
  final String testo;
  final String? dettaglio;
  final bool evidenziato;
  final VoidCallback? onTap;
  const _Azione({required this.icona, required this.testo, this.dettaglio, this.evidenziato = false, this.onTap});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .45 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Ink(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                  colors: evidenziato
                    ? const [Color(0xEC24486A), Color(0xF41B294A)]
                    : const [Color(0xE6272B4B), Color(0xF4171934)]),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: evidenziato ? kBordoOro : const Color(0x806D689A), width: .9),
              ),
              // Ink non ha «constraints»: l'altezza minima (46/52 meno i 4+4 di padding) sta sul contenuto
              child: ConstrainedBox(constraints: BoxConstraints(minHeight: dettaglio == null ? 38 : 44), child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                IconaAffinity(icona, colore: evidenziato ? kOroChiaro : kCiano, lato: 20),
                const SizedBox(width: 6),
                Flexible(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  // la parola del comando si stringe invece di diventare «Reve…» (320 punti, testo grande)
                  FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(testo, maxLines: 1,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: evidenziato ? kOroChiaro : const Color(0xFFE9E6FC)))),
                  if (dettaglio != null)
                    Text(dettaglio!, style: const TextStyle(fontSize: 11, height: 1.1, color: Color(0xFFD8DEEE),
                      fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                ])),
              ])),
            ),
          ),
        ),
      );
}

/// «Forse intendevi…?» dopo una parola che il gioco non conosce: le parole vicine si toccano
/// e valgono come scritte. Non c'è mai la soluzione (la sceglie il motore).
class _ForseIntendevi extends StatelessWidget {
  final String scritta;
  final List<String> parole;
  final void Function(String) onScegli;
  const _ForseIntendevi({required this.scritta, required this.parole, required this.onScegli});
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(children: [
          Text(tr('«{t}»? Forse:', {'t': scritta}), style: const TextStyle(color: kArancio, fontSize: 13)),
          for (final p in parole)
            Padding(
              padding: const EdgeInsets.only(left: 6),
              child: ActionChip(
                label: Text(p, style: const TextStyle(color: kTesto, fontSize: 14, fontWeight: FontWeight.w600)),
                onPressed: () => onScegli(p),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                backgroundColor: const Color(0xFF2B2550),
                side: const BorderSide(color: kCiano, width: .8),
                shape: const StadiumBorder(),
              ),
            ),
        ]),
      );
}
