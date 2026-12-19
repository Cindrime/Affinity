import '../widget/stato_vuoto.dart';
import '../widget/movimento.dart' show movimentoRidotto;
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/ritmo.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/dati.dart';
import '../servizi/missioni.dart';
import '../tema.dart';
import 'negozio.dart' show Intestazione;
import '../servizi/lingua.dart';

/// Una stella della mappa: una parola degli enigmi, con il suo contatore mondiale.
class _Stella {
  final String parola;
  /// La parola italiana: il server conta le scoperte per questa, in tutte le lingue.
  final String chiave;
  final Offset pos;
  int conta = 0;
  bool accesa = false;
  String chi = '';
  String? quando;
  _Stella(this.parola, this.pos, {String? chiave}) : chiave = chiave ?? parola;
}

/// Mappa universale: tutte le parole del gioco come stelle. Ogni parola si accende per tutti
/// dopo un certo numero di scoperte o usi nelle partite di tutti i giocatori; chi la accende
/// ne diventa lo Scopritore. Le parole spente restano nascoste per non rovinare gli enigmi.
class SchermataMappa extends StatefulWidget {
  final Gioco gioco;

  /// Solo per le foto di prova: dati del server già pronti.
  final Map<String, dynamic>? prova;
  const SchermataMappa({super.key, required this.gioco, this.prova});
  @override
  State<SchermataMappa> createState() => _SchermataMappaState();
}

