import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:shared_preferences/shared_preferences.dart';
import 'widget/vfx_cosmici.dart';
import 'widget/rosa_celeste.dart';
import 'widget/movimento.dart';
import 'widget/pc_largo.dart' show TransizionePc;
import 'servizi/lingua.dart';
import 'servizi/messaggio_servizio.dart';
import 'servizi/qualita_vfx.dart';
import 'servizi/ritmo.dart';
import 'servizi/grafica_nuova.dart';

export 'widget/celeste.dart';

part 'widget/comandi_celesti.dart';

/// Testo grande del telefono: oltre questa misura le scritte non crescono più (1,35× = «Molto grande» di iOS).
const testoMassimo = 1.35;

/// Palette condivisa tra app e web.
const kInchiostro = Color(0xFF09091A);
const kPannello = Color(0xFF171B34);
const kOro = Color(0xFFE9C88D);
const kOroChiaro = Color(0xFFFFF0C7);
const kOroTitolo = Color(0xFFFFEFC9);
const kSmorto = Color(0xFFCDCBE1);
const kCiano = Color(0xFF71E1F4);
const kViola = Color(0xFFA28BFF);
const kTesto = Color(0xFFF8F3FF);
const kBordoOro = Color(0x99B68B57);
const kBordoTasto = Color(0xA8898DB7);

// compatibilità con i nomi usati nelle altre schermate
const kNotte = kInchiostro;
const kAzzurro = kCiano;
const kArancio = Color(0xFFF6C76C);

const _angoliComando = BorderRadius.all(Radius.circular(14));
const _angoliScheda = BorderRadius.all(Radius.circular(16));
const _spazioPannello = 14.0;
const _durataCambioSfondo = Duration(milliseconds: 650);
const _durataIngressoPannello = Duration(milliseconds: 230);

const kImgSfondo = 'assets/grafica/arte/orizzonte.webp';
const kImgNebulosa = 'assets/grafica/sfondi/sfondo_nebulosa.jpg';

DecorationImage immagineNebulosa({Color tinta = const Color(0x921C1542)}) => DecorationImage(
      image: const AssetImage(kImgNebulosa),
      fit: BoxFit.cover,
      colorFilter: ColorFilter.mode(tinta, BlendMode.srcATop),
    );

/// Idea 10: modalità notte — colori più caldi e più scuri, meno luce blu. «auto» = dalle 22 alle 7.
class Notte {
  static final modo = ValueNotifier<String>('spenta');
  static SharedPreferences? _p;
  static void carica(SharedPreferences p) {
    _p = p;
    modo.value = p.getString('affinity-notte') ?? 'spenta';
  }

  static Future<void> imposta(String m) async {
    modo.value = m;
    await _p?.setString('affinity-notte', m);
  }

  static bool get attiva {
    if (modo.value == 'accesa') return true;
    if (modo.value != 'auto') return false;
    final h = DateTime.now().hour;
    return h >= 22 || h < 7;
  }

  /// Toglie gran parte del blu e abbassa un po' la luce.
  static const filtro = ColorFilter.matrix([
    .92, 0, 0, 0, 0, //
    0, .78, 0, 0, 0, //
    0, 0, .52, 0, 0, //
    0, 0, 0, 1, 0,
  ]);
}

/// Aspetto scelto nel negozio: la trama dell'orbe e lo sfondo di tutte le schermate.
class Aspetto {
  static String orbe = kImgSfondo;
  static String? sfondo;

  /// Tema (Studio 6): una luce del colore scelto sopra il cosmo. Sfera: il colore dell'orbe Gioca.
  static Color? tema, sfera;
}
String kImgArte(String nome) => 'assets/grafica/arte/$nome.webp';

/// Scene che in arte/ hanno solo una miniatura: come sfondo a tutto schermo usano
/// la versione grande in sfondi/, altrimenti su iPhone si vedono sfocate.
const _scenaGrande = {'passaporto', 'trofei', 'avventura', 'carte', 'castello', 'neurale'};
String kImgScena(String nome) {
  final nuova = _sceneNuove[nome];
  if (nuova != null) return GraficaNuova.o('assets/grafica/sfondi/${nuova.$1}', kImgScena(nuova.$2));
  return _scenaGrande.contains(nome) ? 'assets/grafica/sfondi/scena_$nome.webp' : kImgArte(nome);
}

