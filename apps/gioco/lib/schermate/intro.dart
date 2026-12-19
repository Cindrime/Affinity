import '../widget/effetto_vittoria.dart';
import '../widget/pc_largo.dart' show ColonnaPc;
import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart' show Enigma;
import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'allenamento.dart';
import 'tutorial.dart';
import '../servizi/lingua.dart';

/// La prima partita guidata dopo la scelta tra ospite e account.
///
/// Regole dal pannello admin, senza build:
/// - `funzioni.primi_guidati` (true): partita guidata (indizi chiari, aiuti gentili, frasi brevi);
/// - `primi.enigma` ("spiaggia"): quale enigma. "spiaggia" = l'enigma facilissimo dell'app in 6 lingue
///   (predefinito dalla build 686: il primo di Solo era troppo difficile per cominciare), "solo" = il primo
///   dei dieci di Solo (vale come risolto), altrimenti l'id di un enigma del catalogo.
/// Ogni prima partita manda un evento anonimo «intro» (vinta, svelata o saltata): il riquadro
/// «Nuovi giocatori» del pannello admin mostra quanti la vincono e con quanti tentativi.
class SchermataIntro extends StatefulWidget {
  final Gioco gioco;
  final Widget dopo;
  const SchermataIntro({super.key, required this.gioco, required this.dopo});
  static bool daMostrare(Gioco g) => g.prefs.getBool('affinity-intro') != true;

  /// Prima partita guidata dopo la scelta della Benvenuto (build 686: partiva prima di poter scegliere
  /// tra ospite e account). Un account appena creato la gioca sempre; chi è nuovo sul telefono e senza
  /// partite (ospite, o account già registrato al primo avvio) la gioca la prima volta.
  static bool dopoLaScelta(Gioco g) =>
      perAccountNuovo(g) || (daMostrare(g) && g.progressi.partite == 0 && g.soloRisolti == 0);

  /// Account appena creato e ancora senza partite: la prima partita guidata parte anche se il telefono
  /// l'ha già mostrata (a un ospite o a un altro account, es. l'admin che è uscito). Chi l'ha giocata da
  /// ospite e poi crea l'account porta con sé le partite e non la rivede.
  static bool perAccountNuovo(Gioco g) =>
      g.account.registrato && g.account.appenaCreato && g.progressi.partite == 0 && g.soloRisolti == 0;

  /// L'enigma della prima partita secondo la regola `primi.enigma`.
  static Enigma scegliEnigma(Gioco g) {
    final facile = primoEnigma.inLingua(Lingua.codice.value);
    final scelta = AspettoRemoto.regola<String>('primi.enigma', 'spiaggia').trim();
    if (scelta == 'solo') return g.prossimoSolo ?? facile;
    if (scelta.isNotEmpty && scelta != 'spiaggia') {
      final e = g.catalogo.perId(scelta);
      if (e != null && e.indizi.isNotEmpty) return e;
    }
    return facile;
  }

  @override
  State<SchermataIntro> createState() => _SchermataIntroState();
}

class _SchermataIntroState extends State<SchermataIntro> {
  late final enigma = SchermataIntro.scegliEnigma(widget.gioco);
  late final guidata = AspettoRemoto.funzione('primi_guidati');
  final _inizio = DateTime.now();
  String? _esito;
  int _tentativi = 0, _aiuti = 0;
  bool uscita = false;

  Future<void> chiudi() async {
    if (uscita) return;
    uscita = true;
    final g = widget.gioco;
    await g.prefs.setBool('affinity-intro', true);
    await g.account.guidaFatta();
    // imbuto: come è andata la prima partita (nessun dato personale)
    unawaited(g.segnaIntro(
        esito: _esito ?? 'saltata', tentativi: _tentativi, aiuti: _aiuti, guidata: guidata, enigma: enigma.id,
        secondi: DateTime.now().difference(_inizio).inSeconds));
    if (SchermataTutorial.daMostrare(g)) {
      await SchermataTutorial.fatto(g);
      await g.progressi.guadagna('tutorial', 20);
    }
    if (!mounted) return;
    final dopo = widget.dopo;
    Navigator.of(context).pushReplacement<void, void>(MediaQuery.disableAnimationsOf(context)
        ? PageRouteBuilder<void>(transitionDuration: Duration.zero, pageBuilder: (_, __, ___) => dopo)
        : MaterialPageRoute<void>(builder: (_) => dopo));
  }

  @override
  // su PC la prima partita sta nella colonna centrale anche quando è la prima schermata (che è larga)
  Widget build(BuildContext context) => ColonnaPc(child: Allenamento(
      gioco: widget.gioco,
      enigma: enigma,
      titolo: tr('La prima parola'),
      risolta: widget.gioco.risoltoInSolo,
      guidata: guidata,
      onFine: (esito, tentativi, aiuti) => setState(() {
            _esito = esito;
            _tentativi = tentativi;
            _aiuti = aiuti;
          }),
      esci: chiudi,
      azioni: (context) => Column(mainAxisSize: MainAxisSize.min, children: [
            if (_esito == 'vinta' && MediaQuery.sizeOf(context).height >= 540)
              _Soluzione(parola: enigma.parola),
            if (_esito == 'vinta' && SchermataTutorial.daMostrare(widget.gioco))
              Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Semantics(liveRegion: true, child: Text(tr('+20 monete di benvenuto'),
                      textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)))),
            if (_esito == 'svelata')
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Semantics(liveRegion: true, child: Text(tr('Prima partita conclusa'),
                    textAlign: TextAlign.center, style: const TextStyle(color: kTesto))),
              ),
            PulsanteOro(tr('Continua'), onTap: chiudi),
          ])));
}

/// La parola si accende una volta sola. L'effetto non blocca il tasto Continua.
class _Soluzione extends StatelessWidget {
  final String parola;
  const _Soluzione({required this.parola});

  @override
  Widget build(BuildContext context) {
    final animata = !(MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    final titolo = FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(parola.toUpperCase(), style: serif(34, spacing: 2), maxLines: 1),
    );
    // La guida ha già annunciato la soluzione.
    return ExcludeSemantics(child: SizedBox(
      height: 100,
      width: double.infinity,
      child: Stack(alignment: Alignment.center, children: [
        if (animata)
          const Positioned.fill(child: EffettoVittoriaAnimato(colore: kOro, motivo: 2, centroY: .5)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: animata
              ? TweenAnimationBuilder<double>(
                  tween: Tween(begin: .78, end: 1.0),
                  duration: const Duration(milliseconds: 520),
                  curve: Curves.easeOutBack,
                  builder: (_, scala, child) => Transform.scale(scale: scala, child: child),
                  child: titolo,
                )
              : titolo,
        ),
      ]),
    ));
  }
}
