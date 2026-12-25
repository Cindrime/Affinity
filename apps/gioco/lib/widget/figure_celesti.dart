import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../servizi/modi.dart';
import '../servizi/aspetto_remoto.dart';
import '../tema.dart';
import 'movimento.dart';

bool get atlanteAttivo => AspettoRemoto.funzione('atlante_illustrato');

/// Polilinee in un campo di 100 × 70. Il primo tratto è la sagoma,
/// i successivi incisioni indipendenti. Ogni gruppo di 4 cifre è XXYY.
class FiguraAstrale {
  final String nome;
  final int tinta;
  final String disegno;
  const FiguraAstrale(this.nome, this.tinta, this.disegno);
  Color get colore => Color(0xFF000000 | tinta);
  List<List<Offset>> get tratti => _cache.putIfAbsent(
      this,
      () => [
            for (final tratto in disegno.split('/'))
              [
                for (final p in tratto.split(' '))
                  Offset(double.parse(p.substring(0, 2)),
                      double.parse(p.substring(2)))
              ]
          ]);
  static final _cache = <FiguraAstrale, List<List<Offset>>>{};
}

const cielo = 'Cielo, luce e orientamento';
const viaggi = 'Viaggi e grandi distanze';
const musica = 'Musica e strumenti';
const emozioni = 'Emozioni e sentimenti';
const vette = 'Montagna e neve';
const citta = 'Grandi città';
const figureAstrali = <String, FiguraAstrale>{
  cielo: FiguraAstrale('Il Faro', 0x66D9F5,
      '3555 4225 3824 3821 4221 4213 3813 5005 6213 5813 5821 6221 6224 5825 6555 3555/4213 5813/4221 5821/4225 5825/4033 6029/3842 6237/4655 4646 5043 5446 5455/0856 2251 3555 2661 1262/6555 8052 9357/3463 4860 6563 7860/5013 5021/4215 0707 0628 4219/5815 9307 9428 5819'),
  viaggi: FiguraAstrale('Il Galeone', 0x75E1D2,
      '0942 3446 6646 9237 7656 6061 2858 0942/1547 7452 9138/4846 4805 6309 4813/4813 2337 4840 4813/5215 7235 5240 5215/2342 1919 0738 2342/7342 7316 8733 7337/1062 2460 4265 6662 8864'),
  musica: FiguraAstrale('La Lira', 0xE2B1FF,
      '4965 2955 1834 1613 2405 3408 3214 2515 3034 4043 5045 6043 7034 7515 6814 6608 7605 8413 8234 7155 4965/2518 7518/3418 4143/4418 4644/5618 5444/6618 5943/2339 3851 5054 6251 7739'),
  emozioni: FiguraAstrale('Il Cuore alato', 0xFF99BC,
      '5061 2837 2723 3516 4316 5023 5716 6516 7323 7237 5061/2725 0508 1127 2436 1133 1943 3448/7325 9508 8927 7636 8933 8143 6648/2837 5023 7237 5043 2837/5043 5061'),
  vette: FiguraAstrale('Il Drago dei ghiacci', 0x8EDBFF,
      '0944 2123 3518 2907 4616 5630 6933 8621 9238 7954 5761 3355 4749 6949 8041 6042 4032 2540 0944/4522 6305 8507 7115 6527 5630/2922 2031 2632 2922/4530 5619 7115/1045 2150 3937/5761 6949 7954'),
  citta: FiguraAstrale('La Cittadella', 0xFFC689,
      '1058 1020 1809 2620 2631 3931 3918 5004 6118 6131 7431 7420 8209 9020 9058 1058/3918 6118/1020 2620 2658/7458 7420 9020/3958 3944 5035 6144 6158/1858 2865 7265 8258'),
  'Animali di casa e del bosco': FiguraAstrale('L’Orsa di cristallo', 0x8CE3F6,
      '0529 1521 2113 2717 4112 6915 8523 9119 9427 8834 8456 7456 6840 4441 3556 2456 2734 1237 0529/1521 2723 2734 4112 4441 6915 6840 8523/2734 4441/2124 1927 2326 2124'),
  'Libri e cultura': FiguraAstrale('Il Libro eterno', 0xC4ADFF,
      '5060 3251 0748 0714 3216 5024 6816 9314 9348 6851 5060/5024 5060/0714 1708 3712 5024 6312 8308 9314/1625 3428 4333/1635 3338 4343/5732 8023/5743 8034'),
  'Fiumi e acque': FiguraAstrale('Il Leviatano', 0x70DCE9,
      '0639 1724 3621 5629 7235 8228 7413 8718 9509 9127 9240 7453 5153 2655 0948 0639/0943 2846 4941 3263 5552/3621 4941 7235 7453/1831 2331 2134 1831/2619 2409 1506/2619 3508 4109'),
  'Colazione e cose dolci': FiguraAstrale('La Cornucopia', 0xFFB788,
      '0854 2351 3337 4619 6210 7716 8433 7749 5654 3261 1861 0854/6210 5324 5539 6552 7749/5324 6723 6934 5739/6934 8433/4619 4341 5654/3337 3249 4058/8046 9043 9652 8960 8056 8046'),
  'Idee della scienza e del pensiero': FiguraAstrale('L’Astrolabio', 0x88E4EF,
      '5004 7214 8035 7256 5066 2856 2035 2814 5004/5004 5430 8035 5440 5066 4640 2035 4630 5004/2814 7256/2856 7214/2035 0648 1453 5046 8629 9418 8614 7214'),
  'Piccole creature': FiguraAstrale('La Farfalla', 0xF9A2EA,
      '5033 3014 0907 1130 2839 1648 2462 3855 5040 6255 7662 8448 7239 8930 9107 7014 5033/3909 5026 5054/6109 5026/0907 2839 5033 7239 9107/2839 3855/7239 6255'),
  'Bagno e pulizia': FiguraAstrale('La Goccia', 0x88EBFF,
      '5004 7030 7344 6459 5065 3659 2744 3030 5004/5004 4232 2744 5065 7344 4232 7030/1452 0860 3265/8652 9260 6865'),
  'Verdure e cucina': FiguraAstrale('Il Germoglio', 0x94E9AF,
      '5042 2439 1427 0911 3215 4525 5042 5819 7409 9206 8329 7037 5042/5061 5042 0911/5042 9206/1457 3453 5061 7253 8957'),
  'Vulcani, vette e pianeti': FiguraAstrale('Il Vulcano', 0xFFAB70,
      '0658 2740 4022 6022 7341 9458 0658/4022 4837 4252 6033 6022/4522 2709 1614/5020 5404/5722 7408 8614/2740 4252 2058/6033 7341 5858'),
  'Oggetti di tutti i giorni': FiguraAstrale('La Chiave', 0xFAD488,
      '1223 2915 4423 4831 9231 9249 8449 8439 7739 7746 6946 6939 4839 4447 2955 1247 0735 1223/2035 2924 3835 2946 2035/1223 2035 1247/4423 3835 4447'),
  'Tecnologia di casa': FiguraAstrale('Il Satellite', 0x8FD5FF,
      '3531 4817 6534 5248 3531/3925 1607 0520 2939 3925/6041 7129 9549 8462 6041/4541 3750/2136 2456 4460 2136/2456 1465/1810 0823/8340 7251'),
  'Paesi e terre del mondo': FiguraAstrale('Il Globo', 0x90E7D1,
      '5005 7213 8135 7257 5065 2857 1935 2813 5005/5005 3619 3235 3651 5065 6451 6835 6419 5005/2813 3619 6419 7213/1935 8135/2857 3651 6451 7257/5005 5065'),
  "Sapori di mare e d'estate": FiguraAstrale('La Conchiglia', 0xFFBEAA,
      '5063 1134 1021 2115 3408 5005 6608 7915 9021 8934 5063/2115 5063 3408/5005 5063 6608/5063 7915/3553 3063 7063 6553'),
  'Volare in alto': FiguraAstrale('La Rondine', 0x9CCAFE,
      '0407 3619 5130 6425 7723 9608 8238 6043 3362 4144 1750 3136 0407/3136 5130 4144 6043 7723/3619 3136/8238 7723'),
  'Mestieri': FiguraAstrale('Il Martello', 0xFFC389,
      '1523 2509 5207 8126 8623 9530 8347 7340 7435 6027 3463 2355 4820 3217 1523/4820 6027 7019/4738 3631/2652 3860'),
  'Sport': FiguraAstrale('La Coppa', 0xFADE89,
      '2509 7509 7031 5644 5653 7261 2861 4453 4444 3031 2509/2615 0915 1430 3436/7415 9115 8630 6636/3031 5038 7031/4444 5644/4453 5653'),
  'Mezzi di trasporto': FiguraAstrale('La Mongolfiera', 0xFABAAA,
      '5005 7009 8124 7638 6052 4052 2438 1924 3009 5005/4052 4364 5764 6052/5005 3722 4038 4652/5005 6322 6038 5452/1924 8124/2438 7638'),
  'Savana e foreste': FiguraAstrale('Il Leone', 0xFFD797,
      '5004 7209 8523 7846 6455 5066 3655 2246 1523 2809 5004/2725 3716 6316 7325 6149 5055 3949 2725/2725 4531 5041 5531 7325/3949 5041 6149/1523 2725 2809/7209 7325 8523'),
  'Mobili e stanze': FiguraAstrale('La Dimora', 0xE5C5FF,
      '0734 5006 9334 8134 8160 1960 1934 0734/1934 5014 8134/4060 4039 6039 6060/6415 6406 7306 7321/2636 3436 3444 2644 2636'),
};
const stellaPolare = FiguraAstrale('La Stella polare', 0xCCBBFF,
    '5003 5724 7614 6630 9535 6640 7656 5746 5067 4346 2456 3440 0535 3430 2414 4324 5003/5003 5067/0535 9535/2414 7656/2456 7614');

