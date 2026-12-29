import 'schermate/manutenzione.dart';
import 'schermate/aggiorna_app.dart';
import 'dart:async';
import 'widget/porta_motore.dart';
import 'widget/pc_largo.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'schermate/benvenuto.dart';
import 'schermate/home.dart';
import 'schermate/intro.dart';
import 'schermate/partita.dart';
import 'package:motore_gioco/motore_gioco.dart' show Modo;
import 'servizi/effetti.dart';
import 'servizi/aspetto_remoto.dart';
import 'servizi/sfida_diretta.dart';
import 'servizi/diagnostica.dart';
import 'servizi/grafica_nuova.dart';
import 'servizi/dati.dart';
import 'servizi/lingua.dart';
import 'servizi/notifiche.dart';
import 'servizi/qualita_vfx.dart';
import 'widget/movimento.dart';
import 'servizi/ritmo.dart';
import 'tema.dart';
import 'widget/avvio_allusive.dart';

final _messaggi = GlobalKey<ScaffoldMessengerState>();
bool _avvisoAudio = false;

void _pausaAudio() {
  final mostra = Effetti.sessione.ripresaManuale;
  if (mostra == _avvisoAudio) return;
  _avvisoAudio = mostra;
  if (!mostra || (!Effetti.suoni && !Effetti.musica && !Effetti.voceMira)) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!Effetti.sessione.ripresaManuale) return;
    _messaggi.currentState?.showSnackBar(SnackBar(
      persist: false,
      content: Text(tr('Audio in pausa')),
      action: SnackBarAction(label: tr('Riattiva audio'), onPressed: Effetti.sessione.riprendi),
    ));
  });
  WidgetsBinding.instance.ensureVisualUpdate();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Lingua.carica(); // dal telefono la prima volta, poi quella scelta in Impostazioni
  Diagnostica.avvia();
  Effetti.sessione.addListener(_pausaAudio);
  Ritmo.avvia(); // sa quando l'app va in secondo piano (animazioni e richieste al server si fermano)
  AspettoRemoto.avvia(); // immagini e scritte cambiate dal pannello admin
  // interruttore admin «Protezione dal calore»: segue il manifesto del server a ogni aggiornamento
  void protezioneCalore() => GraficaVfx.tiepidoEco.value = AspettoRemoto.funzione('risparmio_calore');
  protezioneCalore();
  AspettoRemoto.versione.addListener(protezioneCalore);
  // interruttore admin «Animazioni leggere» (15/12/2026, telefono bollente): acceso = animazioni d'ambiente
  // a 20 battiti al secondo e ferme dopo 10 s senza tocchi (numeri regolabili con le regole
  // grafica.fps_ambiente e grafica.riposo_secondi); spento = come prima del 15/12 (30 al secondo, 15 s)
  void animazioniLeggere() {
    final leggere = AspettoRemoto.funzione('animazioni_leggere');
    Ritmo.configura(
      fps: leggere ? AspettoRemoto.regola<int>('grafica.fps_ambiente', 20) : 30,
      riposoSecondi: leggere ? AspettoRemoto.regola<int>('grafica.riposo_secondi', 10) : 15,
    );
  }
  animazioniLeggere();
  AspettoRemoto.versione.addListener(animazioniLeggere);
  await GraficaNuova.carica(); // grafica nuova: quali immagini ci sono in questa build
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light);
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const AffinityApp());
}

class AffinityApp extends StatelessWidget {
  /// Per le prove: si può passare un gioco già caricato.
  final Future<Gioco>? gioco;
  const AffinityApp({super.key, this.gioco});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      // «Modifica aspetto»: le immagini approvate dall'admin passano dal bundle degli asset
      valueListenable: AspettoRemoto.versione,
      builder: (_, __, app) => DefaultAssetBundle(bundle: BundleAspetto(), child: app!),
      child: ValueListenableBuilder<String>(
        valueListenable: Lingua.codice,
        builder: (_, __, ___) => MaterialApp(
        title: tr('Allusive'),
        scaffoldMessengerKey: _messaggi,
        debugShowCheckedModeBanner: false,
        // lingue (dicembre 2026): i bottoni di sistema (copia, incolla, calendario) seguono la lingua del gioco
        locale: Lingua.locale,
        supportedLocales: Lingua.locali,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: temaAffinity,
        color: const Color(0xFF0D1020),
        // idea 10: la modalità notte filtra tutta l'app
        builder: (c, figlio) => ValueListenableBuilder<String>(
          valueListenable: Notte.modo,
          builder: (c, _, __) {
            final filtrato = Notte.attiva ? ColorFiltered(colorFilter: Notte.filtro, child: figlio!) : figlio!;
            // ogni tocco rimette in moto le animazioni d'ambiente (si fermano dopo 15 s senza tocchi)
            // caldo/freddo nella lingua del giocatore: finché non è pronto si aspetta (mai parole italiane)
            final gioco = Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => Ritmo.tocco(),
              onPointerSignal: (_) => Ritmo.tocco(), child: Manutenzione(child: PortaMotore(child: filtrato)));
            return AreaGioco(child: gioco);
          },
        ),
        home: _Avvio(gioco: gioco),
      )));
}

