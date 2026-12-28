import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/ritmo.dart';
import '../servizi/dati.dart';
import '../servizi/premi.dart';
import '../tema.dart';
import 'ritratto_vivo.dart';
import 'scultura_3d.dart';
import '../servizi/catalogo_3d.dart';
import '../servizi/lingua.dart';
import '../servizi/studio_remoto.dart';
import '../servizi/grafica_nuova.dart';

/// Decorazione disegnata sopra l'anello della cornice.
enum Decoro { nessuno, scintille, gemme, petali, orbita, corona }

/// Una cornice per l'avatar (estetica, nessun vantaggio di gioco).
class Cornice {
  final String id, _nome;
  /// Nella lingua del giocatore (i cataloghi qui restano in italiano).
  String get nome => tr(_nome);
  final List<Color> colori;
  final int prezzo;
  final Decoro decoro;
  final bool animata;
  final String rarita;
  /// Cornice disegnata (pacchetto Studio): un anello in immagine sopra il ritratto.
  final String? immagine;
  const Cornice(this.id, this._nome, this.colori, this.prezzo,
      {this.decoro = Decoro.nessuno, this.animata = false, this.rarita = 'Comune', this.immagine});

  /// Le 30 cornici Studio (si sbloccano col livello o in negozio).
  static final studio = [
    for (final x in premiCornici)
      Cornice(x.id, x.nomeIt, [x.colore, x.colore], prezzoPremio(x) ?? 0, rarita: x.rarita, immagine: x.immagine)
  ];

  static const tutte = [
    Cornice('nessuna', 'Classica', [Color(0xFFFFF0C7), Color(0xFFC69755), Color(0xFFFFF0C7)], 0),
    Cornice('aurora', 'Aurora', [Color(0xFF71E1F4), Color(0xFFA28BFF), Color(0xFF71E1F4)], 300),
    Cornice('brace', 'Brace', [Color(0xFFFFC46B), Color(0xFFFF7A2F), Color(0xFFE2463B)], 300),
    Cornice('nebulosa', 'Nebulosa', [Color(0xFFB04DFF), Color(0xFFFF6FD8), Color(0xFF6A5CFF)], 600, animata: true, rarita: 'Rara'),
    Cornice('smeraldo', 'Smeraldo', [Color(0xFFB8FFD9), Color(0xFF34D399), Color(0xFF0E7A57)], 600, decoro: Decoro.gemme, rarita: 'Rara'),
    Cornice('ghiaccio', 'Cristallo', [Color(0xFFF2FDFF), Color(0xFF9BE7FF), Color(0xFF4FA8FF)], 600, decoro: Decoro.gemme, rarita: 'Rara'),
    Cornice('sakura', 'Sakura', [Color(0xFFFFE3EF), Color(0xFFFF8FC2), Color(0xFFFFC2DC)], 600, decoro: Decoro.petali, rarita: 'Rara'),
    Cornice('lava', 'Magma', [Color(0xFFFFE08A), Color(0xFFFF6A2B), Color(0xFFB3121A)], 900, decoro: Decoro.scintille, animata: true, rarita: 'Epica'),
    Cornice('zaffiro', 'Zaffiro', [Color(0xFFCFE0FF), Color(0xFF3B6BFF), Color(0xFF0B1F8F)], 900, decoro: Decoro.gemme, rarita: 'Epica'),
    Cornice('tempesta', 'Tempesta', [Color(0xFFE9F7FF), Color(0xFF7A5CFF), Color(0xFF00E0FF)], 900, decoro: Decoro.scintille, animata: true, rarita: 'Epica'),
    Cornice('stella', 'Stella d\'oro', [Color(0xFFFFF6DA), Color(0xFFE0A955), Color(0xFFFFF0C7)], 900, decoro: Decoro.scintille, rarita: 'Epica'),
    Cornice('prisma', 'Prisma', [Color(0xFFFF6B6B), Color(0xFFFFD93D), Color(0xFF6BCB77), Color(0xFF4D96FF), Color(0xFFB46BFF)], 900, animata: true, rarita: 'Epica'),
    Cornice('eclissi', 'Eclissi', [Color(0xFF141832), Color(0xFFFFB347), Color(0xFFFFF1C9), Color(0xFF141832)], 1500, decoro: Decoro.orbita, animata: true, rarita: 'Leggendaria'),
    Cornice('galassia', 'Galassia', [Color(0xFF00D4FF), Color(0xFF7B2FF7), Color(0xFFF107A3), Color(0xFF00D4FF)], 1600, decoro: Decoro.scintille, animata: true, rarita: 'Leggendaria'),
    Cornice('cosmo', 'Mente cosmica', [Color(0xFF71E1F4), Color(0xFFB04DFF), Color(0xFFFF9E40)], 1800, decoro: Decoro.orbita, animata: true, rarita: 'Leggendaria'),
    Cornice('corona', 'Corona reale', [Color(0xFFFFF4C2), Color(0xFFE1B04A), Color(0xFF9C6B22), Color(0xFFFFE08A)], 2000, decoro: Decoro.corona, animata: true, rarita: 'Leggendaria'),
  ];