const legamiCelesti = [(cielo, viaggi), (musica, emozioni), (vette, citta)];
const _fanale = <String, Offset>{
  'candela': Offset(50, 17),
  'pioggia': Offset(42, 25),
  'nebbia': Offset(7, 7),
  'arcobaleno': Offset(94, 28),
  'cometa': Offset(38, 13),
  'vento': Offset(58, 25),
  'nuvola': Offset(6, 28),
  'barometro': Offset(38, 42),
  'fulmine': Offset(93, 7),
  'bussola': Offset(50, 43),
  'marea': Offset(26, 61),
  'eclissi': Offset(62, 13),
  'faro': Offset(50, 5),
  'ombra': Offset(65, 55),
  'alba': Offset(80, 52),
  'mappa': Offset(35, 55),
  'bandiera': Offset(62, 37),
};

/// Le parole simbolo hanno un posto fisso nel disegno. La chiave è quella
/// del catalogo italiano anche quando si gioca con una traduzione.
const _simboli = <String, Map<String, Offset>>{
  cielo: _fanale,
  viaggi: {
    'nave': Offset(48, 5),
    'ancora': Offset(28, 58),
    'oceano': Offset(42, 65),
    'ponte': Offset(66, 46)
  },
  musica: {
    'violino': Offset(34, 18),
    'violoncello': Offset(44, 18),
    'chitarra': Offset(56, 18),
    'pianoforte': Offset(66, 18),
    'musica': Offset(50, 45)
  },
  emozioni: {
    'cuore': Offset(50, 43),
    'libertà': Offset(5, 8),
    'speranza': Offset(95, 8)
  },
  vette: {
    'ghiaccio': Offset(29, 22),
    'neve': Offset(63, 5),
    'grotta': Offset(57, 61)
  },
  citta: {
    'roma': Offset(50, 35),
    'parigi': Offset(50, 4),
    'metropolitana': Offset(28, 65)
  },
  'Animali di casa e del bosco': {
    'orso': Offset(21, 24),
    'riccio': Offset(24, 56)
  },
  'Libri e cultura': {
    'libro': Offset(50, 24),
    'romanzo': Offset(34, 28),
    'traduzione': Offset(80, 23)
  },
  'Fiumi e acque': {'delfino': Offset(18, 31), 'estuario': Offset(95, 9)},
  'Colazione e cose dolci': {'uva': Offset(90, 43), 'miele': Offset(8, 54)},
  'Idee della scienza e del pensiero': {
    'magnete': Offset(50, 4),
    'gravità': Offset(50, 66),
    'equilibrio': Offset(50, 35)
  },
  'Piccole creature': {
    'farfalla': Offset(50, 33),
    'metamorfosi': Offset(50, 54)
  },
  'Bagno e pulizia': {'acqua': Offset(50, 5), 'rubinetto': Offset(50, 23)},
  'Verdure e cucina': {'carota': Offset(50, 61), 'lattuga': Offset(9, 11)},
  'Vulcani, vette e pianeti': {
    'vulcano': Offset(40, 22),
    'etna': Offset(60, 22),
    'terremoto': Offset(42, 52)
  },
  'Oggetti di tutti i giorni': {
    'chiave': Offset(29, 24),
    'lucchetto': Offset(92, 49)
  },
  'Tecnologia di casa': {
    'antenna': Offset(24, 56),
    'modem': Offset(37, 50),
    'batteria': Offset(16, 7)
  },
  'Paesi e terre del mondo': {
    'antartide': Offset(50, 65),
    'groenlandia': Offset(36, 19),
    'australia': Offset(64, 51)
  },
  "Sapori di mare e d'estate": {
    'granchio': Offset(50, 63),
    'aragosta': Offset(50, 5)
  },
  'Volare in alto': {
    'aquilone': Offset(4, 7),
    'razzo': Offset(96, 8),
    'paracadute': Offset(33, 62)
  },
  'Mestieri': {'architetto': Offset(52, 7), 'calzolaio': Offset(95, 30)},
  'Sport': {
    'atletica': Offset(25, 9),
    'calcio': Offset(50, 38),
    'nuoto': Offset(44, 53)
  },
  'Mezzi di trasporto': {
    'ascensore': Offset(40, 52),
    'semaforo': Offset(50, 5)
  },
  'Savana e foreste': {'ghepardo': Offset(45, 31), 'leopardo': Offset(55, 31)},
  'Mobili e stanze': {
    'finestra': Offset(26, 36),
    'lampada': Offset(50, 14),
    'scala': Offset(40, 60)
  },
};

