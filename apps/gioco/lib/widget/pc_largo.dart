import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

import '../servizi/aspetto_remoto.dart';
import '../servizi/dati.dart' show Gioco;
import '../servizi/tema_festa.dart';
import '../tema.dart';
import 'particelle_festa.dart';
import 'movimento.dart';

/// Layout largo per il sito aperto da un computer (15/12/2026, Andrei: streamer e influencer giocano da PC).
///
/// Sul telefono il gioco resta la colonna di sempre. Nel browser di Windows, Mac e Linux, con la finestra
/// larga almeno [soglia] punti:
/// - lo sfondo del tema (Natale, Capodanno…) riempie tutto lo schermo;
/// - tutto è un po' più grande sugli schermi alti (fattore [zoom]), così si legge anche in una diretta;
/// - la Home usa tutta la larghezza (due colonne, menu in alto al posto della barra da telefono);
/// - le altre schermate stanno in una colonna centrale più comoda ([colonna] punti) sopra lo sfondo.
///
/// Interruttore admin «funzioni.pc_largo» (acceso di default): spento = la colonna da telefono di prima.
class PcLargo {
  PcLargo._();

  /// Larghezza minima della finestra (punti del browser) per il layout largo.
  static const soglia = 1000.0;

  /// Larghezza della colonna delle schermate che non hanno ancora una versione larga.
  static const colonna = 700.0;

  /// Nelle prove: forza il PC (true) o il telefono (false).
  static bool? perProva;

  static bool get abilitato {
    if (perProva == null && kIsWeb) {
      // anteprima dal link: cindrime.eu/gioco/?pc=largo la accende anche con l'interruttore spento,
      // ?pc=telefono la spegne (per confrontare)
      final scelta = Uri.base.queryParameters['pc'];
      if (scelta == 'telefono') return false;
      if (scelta == 'largo' && Gioco.suPc) return true;
    }
    return (perProva ?? Gioco.suPc) && AspettoRemoto.funzione('pc_largo');
  }

  static bool attivoPer(Size schermo) => abilitato && schermo.width >= soglia && schermo.height >= 520;

  /// Colonna delle schermate su telefono o tablet girato (la stessa larghezza di prima).
  static const colonnaGirato = 640.0;

  /// Telefono o tablet girato in orizzontale (sito aperto dal browser): la Home Celestial è larga anche lì.
  static bool giratoPer(Size schermo) => !(perProva ?? Gioco.suPc) && AspettoRemoto.funzione('celestial') &&
      schermo.width > schermo.height && schermo.width <= 1400;

  /// Ingrandimento sugli schermi alti: 1 fino a 900 punti di altezza, poi cresce (1080p → 1,2; 1440p → 1,6).
  static double zoom(Size schermo) => (schermo.height / 900).clamp(1.0, 1.6).toDouble();
}

/// Dice alle schermate se stanno nel layout largo da PC.
class LayoutPc extends InheritedWidget {
  final bool attivo;
  /// Telefono o tablet girato: la prima schermata è larga, le altre stanno nella colonna di sempre.
  final bool girato;
  const LayoutPc({super.key, required this.attivo, this.girato = false, required super.child});

  static bool di(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LayoutPc>()?.attivo ?? false;
  static bool giratoDi(BuildContext context) => context.dependOnInheritedWidgetOfExactType<LayoutPc>()?.girato ?? false;

  @override
  bool updateShouldNotify(LayoutPc oldWidget) => attivo != oldWidget.attivo || girato != oldWidget.girato;
}

/// Sfondo a tutto schermo dietro al gioco su PC: la scena della Home (o quella della festa), morbida e
/// scurita perché le immagini sono verticali, con la neve o i coriandoli della festa sopra.
///
/// La morbidezza viene dall'immagine caricata piccola e poi allargata ([cacheWidth]): niente sfocatura
/// calcolata a ogni fotogramma, quindi leggera anche sui PC senza scheda grafica.
class SfondoPc extends StatelessWidget {
  const SfondoPc({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: AspettoRemoto.versione,
        builder: (context, _, __) {
          final festa = TemaFesta.attivo;
          final scena = Aspetto.sfondo ?? festa?.immagine('scena_osservatorio') ?? kImgScena('osservatorio');
          return Stack(fit: StackFit.expand, children: [
            RepaintBoundary(child: Stack(fit: StackFit.expand, children: [
              const ColoredBox(color: kInchiostro),
              Image.asset(scena, key: ValueKey(scena), fit: BoxFit.cover, cacheWidth: 320,
                  filterQuality: FilterQuality.medium, gaplessPlayback: true,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              if ((Aspetto.tema ?? festa?.luce) case final tinta?)
                DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: const Alignment(0, -1.2),
                    radius: 1.3, colors: [tinta.withValues(alpha: .28), tinta.withValues(alpha: 0)]))),
              const DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
                begin: Alignment.topCenter, end: Alignment.bottomCenter,
                colors: [Color(0x8C0B0E22), Color(0xA6110F2A), Color(0xE0080915)], stops: [0, .55, 1]))),
              const DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(
                radius: 1.05, colors: [Color(0x00000000), Color(0x99050611)], stops: [.55, 1]))),
            ])),
            if (festa != null && festa.effetto.isNotEmpty && !MediaQuery.disableAnimationsOf(context))
              Positioned.fill(child: IgnorePointer(child: ParticelleFesta(
                  tipo: festa.effetto, colore: festa.colorePartic, accento: festa.accento))),
          ]);
        },
      );
}