class _SchermataMappaState extends State<SchermataMappa> {
  static const lato = 1700.0;
  late final CicloRitmo _battito = CicloRitmo(1.8, fpsMassimi: 24)..repeat();
  final _areaMappa = GlobalKey();
  final _vista = TransformationController();
  List<_Stella> _stelle = [];
  List<(Offset, Offset)> _linee = [];
  int _soglia = 5, _trovateSett = 0, _obiettivo = 100;
  bool _carica = true, _offline = false;

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    if (widget.prova == null) Obiettivi.evento(g.progressi, 'mappa');
    _prepara();
  }

  @override
  void dispose() {
    _battito.dispose();
    _vista.dispose();
    super.dispose();
  }

  /// Posizione fissa di ogni parola: spirale «a girasole», ordinata con un hash stabile.
  static int _hash(String s) {
    var h = 2166136261;
    for (final c in s.codeUnits) {
      h = ((h ^ c) * 16777619) & 0x7fffffff;
    }
    return h;
  }

  Future<void> _prepara() async {
    // posizioni dalla parola italiana: la stessa stella è nello stesso posto in ogni lingua
    final chiavi = {for (final e in g.catalogo.tutti) e.parolaItaliana: e.parola};
    final parole = chiavi.keys.toList()..sort((a, b) => _hash(a).compareTo(_hash(b)));
    final passo = (lato / 2 - 60) / math.sqrt(parole.length + 1);
    _stelle = [
      for (var i = 0; i < parole.length; i++)
        _Stella(
          chiavi[parole[i]]!, chiave: parole[i],
          Offset(lato / 2, lato / 2) +
              Offset.fromDirection(i * 2.399963, passo * math.sqrt(i + 1) + (_hash(parole[i]) % 17 - 8).toDouble()),
        ),
    ];
    final dati = widget.prova ?? await g.scaricaMappa();
    if (!mounted) return;
    if (dati == null) {
      setState(() {
        _carica = false;
        _offline = true;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) => _centra());
      return;
    }
    _soglia = math.max(1, (dati['soglia'] as num? ?? 5).toInt());
    final sett = dati['settimana'] as Map? ?? const {};
    _trovateSett = (sett['trovate'] as num? ?? 0).toInt();
    _obiettivo = math.max(1, (sett['obiettivo'] as num? ?? 100).toInt());
    final mondo = dati['parole'] as Map? ?? const {};
    for (final s in _stelle) {
      final x = mondo[s.chiave];
      if (x is Map) {
        s.conta = (x['c'] as num? ?? 0).toInt();
        s.accesa = x['s'] == true;
        s.chi = (x['chi'] ?? '').toString();
        s.quando = x['quando']?.toString();
      }
    }
    // costellazioni: ogni stella accesa si collega alla stella accesa più vicina per significato
    final accese = _stelle.where((s) => s.accesa).toList();
    final linee = <(Offset, Offset)>[];
    for (final a in accese) {
      _Stella? migliore;
      var m = .25;
      for (final b in accese) {
        if (identical(a, b)) continue;
        final v = g.sasd.vicinanza(a.parola, b.parola) ?? 0;
        if (v > m) {
          m = v;
          migliore = b;
        }
      }
      if (migliore != null) linee.add((a.pos, migliore.pos));
    }
    setState(() {
      _linee = linee;
      _carica = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _centra());
  }

  Size? _dimensioni;

  void _centra() {
    if (!mounted) return;
    final schermo = _areaMappa.currentContext?.size;
    if (schermo == null) return;
    final prima = _dimensioni;
    _dimensioni = schermo;
    if (prima != null) {
      // La rotazione conserva la stella al centro e lo zoom scelto.
      final delta = schermo.center(Offset.zero) - prima.center(Offset.zero);
      if (delta != Offset.zero) {
        _vista.value = Matrix4.translationValues(delta.dx, delta.dy, 0)..multiply(_vista.value);
      }
      return;
    }
    final scala = ((schermo.width / lato) * 1.6).clamp(.2, 3.0).toDouble();
    _vista.value = Matrix4.identity()
      ..translate(schermo.width / 2 - lato / 2 * scala, schermo.height / 2 - lato / 2 * scala)
      ..scale(scala);
  }

  bool _calda(_Stella s) => !s.accesa && s.conta >= _soglia - 2 && s.conta > 0;

  void _tocca(Offset p) {
    _Stella? vicina;
    var d = 30.0;
    for (final s in _stelle) {
      final dd = (s.pos - p).distance;
      if (dd < d) {
        d = dd;
        vicina = s;
      }
    }
    if (vicina != null) _dettaglio(vicina);
  }

  Future<void> _dettaglio(_Stella s) async {
    final vicine = <(String, double)>[];
    if (s.accesa) {
      for (final o in _stelle) {
        if (o.parola == s.parola) continue;
        final v = g.sasd.vicinanza(s.parola, o.parola);
        if (v != null) vicine.add((o.accesa ? o.parola : '?' * o.parola.length, v));
      }
      vicine.sort((a, b) => b.$2.compareTo(a.$2));
    }
    final futuro = s.accesa && widget.prova == null ? g.parolaMappa(s.chiave) : null;
    await showModalBottomSheet<void>(
      sheetAnimationStyle: movimentoRidotto(context) ? AnimationStyle.noAnimation : null,
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 22,
          child: s.accesa ? _schedaAccesa(s, vicine.take(6).toList(), futuro) : _schedaSpenta(s),
        ),
      ),
    );
  }

  Widget _schedaSpenta(_Stella s) {
    final mancano = (_soglia - s.conta).clamp(0, _soglia);
    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Text(List.filled(s.parola.length, '_').join(' '), style: serif(24, spacing: .1)),
        const Spacer(),
        if (_calda(s))
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(color: const Color(0x33FF9E40), borderRadius: BorderRadius.circular(8)),
            child: Text(tr('PAROLA CALDA'), style: TextStyle(color: Color(0xFFFFB566), fontSize: 11, fontWeight: FontWeight.w800)),
          ),
      ]),
      const SizedBox(height: 4),
      Text(tr('Parola nascosta · {parola} lettere', {'parola': s.parola.length}), style: const TextStyle(color: kSmorto)),
      const SizedBox(height: 14),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: LinearProgressIndicator(value: s.conta / _soglia, minHeight: 10, color: kCiano, backgroundColor: const Color(0x22FFFFFF)),
      ),
      const SizedBox(height: 8),
      Text(tr('Scoperta {conta} volte su {soglia} da tutti i giocatori', {'conta': s.conta, 'soglia': _soglia}),
          style: const TextStyle(color: kTesto, fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(height: 6),
      Text(
          mancano <= 1
              ? tr('Manca una sola scoperta: chi la trova o la usa in una partita la accende per tutti e diventa il suo Scopritore.')
              : tr('Mancano {mancano} scoperte. Si accende quando i giocatori la trovano o la usano come tentativo nelle partite.', {'mancano': mancano}),
          style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.4)),
    ]);
  }

  Widget _schedaAccesa(_Stella s, List<(String, double)> vicine, Future<Map<String, dynamic>?>? futuro) {
    String quando(String? iso) {
      final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
      if (d == null) return '';
      final data = MaterialLocalizations.of(context).formatShortDate(d);
      return ' ($data)';
    }

    Widget chip(String t, {bool oro = false}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(99),
            color: oro ? const Color(0x33E9C88D) : const Color(0xFF241C4A),
            border: Border.all(color: oro ? kBordoOro : const Color(0xFF4E4392)),
          ),
          child: Text(t, style: TextStyle(color: oro ? kOroChiaro : kTesto, fontSize: 14)),
        );

    return Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        const Icon(Icons.auto_awesome, color: kOro, size: 26),
        const SizedBox(width: 10),
        Expanded(child: Text(s.parola.toUpperCase(), style: serif(28, spacing: .14))),
      ]),
      const SizedBox(height: 6),
      Text(
          s.chi.isNotEmpty ? tr('Accesa da @{chi}{quando} · Scopritore', {'chi': s.chi, 'quando': quando(s.quando)})
              : (s.quando ?? '').isEmpty ? tr('Accesa dalla community') : tr('Accesa{quando} da un giocatore anonimo', {'quando': quando(s.quando)}),
          style: const TextStyle(color: kOro, fontSize: 14, fontWeight: FontWeight.w600)),
      Text(tr('Scoperta o usata {conta} volte', {'conta': s.conta}), style: const TextStyle(color: kSmorto, fontSize: 13)),
      const SizedBox(height: 16),
      Text(tr('Parole al suo interno'), style: TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700)),
      Text(tr('Quelle che i giocatori hanno provato per arrivarci'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
      const SizedBox(height: 8),
      FutureBuilder<Map<String, dynamic>?>(
        future: futuro,
        builder: (_, snap) {
          // solo parole della lingua del giocatore (il server le raccoglie da tutte le lingue)
          final dentro = [
            for (final x in (snap.data?['dentro'] as List? ?? const []))
              if (Lingua.codice.value == 'it' || g.sasd.conosce((x as Map)['parola'].toString())) (x as Map)['parola'].toString()
          ];
          if (futuro != null && snap.connectionState != ConnectionState.done) {
            return const Padding(padding: EdgeInsets.all(8), child: LinearProgressIndicator(color: kOro));
          }
          if (dentro.isEmpty) return Text(tr('Ancora nessuna.'), style: TextStyle(color: kSmorto));
          return Wrap(spacing: 8, runSpacing: 8, children: [for (final w in dentro.take(12)) chip(w)]);
        },
      ),
      if (vicine.isNotEmpty) ...[
        const SizedBox(height: 16),
        Text(tr('Stelle vicine'), style: TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final v in vicine) chip(v.$1.startsWith('?') ? tr('{v} lettere · nascosta', {'v': v.$1.length}) : v.$1, oro: !v.$1.startsWith('?')),
        ]),
      ],
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final accese = _stelle.where((s) => s.accesa).length;
    final calde = [for (final stella in _stelle) if (_calda(stella)) stella.pos];
    return Scaffold(
      backgroundColor: kInchiostro,
      body: Cosmo(scena: 'atlante', 
        child: SafeArea(
          child: Column(children: [
            Intestazione(gioco: g, titolo: tr('Mappa universale')),
            if (!_offline) Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: Pannello(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.public, color: kCiano, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(tr('Obiettivo mondiale della settimana'),
                            style: TextStyle(color: kTesto, fontSize: 14.5, fontWeight: FontWeight.w700))),
                    ConstrainedBox(
                      constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .34),
                      child: Text('$_trovateSett / $_obiettivo', textAlign: TextAlign.end,
                          style: serif(17, color: kOroChiaro, spacing: 0))),
                  ]),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                        value: (_trovateSett / _obiettivo).clamp(0, 1).toDouble(),
                        minHeight: 9,
                        color: kOro,
                        backgroundColor: const Color(0x22FFFFFF)),
                  ),
                  const SizedBox(height: 6),
                  Text(tr('Parole trovate da tutti i giocatori insieme · ✦ {accese} accese su {stelle} · {calde} calde', {'accese': accese, 'stelle': _stelle.length, 'calde': calde.length}),
                      style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ]),
              ),
            ),
            Expanded(
              child: _carica
                  ? const Center(child: CircularProgressIndicator(color: kOro))
                  : _stelle.isEmpty
                      ? ListView(padding: const EdgeInsets.all(16), children: [
                          StatoVuoto.informativo(arte: 'carta_mappa', frase: tr('Catalogo non disponibile.')),
                        ])
                  : Stack(children: [
                      const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
                        gradient: RadialGradient(radius: .88,
                          colors: [Color(0xB0061027), Color(0x990A1028), Color(0x48060920)])))),
                      NotificationListener<SizeChangedLayoutNotification>(
                        onNotification: (_) {
                          WidgetsBinding.instance.addPostFrameCallback((_) => _centra());
                          return true;
                        },
                        child: SizeChangedLayoutNotifier(child: InteractiveViewer(
                        key: _areaMappa,
                        transformationController: _vista,
                        constrained: false,
                        minScale: .2,
                        maxScale: 3,
                        boundaryMargin: const EdgeInsets.all(400),
                        child: Semantics(
                          label: tr('Mappa delle parole trovate da tutti: pizzica per ingrandire, tocca una stella'),
                          child: GestureDetector(
                          onTapUp: (d) => _tocca(d.localPosition),
                          // L'animazione interessa solo gli aloni. Le etichette delle stelle
                          // e i collegamenti restano su un livello separato durante il battito.
                          child: SizedBox.square(dimension: lato, child: Stack(fit: StackFit.expand, children: [
                            if (calde.isNotEmpty)
                              ValueListenableBuilder<QualitaVfx>(
                                valueListenable: GraficaVfx.qualita,
                                builder: (context, _, __) => RepaintBoundary(child: CustomPaint(
                                  painter: AloniMappa(calde,
                                    TickerMode.of(context) && !movimentoRidotto(context) ? _battito : null),
                                )),
                              ),
                            RepaintBoundary(child: CustomPaint(
                              painter: _PittoreMappa(_stelle, _linee, _soglia),
                            )),
                          ])),
                        )),
                      ))),
                      Positioned(
                        left: 16,
                        right: 16,
                        bottom: 14,
                        child: IgnorePointer(child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: const Color(0xCC110E26),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFF3F3578)),
                          ),
                          child: Text(
                            _offline
                                ? tr('Senza connessione: la mappa mondiale si aggiorna quando torni online.')
                                : tr('Tocca una stella · pizzica per zoomare · ogni parola si accende a {soglia} scoperte', {'soglia': _soglia}),
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: kSmorto, fontSize: 12.5),
                          ),
                        )),
                      ),
                    ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class AloniMappa extends CustomPainter {
  final List<Offset> punti;
  final Animation<double>? battito;
  AloniMappa(this.punti, this.battito) : super(repaint: battito);

  @override
  void paint(Canvas canvas, Size size) {
    final pennello = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    for (final punto in punti) {
      final fase = battito?.value;
      final pulsa = fase == null ? .5 : .5 + .5 * math.sin((fase + (punto.dx % 1)) * 2 * math.pi);
      canvas.drawCircle(punto, 9 + 5 * pulsa,
          pennello..color = Color.fromRGBO(255, 158, 64, .25 + .3 * pulsa));
    }
  }

  @override
  bool shouldRepaint(AloniMappa o) => o.punti != punti || o.battito != battito;
}