/// Anche le stelle ritirate rimangono nel diario. Solo quelle giocabili
/// sono richieste nella tavola e per il titolo Custode.
Map<String, List<Enigma>> tavoleAttive(Gioco g) {
  final gruppi = <String, List<Enigma>>{};
  final visti = <String>{};
  for (final e in g.catalogo.tutti) {
    if (g.catalogoFermi.contains(e.id) || !visti.add(e.id)) continue;
    (gruppi[g.temaDi(e) ?? 'Varie'] ??= []).add(e);
  }
  return gruppi;
}

class TavolaAstrale {
  final String tema;
  final List<Enigma> enigmi;
  final Set<String> risolti;
  TavolaAstrale(this.tema, List<Enigma> parole, Set<String> ris)
      : enigmi = List.unmodifiable(parole),
        risolti = {
          for (final e in parole)
            if (ris.contains(e.id)) e.id
        };
  FiguraAstrale get figura => figureAstrali[tema] ?? stellaPolare;
  bool get completa => enigmi.isNotEmpty && risolti.length == enigmi.length;
  double get quota => enigmi.isEmpty ? 0 : risolti.length / enigmi.length;
  late final paroleAccese = {
    for (final e in enigmi)
      if (risolti.contains(e.id)) e.parolaItaliana
  };
  // Le posizioni dipendono solo dalla tavola e dagli ID, mai dalla lingua o dall'ordine delle vittorie.
  late final List<Offset> punti = _stelle();
  List<Offset> _stelle() {
    final m = <String, Offset>{};
    final tratti = figura.tratti;
    final candidati = tratti.expand((s) => s).toSet();
    if (_simboli[tema] case final simboli?) {
      for (final e in enigmi) {
        final p = simboli[e.parolaItaliana];
        if (p != null && !m.containsValue(p)) m[e.id] = p;
      }
    }
    candidati.removeAll(m.values);
    // Prima gli spigoli più distanti fra loro, poi le suddivisioni dei tratti.
    final ordine = enigmi.where((e) => !m.containsKey(e.id)).toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    var frazioni = 2;
    final dist = <Offset, double>{};
    void aggiorna(Offset p) {
      for (final q in candidati) {
        dist[q] = math.min(dist[q] ?? double.infinity, (p - q).distanceSquared);
      }
    }

    for (final p in m.values) {
      aggiorna(p);
    }
    for (final e in ordine) {
      while (candidati.isEmpty) {
        for (final tratto in tratti) {
          for (int i = 1; i < tratto.length; i++) {
            for (int j = 1; j < frazioni; j += 2) {
              candidati
                  .add(Offset.lerp(tratto[i - 1], tratto[i], j / frazioni)!);
            }
          }
        }
        candidati.removeAll(m.values);
        for (final p in m.values) {
          aggiorna(p);
        }
        frazioni *= 2;
      }
      final p =
          candidati.reduce((a, b) => (dist[a] ?? 0) >= (dist[b] ?? 0) ? a : b);
      m[e.id] = p;
      candidati.remove(p);
      aggiorna(p);
    }
    return [for (final e in enigmi) m[e.id]!];
  }
}