  static Cornice per(String id) =>
      tutte.firstWhere((c) => c.id == id, orElse: () => studio.firstWhere((c) => c.id == id, orElse: () => tutte.first));

  Color get coloreRarita => switch (rarita) {
        'Rara' => const Color(0xFF71E1F4),
        'Epica' => const Color(0xFFB98BFF),
        'Leggendaria' => const Color(0xFFFFC857),
        _ => coloreDiRarita(rarita),
      };
}

/// Un titolo da mostrare sotto il nome.
class Titolo {
  final String id, _testo;
  String get testo => tr(_testo);
  String get testoIt => _testo;
  /// Prezzo di un tempo: dal 6/12/2026 i titoli non si comprano più (si meritano), resta solo
  /// per chi li aveva già comprati e per i regali dell'admin.
  final int prezzo;
  /// Il merito che lo sblocca (null = solo a fine stagione o in regalo).
  final Misura? misura;
  final int soglia;
  const Titolo(this.id, this._testo, this.prezzo, [this.misura, this.soglia = 0]);

  /// Tuo se l'hai già (comprato prima, vinto o regalato) oppure se hai raggiunto il merito.
  bool sbloccato(Progressi p) => p.posseduti.contains(id) || (misura != null && valoreMisura(p, misura!) >= soglia);
  double avanzamento(Progressi p) => misura == null ? 0 : (valoreMisura(p, misura!) / soglia).clamp(0, 1).toDouble();
  String get come => misura == null ? tr('Si vince a fine stagione') : PremioStudio(id, '', _testo, '', misura!, soglia).come;

  /// Titoli da meritare (6/12/2026, scelta di Andrei: i titoli non si comprano).
  static const tutti = [
    Titolo('cacciatore', 'Cacciatore di parole', 120, Misura.risolti, 50),
    Titolo('brillante', 'Mente brillante', 200, Misura.perfetti, 10),
    Titolo('poeta', 'Poeta delle parole', 250, Misura.pochiIndizi, 25),
    Titolo('cosmico', 'Esploratore cosmico', 300, Misura.livello, 15),
    Titolo('stratega', 'Stratega del lessico', 350, Misura.grado, 5),
    Titolo('connessioni', 'Re delle connessioni', 450, Misura.risolti, 500),
    Titolo('oracolo', 'Oracolo', 600, Misura.perfetti, 50),
    Titolo('leggenda', 'Leggenda di Allusive', 800, Misura.grado, 9),
  ];

  /// Titoli che si vincono a fine stagione (classifica del mese).
  static const premi = [
    Titolo('stagione_campione', 'Campione di stagione', 0),
    Titolo('stagione_elite', 'Élite di stagione', 0),
    Titolo('stagione_stella', 'Stella di stagione', 0),
  ];
}

/// Un ritratto da usare come avatar (i personaggi del gioco).
const _ritratti = {
  'nora': 'bibliotecaria',
  'milo': 'pilota',
  'bea': 'astronoma',
  'teo': 'cartografo',
  'lia': 'viaggiatrice',
  'nico': 'alchimista',
  'ada': 'astronoma', 'elia': 'pilota', 'iris': 'bibliotecaria',
  'leo': 'viaggiatrice', 'gine': 'gufo', 'ario': 'monaco',
  'maia': 'sirena', 'remo': 'cartografo', 'clea': 'volpe',
  'enzo': 'alchimista', 'zita': 'drago', 'aldo': 'cartografo',
  'ines': 'sirena', 'noe': 'robot', 'dina': 'drago',
  'ivan': 'pilota', 'vera': 'viaggiatrice', 'ugo': 'gufo',
};