/// Grafica nuova: sfondi propri di alcune schermate. Se l'immagine non c'è nella build si usa la scena di prima.
const _sceneNuove = <String, (String, String)>{
  'accesso': ('sfondo_accesso.jpg', 'osservatorio'),
  'daily': ('sfondo_daily.jpg', 'osservatorio'),
  'lega': ('sfondo_lega.jpg', 'trofei'),
  'stagione': ('sfondo_salita_grado.jpg', 'trofei'),
  'profilo': ('sfondo_profilo.jpg', 'passaporto'),
  'torneo': ('sfondo_torneo.jpg', 'anfiteatro'),
  'party': ('sfondo_party.jpg', 'lanterne'),
};
String kImgPersonaggio(String id, String posa) => 'assets/grafica/personaggi/${id}_$posa.png';

/// Titoli incisi su fondali illustrati.
TextStyle serif(double size, {Color color = kOroTitolo, double spacing = .035, FontWeight weight = FontWeight.w700}) => TextStyle(
      fontFamily: 'AffinitySerif',
      fontFamilyFallback: ['Times New Roman', 'serif'],
      fontSize: size,
      fontWeight: weight,
      color: color,
      // cifre moderne: quelle antiche del carattere fanno leggere «1,54» come «I,54»
      fontFeatures: const [FontFeature.liningFigures()],
      // Celestial: titoli raccolti. La spaziatura larga delle vecchie incisioni non si usa più.
      letterSpacing: spacing.abs() > .3 ? spacing : size * math.min(spacing, -.012),
      shadows: const [Shadow(color: Color(0xD5070918), blurRadius: 4, offset: Offset(0, 1))],
    );

