import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show SemanticsService;
import 'package:shared_preferences/shared_preferences.dart';
import 'widget/vfx_cosmici.dart';
import 'widget/pc_largo.dart' show TransizionePc;
import 'servizi/lingua.dart';
import 'servizi/grafica_nuova.dart';

/// Testo grande del telefono: oltre questa misura le scritte non crescono più (1,35× = «Molto grande» di iOS).
const testoMassimo = 1.35;

/// Stile del gioco web Allusive «Costellazione», ripreso tale e quale.
const kInchiostro = Color(0xFF09091A);
const kPannello = Color(0xFF221946);
const kOro = Color(0xFFE9C88D);
const kOroChiaro = Color(0xFFFFF0C7);
const kOroTitolo = Color(0xFFFFEFC9);
const kSmorto = Color(0xFFC0BBDA);
const kCiano = Color(0xFF71E1F4);
const kViola = Color(0xFFA28BFF);
const kTesto = Color(0xFFF8F3FF);
const kBordoOro = Color(0x99B68B57);
const kBordoTasto = Color(0x808E6E9A);

// compatibilità con i nomi usati nelle altre schermate
const kNotte = kInchiostro;
const kAzzurro = kCiano;
const kArancio = Color(0xFFF6C76C);

const _oroTrasparente = Color(0x00FFF1C8);
const _angoliComando = BorderRadius.all(Radius.circular(14));
const _angoliScheda = BorderRadius.all(Radius.circular(16));
const _spazioPannello = 14.0;
const _durataCambioSfondo = Duration(milliseconds: 1400);
const _durataIngressoPannello = Duration(milliseconds: 420);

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

/// Titoli in Georgia, come nel web (su Android ripiega su un serif).
TextStyle serif(double size, {Color color = kOroTitolo, double spacing = .06, FontWeight weight = FontWeight.w600}) => TextStyle(
      fontFamily: 'AffinitySerif',
      fontFamilyFallback: ['Times New Roman', 'serif'],
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: spacing.abs() > .3 ? spacing : size * spacing,
      // numeri «normali»: con le cifre antiche del Cormorant 11 sembrava il romano II e 0 una o (giro da giocatore 18/12/2026)
      fontFeatures: const [FontFeature.liningFigures()],
      shadows: const [Shadow(color: Color(0x885B46A4), blurRadius: 8, offset: Offset(0, 2))],
    );

