import '../widget/scena_destinazione.dart';
import '../widget/filo_di_luce.dart';
import '../servizi/ritmo.dart';
import '../widget/movimento.dart';
import '../servizi/eta.dart' show AvvisoGenitori;
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:sign_in_with_apple/sign_in_with_apple.dart' show SignInWithAppleButton, SignInWithAppleButtonStyle;
import '../widget/marchio.dart';
import '../widget/google_web_stub.dart' if (dart.library.js_interop) '../widget/google_web.dart';
import 'dart:async' show Timer;
import 'package:flutter/material.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/grafica_nuova.dart';
import '../servizi/account.dart' show kGoogleWebClientId;
import '../servizi/dati.dart';
import '../tema.dart';
import 'home.dart';
import 'intro.dart';
import '../servizi/legale.dart';
import '../servizi/lingua.dart';
import '../widget/conferma_email.dart';

enum _Fase { scelta, crea, entra }

/// Dopo il caricamento: crea un account, entra con il tuo, oppure gioca come ospite.
class SchermataBenvenuto extends StatefulWidget {
  static const _scene = ['assets/grafica/benvenuto/benvenuto_1.jpg', 'assets/grafica/benvenuto/benvenuto_2.jpg', 'assets/grafica/benvenuto/benvenuto_3.jpg'];
  static String get primoSfondo => Aspetto.sfondo ??
      (AspettoRemoto.funzione('benvenuto_scene')
          ? _scene.where(GraficaNuova.c).firstOrNull : null) ?? kImgScena('accesso');

  final Gioco gioco;
  const SchermataBenvenuto({super.key, required this.gioco});
  @override
  State<SchermataBenvenuto> createState() => _SchermataBenvenutoState();
}

class _SchermataBenvenutoState extends State<SchermataBenvenuto> {
  Gioco get g => widget.gioco;
  var _fase = _Fase.scelta;
  final _nick = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _invito = TextEditingController();
  String? _errore, _statoNick, _erroreGoogle;
  final _focusInvito = FocusNode();
  bool _nickOk = false, _occupato = false, _vedi = false, _googleOccupato = false;

  /// Grafica nuova (benvenuto_1-3, 13/12/2026): nella scelta iniziale lo sfondo passa piano tra le tre
  /// scene di Allusive. Interruttore `funzioni.benvenuto_scene` (spento = lo sfondo di sempre).
  late final _sceneOk = AspettoRemoto.funzione('celestial') ? const [kImgSurrexiScena] : AspettoRemoto.funzione('benvenuto_scene') ? [for (final x in SchermataBenvenuto._scene) if (GraficaNuova.c(x)) x] : const <String>[];
  var _scena = 0;
  Timer? _giro;
  bool _inCaricamento = false;

  // Mantieni visibile lo sfondo già decodificato anche con una rete lenta.
  Future<void> _cambiaScena(Timer giro) async {
    if (_inCaricamento || !Ritmo.sveglio.value || _fase != _Fase.scelta ||
        Aspetto.sfondo != null || movimentoRidotto(context)) return;
    _inCaricamento = true;
    final prossima = (_scena + 1) % _sceneOk.length;
    var pronta = true;
    try {
      await precacheImage(AssetImage(_sceneOk[prossima]), context,
          onError: (_, __) => pronta = false);
      if (mounted && pronta && giro.isActive && Ritmo.sveglio.value &&
          _fase == _Fase.scelta && !movimentoRidotto(context)) {
        setState(() => _scena = prossima);
      }
    } finally {
      _inCaricamento = false;
    }
  }

  @override
  void initState() {
    super.initState();
    Ritmo.sveglio.addListener(_sincronizzaScene);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sincronizzaScene();
  }