String ritrattoRivale(String id) =>
    'avatar_${_ritratti[id] ?? _ritratti.values.elementAt(id.codeUnits.fold<int>(0,(somma,c) => somma+c) % _ritratti.length)}';

class Ritratto {
  final String id, _nome, immagine;
  final int prezzo;
  const Ritratto(this.id, this._nome, this.immagine, this.prezzo);
  String get nome => tr(_nome);
  static final tutti = [
    Ritratto('avatar', 'Viaggiatrice', kImgArte('avatar'), 0),
    Ritratto('ritratto_nova', 'NOVA', kImgPersonaggio('nova', 'base'), 300),
    Ritratto('ritratto_atlas', 'ATLAS', kImgPersonaggio('atlas', 'base'), 300),
    Ritratto('ritratto_loki', 'LOKI', kImgPersonaggio('loki', 'base'), 350),
    Ritratto('ritratto_nyx', 'NYX', kImgPersonaggio('nyx', 'base'), 450),
    Ritratto('ritratto_echo', 'ECHO', kImgPersonaggio('echo', 'base'), 450),
    Ritratto('avatar_viaggiatrice', 'Viaggiatrice del tempo', 'assets/grafica/avatar/avatar_viaggiatrice.webp', 200),
    Ritratto('avatar_volpe', 'Volpe stellare', 'assets/grafica/avatar/avatar_volpe.webp', 200),
    Ritratto('avatar_gufo', 'Gufo saggio', 'assets/grafica/avatar/avatar_gufo.webp', 250),
    Ritratto('avatar_astronoma', 'Astronoma', 'assets/grafica/avatar/avatar_astronoma.webp', 250),
    Ritratto('avatar_bibliotecaria', 'Bibliotecaria', 'assets/grafica/avatar/avatar_bibliotecaria.webp', 250),
    Ritratto('avatar_cartografo', 'Cartografo', 'assets/grafica/avatar/avatar_cartografo.webp', 300),
    Ritratto('avatar_alchimista', 'Alchimista', 'assets/grafica/avatar/avatar_alchimista.webp', 300),
    Ritratto('avatar_monaco', 'Monaco cosmico', 'assets/grafica/avatar/avatar_monaco.webp', 300),
    Ritratto('avatar_pilota', 'Pilota', 'assets/grafica/avatar/avatar_pilota.webp', 350),
    Ritratto('avatar_robot', 'Robot', 'assets/grafica/avatar/avatar_robot.webp', 350),
    Ritratto('avatar_sirena', 'Sirena delle stelle', 'assets/grafica/avatar/avatar_sirena.webp', 400),
    Ritratto('avatar_drago', 'Draghetto', 'assets/grafica/avatar/avatar_drago.webp', 450),
    // grafica nuova (dicembre 2026)
    Ritratto('avatar_gatta_astronauta', 'Gatta astronauta', 'assets/grafica/avatar/avatar_gatta_astronauta.webp', 300),
    Ritratto('avatar_lupo_argento', 'Lupo d\'argento', 'assets/grafica/avatar/avatar_lupo_argento.webp', 300),
    Ritratto('avatar_bardo', 'Bardo', 'assets/grafica/avatar/avatar_bardo.webp', 350),
    Ritratto('avatar_giardiniera_lunare', 'Giardiniera lunare', 'assets/grafica/avatar/avatar_giardiniera_lunare.webp', 350),
    Ritratto('avatar_detective', 'Detective', 'assets/grafica/avatar/avatar_detective.webp', 400),
    Ritratto('avatar_pirata_cielo', 'Pirata del cielo', 'assets/grafica/avatar/avatar_pirata_cielo.webp', 400),
    Ritratto('avatar_maga_stelle', 'Maga delle stelle', 'assets/grafica/avatar/avatar_maga_stelle.webp', 450),
    Ritratto('avatar_cavaliere_lunare', 'Cavaliere lunare', 'assets/grafica/avatar/avatar_cavaliere_lunare.webp', 450),
    Ritratto('avatar_oracolo', 'Oracolo', 'assets/grafica/avatar/avatar_oracolo.webp', 500),
    Ritratto('avatar_fenice', 'Fenice', 'assets/grafica/avatar/avatar_fenice.webp', 600),
  ];
  /// I 30 ritratti Studio dei personaggi (si sbloccano col livello o in negozio).
  static final studio = [for (final x in premiRitratti) Ritratto(x.id, x.nomeIt, x.immagine, prezzoStudio(x.rarita) ?? 0)];
  /// Ritratti creati dal pannello con l'IA (fase 2 dello Studio): prezzo 0 = non in vendita, si vince.
  static List<Ritratto> get remoti => [
        for (final x in StudioRemoto.premi)
          if (x.tipo == 'ritratto') Ritratto(x.id, x.nome, x.immagine, x.prezzo ?? 0),
      ];
  static Ritratto per(String id) => tutti.firstWhere((r) => r.id == id,
      orElse: () => studio.firstWhere((r) => r.id == id, orElse: () => remoti.firstWhere((r) => r.id == id, orElse: () => tutti.first)));
}