final temaAffinity = ThemeData(
  brightness: Brightness.dark,
  scaffoldBackgroundColor: kInchiostro,
  colorScheme: const ColorScheme.dark(primary: kOro, secondary: kViola, surface: kPannello),
  useMaterial3: true,
  dividerTheme: const DividerThemeData(color: Color(0x668D79C8), thickness: 1),
  pageTransitionsTheme: const PageTransitionsTheme(
    builders: {
      TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
      TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
      // computer: stesso passaggio, ma sul sito largo le schermate stanno in una colonna centrale
      TargetPlatform.macOS: TransizionePc(),
      TargetPlatform.windows: TransizionePc(),
      TargetPlatform.linux: TransizionePc(),
    },
  ),
  textSelectionTheme: const TextSelectionThemeData(cursorColor: kCiano, selectionColor: Color(0x6671E1F4), selectionHandleColor: kCiano),
  snackBarTheme: const SnackBarThemeData(backgroundColor: Color(0xFF35265C), contentTextStyle: TextStyle(color: kTesto)),
  dialogTheme: DialogThemeData(
    backgroundColor: const Color(0xFF181B30), surfaceTintColor: Colors.transparent,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22), side: const BorderSide(color: kBordoOro)),
    titleTextStyle: serif(25), contentTextStyle: const TextStyle(fontFamily: 'AffinitySans', color: kTesto, height: 1.4)),
  tooltipTheme: TooltipThemeData(decoration: BoxDecoration(color: const Color(0xFF22263D),
    borderRadius: BorderRadius.circular(8), border: Border.all(color: kBordoOro)),
    textStyle: const TextStyle(fontFamily: 'AffinitySans', color: kTesto, fontSize: 13)),
  bottomSheetTheme: const BottomSheetThemeData(backgroundColor: kPannello, surfaceTintColor: Colors.transparent),
  listTileTheme: const ListTileThemeData(iconColor: kViola, textColor: kTesto),
  progressIndicatorTheme: const ProgressIndicatorThemeData(
    color: kCiano, linearTrackColor: Color(0xFF28314D)),
  tabBarTheme: const TabBarThemeData(
    labelColor: kOroChiaro, unselectedLabelColor: kSmorto,
    indicatorColor: kCiano, dividerColor: Color(0x4471E1F4),
    labelStyle: TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w800),
    unselectedLabelStyle: TextStyle(fontFamily: 'AffinitySans', fontWeight: FontWeight.w500)),
  expansionTileTheme: const ExpansionTileThemeData(
    iconColor: kCiano, collapsedIconColor: kOro, textColor: kOroChiaro,
    collapsedTextColor: kTesto, shape: Border(), collapsedShape: Border()),

  appBarTheme: const AppBarTheme(
    backgroundColor: Colors.transparent,
    foregroundColor: kOroChiaro,
    surfaceTintColor: Colors.transparent,
    elevation: 0,
    iconTheme: IconThemeData(color: kOroChiaro),
    actionsIconTheme: IconThemeData(color: kOroChiaro),
  ),
  cardTheme: CardThemeData(
    color: Color(0xFF211B43),
    surfaceTintColor: Colors.transparent,
    elevation: 6,
    shadowColor: Color(0x553F83C8),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(17)),
      side: BorderSide(color: Color(0x777D6DB2)),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: Color(0xFFFFD98A),
      foregroundColor: Color(0xFF21132A),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(15))),
      side: const BorderSide(color: Color(0xFFFFEEC0), width: 1),
      textStyle: const TextStyle(fontFamily: 'AffinitySans', fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: .2),
    ),
  ),
  outlinedButtonTheme: OutlinedButtonThemeData(
    style: OutlinedButton.styleFrom(
      foregroundColor: kOroChiaro,
      side: const BorderSide(color: Color(0xB8D7B978)),
      shape: RoundedRectangleBorder(borderRadius: _angoliComando),
    ),
  ),
  textButtonTheme: TextButtonThemeData(
    style: TextButton.styleFrom(
      foregroundColor: kCiano,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    filled: true,
    fillColor: const Color(0xAA17132F),
    labelStyle: const TextStyle(color: kSmorto),
    hintStyle: const TextStyle(color: Color(0xFFB7B6CC)),
    contentPadding: const EdgeInsets.symmetric(horizontal: _spazioPannello, vertical: 12),
    border: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: kBordoTasto)),
    enabledBorder: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: kBordoTasto)),
    focusedBorder: OutlineInputBorder(borderRadius: _angoliComando, borderSide: const BorderSide(color: kCiano, width: 1.5)),
  ),
  chipTheme: const ChipThemeData(
    backgroundColor: Color(0xFF201A3D),
    selectedColor: Color(0xFF58427E),
    labelStyle: TextStyle(fontFamily: 'AffinitySans', color: kTesto, fontWeight: FontWeight.w700),
    side: BorderSide(color: kBordoTasto),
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
  return const Color(0xFF7582AC);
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
            duration: _durataCambioSfondo,
            layoutBuilder: (attuale, prima) => Stack(fit: StackFit.expand, children: [...prima, if (attuale != null) attuale]),
            child: Image.asset(Aspetto.sfondo ?? sfondo ?? kImgScena(scena), key: ValueKey(Aspetto.sfondo ?? sfondo ?? scena),
              fit: BoxFit.cover, alignment: Alignment.topCenter, gaplessPlayback: true),
          ),
        if ((Aspetto.tema ?? luce) case final tinta?)
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  center: const Alignment(0, -1.1), radius: 1.25, colors: [tinta.withValues(alpha: .30), tinta.withValues(alpha: 0)]),
            ),
          ),
        DecoratedBox(decoration: BoxDecoration(gradient: LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [const Color(0x140B142A), Color.lerp(const Color(0x5A10213B),
            const Color(0x9A11142E), opacita.clamp(0, 1).toDouble())!, const Color(0xC8090A19)],
          stops: const [0, .56, 1]))),
        if (intensitaNebulosa > 0) Opacity(opacity: intensitaNebulosa.clamp(0, 1).toDouble() * .5,
          child: const CustomPaint(painter: _Stelle())),
        if (sfondoAnimato) NebulosaViva(accento: accento),
        if (lettura) const DecoratedBox(decoration: BoxDecoration(
          gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0x19161131), Color(0x80110F29), Color(0x80100E21), Color(0x40131128)],
            stops: [0, .28, .73, 1]))),
        ])),
        child,
      ]);
}

