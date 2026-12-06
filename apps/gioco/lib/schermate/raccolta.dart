import 'package:flutter/material.dart';

import '../servizi/dati.dart';
import '../tema.dart';
import 'avventura.dart' show SchermataCostellazioni;
import 'costellazione_personale.dart';
import 'modalita.dart' show SchermataParole;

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
  Widget build(BuildContext context) {
    final g = widget.gioco;
    return Scaffold(
      backgroundColor: kInchiostro,
      body: IndexedStack(index: _scheda, children: [
        CostellazionePersonale(gioco: g),
        SchermataCostellazioni(gioco: g),
        SchermataParole(gioco: g),
      ]),
      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF14102C),
        indicatorColor: const Color(0x55E9C88D),
        selectedIndex: _scheda,
        onDestinationSelected: (i) => setState(() => _scheda = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.auto_awesome, color: kCiano), label: 'Le tue stelle'),
          NavigationDestination(icon: Icon(Icons.auto_awesome_rounded, color: kOro), label: 'Per tema'),
          NavigationDestination(icon: Icon(Icons.collections_bookmark_rounded, color: kOroChiaro), label: 'Parole'),
        ],
      ),
    );
  }
}