  void _sincronizzaScene() {
    final attiva = _sceneOk.length > 1 && Ritmo.sveglio.value &&
        _fase == _Fase.scelta && !movimentoRidotto(context) &&
        TickerMode.valuesOf(context).enabled;
    if (!attiva) {
      _giro?.cancel();
      _giro = null;
    } else if (_giro == null) {
      _giro = Timer.periodic(const Duration(seconds: 7), _cambiaScena);
    }
  }

  @override
  void dispose() {
    _giro?.cancel();
    Ritmo.sveglio.removeListener(_sincronizzaScene);
    _nick.dispose();
    _email.dispose();
    _password.dispose();
    _focusInvito.dispose();
    _invito.dispose();
    super.dispose();
  }

  void _vai(_Fase f) => setState(() {
        if (f != _fase) _password.clear();
        _erroreGoogle = null;
        _fase = f;
        _sincronizzaScene();
        _vedi = false;
        _errore = null;
      });

  void _apriHome() => Navigator.of(context).pushAndRemoveUntil(PageRouteBuilder(
        pageBuilder: (_, __, ___) => dopoAccesso(g),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        transitionDuration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 300),
      ), (_) => false);

  Future<void> _ospite() async {
    if (_occupato || _googleOccupato) return;
    setState(() => _occupato = true);
    try {
      if (!g.account.registrato) {
        await g.prefs.remove('affinity-prima-sfida');
        g.progressi.nome = tr('Ospite');
        await g.progressi.salva();
      }
      if (mounted) _apriHome();
    } finally {
      if (mounted) setState(() => _occupato = false);
    }
  }

  Future<void> _google([String? tokenWeb]) async {
    if (_googleOccupato || _occupato) return;
    setState(() {
      _googleOccupato = true;
      _erroreGoogle = null;
    });
    final e = tokenWeb == null ? await g.account.accediConGoogle() : await g.account.accediConTokenGoogle(tokenWeb);
    if (!mounted) return;
    setState(() => _googleOccupato = false);
    if (e == null && g.account.registrato) {
      _apriHome();
    } else {
      setState(() => _erroreGoogle = e);
    }
  }

  /// Accedi con Apple: solo su iPhone (Apple lo chiede se c'è anche Accedi con Google).
  bool get _conApple => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  Future<void> _apple() async {
    if (_googleOccupato || _occupato) return;
    setState(() {
      _googleOccupato = true;
      _erroreGoogle = null;
    });
    final e = await g.account.accediConApple();
    if (!mounted) return;
    setState(() => _googleOccupato = false);
    if (e == null && g.account.registrato) {
      _apriHome();
    } else {
      setState(() => _erroreGoogle = e);
    }
  }

  Future<void> _verificaNick() async {
    final n = _nick.text.trim().toLowerCase();
    if (n.isEmpty || _fase != _Fase.crea || _occupato) return;
    setState(() {
      _nickOk = false;
      _statoNick = tr('Controllo…');
    });
    final e = await g.account.controllaNick(n);
    if (!mounted || _nick.text.trim().toLowerCase() != n) return;
    setState(() {
      _nickOk = e == null;
      _statoNick = e ?? tr('Libero!');
    });
  }

  Future<void> _invia() async {
    if (_occupato) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _occupato = true;
      _errore = null;
    });
    final String? e;
    if (_fase == _Fase.crea) {
      if (_password.text.length < 8) {
        e = tr('La password deve avere almeno 8 caratteri.');
      } else {
        e = await g.account.registra(email: _email.text, password: _password.text, nick: _nick.text, invito: _invito.text);
      }
    } else {
      e = await g.account.entra(chi: _email.text, password: _password.text);
    }
    if (!mounted) return;
    setState(() {
      _occupato = false;
      _errore = e;
    });
    if (e != null) return;
    // conferma dell'email subito dopo la registrazione (il codice è già partito): facoltativa, con premio
    final conferma = g.account.confermaDopoRegistrazione;
    if (_fase == _Fase.crea && conferma != null) {
      g.account.confermaDopoRegistrazione = null;
      await chiediConfermaEmail(context, g.account,
          inviato: conferma['inviato'] == true, premio: (conferma['premio'] as num?)?.toInt() ?? 0, errore: conferma['errore'] as String?);
      if (!mounted) return;
    }
    _apriHome();
  }

  /// Idea 97: codice di 6 cifre via email, poi password nuova.
  Future<void> _recupera() async {
    // I campi gestiscono i controller fino allo smontaggio del dialogo.
    var email = _email.text.contains('@') ? _email.text : '';
    var codice = '', nuova = '';
    var inviato = false, occupato = false;
    String? messaggio;
    final entrato = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, set) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF141832),
          title: Text(inviato ? tr('Controlla la posta') : tr('Password dimenticata'), style: const TextStyle(color: kTesto, fontSize: 18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
                initialValue: email,
                onChanged: (v) => email = v,
                enabled: !inviato && !occupato,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: kTesto),
                decoration: InputDecoration(labelText: tr('Email dell\'account'))),
            if (inviato) ...[
              TextFormField(
                  onChanged: (v) => codice = v,
                  enabled: !occupato,
                  autofillHints: const [AutofillHints.oneTimeCode],
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: kTesto),
                  decoration: InputDecoration(labelText: tr('Codice di 6 cifre'))),
              TextFormField(
                  onChanged: (v) => nuova = v,
                  enabled: !occupato,
                  autofillHints: const [AutofillHints.newPassword],
                  obscureText: true,
                  style: const TextStyle(color: kTesto),
                  decoration: InputDecoration(labelText: tr('Nuova password (almeno 8 caratteri)'))),
            ],
            if (messaggio != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(messaggio!, style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 13)),
              ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
            TextButton(
              onPressed: occupato
                  ? null
                  : () async {
                      set(() => occupato = true);
                      final String? e;
                      if (!inviato) {
                        e = await g.account.recupera(email);
                        if (!c.mounted || ModalRoute.of(c)?.isCurrent != true) return;
                        set(() {
                          occupato = false;
                          messaggio = e;
                          if (e == null) inviato = true;
                        });
                      } else {
                        e = await g.account.reimposta(email: email, codice: codice, password: nuova);
                        if (!c.mounted || ModalRoute.of(c)?.isCurrent != true) return;
                        set(() {
                          occupato = false;
                          messaggio = e;
                        });
                        if (e == null && c.mounted) Navigator.pop(c, true);
                      }
                    },
              child: Text(inviato ? tr('Cambia password') : tr('Mandami il codice')),
            ),
          ],
        ),
      ),
    );
    if (entrato == true && mounted) _apriHome();
  }

  InputDecoration _stile(String etichetta, IconData icona, {Widget? fine, String? aiuto, Color? coloreAiuto}) => InputDecoration(
        labelText: etichetta,
        labelStyle: const TextStyle(color: kSmorto),
        prefixIcon: Icon(icona, color: kOro, size: 20),
        suffixIcon: fine,
        helperText: aiuto,
        helperMaxLines: 5, // con il testo grande l'aiuto va a capo invece di tagliarsi
        helperStyle: TextStyle(color: coloreAiuto ?? kSmorto, fontSize: 12.5),
        filled: true,
        fillColor: const Color(0xCC110E26),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0x59E1C287))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kOro, width: 1.5)),
      );

  Widget _logo() {
    final compatto = MediaQuery.sizeOf(context).height < 720;
    return Semantics(
      image: true, label: tr('Allusive'), excludeSemantics: true,
      child: Column(children: [
        DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              colors: [Color(0xF40C0B23), Color(0xB5110E2F), Color(0x00110E2F)],
              stops: [0, .56, 1], radius: .68,
            ),
          ),
          child: Column(children: [
            MarchioAffinity(altezza: compatto ? 58 : 92),
            SizedBox(height: compatto ? 6 : 10),
            MarchioAffinity(altezza: compatto ? 28 : 38, scritta: true),
          ]),
        ),
      ]),
    );
  }

  /// Il primo tocco porta all'enigma. La seconda riga chiarisce come si entra
  /// anche con un lettore di schermo e resta nello stesso pulsante.
  Widget _gioca() {
    final titolo = tr('Gioca subito');
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Color(0xFFFFE6A6), Color(0xFFF4C376), Color(0xFFDAA065)],
        ),
        boxShadow: const [BoxShadow(color: Color(0x42D7A663), blurRadius: 16, offset: Offset(0, 4))],
      ),
      child: TextButton(
        onPressed: _occupato || _googleOccupato ? null : _ospite,
        style: TextButton.styleFrom(
          foregroundColor: const Color(0xFF23172A),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          minimumSize: const Size(0, 64),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        ),
        child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          if (_occupato)
            const SizedBox.square(dimension: 24, child: AttesaCeleste(colore: kInchiostro))
          else
            const Icon(Icons.play_arrow_rounded, size: 32, color: Color(0xFF23172A)),
          const SizedBox(width: 8),
          Flexible(child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(titolo, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
            Text(tr('Entra come ospite'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          ])),
        ]),
      ),
    );
  }

  Widget _scelta() {
    final accesso = Navigator.canPop(context);
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(header: true, child: Text(accesso ? tr('Benvenuto') : tr('Indovina la parola'),
            textAlign: TextAlign.center, style: serif(27, weight: FontWeight.w700))),
        const SizedBox(height: 6),
        Text(
          accesso
              ? tr('Con un account scegli il tuo nickname e i progressi restano salvati, anche se cambi telefono.')
              : tr("Leggi l'indizio e prova una parola: ti dico quanto sei vicino."),
          textAlign: TextAlign.center,
          style: const TextStyle(color: kTesto, fontSize: 15, height: 1.35),
        ),
        const SizedBox(height: 16),
        if (!accesso) ...[
          _gioca(),
          const SizedBox(height: 10),
          Text(kIsWeb ? tr('Da ospite i progressi si salvano in questo browser.') : tr('Da ospite i progressi restano solo su questo telefono.'),
              textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFDED8F2), fontSize: 13, height: 1.3)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 5), child: FiloDiLuce()),
        ],
        AvvisoGenitori(prefs: g.prefs),
        if (accesso) ...[
          PulsanteOro(tr('Crea account'), onTap: _googleOccupato ? null : () => _vai(_Fase.crea)),
          const SizedBox(height: 10),
          _PulsanteBordo(tr('Ho già un account'), onTap: _googleOccupato ? null : () => _vai(_Fase.entra)),
        ] else
          Wrap(alignment: WrapAlignment.spaceEvenly, children: [
            TextButton(
              onPressed: _occupato || _googleOccupato ? null : () => _vai(_Fase.entra),
              child: Text(tr('Ho già un account'), style: const TextStyle(color: kCiano, fontWeight: FontWeight.w700)),
            ),
            TextButton(
              onPressed: _occupato || _googleOccupato ? null : () => _vai(_Fase.crea),
              child: Text(tr('Crea account'), style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
            ),
          ]),
        if (_conApple) ...[
          const SizedBox(height: 10),
          // pulsante ufficiale di Apple (linee guida grafiche), largo come gli altri e messo prima di Google
          SizedBox(
            height: 50,
            child: SignInWithAppleButton(
              text: tr('Continua con Apple'),
              style: SignInWithAppleButtonStyle.white,
              borderRadius: const BorderRadius.all(Radius.circular(14)),
              onPressed: () {
                if (!_googleOccupato) _apple();
              },
            ),
          ),
        ],
        if (kGoogleWebClientId.isNotEmpty || _conApple) ...[
          if (kGoogleWebClientId.isNotEmpty) const SizedBox(height: 10),
          if (kGoogleWebClientId.isEmpty) const SizedBox.shrink()
          else if (kIsWeb) pulsanteGoogleWeb(_google) else _PulsanteBordo(tr('Continua con Google'), icona: Icons.g_mobiledata_rounded, onTap: _googleOccupato ? null : _google),
          if (_googleOccupato) const Padding(padding: EdgeInsets.only(top: 8), child: Center(child: AttesaCeleste(lato: 36))),
          if (_erroreGoogle != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Semantics(liveRegion: true, child: Text(_erroreGoogle!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFA6A6), fontSize: 14))),
            ),
        ],
        if (accesso) ...[
          const SizedBox(height: 14),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(tr('Torna al gioco'), style: const TextStyle(color: kOroChiaro, fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ],
      ]);
  }

  Widget _modulo() {
    final crea = _fase == _Fase.crea;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(tooltip: tr('Indietro'), onPressed: _occupato ? null : () => _vai(_Fase.scelta), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
        Expanded(child: Semantics(header: true, child: Text(crea ? tr('Crea il tuo account') : tr('Entra'), style: serif(22)))),
      ]),
      const SizedBox(height: 10),
      if (crea) ...[
        Focus(
          onFocusChange: (f) {
            if (!f) _verificaNick();
          },
          child: TextField(
            controller: _nick,
            textInputAction: TextInputAction.next,
            maxLength: 16,
            autocorrect: false,
            textCapitalization: TextCapitalization.none,
            style: const TextStyle(color: kTesto, fontSize: 16),
            onChanged: (_) => setState(() {
              _statoNick = null;
              _nickOk = false;
            }),
            decoration: _stile(tr('Nickname'), Icons.alternate_email,
                aiuto: _statoNick ?? tr('Il nome che vedranno gli altri giocatori'),
                coloreAiuto: _statoNick == null || _statoNick == tr('Controllo…') ? null : (_nickOk ? const Color(0xFF7BE0A0) : const Color(0xFFFF9B9B)),
                fine: _nickOk ? const Icon(Icons.check_circle, color: Color(0xFF7BE0A0)) : null),
          ),
        ),
        const SizedBox(height: 12),
      ],
      TextField(
        controller: _email,
        textInputAction: TextInputAction.next,
        keyboardType: crea ? TextInputType.emailAddress : TextInputType.text,
        autocorrect: false,
        style: const TextStyle(color: kTesto, fontSize: 16),
        decoration: _stile(crea ? tr('Email') : tr('Email o nickname'), Icons.mail_outline,
            aiuto: crea ? tr('Usa un\'email vera: senza, non potrai recuperare la password.') : null),
      ),
      const SizedBox(height: 12),
      TextField(
        controller: _password,
        textInputAction: crea ? TextInputAction.next : TextInputAction.done,
        obscureText: !_vedi,
        enableSuggestions: false,
        autocorrect: false,
        style: const TextStyle(color: kTesto, fontSize: 16),
        onEditingComplete: crea ? _focusInvito.requestFocus : null,
        onSubmitted: crea ? null : (_) => _invia(),
        decoration: _stile(tr('Password'), Icons.lock_outline,
            aiuto: crea ? tr('Almeno 8 caratteri') : null,
            fine: IconButton(
              tooltip: _vedi ? tr('Nascondi la password') : tr('Mostra la password'),
              onPressed: () => setState(() => _vedi = !_vedi),
              icon: Icon(_vedi ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: kSmorto),
            )),
      ),
      if (crea) ...[
        const SizedBox(height: 12),
        TextField(
          controller: _invito,
          focusNode: _focusInvito,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => FocusScope.of(context).unfocus(),
          autocorrect: false,
          textCapitalization: TextCapitalization.characters,
          style: const TextStyle(color: kTesto, fontSize: 16),
          decoration: _stile(tr('Codice amico'), Icons.card_giftcard,
              aiuto: tr('Facoltativo · AFF-… · dopo 5 partite ricevete 100 monete a testa')),
        ),
      ],
      if (!crea)
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _occupato ? null : _recupera,
            child: Text(tr('Password dimenticata?'), style: TextStyle(color: kSmorto, fontSize: 13.5)),
          ),
        ),
      if (_errore != null) ...[
        const SizedBox(height: 12),
        Semantics(liveRegion: true, child: Text(_errore!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFA6A6), fontSize: 14))),
      ],
      const SizedBox(height: 18),
      if (crea) AvvisoGenitori(prefs: g.prefs),
      _occupato
          ? const Center(child: SizedBox(width: 30, height: 30, child: AttesaCeleste(lato: 30, colore: kOro)))
          : PulsanteOro(crea ? tr('Crea account') : tr('Entra'), onTap: _invia),
      if (crea)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(alignment: WrapAlignment.center, children: [
            Text(tr('Creando l\'account accetti i '), style: TextStyle(color: kSmorto, fontSize: 12.5)),
            InkWell(
              onTap: () => apriPaginaLegale('termini'),
              child: Text(tr('termini d\'uso'), style: TextStyle(color: kCiano, fontSize: 12.5, decoration: TextDecoration.underline)),
            ),
            Text(tr(' e leggi l\''), style: TextStyle(color: kSmorto, fontSize: 12.5)),
            InkWell(
              onTap: () => apriPaginaLegale('privacy'),
              child: Text(tr('informativa privacy'), style: TextStyle(color: kCiano, fontSize: 12.5, decoration: TextDecoration.underline)),
            ),
          ]),
        ),
      const SizedBox(height: 10),
      TextButton(
        onPressed: _occupato ? null : () => _vai(crea ? _Fase.entra : _Fase.crea),
        child: Text(crea ? tr('Hai già un account? Entra') : tr('Non hai un account? Creane uno'),
            style: const TextStyle(color: kOroChiaro, fontSize: 14.5)),
      ),
      if (crea)
        Text(tr('La password viene salvata cifrata sul server di Allusive: nessuno può leggerla.'),
            textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12)),
    ]);
  }

  /// Nella scelta iniziale c'è Surrexi; con le scene di prima il fondo si fa notte sotto i comandi.
  Widget _fondo(Widget contenuto) {
    if (_fase != _Fase.scelta || _sceneOk.isEmpty) return contenuto;
    if (_surrexiInScena) return ScenaSurrexi(cielo: .17, child: contenuto);
    return DecoratedBox(
      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
        colors: [Color(0x00090C21), Color(0x00090C21), Color(0xD9090C21), Color(0xF2090C21)], stops: [0, .38, .62, 1])),
      child: contenuto);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        resizeToAvoidBottomInset: true,
        // La scena di Surrexi copre tutto: sotto non serve disegnare (e animare) il cosmo.
        body: _surrexiInScena ? _pagina() : Cosmo(scena: 'accesso',
          sfondo: _fase == _Fase.scelta && _sceneOk.isNotEmpty && _sceneOk.first != kImgSurrexiScena ? _sceneOk[_scena] : null,
          intensitaNebulosa: .56,
          accento: kViola,
          child: _pagina(),
        ),
      );

  bool get _surrexiInScena => _fase == _Fase.scelta && _sceneOk.isNotEmpty && _sceneOk.first == kImgSurrexiScena;

  Widget _pagina() => _fondo(
            SafeArea(
            child: Center(
              child: LayoutBuilder(builder: (context, spazio) {
                final piccolo = spazio.maxWidth < 365;
                final margini = piccolo
                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 12)
                    : const EdgeInsets.fromLTRB(22, 20, 22, 24);
                final scelta = _fase == _Fase.scelta;
                // Celestial: Surrexi resta in vista fra il logo e i comandi, che stanno in fondo
                final scena = scelta && _sceneOk.isNotEmpty;
                return SingleChildScrollView(
                  key: ValueKey(_fase),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: margini,
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 440,
                      minHeight: scena ? (spazio.maxHeight - margini.vertical).clamp(0, double.infinity).toDouble() : 0),
                    child: Column(mainAxisAlignment: scena ? MainAxisAlignment.spaceBetween : MainAxisAlignment.start, children: [
                      if (scelta) Column(children: [
                        if (Navigator.canPop(context))
                          const Align(alignment: Alignment.centerLeft, child: BackButton()),
                        _logo(),
                        SizedBox(height: scena ? (spazio.maxHeight * .27).clamp(20, 300).toDouble() : 20),
                      ]) else const SizedBox(height: 8),
                      if (scena)
                        _scelta()
                      else
                        Pannello(
                          padding: EdgeInsets.all(piccolo ? 15 : 20),
                          raggio: 22,
                          // Il modulo deve occupare subito tutta la sua altezza: i suggerimenti
                          // del nickname cambiano durante la digitazione e il pulsante deve
                          // restare raggiungibile anche mentre la tastiera si apre.
                          child: scelta ? _scelta() : _modulo(),
                        ),
                    ]),
                  ),
                );
              }),
            ),
          ));
}