class _Stelle extends CustomPainter {
  const _Stelle();
  @override
  void paint(Canvas canvas, Size size) {
    final r = math.Random(7);
    final p = Paint();
    for (var i = 0; i < 140; i++) {
      final x = r.nextDouble() * size.width, y = r.nextDouble() * size.height;
      final a = .25 + r.nextDouble() * .6;
      p.color = Color.fromRGBO(220, 215, 255, a);
      canvas.drawCircle(Offset(x, y), r.nextDouble() < .1 ? 1.4 : .7, p);
    }
    // qualche linea di costellazione, come nel web
    p
      ..color = const Color(0x22B9B2DF)
      ..strokeWidth = .7;
    final punti = [for (var i = 0; i < 10; i++) Offset(r.nextDouble() * size.width, r.nextDouble() * size.height * .45)];
    for (var i = 0; i < punti.length - 1; i += 2) {
      canvas.drawLine(punti[i], punti[i + 1], p);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Pannello del web: sfumatura scura, bordo oro sottile e riflesso dorato in alto.
class Pannello extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final EdgeInsets margin;
  final double raggio;
  final bool opaco;
  const Pannello({super.key, required this.child, this.padding = const EdgeInsets.all(_spazioPannello), this.margin = EdgeInsets.zero, this.raggio = 16, this.opaco = false});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: .965, end: 1),
    duration: (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ? Duration.zero : _durataIngressoPannello,
    curve: Curves.easeOutBack,
    builder: (context, scala, child) => Transform.scale(scale: scala, child: child),
    child: Container(
    margin: margin,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(raggio),
      border: Border.all(color: const Color(0xA6DBC7A0), width: 1.15),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: opaco
            ? const [Color(0xFF292940), Color(0xFF17192D), Color(0xFF101124)]
            : const [Color(0xFF293855), Color(0xF218213D), Color(0xFA130F29)],
        stops: const [0, .56, 1],
      ),
      boxShadow: const [
        BoxShadow(color: Color(0x552F83CB), blurRadius: 22, spreadRadius: 1, offset: Offset(0, 7)),
        BoxShadow(color: Color(0x40000000), blurRadius: 28, offset: Offset(0, 11)),
      ],
    ),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(raggio),
      child: Stack(children: [
        Positioned.fill(
          child: Opacity(
            opacity: opaco ? .05 : .22,
            child: Image.asset(kImgScena(context.findAncestorWidgetOfExactType<Cosmo>()?.scena ?? 'affinity_universo'), fit: BoxFit.cover, alignment: Alignment.topCenter),
          ),
        ),
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  const Color(0x66312464),
                  const Color(0x35130E2D),
                  const Color(0x77120F2A),
                ],
              ),
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(raggio - 4),
                border: Border.all(color: const Color(0x35FFF0C7), width: .8),
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 18,
          right: 18,
          child: FractionallySizedBox(
            widthFactor: .82,
            child: Container(
              height: 1.2,
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [_oroTrasparente, Color(0xFFFFE7A8), _oroTrasparente]),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          right: 10,
          child: IgnorePointer(
            child: Icon(Icons.auto_awesome_rounded, size: 11, color: kOroChiaro.withValues(alpha: .56)),
          ),
        ),
        const Positioned.fill(child: IgnorePointer(child: CustomPaint(painter: _Incisione()))),
        Padding(padding: padding, child: child),
      ]),
    ),
    ),
  );
}