class IncisioneAstrale extends CustomPainter {
  final TavolaAstrale tavola;
  final double fase;
  final int? selezione;
  final bool sigillo;
  final bool scena;
  IncisioneAstrale(this.tavola,
      {this.fase = 1,
      this.selezione,
      this.sigillo = false,
      this.scena = false});

  static double scala(Size size) =>
      math.min(size.width / 100, size.height / 70);
  static Offset origine(Size size) =>
      size.center(Offset.zero) - const Offset(50, 35) * scala(size);
  static Offset schermo(Size size, Offset p) => origine(size) + p * scala(size);

  @override
  void paint(Canvas c, Size s) {
    if (s.isEmpty) return;
    final k = scala(s);
    c.save();
    c.clipRect(Offset.zero & s);
    c.translate(origine(s).dx, origine(s).dy);
    c.scale(k);
    final f = tavola.figura, tratti = f.tratti;
    final q = sigillo ? 1.0 : tavola.quota, col = f.colore;
    final oro = const Color(0xFFFFDB93);
    final faccia = Path()..addPolygon(tratti.first, true);
    final matita = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeCap = StrokeCap.round;
    final luce = Paint();
    void alone(Offset o, double r, Color color) {
      c.drawCircle(
          o,
          r,
          luce
            ..shader =
                ui.Gradient.radial(o, r, [color, color.withValues(alpha: 0)]));
      luce.shader = null;
    }

    alone(const Offset(50, 35), 48, col.withValues(alpha: .07 + .17 * q));
    c.drawPath(
        faccia,
        luce
          ..shader =
              ui.Gradient.linear(const Offset(22, 5), const Offset(75, 63), [
            col.withValues(alpha: .04 + .46 * q),
            col.withValues(alpha: .02 + .07 * q),
            oro.withValues(alpha: .02 + .32 * q)
          ], const [
            0,
            .5,
            1
          ]));
    luce.shader = null;
    c.save();
    c.clipPath(faccia);
    for (int i = 1; i < tratti.first.length; i += 2) {
      c.drawPath(
          Path()
            ..addPolygon(
                [tratti.first[i - 1], tratti.first[i], const Offset(49, 34)],
                true),
          luce..color = col.withValues(alpha: .13 * q));
    }
    c.restore();
    final attive = <Offset>{};
    for (final (i, p) in tavola.punti.indexed) {
      if (tavola.risolti.contains(tavola.enigmi[i].id)) attive.add(p);
    }
    for (final (j, tratto) in tratti.indexed) {
      final path = Path()..addPolygon(tratto, false);
      c.drawPath(
          path,
          matita
            ..strokeWidth = (j == 0 ? .58 : .34) + .34 / k
            ..color = col.withValues(alpha: .28 + .56 * q));
      if (q > 0) {
        for (int i = 1; i < tratto.length; i++) {
          final a = tratto[i - 1], b = tratto[i];
          if (q < 1 && !attive.contains(a) && !attive.contains(b)) continue;
          final t =
              q == 1 || attive.contains(a) && attive.contains(b) ? 1.0 : .52;
          final start = attive.contains(b) ? b : a, end = start == b ? a : b;
          c.drawLine(
              start,
              Offset.lerp(start, end, t * fase)!,
              matita
                ..strokeWidth = (j == 0 ? .6 : .36) + .18 / k
                ..color = oro.withValues(alpha: .92));
        }
      }
    }
    if (tavola.tema == cielo && !sigillo) {
      final note = tavola.paroleAccese;
      if (note.contains('nebbia')) {
        for (int i = 0; i < 4; i++) {
          alone(Offset(20 + 19.0 * i, 49 + i % 2 * 4.0), 15,
              const Color(0x3DCEE8FF));
        }
      }
      if (note.contains('marea')) {
        for (int i = 0; i < 3; i++) {
          final y = 59.0 + 3 * i;
          c.drawPath(
              Path()
                ..moveTo(3, y)
                ..relativeQuadraticBezierTo(12, -5, 24, 0)
                ..relativeQuadraticBezierTo(12, 5, 24, 0)
                ..relativeQuadraticBezierTo(12, -5, 24, 0)
                ..relativeQuadraticBezierTo(12, 5, 24, 0),
              matita
                ..color = col
                ..strokeWidth = .5);
        }
      }
      if (note.contains('alba'))
        alone(const Offset(80, 52), 21, const Color(0xCCFF9B5A));
      if (note.contains('fulmine'))
        c.drawPath(
            Path()
              ..addPolygon(const [
                Offset(93, 7),
                Offset(85, 17),
                Offset(89, 17),
                Offset(80, 33),
                Offset(94, 14),
                Offset(90, 14)
              ], true),
            luce..color = const Color(0xDEFFF6D8));
      if (note.contains('bussola')) {
        c.drawCircle(
            const Offset(50, 43),
            4.6,
            matita
              ..color = oro
              ..strokeWidth = .44);
        c.drawLine(const Offset(48, 47), const Offset(52, 39),
            matita..strokeWidth = .95);
      }
      if (note.contains('candela') || q > .8) {
        const o = Offset(50, 17);
        alone(o, 13, oro);
        c.save();
        c.translate(50, 17);
        c.rotate((fase - 1) * .52);
        for (final verso in [-1, 1]) {
          final dx = 48.0 * verso;
          c.drawPath(
              Path()
                ..addPolygon(
                    [Offset.zero, Offset(dx, -13), Offset(dx, 10)], true),
              luce
                ..shader = ui.Gradient.linear(Offset.zero, Offset(dx, 0),
                    [oro.withValues(alpha: .77), oro.withValues(alpha: 0)]));
        }
        c.restore();
        luce.shader = null;
      }
    }
    if (!sigillo && tavola.tema != cielo) {
      // Il primo simbolo ritrovato lascia una piccola rosa dei venti.
      final segni = _simboli[tavola.tema];
      final cuore = segni?.keys.where(tavola.paroleAccese.contains).firstOrNull;
      if (cuore != null) {
        final punto = segni![cuore]!;
        alone(punto, 9, col.withValues(alpha: .62));
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + (scena ? (1 - fase) * math.pi / 2 : 0);
          c.drawLine(
              punto + Offset.fromDirection(a, 3.8),
              punto + Offset.fromDirection(a, i.isEven ? 6 : 5),
              matita
                ..color = oro
                ..strokeWidth = .45);
        }
      }
    }
    final r = (1.08 + .48 / k) * (tavola.punti.length > 28 ? .76 : 1);
    for (final (i, p) in tavola.punti.indexed) {
      if (!attive.contains(p)) {
        c.drawCircle(p, r * .55, luce..color = const Color(0xB4C7DEF2));
        continue;
      }
      final a = r * (i % 4 == 0 ? 1.36 : 1);
      alone(p, a * 3.6, oro.withValues(alpha: .84));
      c.drawCircle(p, a * .82, luce..color = Colors.white);
      if (i % 4 == 0 || i == selezione || scena && q == 1) {
        c.drawPath(
            Path()
              ..moveTo(p.dx, p.dy - a * 2.9)
              ..relativeLineTo(a * .5, a * 2.4)
              ..relativeLineTo(a * 1.6, a * .5)
              ..relativeLineTo(-a * 1.6, a * .5)
              ..relativeLineTo(-a * .5, a * 2.4)
              ..relativeLineTo(-a * .5, -a * 2.4)
              ..relativeLineTo(-a * 1.6, -a * .5)
              ..relativeLineTo(a * 1.6, -a * .5)
              ..close(),
            luce..color = const Color(0xFFFFF8D8));
      }
      if (i == selezione)
        c.drawCircle(
            p,
            4.2,
            matita
              ..strokeWidth = .48
              ..color = Colors.white);
    }
    if (scena && fase < 1) {
      final x = selezione;
      final p = x == null ? const Offset(50, 33) : tavola.punti[x];
      final pos = Offset.lerp(const Offset(10, 68), p, fase)! -
          Offset(0, math.sin(math.pi * fase) * 24);
      alone(pos, 10, oro);
      c.drawCircle(pos, 1.4, luce..color = Colors.white);
    }
    c.restore();
  }

  @override
  bool shouldRepaint(IncisioneAstrale old) =>
      old.tavola != tavola ||
      old.fase != fase ||
      old.selezione != selezione ||
      old.sigillo != sigillo ||
      old.scena != scena;
}