final temaAffinity = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kInchiostro,
  colorScheme: const ColorScheme.dark(
    primary: kOro, onPrimary: kInchiostro, secondary: kViola,
    surface: kPannello, onSurface: kTesto, onSurfaceVariant: kSmorto,
    surfaceContainer: Color(0xFF1E2340), surfaceContainerHigh: Color(0xFF272B49),
    outline: Color(0xFF9396B9), error: Color(0xFFFFAC9F),
  ),
  useMaterial3: true,
  focusColor: const Color(0x5071E1F4),
  hoverColor: const Color(0x1DFFE4AF),
  highlightColor: const Color(0x21FFE4AF),
  disabledColor: const Color(0xFF9695AC),
  segmentedButtonTheme: SegmentedButtonThemeData(
    style: ButtonStyle(
      backgroundColor: WidgetStateProperty.resolveWith((stati) =>
          stati.contains(WidgetState.disabled) ? const Color(0x80212A44)
          : stati.contains(WidgetState.selected) ? const Color(0xFFF7D190)
          : const Color(0xED090E28)),
      foregroundColor: WidgetStateProperty.resolveWith((stati) =>
          stati.contains(WidgetState.disabled) ? const Color(0xFFB7B6CC)
          : stati.contains(WidgetState.selected) ? const Color(0xFF20142E)
          : kTesto),
      side: WidgetStateProperty.resolveWith((stati) => BorderSide(
          color: stati.contains(WidgetState.focused) ? kCiano : const Color(0x9CE1BC7D),
          width: stati.contains(WidgetState.focused) ? 1.8 : 1)),
      shape: const WidgetStatePropertyAll(StadiumBorder()),
    ),
  ),
  sliderTheme: const SliderThemeData(
    trackHeight: 3, activeTrackColor: kOro, inactiveTrackColor: Color(0xFF626787),
    thumbShape: _CursoreAstrale(), overlayColor: Color(0x228FEAFF)),
  switchTheme: SwitchThemeData(
    thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? null :
      s.contains(WidgetState.selected) ? const Color(0xFF201831) : const Color(0xFFE6E9FF)),
    trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? null :
      s.contains(WidgetState.selected) ? const Color(0xFFFFDB9A) : const Color(0xFF45496B)),
    trackOutlineColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.disabled) ? null :
      s.contains(WidgetState.selected) ? const Color(0xFFFFEDC7) : const Color(0xFF8B90B4)),
    trackOutlineWidth: const WidgetStatePropertyAll(1)),
  scrollbarTheme: ScrollbarThemeData(
    radius: const Radius.circular(8),
    thickness: const WidgetStatePropertyAll(4),
    thumbColor: WidgetStateProperty.resolveWith((stati) =>
      stati.contains(WidgetState.dragged) || stati.contains(WidgetState.hovered)
          ? kOroChiaro : const Color(0x99BCB8DE)),
  ),
  dividerTheme: const DividerThemeData(color: Color(0x40E1C287), thickness: 1),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      // anche sul telefono: girato in orizzontale le schermate restano nella colonna di sempre
      TargetPlatform.android: TransizionePc(),
      TargetPlatform.iOS: TransizionePc(),
      // computer: stesso passaggio, ma sul sito largo le schermate stanno in una colonna centrale
      TargetPlatform.macOS: TransizionePc(),
      TargetPlatform.windows: TransizionePc(),
      TargetPlatform.linux: TransizionePc(),
    },
  ),
  textSelectionTheme: const TextSelectionThemeData(cursorColor: kCiano, selectionColor: Color(0x6671E1F4), selectionHandleColor: kCiano),
  snackBarTheme: const SnackBarThemeData(
    backgroundColor: Color(0xFF202841), elevation: 8,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      side: BorderSide(color: Color(0x668D90B5)),
    ),
    actionTextColor: kCiano, contentTextStyle: TextStyle(fontFamily: 'AffinitySans', color: kTesto, height: 1.35)),
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFF14182F), surfaceTintColor: Colors.transparent,
    elevation: 10, shadowColor: const Color(0x99050917),
    barrierColor: const Color(0xB2080A1B),
    actionsPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(22)), side: BorderSide(color: kBordoOro)),
    titleTextStyle: serif(22, color: kOroChiaro), contentTextStyle: const TextStyle(fontSize: 15, fontFamily: 'AffinitySans', color: kTesto, height: 1.4)),
  tooltipTheme: TooltipThemeData(decoration: BoxDecoration(color: const Color(0xFF22263D),
    borderRadius: BorderRadius.circular(8), border: Border.all(color: kBordoOro)),
    textStyle: const TextStyle(fontFamily: 'AffinitySans', color: kTesto, fontSize: 13)),
  bottomSheetTheme: const BottomSheetThemeData(
    backgroundColor: Color(0xFF11152D), surfaceTintColor: Colors.transparent,
    dragHandleColor: Color(0xFFE0C999),
    modalBarrierColor: Color(0xB2080A1B),
    dragHandleSize: Size(40, 4),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      side: BorderSide(color: Color(0x59E1C287)))),

  listTileTheme: const ListTileThemeData(iconColor: kOro, textColor: kTesto, selectedColor: kCiano),
  popupMenuTheme: const PopupMenuThemeData(
    color: Color(0xFF171B34), surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: _angoliComando, side: BorderSide(color: kBordoOro)),
  ),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: Color(0xFFF0C98A), linearTrackColor: Color(0x85555978), linearMinHeight: 6,
    borderRadius: BorderRadius.all(Radius.circular(30)),
    circularTrackColor: Color(0x40E1C287), strokeCap: StrokeCap.round),
  tabBarTheme: const TabBarThemeData(
    labelColor: Color(0xFFFFDFA0), unselectedLabelColor: Color(0xFFC5CCE6),
    indicatorColor: Color(0xFFFFDFA0), dividerColor: Color(0x59E1C287), indicatorSize: TabBarIndicatorSize.tab,
    indicator: BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFFFFDFA0), width: 2)),
      gradient: LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter, colors: [Color(0x40E7B66C), Color(0x00E7B66C)])),
    labelStyle: TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w800),
    unselectedLabelStyle: TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w700)),
  expansionTileTheme: const ExpansionTileThemeData(
    iconColor: kOroChiaro, collapsedIconColor: kOro, textColor: kOroChiaro,
    collapsedTextColor: kTesto, shape: Border(), collapsedShape: Border()),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    foregroundColor: kOroChiaro,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    scrolledUnderElevation: 0,
    titleTextStyle: TextStyle(fontFamily: 'AffinitySerif', fontFeatures: [FontFeature.liningFigures()], fontSize: 23,
      fontWeight: FontWeight.w700, color: kOroTitolo),
    iconTheme: IconThemeData(color: kOroChiaro),
    actionsIconTheme: IconThemeData(color: kOroChiaro),
  ),
  cardTheme: CardThemeData(
    color: Color(0xFF161A35),
    surfaceTintColor: Colors.transparent,
    elevation: 3,
    shadowColor: Color(0x88040512),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(17)),
      side: BorderSide(color: Color(0x59E1C287)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: Color(0xFFFFDB9A),
      foregroundColor: Color(0xFF201831),
      disabledBackgroundColor: const Color(0xFF343651),
      disabledForegroundColor: const Color(0xFFC9C6DA),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: _angoliComando),
      side: const BorderSide(color: Color(0xFFFFEDC7), width: 1),
      textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: .2),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: const Color(0xFFFFEBC5),
      backgroundColor: const Color(0xE81B1E3E),
      minimumSize: const Size(48, 47),
      textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 15, fontWeight: FontWeight.w700),
      side: const BorderSide(color: Color(0x73E1C287)),
      shape: RoundedRectangleBorder(borderRadius: _angoliComando),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: const Color(0xFFFFDFA0),
      textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 14.5, fontWeight: FontWeight.w700),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xDF090F28),
    floatingLabelStyle: WidgetStateTextStyle.resolveWith((stati) => TextStyle(
      fontFamily: 'AffinitySans', fontWeight: FontWeight.w700,
      color: stati.contains(WidgetState.error) ? const Color(0xFFFFAC9F)
          : stati.contains(WidgetState.focused) ? const Color(0xFFFFDFA0) : kSmorto)),
    labelStyle: const TextStyle(color: kSmorto),
    errorMaxLines: 5,
    errorStyle: const TextStyle(color: Color(0xFFFFBCAC), fontWeight: FontWeight.w600, height: 1.35),
    errorBorder: OutlineInputBorder(borderRadius: _angoliComando,
      borderSide: const BorderSide(color: Color(0xFFE38E86))),
    focusedErrorBorder: OutlineInputBorder(borderRadius: _angoliComando,
      borderSide: const BorderSide(color: Color(0xFFFFBCAC), width: 1.5)),
    hintStyle: const TextStyle(color: Color(0xFFA7AFCE)),
    contentPadding: const EdgeInsets.symmetric(horizontal: _spazioPannello, vertical: 12),
    border: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: Color(0x8A9DAEE0))),
    enabledBorder: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: Color(0x8A9DAEE0))),
    focusedBorder: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: Color(0xFFFFDFA0), width: 1.5)),
  ),
  chipTheme: ChipThemeData(
    backgroundColor: const Color(0xE8141834),
    selectedColor: const Color(0xFFFFDB9A),
    showCheckmark: false,
    shape: const StadiumBorder(),
    labelStyle: TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w700,
      color: WidgetStateColor.resolveWith((s) => s.contains(WidgetState.selected) ? const Color(0xFF201831) : kTesto)),
    side: const BorderSide(color: Color(0x66E1C287)),
  ),
  fontFamily: 'AffinitySans',
  fontFamilyFallback: const ['NotoColorEmoji'],
  textTheme: const TextTheme().apply(bodyColor: kTesto, displayColor: kTesto),
);