class _PittoreMappa extends CustomPainter {
  final List<_Stella> stelle;
  final List<(Offset, Offset)> linee;
  final int soglia;
  _PittoreMappa(this.stelle, this.linee, this.soglia);

  @override
  void paint(Canvas canvas, Size size) {
    final centro = size.center(Offset.zero);
    // Graduazioni dell'astrolabio. Restano nel livello statico, distinte
    // dai punti luminosi su cui si può toccare.
    final traccia = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.5;
    for (var r = 200.0; r < size.width / 2; r += 200) {
      canvas.drawCircle(centro, r, traccia..color = const Color(0x52A1AEDB));
      for (var i = 0; i < 72; i++) {
        final lungo = i % 6 == 0;
        final asse = Offset.fromDirection(i * math.pi / 36);
        canvas.drawLine(centro + asse * r, centro + asse * (r - (lungo ? 19 : 7)),
            traccia..color = lungo ? const Color(0x9DE9C88D) : const Color(0x50A1AEDB));
      }
    }
    canvas.drawCircle(centro, 18, traccia..color = const Color(0x90E9C88D));
    canvas.drawCircle(centro, 10, traccia);
    // costellazioni
    final pl = Paint()
      ..strokeWidth = 1.6
      ..color = const Color(0x88E9C88D);
    for (final (a, b) in linee) {
      canvas.drawLine(a, b, pl);
    }
    final testo = TextPainter(textDirection: TextDirection.ltr);
    for (final s in stelle) {
      if (s.accesa) {
        canvas.drawCircle(s.pos, 16, Paint()..color = const Color(0x55FFC857)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10));
        _stella(canvas, s.pos, 9, const Color(0xFFFFF0C7));
        testo.text = TextSpan(text: s.parola, style: const TextStyle(color: Color(0xFFFFEFC9), fontSize: 15, shadows: [Shadow(color: Color(0xFF090916), blurRadius: 4)], fontWeight: FontWeight.w600));
        testo.layout();
        testo.paint(canvas, s.pos + Offset(-testo.width / 2, 12));
        continue;
      }
      final frazione = (s.conta / soglia).clamp(0.0, 1.0);
      final calda = s.conta > 0 && s.conta >= soglia - 2;
      canvas.drawCircle(s.pos, calda ? 5.5 : 4.5, Paint()..color = calda ? const Color(0xFFFFC46B) : const Color(0xD5CFD8FF));
      if (frazione > 0) {
        canvas.drawArc(Rect.fromCircle(center: s.pos, radius: 8), -math.pi / 2, 2 * math.pi * frazione, false,
            Paint()..style = PaintingStyle.stroke..strokeWidth = 2..color = calda ? const Color(0xFFFFB566) : const Color(0xCC71E1F4));
      }
    }
    testo.dispose();
  }

  void _stella(Canvas canvas, Offset p, double l, Color c) {
    final path = Path()
      ..moveTo(p.dx, p.dy - l)
      ..quadraticBezierTo(p.dx + l * .15, p.dy - l * .15, p.dx + l, p.dy)
      ..quadraticBezierTo(p.dx + l * .15, p.dy + l * .15, p.dx, p.dy + l)
      ..quadraticBezierTo(p.dx - l * .15, p.dy + l * .15, p.dx - l, p.dy)
      ..quadraticBezierTo(p.dx - l * .15, p.dy - l * .15, p.dx, p.dy - l)
      ..close();
    canvas.drawPath(path, Paint()..color = c);
  }

  @override
  bool shouldRepaint(covariant _PittoreMappa o) => o.stelle != stelle || o.linee != linee || o.soglia != soglia;
}