/// Nuove pagine oltre 32 parole, nessuna vittoria esclusa nei temi estesi.
List<TavolaAstrale> pagineAstrali(
    String tema, List<Enigma> elenco, Set<String> risolti) {
  final pagine = <TavolaAstrale>[];
  for (int i = 0; i < elenco.length; i += 32) {
    pagine.add(TavolaAstrale(
        tema, elenco.sublist(i, math.min(i + 32, elenco.length)), risolti));
  }
  return pagine;
}

class QuadroAstrale extends StatelessWidget {
  final TavolaAstrale tavola;
  final int? selezione;
  final ValueChanged<int>? scegli;
  final bool scena;
  const QuadroAstrale(this.tavola,
      {super.key, this.selezione, this.scegli, this.scena = false});
  @override
  Widget build(BuildContext context) {
    final ferma = !scena || movimentoRidotto(context);
    return DecoratedBox(
        decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(15),
            gradient: RadialGradient(radius: .85, colors: [
              tavola.figura.colore.withValues(alpha: .17),
              const Color(0xB2080922)
            ])),
        child: LayoutBuilder(builder: (context, b) {
          final s = b.biggest;
          return GestureDetector(
              onTapUp: scegli == null
                  ? null
                  : (d) {
                      int? vicina;
                      double r = 25;
                      for (final (i, p) in tavola.punti.indexed) {
                        if (!tavola.risolti.contains(tavola.enigmi[i].id))
                          continue;
                        final distanza =
                            (IncisioneAstrale.schermo(s, p) - d.localPosition)
                                .distance;
                        if (distanza < r) {
                          r = distanza;
                          vicina = i;
                        }
                      }
                      if (vicina != null) scegli!(vicina);
                    },
              child: RepaintBoundary(
                  child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: ferma ? 1 : 0, end: 1),
                      duration: ferma
                          ? Duration.zero
                          : const Duration(milliseconds: 1270),
                      curve: Curves.easeOutCubic,
                      builder: (context, f, _) => CustomPaint(
                          size: s,
                          painter: IncisioneAstrale(tavola,
                              fase: f, selezione: selezione, scena: scena)))));
        }));
  }
}