/// Colore dell'affinità come nel web: viola freddo → oro caldo → verde-oro a 100.
Color coloreAffinita(double p) {
  if (p >= 100) return const Color(0xFF66E9AE);
  if (p >= 75) return kArancio;
  if (p >= 40) return const Color(0xFFAD96FC);
  return const Color(0xFFA8BCE8);
}

String formattaPct(double p) => '${Lingua.decimale(p, 2)}%';

/// Sfondo: cielo stellato con bagliori viola e l'orizzonte luminoso in basso.
class Cosmo extends StatelessWidget {
  final Widget child;
  final String scena;
  final bool lettura, sfondoAnimato;
  final double opacita, intensitaNebulosa;
  final Color? accento;
  /// Sfondo scaricato (per esempio quello di un caso Detective fatto da Mira): se c'è, prende il posto della scena.
  final ImageProvider? immagine;
  /// Temi delle feste: immagine di sfondo e luce colorata al posto di quelle di sempre (lo sfondo e il
  /// tema scelti dal giocatore nel negozio vincono comunque).
  final String? sfondo;
  final Color? luce;
  const Cosmo({super.key, required this.child, this.scena = 'affinity_universo', this.lettura = false, this.sfondoAnimato = true, this.opacita = .65, this.intensitaNebulosa = .25, this.accento, this.immagine, this.sfondo, this.luce});
  @override
  Widget build(BuildContext context) => Stack(fit: StackFit.expand, children: [
        RepaintBoundary(child: Stack(fit: StackFit.expand, children: [
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF11173C), Color(0xFF231643), kInchiostro],
              stops: [0, .55, 1],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: Alignment(.72, -.6), radius: .9, colors: [Color(0x88473C9C), Color(0x00473C9C)]),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(center: Alignment(-.76, .06), radius: .8, colors: [Color(0x774C257F), Color(0x004C257F)]),
          ),
        ),
        if (immagine != null)
          Image(image: immagine!, fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true,
            errorBuilder: (_, __, ___) => Image.asset(Aspetto.sfondo ?? sfondo ?? kImgScena(scena), fit: BoxFit.cover, alignment: Alignment.topCenter))
        else
          // quando lo sfondo cambia (es. le tre scene della pagina di benvenuto) sfuma invece di saltare
          AnimatedSwitcher(
            duration: movimentoRidotto(context) || !sfondoAnimato ? Duration.zero : _durataCambioSfondo,
            layoutBuilder: (attuale, prima) => Stack(fit: StackFit.expand, children: [...prima, if (attuale != null) attuale]),
            child: Image.asset(Aspetto.sfondo ?? sfondo ?? kImgScena(scena), key: ValueKey(Aspetto.sfondo ?? sfondo ?? scena),
              fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => const SizedBox.expand()),
          ),
        if ((Aspetto.tema ?? luce) case final tinta?)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  center: const Alignment(0, -1.1), radius: 1.25, colors: [tinta.withValues(alpha: .30), tinta.withValues(alpha: 0)]),
            ),
          ),
        // Celestial: la scena si legge in alto e sfuma nel blu notte, dove stanno testi e comandi
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0x80080A1F), const Color(0x5C0D0E25), Color.lerp(const Color(0xA3090C21),
            const Color(0xD0090C21), opacita.clamp(0, 1).toDouble())!, const Color(0xF2080B22)],
          stops: const [0, .2, .65, 1]))),
        if (intensitaNebulosa > 0)
          CustomPaint(painter: _Stelle(intensitaNebulosa.clamp(0, 1).toDouble() * .5)),
        if (sfondoAnimato) NebulosaViva(accento: accento, scena: scena),
        if (lettura) const DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0x19161131), Color(0x80110F29), Color(0x80100E21), Color(0x40131128)],
            stops: [0, .28, .73, 1]))),
        ])),
        child,
      ]);
}