class _Incisione extends CustomPainter {
  const _Incisione();
  @override
  void paint(Canvas canvas, Size size) {
    if (size.shortestSide < 36) return;
    final pen = Paint()..color = const Color(0xBAF6CF86)..style = PaintingStyle.stroke..strokeWidth = 1;
    final edge = math.min(size.width * .24, 80.0);
    for (final right in [false, true]) {
      canvas.save();
      if (right) { canvas.translate(size.width, size.height); canvas.rotate(math.pi); }
      canvas.drawPath(Path()..moveTo(6, 25)..lineTo(6, 16)..lineTo(16, 6)..lineTo(37, 6), pen);
      canvas.drawPath(Path()..moveTo(10, 12)..lineTo(13, 9)..lineTo(16, 12)..lineTo(13, 15)..close(), pen);
      final node = Offset(edge, 6);
      canvas.drawLine(const Offset(37, 6), node, pen);
      canvas.drawCircle(node, 2, Paint()..color = kCiano);
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(_Incisione oldDelegate) => false;
}

/// Pulsante principale dorato del web.
class PulsanteOro extends StatelessWidget {
  final String testo;
  final VoidCallback? onTap;
  final double altezza;
  final double dimensione;
  const PulsanteOro(this.testo, {super.key, this.onTap, this.altezza = 50, this.dimensione = 18});
  @override
  Widget build(BuildContext context) => Opacity(
        opacity: onTap == null ? .5 : 1,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: _angoliComando,
            onTap: onTap,
            child: Ink(
              height: altezza,
              decoration: BoxDecoration(
                borderRadius: _angoliComando,
                border: Border.all(color: const Color(0xFFFFDF9A)),
                gradient: const LinearGradient(
                    begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFE6A6), Color(0xFFF4C376), Color(0xFFDAA065)]),
                boxShadow: const [BoxShadow(color: Color(0x40D7A663), blurRadius: 13, offset: Offset(0, 4))],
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
          ),
        ),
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
    decoration:BoxDecoration(shape:BoxShape.circle,border:Border.all(color:kBordoOro),
      gradient:const RadialGradient(center:Alignment.topLeft,radius:1.6,
        colors:[Color(0xFF425A7A),Color(0xFF241E43),kInchiostro])),
    child:Icon(icona,size:lato*.74,color:colore));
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: _angoliScheda,
            onTap: onTap,
            child: Ink(
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF236580), Color(0xFF353060)]),
                borderRadius: _angoliScheda,
                border: Border.all(color: evidenziato ? kOro : const Color(0xFF4E4392), width: evidenziato ? 1.5 : 1),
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
        gradient: LinearGradient(colors: [Color(0xFA11132D), Color(0xDF1D1835), Color(0x3311132D)],
          stops: [0, .48, 1])))),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
        child: Text(titolo, style: serif(20, spacing: .025))),
    ]),
  );
}

/// Fascia illustrata con una zona di contrasto costante sotto i comandi.
class TestataScena extends StatelessWidget {
  final String arte;
  final Widget child;
  const TestataScena({super.key, required this.arte, required this.child});

  @override
  // Il velo scuro copre tutta la fascia: prima stava 6 punti più dentro e la striscia d'immagine rimasta
  // intorno sembrava una seconda cornice dorata, spessa e fuori misura (Solo Mode, build 682).
  Widget build(BuildContext context) => Container(
    constraints: const BoxConstraints(minHeight: 65),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(15),
      border: Border.all(color: const Color(0xAAAC8C61)),
      image: DecorationImage(image: AssetImage(kImgScena(arte)), fit: BoxFit.cover,
        alignment: const Alignment(.55, -.2))),
    child: DecoratedBox(decoration: const BoxDecoration(
      gradient: LinearGradient(colors: [Color(0xF3111225), Color(0xD014172A), Color(0xA5181428)])),
      child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 63), child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: Align(alignment: Alignment.centerLeft, heightFactor: 1, child: child)))),
  );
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
        ExcludeSemantics(child: IconaAffinity(icona,lato:30)),
        const SizedBox(width: _spazioPannello), Expanded(child: child),
      ]))));
}

class ErroreCaricamento extends StatelessWidget {
  final String messaggio;
  final VoidCallback riprova;
  const ErroreCaricamento(this.messaggio, {super.key, required this.riprova});

  // Il dettaglio di Account resta disponibile alla diagnostica e a RipresaLettura.
  String get _testo {
    final rete = tr('Nessuna connessione con il server. Riprova tra poco.');
    if (messaggio.startsWith('$rete\n[')) return rete;
    if (RegExp(r'^\s*(?:HTTP\s+\d{3}\b|\w*(?:Exception|Error):|\d{3}\s*$|<!DOCTYPE|<html)', caseSensitive: false)
        .hasMatch(messaggio)) {
      return tr('Errore del server.');
    }
    return messaggio;
  }

  @override
  Widget build(BuildContext context) => MessaggioScena(
    icona: Icons.cloud_off_outlined,
    child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(_testo, style: const TextStyle(color: kTesto)),
      TextButton.icon(onPressed: riprova, icon: const Icon(Icons.refresh), label: Text(tr('Riprova'))),
    ]),
  );
}

(String, Color) temperaturaAffinita(double p) => switch (p) {
        >= 90 => (tr('Bollente!'), const Color(0xFFFF5A3C)),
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
