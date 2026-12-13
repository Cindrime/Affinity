import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import 'allenamento.dart';
import 'package:motore_gioco/motore_gioco.dart' show Modo;
import 'partita.dart';
import 'tutorial.dart';
import '../servizi/lingua.dart';

class SchermataIntro extends StatefulWidget {
  final Gioco gioco;
  final Widget dopo;
  final String? sfida;
  const SchermataIntro({super.key, required this.gioco, required this.dopo, this.sfida});
  static bool daMostrare(Gioco g) => g.prefs.getBool('affinity-intro') != true;
  @override
  State<SchermataIntro> createState() => _SchermataIntroState();
}

class _SchermataIntroState extends State<SchermataIntro> {
  late final enigma = widget.gioco.prossimoSolo ?? primoEnigma.inLingua(Lingua.codice.value);
  bool uscita = false;
  Future<void> chiudi() async {
    if (uscita) return;
    uscita = true;
    final g = widget.gioco;
    await g.prefs.setBool('affinity-intro', true);
    if (SchermataTutorial.daMostrare(g)) {
      await SchermataTutorial.fatto(g);
      await g.progressi.guadagna('tutorial', 20);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute<void>(builder: (_) => widget.dopo));
  }

  @override
  void initState() {
    super.initState();
    final id = widget.sfida;
    if (id == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final g = widget.gioco;
      final e = g.catalogo.perId(id);
      if (e == null || g.account.registrato) return;
      Navigator.of(context).push(MaterialPageRoute(builder: (_) =>
          SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, titolo: tr('ENIGMA CONDIVISO'))));
    });
  }

  @override
  Widget build(BuildContext context) => Allenamento(
      gioco: widget.gioco,
      enigma: enigma,
      titolo: tr('La prima parola'),
      risolta: widget.gioco.risoltoInSolo,
      esci: chiudi,
      azioni: (_) => PulsanteOro(tr('Continua'), onTap: chiudi));
}