class _Stelle extends CustomPainter {
  final double intensita;
  const _Stelle(this.intensita);
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final p = Paint();
    for (var i = 0; i < 140; i++) {
      final x = r.nextDouble() * size.width, y = r.nextDouble() * size.height;
      final a = .25 + r.nextDouble() * .6;
      p.color = Color.fromRGBO(220, 215, 255, a * intensita);
      canvas.drawCircle(Offset(x, y), r.nextDouble() < .1 ? 1.4 : .7, p);
    }
    // qualche linea di costellazione, come nel web
    p
      ..color = Color.fromRGBO(185, 178, 223, .13 * intensita)
      ..strokeWidth = .7;
    final punti = [for (var i = 0; i < 10; i++) Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * .45)];
    for (var i = 0; i < punti.length - 1; i += 2) {
      canvas.drawLine(punti[i], punti[i + 1], p);
    }
  }

  @override
  bool shouldRepaint(_Stelle oldDelegate) => oldDelegate.intensita != intensita;
}

/// La scena viene dipinta una volta sola da Cosmo. Una superficie scura e
/// un filo di luce separano ogni scheda dallo sfondo senza duplicare la foto.
class Pannello extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double raggio;
  final bool opaco;
  const Pannello({super.key, required this.child, this.padding = const EdgeInsets.all(_spazioPannello), this.margin = EdgeInsets.zero, this.raggio = 20, this.opaco = false});

  @override
  Widget build(BuildContext context) {
    final contrasto = MediaQuery.maybeHighContrastOf(context) ?? false;
    final fermo = (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        (MediaQuery.maybeAccessibleNavigationOf(context) ?? false) ||
        GraficaVfx.qualita.value == QualitaVfx.eco;
    final scheda = Container(
      margin: margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(raggio),
        // Celestial: pannello notte con un velo di luce in alto a sinistra
        border: Border.all(color: contrasto ? kOro : const Color(0x59E1C287)),
        gradient: LinearGradient(
          begin: Alignment.topLeft, end: Alignment.bottomRight,
          colors: opaco || contrasto
              ? const [Color(0xFF1A1E38), Color(0xFF141832), Color(0xFF141832)]
              : const [Color(0xF01A1E38), Color(0xED141832), Color(0xED141832)],
          stops: const [0, .6, 1],
        ),
        boxShadow: fermo ? null : const [
          BoxShadow(color: Color(0x33030616), blurRadius: 15, offset: Offset(0, 5)),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
    if (fermo) return scheda;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 3, end: 0),
      duration: _durataIngressoPannello,
      curve: Curves.easeOutCubic,
      builder: (_, y, child) => Transform.translate(offset: Offset(0, y), child: child),
      child: scheda,
    );
  }
}