/// Mette una schermata nella colonna centrale su PC. Con [larga] (o fuori dal layout largo) la lascia com'è.
/// La struttura dei widget è la stessa in entrambi i casi: allargando o stringendo la finestra la partita
/// in corso non si perde.
class ColonnaPc extends StatelessWidget {
  final bool larga;
  final Widget child;
  const ColonnaPc({super.key, this.larga = false, required this.child});

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final girato = LayoutPc.giratoDi(context);
    final attiva = !larga && (LayoutPc.di(context) || girato);
    final w = attiva ? math.min(girato ? PcLargo.colonnaGirato : PcLargo.colonna, mq.size.width) : mq.size.width;
    return Align(
      alignment: Alignment.topCenter,
      child: SizedBox(
        // spenta: tutto lo spazio che c'è, qualunque sia la misura dichiarata dallo schermo
        width: attiva ? w : double.infinity,
        height: attiva ? mq.size.height : double.infinity,
        child: DecoratedBox(
          decoration: attiva
              ? const BoxDecoration(boxShadow: [BoxShadow(color: Color(0xAA000000), blurRadius: 48, spreadRadius: 4)])
              : const BoxDecoration(),
          position: DecorationPosition.background,
          child: DecoratedBox(
            position: DecorationPosition.foreground,
            decoration: attiva
                ? const BoxDecoration(border: Border.symmetric(vertical: BorderSide(color: Color(0x55D5AF6A))))
                : const BoxDecoration(),
            // dentro la colonna le schermate si comportano come su un tablet (niente versione larga)
            child: MediaQuery(data: mq.copyWith(size: Size(w, mq.size.height)),
                child: LayoutPc(attivo: !attiva && LayoutPc.di(context), girato: !attiva && girato, child: child)),
          ),
        ),
      ),
    );
  }
}

/// Passaggio tra le schermate (lo stesso di sempre) che su PC mette ogni schermata nella colonna
/// centrale, tranne la prima (Home, benvenuto) che usa tutta la larghezza.
class TransizionePc extends PageTransitionsBuilder {
  const TransizionePc();
  static const _base = TransizioneScena();

  /// Nome di rotta per le schermate che hanno già la loro versione larga.
  static const larga = 'pc-largo';

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context, Animation<double> animation,
          Animation<double> secondaryAnimation, Widget child) =>
      _base.buildTransitions(route, context, animation, secondaryAnimation,
          ColonnaPc(larga: _larga(route, context), child: child));

  static bool _larga(PageRoute<dynamic> route, BuildContext context) {
    if (route.isFirst || route.settings.name == larga) return true;
    // telefono in piedi: nessuna colonna, inutile costruire la pagina per guardarla
    if (!LayoutPc.di(context) && !LayoutPc.giratoDi(context)) return true;
    // la Home arriva anche con pushReplacement dopo la prima partita guidata: lì non è ancora «la prima»
    if (route is! MaterialPageRoute) return false;
    final pagina = route.builder(context);
    return LayoutPc.giratoDi(context) ? pagina is PaginaLargaSempre : pagina is PaginaLargaPc;
  }
}

/// Segno delle schermate che hanno la loro versione larga su PC (usano tutta la larghezza).
abstract interface class PaginaLargaPc {}

/// Larga anche su telefono e tablet girati (la Home Celestial).
abstract interface class PaginaLargaSempre implements PaginaLargaPc {}

/// Contenuto di una schermata larga su PC: centrato e largo al massimo [massima] punti (così le righe non
/// diventano lunghissime). Sul telefono lascia tutto com'è.
class LarghezzaPc extends StatelessWidget {
  final double massima;
  final Widget child;
  const LarghezzaPc({super.key, this.massima = 1180, required this.child});

  /// Colonne di una griglia: [base] sul telefono, [pc] (di solito il doppio) nel layout largo.
  static int colonne(BuildContext context, int base, {int? pc}) => LayoutPc.di(context) ? (pc ?? base * 2) : base;

  @override
  Widget build(BuildContext context) => LayoutPc.di(context)
      ? Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: BoxConstraints(maxWidth: massima), child: child))
      : child;
}