/// Avatar rotondo con la cornice scelta: anello con bagliore e riflesso,
/// decorazioni (gemme, scintille, petali, orbita, corona) e animazione per le più rare.
class AvatarCornice extends StatefulWidget {
  final String cornice;
  final String ritratto;
  final double dimensione;
  /// Pacchetto Studio 5: i ritratti «Origine» dei personaggi respirano e sbattono le palpebre.
  final bool vivo;
  /// Solo il volto in primo piano utilizza il visore. Le liste usano il render.
  final bool primoPiano;
  /// Solo il busto 3D reagisce. Un nuovo impulso ripete anche lo stesso gesto.
  final Reazione3D reazione;
  final int impulso;
  final ValueChanged<bool>? onPronto;
  const AvatarCornice({super.key, required this.cornice, this.ritratto = 'avatar',
      this.dimensione = 64, this.vivo = false, this.primoPiano = false,
      this.reazione = Reazione3D.saluto, this.impulso = 0, this.onPronto});
  @override
  State<AvatarCornice> createState() => _AvatarCorniceState();
}

class _AvatarCorniceState extends State<AvatarCornice> {
  late final CicloRitmo _a = CicloRitmo(8);

  /// Le cornici di sempre (disegnate nel codice) passano all'immagine nuova quando la build la porta:
  /// assets/grafica/cornici/cornice_<id>.png (la «Classica» è cornice_classica.png).
  Cornice get _c {
    final c = Cornice.per(widget.cornice);
    if (c.immagine != null) return c;
    final nuova = GraficaNuova.se('assets/grafica/cornici/cornice_${c.id == 'nessuna' ? 'classica' : c.id}.png');
    return nuova == null ? c : Cornice(c.id, c._nome, c.colori, c.prezzo, rarita: c.rarita, immagine: nuova);
  }

  /// Il personaggio vivo di questo ritratto (solo i 6 «Origine»), se richiesto.
  String? get _vivo {
    if (!widget.vivo || !widget.ritratto.startsWith('ritratto_studio_')) return null;
    final n = int.tryParse(widget.ritratto.substring('ritratto_studio_'.length)) ?? 0;
    return n >= 1 && n <= personaggiVivi.length ? personaggiVivi[n - 1] : null;
  }

  // Poche taglie condivise tra classifiche, negozio e schede profilo.
  // Conserva l'originale per i dettagli grandi e per gli asset esterni.
  int? _pixel(String asset, double lato) {
    if (!asset.startsWith('assets/grafica/avatar/') &&
        !asset.startsWith('assets/grafica/cornici/')) return null;
    final richiesti = lato * (MediaQuery.maybeDevicePixelRatioOf(context) ?? 3);
    for (final taglia in const [96, 160, 224, 288]) {
      if (richiesti <= taglia) return taglia;
    }
    return null;
  }

