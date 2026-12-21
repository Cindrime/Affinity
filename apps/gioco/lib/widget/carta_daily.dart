import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import 'scena_destinazione.dart';

/// Lo stesso stato del Daily negli ingressi Oggi, Modalità e Solo.
class CartaDaily extends StatelessWidget {
  final Gioco gioco;
  final VoidCallback apri;
  final bool inAttesa, catalogo;
  const CartaDaily(
      {super.key,
      required this.gioco,
      required this.apri,
      this.inAttesa = false,
      this.catalogo = false});

  static String get _completata =>
      tr('La parola di oggi è completata. Un nuovo enigma ti aspetta domani.');

  static String avvisoCompletamento(int serie) {
    if (serie <= 0) return _completata;
    final durata = tr('Serie attuale: {serieDaily} {testo}', {
      'serieDaily': serie,
      'testo': trN(serie, 'giorno', 'giorni'),
    });
    return '$_completata\n$durata';
  }

  @override
  Widget build(BuildContext context) {
    final iniziale = gioco.percorsoBloccato;
    final p = gioco.progressi;
    final fatta = !iniziale && p.dailyFatta(gioco.oggiDaily);
    final tema = gioco.temaDaily?.trim();
    final pronto = !iniziale && !fatta && !inAttesa;
    final descrizione = iniziale
        ? Gioco.avvisoPercorsoSolo
        : fatta
            ? _completata
            : tr('La stessa parola per tutti. Ogni giorno.') +
                (tema == null || tema.isEmpty
                    ? ''
                    : tr('\nQuesta settimana: {temaDaily}.',
                        {'temaDaily': tema}));
    return CartaDestinazione(
      titolo: catalogo ? 'DAILY' : tr('Daily'),
      arte: 'assets/grafica/sfondi/sfondo_daily.jpg',
      descrizione: descrizione,
      completata: fatta,
      icona: iniziale
          ? Icons.lock_outline_rounded
          : fatta
              ? Icons.check_circle_rounded
              : Icons.wb_twilight_rounded,
      accento: fatta ? const Color(0xFF8EE6B0) : kOro,
      sigillo: inAttesa && !fatta && !iniziale
          ? const AttesaCeleste(lato: 22)
          : null,
      azione: iniziale
          ? tr('Dopo il Solo')
          : fatta
              ? catalogo && p.serieDaily > 0
                  ? trN(
                      p.serieDaily,
                      'Completata · serie di {serieDaily} giorno',
                      'Completata · serie di {serieDaily} giorni',
                      {'serieDaily': p.serieDaily})
                  : tr('Completata')
              : inAttesa
                  ? tr('Caricamento…')
                  : tr('Gioca il Daily'),
      onTap: pronto ? apri : null,
    );
  }
}