Future<void> esploraFigura(
    BuildContext context, Gioco gioco, String tema, List<Enigma> lista,
    {String? ultima}) {
  if (lista.isEmpty) return Future.value();
  final pagine = pagineAstrali(tema, lista, gioco.progressi.risolti);
  final coppia =
      legamiCelesti.where((x) => x.$1 == tema || x.$2 == tema).firstOrNull;
  final coppiaVinta = coppia != null &&
      incontriVinti(gioco, tavoleAttive(gioco)).contains(coppia);
  var pagina = math.max(
      0, pagine.indexWhere((p) => p.enigmi.any((e) => e.id == ultima)));
  int? scelta;
  if (ultima != null && pagine[pagina].risolti.contains(ultima))
    scelta = pagine[pagina].enigmi.indexWhere((e) => e.id == ultima);
  return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      sheetAnimationStyle:
          movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
      builder: (context) => StatefulBuilder(builder: (context, cambia) {
            final t = pagine[pagina], f = t.figura;
            final e = scelta == null ? null : t.enigmi[scelta!];
            final ricordo = gioco.progressi.stelle[e?.id];
            final data = DateTime.tryParse(ricordo?.quando ?? '');
            return SafeArea(
                child: FractionallySizedBox(
                    heightFactor: .89,
                    child: Column(children: [
                      Padding(
                          padding: const EdgeInsets.fromLTRB(18, 8, 6, 6),
                          child: Row(children: [
                            Expanded(
                                child: Text(tr(f.nome),
                                    style: serif(25, color: kOroChiaro))),
                            IconButton(
                                onPressed: () => Navigator.pop(context),
                                tooltip: tr('Chiudi'),
                                icon: const Icon(Icons.close))
                          ])),
                      Expanded(
                          child: ListView(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 18),
                              children: [
                            if (pagine.length > 1)
                              Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                        onPressed: pagina == 0
                                            ? null
                                            : () => cambia(() {
                                                  pagina--;
                                                  scelta = null;
                                                }),
                                        tooltip:
                                            MaterialLocalizations.of(context)
                                                .previousPageTooltip,
                                        icon: const Icon(Icons.chevron_left)),
                                    Text('${pagina + 1} / ${pagine.length}'),
                                    IconButton(
                                        onPressed: pagina + 1 == pagine.length
                                            ? null
                                            : () => cambia(() {
                                                  pagina++;
                                                  scelta = null;
                                                }),
                                        tooltip:
                                            MaterialLocalizations.of(context)
                                                .nextPageTooltip,
                                        icon: const Icon(Icons.chevron_right))
                                  ]),
                            AspectRatio(
                                aspectRatio: 1.45,
                                child: QuadroAstrale(t,
                                    key: ValueKey(pagina),
                                    scena: true,
                                    selezione: scelta,
                                    scegli: (i) => cambia(() => scelta = i))),
                            const SizedBox(height: 12),
                            Text(
                                tr('{id} stelle accese su {t}', {
                                  'id': t.risolti.length,
                                  't': t.enigmi.length
                                }),
                                style: TextStyle(color: f.colore, fontSize: 14),
                                textAlign: TextAlign.center),
                            if (e != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                  liveRegion: true,
                                  child: Text(e.parola,
                                      style: serif(24),
                                      textAlign: TextAlign.center)),
                              if (e.definizione.isNotEmpty)
                                Text(e.definizione,
                                    textAlign: TextAlign.center),
                              if (data != null)
                                Text(
                                    tr('Trovata il {first}', {
                                      'first': MaterialLocalizations.of(context)
                                          .formatShortDate(data)
                                    }),
                                    textAlign: TextAlign.center),
                              if (ricordo?.tentativi != null &&
                                  ricordo?.indizi != null)
                                Text(
                                    tr('{t} tentativi · {i} indizi', {
                                      't': ricordo!.tentativi,
                                      'i': ricordo.indizi
                                    }),
                                    textAlign: TextAlign.center),
                            ],
                            const SizedBox(height: 12),
                            Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                alignment: WrapAlignment.center,
                                children: [
                                  for (final (i, parola) in t.enigmi.indexed)
                                    if (t.risolti.contains(parola.id))
                                      ChoiceChip(
                                          label: Text(parola.parola),
                                          selected: i == scelta,
                                          onSelected: (_) =>
                                              cambia(() => scelta = i))
                                ]),
                            if (coppia != null) ...[
                              const SizedBox(height: 8),
                              if (coppiaVinta)
                                TextButton.icon(
                                    icon: const Icon(Icons.auto_awesome,
                                        size: 17),
                                    label: Text(tr(titoliIncontro[coppia.$1]!),
                                        textAlign: TextAlign.center),
                                    onPressed: () =>
                                        esploraIncontro(context, coppia))
                              else
                                Text(tr('Completa le due figure per scoprire la loro storia.'),
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        color: kSmorto, fontSize: 13)),
                              if (!coppiaVinta)
                                Text(
                                    '${tr(figureAstrali[coppia.$1]!.nome)}  ·  ${tr(figureAstrali[coppia.$2]!.nome)}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(color: kOroChiaro)),
                            ],
                            const SizedBox(height: 16)
                          ]))
                    ])));
          }));
}