  Widget _ritratto(double lato) {
    final v = _vivo;
    if (v != null) return RitrattoVivo(id: v, cerchio: lato);
    final asset = Ritratto.per(widget.ritratto).immagine;
    final pixel = _pixel(asset, lato);
    final disegno = Image.asset(asset, fit: BoxFit.cover, cacheWidth: pixel);
    // Mantiene i ritratti Studio, i contenuti remoti e l'avatar predefinito.
    if (modelloPerImmagine(asset) == null) return disegno;
    return widget.primoPiano
        ? Scultura3D(percorso: asset, stile: Stile3D.ritratto, alternativa: disegno,
            impulso: widget.impulso, reazione: widget.reazione, onPronto: widget.onPronto)
        : Miniatura3D(percorso: asset, cacheWidth: pixel, alternativa: disegno);
  }
  // Le cornici ferme non devono registrarsi al ritmo di ogni fotogramma.
  bool _muove(BuildContext context, Cornice c) =>
      (c.animata || c.decoro == Decoro.scintille || c.decoro == Decoro.orbita) &&
      TickerMode.of(context) &&
      !(MediaQuery.maybeDisableAnimationsOf(context) ?? false) &&
      !(MediaQuery.maybeAccessibleNavigationOf(context) ?? false);

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dimensione, c = _c;
    if (c.immagine != null) {
      // l'anello disegnato occupa l'87% dell'immagine: lo allarghiamo un po' perché combaci col bordo
      return SizedBox(
        width: d,
        height: d,
        child: Stack(alignment: Alignment.center, clipBehavior: Clip.none, children: [
          ClipOval(
            child: SizedBox(
              width: d * .8,
              height: d * .8,
              child: _ritratto(d * .8),
            ),
          ),
          OverflowBox(
            maxWidth: d * 1.14,
            maxHeight: d * 1.14,
            child: Image.asset(c.immagine!, width: d * 1.14, height: d * 1.14,
                cacheWidth: _pixel(c.immagine!, d * 1.14), fit: BoxFit.contain),
          ),
        ]),
      );
    }
    final spessore = switch (c.rarita) { 'Leggendaria' => .085, 'Epica' => .075, 'Rara' => .065, _ => .055 };
    final dentro = d * (1 - 2 * spessore) - d * .025;
    final movimento = _muove(context, c) ? _a : kAlwaysDismissedAnimation;
    return SizedBox(
      width: d,
      height: d,
      child: AnimatedBuilder(
        animation: movimento,
        builder: (context, figlio) => CustomPaint(
          painter: _PittoreCornice(c, movimento.value, spessore),
          child: figlio,
        ),
        child: Center(
          child: ClipOval(
            child: SizedBox(
              width: dentro,
              height: dentro,
              child: _ritratto(dentro),
            ),
          ),
        ),
      ),
    );
  }
}

class _PittoreCornice extends CustomPainter {
  final Cornice c;
  final double t;
  final double spessore;
  _PittoreCornice(this.c, this.t, this.spessore);

  @override
  void paint(Canvas canvas, Size s) {
    final centro = s.center(Offset.zero);
    final r = s.width / 2;
    final w = s.width * spessore;
    final rr = r - w / 2;
    final giro = c.animata ? t * 2 * math.pi : 0.0;
    final colori = [...c.colori, c.colori.first];
    final cerchio = Rect.fromCircle(center: centro, radius: rr);

    // bagliore esterno
    canvas.drawCircle(
        centro,
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * 1.6
          ..color = c.colori[c.colori.length > 1 ? 1 : 0].withValues(alpha: c.rarita == 'Comune' ? .28 : .45)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .12));
    // anello
    canvas.drawCircle(
        centro,
        rr,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w
          ..shader = SweepGradient(colors: colori, transform: GradientRotation(giro)).createShader(cerchio));
    // riflesso in alto a sinistra e bordo interno scuro
    canvas.drawArc(
        Rect.fromCircle(center: centro, radius: rr + w * .18),
        math.pi * 1.05,
        math.pi * .55,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = w * .28
          ..color = Colors.white.withValues(alpha: .55));
    canvas.drawCircle(
        centro,
        rr - w / 2,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .03
          ..color = const Color(0xCC09091A));

