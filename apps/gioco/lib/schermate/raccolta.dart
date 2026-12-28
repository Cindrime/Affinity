import '../widget/figure_celesti.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import 'package:flutter/material.dart';
import '../widget/filigrana_premio.dart';
import '../servizi/listino.dart';

import '../servizi/contenuti_lingua.dart' show nomeTema;
import '../servizi/dati.dart';
import '../servizi/modi.dart';
import '../tema.dart';
import 'avventura.dart' show SchermataCostellazioni;
import 'costellazione_personale.dart';
import 'modalita.dart' show SchermataParole;
import '../servizi/lingua.dart';

/// Raccolta (dicembre 2026): in un posto solo le tre viste delle parole trovate, che prima
/// erano tre carte separate: le tue stelle, le costellazioni per tema e l'elenco delle parole.
/// Ogni scheda è la schermata di sempre; la freccia in alto chiude la Raccolta.
class SchermataRaccolta extends StatefulWidget {
  final Gioco gioco;
  final int scheda;
  const SchermataRaccolta({super.key, required this.gioco, this.scheda = 0});
  @override
  State<SchermataRaccolta> createState() => _SchermataRaccoltaState();
}

class _SchermataRaccoltaState extends State<SchermataRaccolta> {
  late int _scheda = widget.scheda;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controllaCostellazioni(context, widget.gioco);
    });
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: IndexedStack(index: _scheda, children: [
        TickerMode(enabled: _scheda == 0, child: CostellazionePersonale(gioco: g)),
        TickerMode(enabled: _scheda == 1, child: SchermataCostellazioni(gioco: g)),
        TickerMode(enabled: _scheda == 2, child: SchermataParole(gioco: g)),
      ]),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0xF5151936), Color(0xFF090C21)]),
          border: Border(top: BorderSide(color: kBordoOro))),
        child: NavigationBar(
          animationDuration: movimentoRidotto(context) ? Duration.zero : null,
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          indicatorShape: const StadiumBorder(side: BorderSide(color: kBordoOro)),
          indicatorColor: const Color(0x36E9C88D),
          selectedIndex: _scheda,
          onDestinationSelected: (i) => setState(() => _scheda = i),
          destinations: [
            NavigationDestination(icon: Icon(Icons.auto_awesome, color: kOroVivo), label: tr('Le tue stelle')),
            NavigationDestination(icon: Icon(Icons.category_rounded, color: kOroVivo), label: tr('Per tema'), tooltip: tr('Costellazioni')),
            NavigationDestination(icon: Icon(Icons.collections_bookmark_rounded, color: kOroVivo), label: tr('Parole')),
          ],
      )),
    );
  }
}

/// Costellazioni complete (dicembre 2026): quando tutte le parole di un tema sono trovate, il
/// giocatore riceve 50 monete e il titolo «Custode · tema» da mettere nel profilo. Si controlla
/// all'apertura della Raccolta e del profilo.
Future<void> controllaCostellazioni(BuildContext context, Gioco g) async {
  final per = tavoleAttive(g)..remove('Varie');
  final m = Modi(g.progressi), ris = g.progressi.risolti;
  final sessione = (g.account.token, g.account.codice);
  for (final t in per.keys) {
    if (!context.mounted || sessione != (g.account.token, g.account.codice)) return;
    if (per[t]!.length < 3 || !per[t]!.every((e) => ris.contains(e.id))) continue;
    if (!await m.segnaCostellazione(t)) continue;
    if (sessione != (g.account.token, g.account.codice)) return;
    final premio = await PremioModo.riscuoti(g, 'costellazione', premioCostellazione, rif: t);
    if (!context.mounted || sessione != (g.account.token, g.account.codice)) return;
    await showDialog<void>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: const Color(0xFF141832),
        icon: atlanteAttivo ? SizedBox(height: 148, width: 235, child: QuadroAstrale(
          pagineAstrali(t,per[t]!,ris).last,scena:true)) : FiligranaPremio(completa: true, child: Container(
          height: 98,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            image: DecorationImage(image: AssetImage(kImgArte('carta_raccolta')), fit: BoxFit.cover),
            border: Border.all(color: kBordoOro)))),
        scrollable: true,
        title: Text(
          tr('Costellazione completa: {t}', {'t': nomeTema(t)}),
          style: serif(21),
          textAlign: TextAlign.center,
        ),
        content: Text(premio.avviso((n) => tr('Hai acceso tutte le {t} stelle.\n+{premioCostellazione} monete e il titolo «{t2}» per il profilo.', {'t': per[t]!.length, 'premioCostellazione': n, 't2': Modi.titoloCostellazione(t)})),
            textAlign: TextAlign.center, style: const TextStyle(color: kTesto, height: 1.4)),
        actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Splendido')))],
      ),
    );
  }
}

int get premioCostellazione => Listino.premio('costellazione', 50);