/// Stessa larghezza massima in app e sul web. La gerarchia resta stabile
/// attraversando la soglia durante una rotazione, in Split View o allargando la finestra del browser.
///
/// Sul sito aperto da un computer con la finestra larga (PcLargo, interruttore «funzioni.pc_largo») il gioco
/// usa tutto lo schermo: sfondo del tema dietro, tutto un po' più grande sugli schermi alti, Home larga.
class AreaGioco extends StatelessWidget {
  final Widget child;
  const AreaGioco({super.key, required this.child});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
      // l'interruttore admin arriva col manifesto del server: si applica senza ricaricare la pagina
      valueListenable: AspettoRemoto.versione,
      builder: (context, _, __) {
        final media = MediaQuery.of(context);
        final largo = PcLargo.attivoPer(media.size);
        final zoom = largo ? PcLargo.zoom(media.size) : 1.0;
        // telefono o tablet girato: solo la prima schermata (Home, benvenuto) usa tutta la larghezza
        final girato = !largo && PcLargo.giratoPer(media.size);
        final larghezza = largo || girato ? media.size.width : media.size.width.clamp(0.0, 640.0);
        final logica = Size(larghezza / zoom, media.size.height / zoom);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: const Color(0xFF0D1020),
            gradient: media.size.width > larghezza
                ? const RadialGradient(colors: [Color(0xff282449), Color(0xff090b18)], radius: 1.2)
                : null,
          ),
          child: Stack(fit: StackFit.expand, children: [
            largo ? const SfondoPc() : const SizedBox.shrink(),
            Center(child: SizedBox(
              width: larghezza,
              height: media.size.height,
              // con zoom 1 (telefono) FittedBox non trasforma niente
              child: FittedBox(fit: BoxFit.fill, child: SizedBox(
                width: logica.width,
                height: logica.height,
                child: ClipRect(child: MediaQuery(
                  data: media.copyWith(
                    size: logica,
                    devicePixelRatio: media.devicePixelRatio * zoom,
                    padding: media.padding / zoom,
                    viewPadding: media.viewPadding / zoom,
                    viewInsets: media.viewInsets / zoom,
                    textScaler: media.textScaler.clamp(maxScaleFactor: testoMassimo),
                  ),
                  child: LayoutPc(attivo: largo, girato: girato,
                    child: ColoredBox(color: largo ? const Color(0x00000000) : const Color(0xFF0D1020), child: child)),
                )),
              )),
            )),
          ]),
        );
      });
}

/// Carica dati e percentuali (un secondo circa), poi apre la home
/// (o il benvenuto con «Crea account · Entra · Ospite» se non hai fatto l'accesso).
///
/// L'avvio ([AvvioAllusive]) parte identico a quello del sistema e resta almeno 2,6 secondi alla prima
/// apertura e 1,6 dalle successive (regola `avvio.ms` dal pannello, in millesimi), poi il gioco entra in
/// dissolvenza. Build 685: dalle aperture successive il gioco entrava appena pronto, l'avvio durava un
/// attimo e il cambio brusco di schermata sembrava un crash.
class _Avvio extends StatefulWidget {
  final Future<Gioco>? gioco;
  const _Avvio({this.gioco});
  @override
  State<_Avvio> createState() => _AvvioState();
}

class _AvvioState extends State<_Avvio> {
  static const _chiaveLogoVisto = 'avvio_logo_visto';

  /// Vero quando home o intro sono già state mostrate.
  bool _aperto = false;

  /// Enigma di un link di sfida aperto alla prima installazione (PR 241, interruttore «Sfida diretta»):
  /// chi arriva da un link lo gioca subito, poi trova la Benvenuto per scegliere ospite o account.
  String? _sfida;

  // nei test il gioco arriva già caricato e non si aspetta nulla
  late final Future<Gioco> _g = widget.gioco ?? _carica();