    switch (c.decoro) {
      case Decoro.gemme:
        for (var i = 0; i < 4; i++) {
          _gemma(canvas, centro + Offset.fromDirection(-math.pi / 2 + i * math.pi / 2, rr), w * .95, c.colori[1]);
        }
      case Decoro.scintille:
        for (var i = 0; i < 6; i++) {
          final ang = i * math.pi / 3 + t * math.pi * .5;
          final p = centro + Offset.fromDirection(ang, rr + w * (.2 + .3 * math.sin(i * 1.7)));
          final m = (.55 + .45 * math.sin(t * 2 * math.pi * 3 + i * 1.3)).clamp(0.15, 1.0);
          _stella(canvas, p, w * (.55 + .4 * m), Colors.white.withValues(alpha: m));
        }
      case Decoro.petali:
        for (var i = 0; i < 8; i++) {
          final ang = i * math.pi / 4 + math.pi / 8;
          final p = centro + Offset.fromDirection(ang, rr);
          canvas.save();
          canvas.translate(p.dx, p.dy);
          canvas.rotate(ang + math.pi / 2);
          for (var k = 0; k < 5; k++) {
            canvas.save();
            canvas.rotate(k * 2 * math.pi / 5);
            canvas.drawOval(Rect.fromCenter(center: Offset(0, -w * .32), width: w * .42, height: w * .62),
                Paint()..color = const Color(0xFFFFB7D5));
            canvas.restore();
          }
          canvas.drawCircle(Offset.zero, w * .14, Paint()..color = const Color(0xFFFFE27A));
          canvas.restore();
        }
      case Decoro.orbita:
        {
        canvas.save();
        canvas.translate(centro.dx, centro.dy);
        canvas.rotate(-.45);
        final ell = Rect.fromCenter(center: Offset.zero, width: r * 2.36, height: r * .62);
        final pOrb = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .035
          ..color = c.colori.last == const Color(0xFF141832) ? const Color(0xFFFFD58A) : c.colori.first;
        canvas.drawArc(ell, 0, math.pi, false, pOrb);
        final a = t * 2 * math.pi;
        final pianeta = Offset(math.cos(a) * ell.width / 2, math.sin(a) * ell.height / 2);
        if (math.sin(a) > 0) {
          canvas.drawCircle(pianeta, r * .09,
              Paint()..color = Colors.white.withValues(alpha: .5)..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .06));
          canvas.drawCircle(pianeta, r * .055, Paint()..color = Colors.white);
        }
        canvas.restore();
        }
      case Decoro.corona:
        _corona(canvas, centro.translate(0, -rr - w * .2), r * .95, t);
      case Decoro.nessuno:
        break;
    }
  }

  void _gemma(Canvas canvas, Offset p, double l, Color colore) {
    final path = Path()
      ..moveTo(p.dx, p.dy - l * .62)
      ..lineTo(p.dx + l * .42, p.dy)
      ..lineTo(p.dx, p.dy + l * .62)
      ..lineTo(p.dx - l * .42, p.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = colore.withValues(alpha: .7)..maskFilter = MaskFilter.blur(BlurStyle.normal, l * .25));
    canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Colors.white, colore, Color.lerp(colore, Colors.black, .35)!])
              .createShader(path.getBounds()));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = l * .06..color = const Color(0xAA09091A));
  }

  void _stella(Canvas canvas, Offset p, double l, Color colore) {
    final path = Path()
      ..moveTo(p.dx, p.dy - l)
      ..quadraticBezierTo(p.dx + l * .12, p.dy - l * .12, p.dx + l, p.dy)
      ..quadraticBezierTo(p.dx + l * .12, p.dy + l * .12, p.dx, p.dy + l)
      ..quadraticBezierTo(p.dx - l * .12, p.dy + l * .12, p.dx - l, p.dy)
      ..quadraticBezierTo(p.dx - l * .12, p.dy - l * .12, p.dx, p.dy - l)
      ..close();
    canvas.drawPath(path, Paint()..color = colore);
  }

  void _corona(Canvas canvas, Offset base, double larg, double t) {
    final h = larg * .42, l = larg / 2;
    final path = Path()
      ..moveTo(base.dx - l * .62, base.dy)
      ..lineTo(base.dx - l * .72, base.dy - h * .78)
      ..lineTo(base.dx - l * .34, base.dy - h * .38)
      ..lineTo(base.dx, base.dy - h)
      ..lineTo(base.dx + l * .34, base.dy - h * .38)
      ..lineTo(base.dx + l * .72, base.dy - h * .78)
      ..lineTo(base.dx + l * .62, base.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = const Color(0x99FFC857)..maskFilter = MaskFilter.blur(BlurStyle.normal, larg * .06));
    canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
                  begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFFF6D5), Color(0xFFF2C25C), Color(0xFFA8731F)])
              .createShader(path.getBounds()));
    canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = larg * .018..color = const Color(0xFF6B4515));
    final punte = [Offset(base.dx - l * .72, base.dy - h * .78), Offset(base.dx, base.dy - h), Offset(base.dx + l * .72, base.dy - h * .78)];
    for (final p in punte) {
      canvas.drawCircle(p, larg * .045, Paint()..color = const Color(0xFFFFF6D5));
    }
    _gemma(canvas, Offset(base.dx, base.dy - h * .32), larg * .16, const Color(0xFFE0245E));
    _gemma(canvas, Offset(base.dx - l * .4, base.dy - h * .18), larg * .1, const Color(0xFF3B6BFF));
    _gemma(canvas, Offset(base.dx + l * .4, base.dy - h * .18), larg * .1, const Color(0xFF34D399));
    final m = (.5 + .5 * math.sin(t * 2 * math.pi * 2)).clamp(0.0, 1.0);
    _stella(canvas, Offset(base.dx + l * .2, base.dy - h * .62), larg * .07 * (.5 + m), Colors.white.withValues(alpha: m));
  }

  @override
  bool shouldRepaint(covariant _PittoreCornice o) => o.t != t || o.c.id != c.id;
}

