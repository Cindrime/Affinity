import '../widget/pc_largo.dart' show ColonnaPc;
import '../servizi/ritmo.dart';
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
  static const _scene = ['assets/grafica/benvenuto/benvenuto_1.jpg', 'assets/grafica/benvenuto/benvenuto_2.jpg', 'assets/grafica/benvenuto/benvenuto_3.jpg'];
  late final _sceneOk = AspettoRemoto.funzione('benvenuto_scene') ? [for (final x in _scene) if (GraficaNuova.c(x)) x] : const <String>[];
  var _scena = 0;
  Timer? _giro;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _giro?.cancel();
    if (_sceneOk.length > 1 && !MediaQuery.disableAnimationsOf(context) && TickerMode.valuesOf(context).enabled) {
      _giro = Timer.periodic(const Duration(seconds: 7), (_) {
        // 15/12/2026: niente cambio di scena (dissolvenza a tutto schermo) a telefono fermo, in background o in Eco
        if (!Ritmo.sveglio.value) return;
        if (mounted && _fase == _Fase.scelta) setState(() => _scena = (_scena + 1) % _sceneOk.length);
      });
    }
  }

  @override
  void dispose() {
    _giro?.cancel();
    _nick.dispose();
    _email.dispose();
    _password.dispose();
    _focusInvito.dispose();
    _invito.dispose();
    super.dispose();
  }

  void _vai(_Fase f) => setState(() {
        _fase = f;
        _errore = null;
      });

  void _apriHome() => Navigator.of(context).pushAndRemoveUntil(PageRouteBuilder(
        pageBuilder: (_, __, ___) => dopoAccesso(g),
        transitionsBuilder: (_, a, __, c) => FadeTransition(opacity: a, child: c),
        transitionDuration: const Duration(milliseconds: 450),
      ), (_) => false);

  Future<void> _ospite() async {
    if (!g.account.registrato) {
      await g.prefs.remove('affinity-prima-sfida');
      g.progressi.nome = tr('Ospite');
      await g.progressi.salva();
    }
    if (mounted) _apriHome();
  }

  Future<void> _google([String? tokenWeb]) async {
    if (_googleOccupato) return;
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
    if (_googleOccupato) return;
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
    if (n.isEmpty) return;
    setState(() => _statoNick = tr('Controllo…'));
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
          backgroundColor: const Color(0xFF1B1738),
          title: Text(inviato ? tr('Controlla la posta') : tr('Password dimenticata'), style: const TextStyle(color: kTesto, fontSize: 18)),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextFormField(
                initialValue: email,
                onChanged: (v) => email = v,
                enabled: !inviato,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: kTesto),
                decoration: InputDecoration(labelText: tr('Email dell\'account'))),
            if (inviato) ...[
              TextFormField(
                  onChanged: (v) => codice = v,
                  keyboardType: TextInputType.number,
                  style: const TextStyle(color: kTesto),
                  decoration: InputDecoration(labelText: tr('Codice di 6 cifre'))),
              TextFormField(
                  onChanged: (v) => nuova = v,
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
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF4E4392))),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kOro, width: 1.5)),
      );

  Widget _logo() => Column(children: [
        const MarchioAffinity(altezza: 86),
        const SizedBox(height: 16),
        const MarchioAffinity(altezza: 34, scritta: true),
        const SizedBox(height: 6),
      ]);

  Widget _scelta() => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Benvenuto'), textAlign: TextAlign.center, style: serif(24)),
        const SizedBox(height: 6),
        Text(
          tr('Con un account scegli il tuo nickname e i progressi restano salvati, anche se cambi telefono.'),
          textAlign: TextAlign.center,
          style: TextStyle(color: kSmorto, fontSize: 14, height: 1.35),
        ),
        const SizedBox(height: 18),
        // chi ha meno di 14 anni: «chiedi a un genitore» (interruttore admin, non blocca nulla)
        AvvisoGenitori(prefs: g.prefs),
        PulsanteOro(tr('Crea account'), onTap: () => _vai(_Fase.crea)),
        const SizedBox(height: 10),
        _PulsanteBordo(tr('Ho già un account'), onTap: () => _vai(_Fase.entra)),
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
          if (_googleOccupato) const Padding(padding: EdgeInsets.only(top: 8), child: Center(child: CircularProgressIndicator())),
          if (_erroreGoogle != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(_erroreGoogle!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF8A8A), fontSize: 13)),
            ),
        ],
        const SizedBox(height: 14),
        TextButton(
          onPressed: Navigator.canPop(context) ? () => Navigator.pop(context) : _ospite,
          child: Text(Navigator.canPop(context) ? tr('Torna al gioco') : tr('Entra come ospite'), style: const TextStyle(color: kOroChiaro, fontSize: 16, fontWeight: FontWeight.w600)),
        ),
        Text(kIsWeb ? tr('Da ospite i progressi si salvano in questo browser.') : tr('Da ospite i progressi restano solo su questo telefono.'),
            textAlign: TextAlign.center, style: TextStyle(color: kSmorto, fontSize: 12.5)),
      ]);

  Widget _modulo() {
    final crea = _fase == _Fase.crea;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        IconButton(tooltip: tr('Indietro'), onPressed: _occupato ? null : () => _vai(_Fase.scelta), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
        Expanded(child: Text(crea ? tr('Crea il tuo account') : tr('Entra'), style: serif(22))),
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
                coloreAiuto: _statoNick == null ? null : (_nickOk ? const Color(0xFF7BE0A0) : const Color(0xFFFF9B9B)),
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
          decoration: _stile(tr('Codice di un amico (facoltativo)'), Icons.card_giftcard,
              aiuto: tr('AFF-… · dopo 5 partite ricevete 100 monete a testa')),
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
        Text(_errore!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 14)),
      ],
      const SizedBox(height: 18),
      if (crea) AvvisoGenitori(prefs: g.prefs),
      _occupato
          ? const Center(child: SizedBox(width: 30, height: 30, child: CircularProgressIndicator(strokeWidth: 2.4, color: kOro)))
          : PulsanteOro(crea ? tr('Crea account') : tr('Entra'), onTap: _invia),
      if (crea)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(alignment: WrapAlignment.center, children: [
            Text(tr('Creando l\'account accetti i '), style: TextStyle(color: kSmorto, fontSize: 12.5)),
            GestureDetector(
              onTap: () => apriPaginaLegale('termini'),
              child: Text(tr('termini d\'uso'), style: TextStyle(color: kCiano, fontSize: 12.5, decoration: TextDecoration.underline)),
            ),
            Text(tr(' e leggi l\''), style: TextStyle(color: kSmorto, fontSize: 12.5)),
            GestureDetector(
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

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        resizeToAvoidBottomInset: true,
        body: Cosmo(scena: 'accesso',
          sfondo: _fase == _Fase.scelta && _sceneOk.isNotEmpty ? _sceneOk[_scena] : null,
          intensitaNebulosa: .56,
          accento: kViola,
          child: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(22, 20, 22, 24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: Column(children: [
                    if (_fase == _Fase.scelta && Navigator.canPop(context))
                      const Align(alignment: Alignment.centerLeft, child: BackButton()),
                    if (_fase == _Fase.scelta) ...[_logo(), const SizedBox(height: 30)] else const SizedBox(height: 8),
                    Pannello(
                      padding: const EdgeInsets.all(20),
                      raggio: 22,
                      child: MediaQuery.disableAnimationsOf(context)
                          ? (_fase == _Fase.scelta ? _scelta() : _modulo())
                          : AnimatedSize(
                        duration: const Duration(milliseconds: 250),
                        child: _fase == _Fase.scelta ? _scelta() : _modulo(),
                      ),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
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
  const InvitoAccount(this.gioco, this.testo, {super.key});

  @override
  Widget build(BuildContext context) => MessaggioScena(
    icona: Icons.account_circle_outlined,
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(testo, style: const TextStyle(color: kTesto, height: 1.35)),
      TextButton(onPressed: () => Navigator.push(context, rottaBenvenuto(gioco)), child: Text(tr('Accedi o crea account'))),
    ]),
  );
}

/// Dove si arriva dopo aver creato un account, essere entrati o aver scelto Ospite: un account appena
/// creato, o chi è nuovo sul telefono e senza partite, gioca prima la partita guidata, poi la Home.
Widget dopoAccesso(Gioco g) =>
    SchermataIntro.dopoLaScelta(g) ? ColonnaPc(child: SchermataIntro(gioco: g, dopo: SchermataHome(gioco: g))) : SchermataHome(gioco: g);

/// Usato da altre schermate per riportare al benvenuto (dopo «Esci dall'account»).
Route<void> rottaBenvenuto(Gioco g) => MaterialPageRoute(builder: (_) => SchermataBenvenuto(gioco: g));