class IncontroCeleste extends StatelessWidget {
  final (String, String) coppia;
  const IncontroCeleste(this.coppia, {super.key});
  @override
  Widget build(BuildContext context) {
    final (a, b) = coppia;
    final fermo = movimentoRidotto(context);
    return Semantics(
        label: '${tr(figureAstrali[a]!.nome)} · ${tr(figureAstrali[b]!.nome)}',
        child: RepaintBoundary(
            child: TweenAnimationBuilder<double>(
                tween: Tween(begin: fermo ? 1 : 0, end: 1),
                duration: fermo ? Duration.zero : const Duration(seconds: 3),
                curve: Curves.easeInOut,
                builder: (_, fase, __) => CustomPaint(
                    size: const Size(double.infinity, 105),
                    painter: _Incontro(a, b, fase)))));
  }
}

class _Incontro extends CustomPainter {
  final String a, b;
  final double t;
  _Incontro(this.a, this.b, this.t);
  @override
  void paint(Canvas c, Size s) {
    void disegna(String tema, double x, double y, double lato) {
      c.save();
      c.translate(x - lato / 2, y - lato * .35);
      IncisioneAstrale(TavolaAstrale(tema, [], {}), sigillo: true)
          .paint(c, Size(lato, lato * .7));
      c.restore();
    }

    final w = s.width, h = s.height;
    final k = math.min(w * .44, h * 1.35);
    final path = Path()
      ..moveTo(w * .18, h * .62)
      ..quadraticBezierTo(w * .44, -h * .19, w * .82, h * .53);
    c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..color = kBordoOro);
    disegna(a == vette ? b : a, w * .74, h * .54, k);
    disegna(
        a == vette ? a : b,
        w * (.14 + .26 * t),
        h * (a == vette ? .26 : .67) - math.sin(t * math.pi) * h * .18,
        k * .62);
    final p = path.computeMetrics().first;
    final pos = p.getTangentForOffset(p.length * t)?.position;
    if (pos != null) c.drawCircle(pos, 2.4, Paint()..color = kOroChiaro);
  }

  @override
  bool shouldRepaint(_Incontro old) => t != old.t || a != old.a || b != old.b;
}

