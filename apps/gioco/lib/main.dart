import 'dart:async';
import 'widget/porta_motore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'schermate/benvenuto.dart';
import 'schermate/home.dart';
import 'schermate/intro.dart';
import 'servizi/aspetto_remoto.dart';
import 'servizi/diagnostica.dart';
import 'servizi/grafica_nuova.dart';
import 'servizi/dati.dart';
import 'servizi/lingua.dart';
import 'servizi/notifiche.dart';
import 'servizi/ritmo.dart';
import 'tema.dart';
import 'widget/intro_animata.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Lingua.carica(); // dal telefono la prima volta, poi quella scelta in Impostazioni
  Diagnostica.avvia();
  Ritmo.avvia(); // sa quando l'app va in secondo piano (animazioni e richieste al server si fermano)
  AspettoRemoto.avvia(); // immagini e scritte cambiate dal pannello admin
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
        debugShowCheckedModeBanner: false,
        // lingue (dicembre 2026): i bottoni di sistema (copia, incolla, calendario) seguono la lingua del gioco
        locale: Lingua.locale,
        supportedLocales: Lingua.locali,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: temaAffinity,
        // idea 10: la modalità notte filtra tutta l'app
        builder: (c, figlio) => ValueListenableBuilder<String>(
          valueListenable: Notte.modo,
          builder: (c, _, __) {
            final filtrato = Notte.attiva ? ColorFiltered(colorFilter: Notte.filtro, child: figlio!) : figlio!;
            // ogni tocco rimette in moto le animazioni d'ambiente (si fermano dopo 15 s senza tocchi)
            // caldo/freddo nella lingua del giocatore: finché non è pronto si aspetta (mai parole italiane)
            final gioco = Listener(behavior: HitTestBehavior.translucent, onPointerDown: (_) => Ritmo.tocco(),
              onPointerSignal: (_) => Ritmo.tocco(), child: PortaMotore(child: filtrato));
            final media = MediaQuery.of(c);
            final scritte = MediaQuery(data: media.copyWith(textScaler: media.textScaler.clamp(maxScaleFactor: testoMassimo)), child: gioco);
            if (!kIsWeb || media.size.width <= 640) return scritte;
            return DecoratedBox(
              decoration: const BoxDecoration(gradient: RadialGradient(colors: [Color(0xff282449), Color(0xff090b18)], radius: 1.2)),
              child: Center(child: SizedBox(width: 640, height: media.size.height,
                child: ClipRect(child: MediaQuery(data: media.copyWith(size: Size(640, media.size.height), textScaler: media.textScaler.clamp(maxScaleFactor: testoMassimo)), child: gioco)))),
            );
          },
        ),
        home: _Avvio(gioco: gioco),
      )));
}

/// Carica dati e percentuali (un secondo circa), poi apre la home
/// (o il benvenuto con «Crea account · Entra · Ospite» se non hai fatto l'accesso).
///
/// L'animazione del logo si vede per intero (2,8 secondi) solo alla prima
/// apertura; dalle successive il gioco entra appena i dati sono pronti e,
/// nell'attesa, resta il logo già composto.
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

  /// null finché non si sa se è la prima apertura (pochi millisecondi).
  bool? _primaApertura;

  // nei test il gioco arriva già caricato e non si aspetta nulla
  late final Future<Gioco> _g = widget.gioco ?? _carica();

  Future<Gioco> _carica() async {
    final prefs = await SharedPreferences.getInstance();
    // promemoria del Daily nel fuso del telefono (riprogramma quelli vecchi fissati sull'ora di Roma)
    unawaited(Notifiche.allineaFuso(prefs));
    final prima = !(prefs.getBool(_chiaveLogoVisto) ?? false);
    if (mounted) setState(() => _primaApertura = prima);
    final gioco = Gioco.carica();
    if (!prima) return gioco;
    final l = await Future.wait<Object>([gioco, Future<void>.delayed(const Duration(milliseconds: 2800)).then((_) => 0)]);
    await prefs.setBool(_chiaveLogoVisto, true);
    return l.first as Gioco;
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
      valueListenable: Gioco.statoMotore,
      builder: (context, _, __) => FutureBuilder<Gioco>(
        future: _g,
        builder: (c, s) {
          // le schermate di gioco nascono solo con il caldo/freddo della lingua già pronto
          // (una partita tiene il motore con cui è iniziata): intanto resta il logo, coperto da PortaMotore
          // (solo alla partenza: a un cambio di lingua dopo, PortaMotore copre e basta)
          if (s.hasData && (Gioco.statoMotore.value == null || _aperto)) {
            _aperto = true;
            final g = s.data!;
            final Widget dopo = g.account.registrato ? SchermataHome(gioco: g) : SchermataBenvenuto(gioco: g);
            if (SchermataIntro.daMostrare(g)) return SchermataIntro(gioco: g, dopo: dopo);
            return dopo;
          }
          return Scaffold(
            body: Cosmo(
              child: Center(
                child: s.hasError
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(tr('Non riesco ad aprire il gioco:\n{error}', {'error': s.error}), textAlign: TextAlign.center),
                      )
                    : switch (_primaApertura) {
                        null => const SizedBox.shrink(),
                        true => const IntroAnimata(),
                        false => const IntroAnimata(animata: false),
                      },
              ),
            ),
          );
        },
      ));
}