const _monetaNuova = 'assets/grafica/ricompense/moneta.png';

/// Monete con l'icona dorata.
class Monete extends StatelessWidget {
  final int quante;
  final double dimensione;
  const Monete(this.quante, {super.key, this.dimensione = 15});
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          width: dimensione * 1.35,
          height: dimensione * 1.35,
          // grafica nuova: la moneta dipinta; senza, il conio disegnato di prima
          child: GraficaNuova.c(_monetaNuova)
              ? Miniatura3D(percorso: _monetaNuova, cacheWidth: 64, alternativa: Image.asset(_monetaNuova, fit: BoxFit.contain))
              : const CustomPaint(painter: MonetaCosmica()),
        ),
        SizedBox(width: dimensione * .35),
        Text(Lingua.numero(quante), style: TextStyle(fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()], color: kOro, fontWeight: FontWeight.w800, fontSize: dimensione)),
      ]);
}

/// Conio Allusive: bordo dorato, nucleo di nebulosa e tre stelle collegate.
class MonetaCosmica extends CustomPainter {
  const MonetaCosmica();
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero), r = size.width / 2;
    final disco = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(c, r, Paint()..shader = const RadialGradient(
      center: Alignment(-.35, -.35), colors: [Color(0xFFFFF5C9), Color(0xFFE9B65E), Color(0xFF8F552B)],
    ).createShader(disco));
    canvas.drawCircle(c, r * .78, Paint()..color = const Color(0xFF3B2463));
    canvas.drawCircle(c, r * .76, Paint()..color = const Color(0xFFFFD98A)..style = PaintingStyle.stroke..strokeWidth = r * .12);
    final a = Offset(c.dx - r * .43, c.dy + r * .15);
    final b = Offset(c.dx + r * .02, c.dy - r * .42);
    final d = Offset(c.dx + r * .43, c.dy + r * .2);
    canvas.drawPath(Path()..moveTo(a.dx, a.dy)..lineTo(b.dx, b.dy)..lineTo(d.dx, d.dy),
        Paint()..color = const Color(0xFFBDEAFF)..style = PaintingStyle.stroke..strokeWidth = r * .12..strokeCap = StrokeCap.round);
    for (final (p, rr) in [(a, .15), (b, .21), (d, .16)]) {
      canvas.drawCircle(p, r * rr, Paint()..color = const Color(0xFFFFF5C5));
    }
  }
  @override
  bool shouldRepaint(MonetaCosmica old) => false;
}