/// Pulsante con solo il bordo dorato.
class _PulsanteBordo extends StatelessWidget {
  final String testo;
  final VoidCallback? onTap;
  final IconData? icona;
  const _PulsanteBordo(this.testo, {required this.onTap, this.icona});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: kOro, width: 1.3),
              color: const Color(0x55241C3A),
            ),
            child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 38), child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icona != null) ...[Icon(icona, color: kOroChiaro, size: 20), const SizedBox(width: 8)],
                  Flexible(child: Text(testo, textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontSize: 17, fontWeight: FontWeight.w700))),
                ],
              ),
            )),
          ),
        ),
      );
}

class InvitoAccount extends StatelessWidget {
  final Gioco gioco;
  final String testo;
  final String? arte;
  const InvitoAccount(this.gioco, this.testo, {super.key, this.arte});

  @override
  Widget build(BuildContext context) {
    final immagine = arte;
    void accedi() => Navigator.push(context, rottaBenvenuto(gioco));
    if (immagine == null) {
      return MessaggioScena(
        icona: Icons.account_circle_outlined,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(testo, style: const TextStyle(color: kTesto, height: 1.35)),
          TextButton(onPressed: accedi, child: Text(tr('Accedi o crea account'))),
        ]),
      );
    }
    return Center(child: SingleChildScrollView(
      primary: false,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: ScenaDestinazione(
          arte: kImgArte(immagine),
          altezzaArte: MediaQuery.sizeOf(context).height < 680 ? 64 : 96,
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(testo, textAlign: TextAlign.center, style: const TextStyle(
              color: kTesto, fontSize: 15, height: 1.4)),
            const SizedBox(height: 12),
            SizedBox(width: double.infinity, child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: kOroChiaro, backgroundColor: const Color(0xFF211F3F),
                minimumSize: const Size(48, 48), side: const BorderSide(color: kOro),
              ),
              onPressed: accedi, child: Text(tr('Accedi o crea account'), textAlign: TextAlign.center),
            )),
          ]),
        ),
      ),
    ));
  }
}

/// Dove si arriva dopo aver creato un account, essere entrati o aver scelto Ospite: un account appena
/// creato, o chi è nuovo sul telefono e senza partite, gioca prima la partita guidata, poi la Home.
Widget dopoAccesso(Gioco g) =>
    SchermataIntro.dopoLaScelta(g) ? SchermataIntro(gioco: g, dopo: SchermataHome(gioco: g)) : SchermataHome(gioco: g);

/// Usato da altre schermate per riportare al benvenuto (dopo «Esci dall'account»).
Route<void> rottaBenvenuto(Gioco g) => MaterialPageRoute(builder: (_) => SchermataBenvenuto(gioco: g));