  AvvisoVersione? _aggiornamento;
  Future<Gioco> _carica() async {
    // In parallelo al caricamento, senza interrompere una partita a rete lenta.
    final controllo = aggiornamentoAvvio().timeout(const Duration(seconds: 2), onTimeout: () => null)
        .catchError((Object _) => null);
    final prefs = await SharedPreferences.getInstance();
    // firma sonora: quattro note mentre si apre il logo (rispetta «Suoni» e il tasto silenzioso)
    Effetti.carica(prefs);
    unawaited(Effetti.suono('firma'));
    // promemoria del Daily nel fuso del telefono (riprogramma quelli vecchi fissati sull'ora di Roma)
    unawaited(Notifiche.avvio(prefs));
    final prima = !(prefs.getBool(_chiaveLogoVisto) ?? false);
    // Sfrutta la prima animazione del marchio senza prolungarne l'attesa.
    if (prima && mounted) {
      unawaited(precacheImage(AssetImage(SchermataBenvenuto.primoSfondo), context,
          onError: (_, __) {}));
    }
    final minimo = prima ? 2600 : AspettoRemoto.regola<int>('avvio.ms', 1600).clamp(0, 6000);
    final l = await Future.wait<Object>([Gioco.carica(), Future<void>.delayed(Duration(milliseconds: minimo)).then((_) => 0)]);
    if (prima) {
      _sfida = await sfidaIniziale(l.first as Gioco).timeout(const Duration(seconds: 2), onTimeout: () => null);
      await prefs.setBool(_chiaveLogoVisto, true);
    }
    _aggiornamento = await controllo;
    return l.first as Gioco;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: Gioco.statoMotore,
      builder: (context, _, __) => FutureBuilder<Gioco>(
        future: _g,
        builder: (c, s) {
          // le schermate di gioco nascono solo con il caldo/freddo della lingua già pronto
          // (una partita tiene il motore con cui è iniziata): intanto resta l'avvio, coperto da PortaMotore
          // (solo alla partenza: a un cambio di lingua dopo, PortaMotore copre e basta)
          final Widget schermata;
          if (s.hasData && (Gioco.statoMotore.value == null || _aperto)) {
            if (_aggiornamento case final avviso?) {
              return AggiornaApp(testo: avviso.testo, obbligatoria: avviso.obbligatoria, continua: () => setState(() => _aggiornamento = null));
            }
            _aperto = true;
            final g = s.data!;
            // chi non ha fatto l'accesso sceglie prima tra ospite e account (Benvenuto), poi gioca la prima
            // partita guidata (build 686: la guida partiva prima della scelta). Un account appena creato che
            // non l'ha ancora giocata (app chiusa o riaperta subito dopo) la ritrova qui.
            schermata = !g.account.registrato
                ? KeyedSubtree(
                    key: const ValueKey('benvenuto'),
                    child: _ApriSfida(gioco: g, id: _sfida, child: SchermataBenvenuto(gioco: g)))
                : SchermataIntro.dopoLaScelta(g)
                    ? SchermataIntro(key: const ValueKey('intro'), gioco: g, dopo: SchermataHome(gioco: g))
                    : KeyedSubtree(key: const ValueKey('gioco'), child: SchermataHome(gioco: g));
          } else if (s.hasError) {
            schermata = Scaffold(
              key: const ValueKey('errore'),
              body: Cosmo(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(tr('Non riesco ad aprire il gioco:\n{error}', {'error': s.error}), textAlign: TextAlign.center),
                  ),
                ),
              ),
            );
          } else {
            schermata = const Scaffold(key: ValueKey('avvio'), body: AvvioAllusive());
          }
          return AnimatedSwitcher(
            duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeIn,
            child: schermata,
          );
        },
      ));
}

/// Apre una volta sola l'enigma del link di sfida sopra la schermata che avvolge (PR 241).
class _ApriSfida extends StatefulWidget {
  final Gioco gioco;
  final String? id;
  final Widget child;
  const _ApriSfida({required this.gioco, required this.id, required this.child});
  @override
  State<_ApriSfida> createState() => _ApriSfidaState();
}

class _ApriSfidaState extends State<_ApriSfida> {
  @override
  void initState() {
    super.initState();
    final id = widget.id;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final g = widget.gioco;
      final e = g.catalogo.perId(id);
      if (e == null || g.account.registrato) return;
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) =>
          SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, titolo: tr('ENIGMA CONDIVISO'))));
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