List<(String, String)> incontriVinti(
    Gioco gioco, Map<String, List<Enigma>> per) {
  final titoli = Modi(gioco.progressi).costellazioniComplete;
  bool completa(String t) =>
      titoli.contains(t) ||
      (per[t] != null &&
          per[t]!.length >= 3 &&
          per[t]!.every((e) => gioco.progressi.risolti.contains(e.id)));
  return [
    for (final coppia in legamiCelesti)
      if (completa(coppia.$1) && completa(coppia.$2)) coppia
  ];
}

const titoliIncontro = {
  cielo: 'Il ritorno del Galeone',
  musica: 'La prima nota',
  vette: 'Il guardiano delle torri',
};
const storieIncontro = {
  cielo:
      'Da cento notti il porto era vuoto. Quando hai acceso il Faro, una vela ha risposto al largo. Dalla nave, un segnale. «Grazie per averci riportato a casa.»',
  musica:
      'La Lira aveva tutte le corde, ma non suonava. Poi il Cuore ha battuto una volta. E la seconda è stata la Lira a rispondere.',
  vette:
      'Per anni la Cittadella ha temuto il Drago. Stanotte ha aperto le ali sulle torri e la grandine si è fermata sulle sue scaglie.',
};
Future<void> esploraIncontro(BuildContext context, (String, String) coppia) =>
    showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
                backgroundColor: const Color(0xff12152c),
                scrollable: true,
                title: Text(tr(titoliIncontro[coppia.$1]!),
                    style: serif(22, color: kOroChiaro)),
                content: Column(mainAxisSize: MainAxisSize.min, children: [
                  SizedBox(width: 300, child: IncontroCeleste(coppia)),
                  const SizedBox(height: 12),
                  Text(tr(storieIncontro[coppia.$1]!),
                      textAlign: TextAlign.center),
                ]),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(c),
                      child: Text(tr('Chiudi')))
                ]));