/// Pulsante principale dorato del web.
class PulsanteOro extends StatelessWidget {
  final String testo;
  final VoidCallback? onTap;
  final double altezza;
  final double dimensione;
  const PulsanteOro(this.testo, {super.key, this.onTap, this.altezza = 48, this.dimensione = 15});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .5 : 1,
        child: Semantics(container: true, button: true, enabled: onTap != null, child: SuperficieTattile(
            borderRadius: _angoliComando,
            highlightColor: const Color(0x30200D03),
            hoverColor: const Color(0x30FFFFFF),
            focusColor: const Color(0x45FFFFFF),
            onTap: onTap,
            child: Ink(
              height: altezza,
              decoration: BoxDecoration(
                borderRadius: _angoliComando,
                border: Border.all(color: const Color(0xFFFFEDB7)),
                gradient: const LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF1CE), Color(0xFFFFDB9A), Color(0xFFE6B56F)],
                    stops: [0, .48, 1]),
                boxShadow: const [BoxShadow(color: Color(0x29F2B867), blurRadius: 14, offset: Offset(0, 3)), BoxShadow(color: Color(0xA8030217), blurRadius: 5, offset: Offset(0, 1))],
              ),
              // una riga sola: con lingue lunghe o testo grande la scritta si stringe invece di andare a capo
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(testo, maxLines: 1,
                        style: TextStyle(color: const Color(0xFF23172A), fontFamily: 'AffinitySans', letterSpacing: .2, fontWeight: FontWeight.w800, fontSize: dimensione)),
                  ),
                ),
              ),
            ),
        )),
      );
}

/// Una montatura in smalto per i glifi dei comandi e degli stati di pagina.
class IconaAffinity extends StatelessWidget {
  final IconData icona;
  final Color colore;
  final double lato;
  const IconaAffinity(this.icona, {super.key,this.colore=kOroChiaro,this.lato=26});
  @override
  Widget build(BuildContext context) => Container(
    width:lato,height:lato,alignment:Alignment.center,
    decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:const Color(0x66E8CCB8)),
      gradient:const RadialGradient(center:Alignment(0,-.5),radius:.9,
        colors:[Color(0xFF39305A),Color(0xFF101631)])),
    child:Icon(icona,size:lato*(lato > 34 ? .52 : .68),color:colore));
}

class MedagliaPodio extends StatelessWidget {
  final int posto;
  final double lato;
  const MedagliaPodio(this.posto,{super.key,this.lato=30});
  @override
  Widget build(BuildContext context) {
    final indice = posto - 1;
    final metallo = const ['oro', 'argento', 'bronzo'][indice];
    final etichetta = switch (Lingua.codice.value) {
      'en' => const ['First place', 'Second place', 'Third place'][indice],
      'fr' when posto == 1 => 'Première place',
      _ => tr('{posto}° posto', {'posto': posto}),
    };
    return Image.asset(
      'assets/grafica/medaglie/medaglia_stagione_$metallo.webp',
      width: lato,
      height: lato,
      cacheWidth: (lato * MediaQuery.devicePixelRatioOf(context)).ceil(),
      semanticLabel: etichetta,
    );
  }
}

/// Pulsante secondario: viola scuro con bordo, come «Indizio · Rivela · Salta» nel web.
class PulsanteScuro extends StatelessWidget {
  final IconData icona;
  final String testo;
  final VoidCallback? onTap;
  final bool evidenziato;
  final String? dettaglio;
  const PulsanteScuro({super.key, required this.icona, required this.testo, this.onTap, this.evidenziato = false, this.dettaglio});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .45 : 1,
        child: SuperficieTattile(
            borderRadius: _angoliScheda,
            onTap: onTap,
            child: Ink(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
                  colors: evidenziato ? const [Color(0xFF334F66), Color(0xFF282347)]
                    : const [Color(0xFF212F4B), Color(0xFF181B34)]),
                borderRadius: _angoliScheda,
                border: Border.all(color: evidenziato ? kOro : const Color(0xFF61759D), width: evidenziato ? 1.5 : 1),
              ),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                IconaAffinity(icona,colore:evidenziato ? kOroChiaro : kCiano,lato:24),
                const SizedBox(height: 3),
                // «Überspringen» si stringe invece di spezzarsi in «Überspringe-n»
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(testo, maxLines: 1,
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600, color: evidenziato ? kOroChiaro : const Color(0xFFD7D0F5))),
                  ),
                ),
                if (dettaglio != null)
                  Text(dettaglio!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, height: 1.15, color: kTesto)),
              ]),
            ),
        ),
      );
}

class TitoloIllustrato extends StatelessWidget {
  final String titolo, arte;
  const TitoloIllustrato(this.titolo, {super.key, required this.arte});

  @override
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 60),
    margin: const EdgeInsets.only(top: 14, bottom: 8),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(borderRadius: _angoliComando,
      border: Border.all(color: kBordoOro), color: kInchiostro),
    child: Stack(alignment: Alignment.centerLeft, children: [
      Positioned.fill(child: Image.asset(kImgArte(arte), fit: BoxFit.cover, alignment: const Alignment(.45, -.25))),
      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
        gradient: LinearGradient(colors: [Color(0xFA11132D), Color(0xDF1D1835), Color(0x5511132D)],
          stops: [0, .48, 1])))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Semantics(header: true, child: Text(titolo, style: serif(20, spacing: .025)))),
    ]),
  );
}

/// La testata di pagina Celestial: una fascia notte che tocca i bordi dello schermo e passa sotto l'ora,
/// con il filetto dorato e i comandi tondi.
class TestataScena extends StatelessWidget {
  final String arte;
  final Widget child;
  const TestataScena({super.key, required this.arte, required this.child});

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _FasciaNotte(MediaQuery.sizeOf(context).width < 620 ? 40 : 0, MediaQuery.viewPaddingOf(context).top + 60),
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 60, minWidth: double.infinity),
      child: IconButtonTheme(
        data: IconButtonThemeData(style: IconButton.styleFrom(
          foregroundColor: const Color(0xFFFFEBC5),
          backgroundColor: const Color(0xE81D2041),
          padding: EdgeInsets.zero,
          shape: const _Tondo(),
          fixedSize: const Size(56, 44), minimumSize: const Size(56, 44))),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 1, vertical: 8),
          child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: child))),
    ),
  );
}

class _FasciaNotte extends CustomPainter {
  final double lati, sopra;
  const _FasciaNotte(this.lati, this.sopra);
  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTRB(-lati, lati == 0 ? 0 : -sopra, size.width + lati, size.height);
    canvas.drawRect(r, Paint()..shader = const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight,
      colors: [Color(0xE6121431), Color(0xC70A1028)]).createShader(r));
    canvas.drawLine(r.bottomLeft, r.bottomRight, Paint()..color = const Color(0x59E1C287));
  }
  @override
  bool shouldRepaint(_FasciaNotte old) => old.lati != lati || old.sopra != sopra;
}

/// Un cerchio di 41 punti al centro di una zona di tocco più larga: lascia respiro al titolo accanto.
class _Tondo extends OutlinedBorder {
  const _Tondo({super.side = const BorderSide(color: Color(0x59E1C287))});
  Rect _cerchio(Rect r) => Rect.fromCircle(center: r.center, radius: math.min(20.5, r.shortestSide / 2));
  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) => Path()..addOval(_cerchio(rect).deflate(side.width));
  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) => Path()..addOval(_cerchio(rect));
  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) =>
      canvas.drawOval(_cerchio(rect).deflate(side.width / 2), side.toPaint());
  @override
  _Tondo copyWith({BorderSide? side}) => _Tondo(side: side ?? this.side);
  @override
  ShapeBorder scale(double t) => _Tondo(side: side.scale(t));
  @override
  bool operator ==(Object other) => other is _Tondo && other.side == side;
  @override
  int get hashCode => side.hashCode;
}

/// Un messaggio unico per accesso, attesa o raccolte ancora vuote.
class MessaggioScena extends StatelessWidget {
  final Widget child;
  final IconData icona;
  const MessaggioScena({super.key, required this.child, this.icona = Icons.auto_stories_outlined});
  @override
  Widget build(BuildContext context) => Center(child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 450),
    child: Pannello(opaco: true, margin: const EdgeInsets.symmetric(horizontal: _spazioPannello, vertical: 8),
      child: Row(children: [
        RosaCeleste(lato: 30, accento: kOro, simbolo: Icon(icona, size: 16, color: kOroChiaro)),
        const SizedBox(width: _spazioPannello), Expanded(child: child),
      ]))));
}

class ErroreCaricamento extends StatelessWidget {
  final String messaggio;
  final VoidCallback riprova;
  const ErroreCaricamento(this.messaggio, {super.key, required this.riprova});

  // Il dettaglio di Account resta disponibile alla diagnostica e a RipresaLettura.
  String get _testo => messaggio.trim().isEmpty
      ? tr('Nessuna connessione con il server. Riprova tra poco.')
      : messaggioServizio(messaggio);

  @override
  Widget build(BuildContext context) => MessaggioScena(
    icona: Icons.cloud_off_outlined,
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Semantics(liveRegion: true, child: Text(_testo, style: const TextStyle(color: kTesto, height: 1.4))),
      TextButton.icon(onPressed: riprova, icon: const Icon(Icons.refresh), label: Text(tr('Riprova'))),
    ]),
  );
}

(String, Color) temperaturaAffinita(double p) => switch (p) {
        >= 90 => (tr('Bollente!'), const Color(0xFFFF876B)),
        >= 75 => (tr('Caldissimo'), const Color(0xFFFF8A3C)),
        >= 60 => (tr('Caldo'), const Color(0xFFFFB347)),
        >= 45 => (tr('Fuocherello'), kArancio),
        >= 25 => (tr('Fresco'), const Color(0xFF9FD8F0)),
        _ => (tr('Freddo'), const Color(0xFF71C8F4)),
      };

/// Testo che va a capo solo tra una parola e l'altra: se una parola da sola non ci sta
/// (tedesco, testo grande), la scritta si rimpicciolisce invece di spezzarla («Wochenpunkt-e»).
class ParoleIntere extends StatelessWidget {
  final String testo;
  final TextStyle stile;
  final TextAlign allineamento;
  final int? righe;
  const ParoleIntere(this.testo, {super.key, required this.stile, this.allineamento = TextAlign.center, this.righe});

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        var finale = DefaultTextStyle.of(context).style.merge(stile);
        if (box.maxWidth.isFinite && box.maxWidth > 0) {
          final scala = MediaQuery.textScalerOf(context);
          var larga = 0.0;
          for (final p in testo.split(RegExp(r'\s+'))) {
            if (p.isEmpty) continue;
            final tp = TextPainter(text: TextSpan(text: p, style: finale), textDirection: TextDirection.ltr, textScaler: scala, maxLines: 1)
              ..layout();
            larga = math.max(larga, tp.width);
            tp.dispose();
          }
          if (larga > box.maxWidth) finale = finale.copyWith(fontSize: (finale.fontSize ?? 14) * box.maxWidth / larga * .97);
        }
        return Text(testo, style: finale, textAlign: allineamento, maxLines: righe, overflow: righe == null ? null : TextOverflow.ellipsis);
      });
}

/// Colonna di una finestra che sale dal basso: se col testo grande o su iPhone piccolo non ci sta,
/// scorre invece di tagliare le ultime righe (prova delle finestre, dicembre 2026).
/// Va con `isScrollControlled: true` e `useSafeArea: true` in showModalBottomSheet.
class ColonnaFinestra extends StatelessWidget {
  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;
  const ColonnaFinestra({super.key, required this.children, this.crossAxisAlignment = CrossAxisAlignment.center});
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .88),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: crossAxisAlignment, children: children)),
      );
}

/// VoiceOver legge [testo] senza che il giocatore debba cercarlo sullo schermo (esito di una mossa).
void annuncia(BuildContext context, String testo) {
  if (!context.mounted) return;
  SemanticsService.sendAnnouncement(View.of(context), testo, Directionality.of(context));
}

/// Una scritta che VoiceOver legge da sola ogni volta che cambia (messaggi dei minigiochi).
class TestoAnnunciato extends StatefulWidget {
  final String testo;
  final TextStyle? style;
  final TextAlign? textAlign;
  const TestoAnnunciato(this.testo, {super.key, this.style, this.textAlign});
  @override
  State<TestoAnnunciato> createState() => _TestoAnnunciatoState();
}

class _TestoAnnunciatoState extends State<TestoAnnunciato> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => annuncia(context, widget.testo));
  }

  @override
  void didUpdateWidget(TestoAnnunciato vecchio) {
    super.didUpdateWidget(vecchio);
    if (vecchio.testo != widget.testo) annuncia(context, widget.testo);
  }

  @override
  Widget build(BuildContext context) => Text(widget.testo, style: widget.style, textAlign: widget.textAlign);
}

/// G2 · Scala tipografica di Allusive: cinque misure al posto delle cifre scritte a mano.
/// Nessun testo per il giocatore scende sotto [minima] (prima c'erano scritte a 9,5–10,5 punti).
abstract final class Scala {
  static const titolo = 22.0;
  static const sottotitolo = 17.0;
  static const corpo = 15.0;
  static const nota = 12.5;
  static const minima = 11.0;
}

Future<bool> confermaAzioneDistruttiva(BuildContext context, {
  required String titolo, required String dettaglio, required String conferma,
}) async {
  final scelta = await showDialog<bool>(
    context: context,
    builder: (c) => AlertDialog(
      scrollable: true,
      title: Text(titolo, style: serif(20)),
      content: Text(dettaglio, style: const TextStyle(color: kSmorto)),
      actions: [
        TextButton(autofocus: true, onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
        TextButton(onPressed: () => Navigator.pop(c, true),
            child: Text(conferma, style: const TextStyle(color: Color(0xFFFF7A7A)))),
      ],
    ),
  );
  return scelta == true;
}
