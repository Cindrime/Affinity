import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../servizi/account.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/catalogo_3d.dart';
import '../servizi/lingua.dart';
import '../servizi/qualita_vfx.dart';
import '../tema.dart';
import 'visore_3d.dart';

bool get _attiva => AspettoRemoto.funzione('collezione_3d');
bool haModello3D(String percorso) =>
    _attiva && modelloPerImmagine(percorso) != null;

String _nome(Modello3D m) =>
    m.famiglia == 'Serie' ? tr('{n} giorni', {'n': m.nome}) : tr(m.nome);

/// I collegamenti dei giocatori possono aprire solo l'oggetto indicato.
/// Una risorsa mancante non deve mai rimandare al catalogo completo.
Future<void> apriCollezione3D(BuildContext context,
    {required String percorso}) async {
  if (!_attiva) return;
  final singolo = modelloPerImmagine(percorso);
  if (singolo == null) return;
  await Navigator.of(context).push<void>(MaterialPageRoute(
    settings: const RouteSettings(name: '/modello-3d'),
    builder: (_) => _Dettaglio(modello: singolo),
  ));
}

bool galleriaInternaAttiva(Account account) =>
    _attiva && account.admin && (account.token?.isNotEmpty ?? false);

/// Strumento per controllare i modelli, senza sbloccare premi o cosmetici.
class AccessoCollezione3D extends StatelessWidget {
  const AccessoCollezione3D(
      {super.key, required this.account, this.compatto = false});
  final Account account;
  final bool compatto;

  void _apri(BuildContext context) {
    // Il ruolo può essere cambiato dopo l'apertura della Bacheca.
    if (!galleriaInternaAttiva(account)) return;
    Navigator.of(context).push<void>(MaterialPageRoute(
      settings: const RouteSettings(name: '/collezione-3d'),
      builder: (_) => _Galleria(account),
    ));
  }

  @override
  Widget build(BuildContext context) {
    if (!galleriaInternaAttiva(account)) return const SizedBox.shrink();
    if (compatto) {
      return TextButton.icon(
        onPressed: () => _apri(context),
        icon: const Icon(Icons.view_in_ar_outlined, color: kOro, size: 19),
        label: Text(tr('Galleria 3D'),
            style: serif(17), textAlign: TextAlign.center),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 5),
      child: Material(
        color: const Color(0xe71a1b36),
        shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0x709b8055)),
            borderRadius: BorderRadius.circular(16)),
        child: InkWell(
          onTap: () => _apri(context),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            child: Row(children: [
              const Icon(Icons.view_in_ar_outlined, color: kOro, size: 23),
              const SizedBox(width: 10),
              Expanded(
                  child: Text(tr('Galleria 3D'),
                      style: serif(20),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis)),
              Text('${modelli3D.length}',
                  style: const TextStyle(fontSize: 13, color: kSmorto)),
              const Icon(Icons.chevron_right_rounded, color: kOro),
            ]),
          ),
        ),
      ),
    );
  }
}

class PulsanteModello3D extends StatelessWidget {
  const PulsanteModello3D({super.key, required this.percorso});
  final String percorso;
  @override
  Widget build(BuildContext context) => !haModello3D(percorso)
      ? const SizedBox.shrink()
      : SizedBox.square(
          dimension: 44,
          child: IconButton(
            tooltip: tr('Guarda in 3D'),
            onPressed: () => apriCollezione3D(context, percorso: percorso),
            icon: const Icon(Icons.view_in_ar_outlined,
                color: kOroChiaro, size: 22),
            style: IconButton.styleFrom(
                backgroundColor: const Color(0xd9151631),
                side: const BorderSide(color: Color(0x80e9c88d))),
          ));
}

class _Galleria extends StatefulWidget {
  const _Galleria(this.account);
  final Account account;
  @override
  State<_Galleria> createState() => _GalleriaState();
}

class _GalleriaState extends State<_Galleria> {
  static final _categorie = modelli3D.map((m) => m.famiglia).toSet().toList();
  String? _filtro;
  @override
  Widget build(BuildContext context) {
    if (!galleriaInternaAttiva(widget.account)) {
      return Scaffold(
          body: SafeArea(
              child: _Testata(titolo: tr('Catalogo non disponibile.'))));
    }
    final elenco = modelli3D
        .where((m) => _filtro == null || m.famiglia == _filtro)
        .toList();
    final scala = MediaQuery.textScalerOf(context).scale(14) / 14;
    return Scaffold(
      body: Cosmo(
          scena: 'trofei',
          sfondoAnimato: false,
          child: SafeArea(
              child: Column(children: [
            _Testata(
                titolo: tr('Galleria 3D'),
                fine: Text('${elenco.length}',
                    style: const TextStyle(color: kCiano))),
            SizedBox(
                height: 52 + (scala - 1).clamp(0, 3) * 16,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  scrollDirection: Axis.horizontal,
                  itemCount: _categorie.length + 1,
                  separatorBuilder: (_, __) => const SizedBox(width: 7),
                  itemBuilder: (_, i) {
                    final voce = i == 0 ? null : _categorie[i - 1];
                    final selezionata = voce == _filtro;
                    return Center(
                        child: ChoiceChip(
                      selected: selezionata,
                      showCheckmark: false,
                      label: Text(voce == null ? tr('Tutti') : tr(voce)),
                      selectedColor: kOro,
                      backgroundColor: const Color(0xf112142d),
                      labelStyle: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selezionata ? kInchiostro : kTesto),
                      onSelected: (_) => setState(() => _filtro = voce),
                    ));
                  },
                )),
            Expanded(
                child: GridView.builder(
              key: PageStorageKey('modelli-$_filtro'),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 190,
                  mainAxisExtent: 160 + (scala - 1).clamp(0, 3) * 40,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10),
              itemCount: elenco.length,
              itemBuilder: (context, i) {
                final m = elenco[i];
                return Material(
                  color: const Color(0xe510122a),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: const BorderSide(color: Color(0x52d5ae73))),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    key: ValueKey('scultura-${m.id}'),
                    onTap: () {
                      if (!galleriaInternaAttiva(widget.account)) return;
                      Navigator.of(context).push<void>(MaterialPageRoute(
                        builder: (_) => _Dettaglio(
                            modello: m,
                            elenco: elenco,
                            account: widget.account),
                      ));
                    },
                    child: Padding(
                        padding: const EdgeInsets.fromLTRB(6, 9, 6, 9),
                        child: Column(children: [
                          Expanded(
                              child: DecoratedBox(
                                  decoration: const BoxDecoration(
                                      gradient: RadialGradient(colors: [
                                    Color(0x604e487f),
                                    Colors.transparent
                                  ])),
                                  child:
                                      Center(child: _Arte(m, piccola: true)))),
                          const SizedBox(height: 4),
                          Text(_nome(m),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: kOroChiaro,
                                  height: 1.15)),
                        ])),
                  ),
                );
              },
            )),
          ]))),
    );
  }
}

class _Testata extends StatelessWidget {
  const _Testata({required this.titolo, this.fine});
  final String titolo;
  final Widget? fine;
  @override
  Widget build(BuildContext context) => ColoredBox(
        color: const Color(0xaf0c0b21),
        child: Row(children: [
          IconButton(
              tooltip: tr('Indietro'),
              icon: const Icon(Icons.arrow_back, color: kOroChiaro),
              onPressed: () => Navigator.maybePop(context)),
          Expanded(
              child: Semantics(
                  header: true,
                  child: Text(titolo,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: serif(23)))),
          if (fine != null)
            Padding(padding: const EdgeInsets.only(right: 14), child: fine),
        ]),
      );
}

class _Arte extends StatelessWidget {
  const _Arte(this.modello, {this.piccola = false});
  final Modello3D modello;
  final bool piccola;
  @override
  Widget build(BuildContext context) => Image.asset(modello.immagine,
      fit: BoxFit.contain,
      excludeFromSemantics: true,
      cacheWidth: piccola ? 224 : 800,
      errorBuilder: (_, __, ___) =>
          const Icon(Icons.view_in_ar_outlined, color: kOro, size: 30));
}

class _Dettaglio extends StatefulWidget {
  const _Dettaglio(
      {required this.modello, this.elenco = const [], this.account});
  final Account? account;
  final List<Modello3D> elenco;
  final Modello3D modello;
  @override
  State<_Dettaglio> createState() => _DettaglioState();
}

class _DettaglioState extends State<_Dettaglio> {
  late Modello3D _modello = widget.modello;
  Timer? _sfoglio;

  bool get _sfogliabile {
    final account = widget.account;
    return account != null &&
        widget.elenco.length > 1 &&
        galleriaInternaAttiva(account);
  }

  void _cambia(int delta) {
    if (!_sfogliabile) return;
    final lista = widget.elenco;
    _modello = lista[(lista.indexOf(_modello) + delta) % lista.length];
    // L'illustrazione e il titolo cambiano subito. Non creare una WebView
    // nativa per ciascuna pressione ravvicinata sulle frecce della galleria.
    _sfoglio?.cancel();
    _sfoglio = Timer(const Duration(milliseconds: 180), () {
      setState(() => _sfoglio = null);
    });
    _riparti();
  }

  final _comando = ValueNotifier<String>('');
  int _seq = 0, _tentativo = 0;
  bool _pronto = false,
      _errore = false,
      _argilla = false,
      _illustrazione = false;

  @override
  void dispose() {
    _sfoglio?.cancel();
    _comando.dispose();
    super.dispose();
  }

  void _invia(String tipo) {
    _comando.value = '${++_seq}:$tipo';
  }

  void _riparti() {
    setState(() {
      _tentativo++;
      _errore = _pronto = _argilla = _illustrazione = false;
    });
  }

  Widget _tasto(String azione, IconData icona, String testo) => IconButton(
      tooltip: testo,
      onPressed: _pronto ? () => _invia(azione) : null,
      color: kOroChiaro,
      icon: Icon(icona, size: 22));

  Widget _pannello(bool eco) {
    if (eco || _errore || _illustrazione) {
      final msg = eco
          ? tr('Vista 2D per proteggere il dispositivo')
          : (_errore ? tr('Vista 3D non disponibile') : tr('Illustrazione'));
      return Column(mainAxisSize: MainAxisSize.min, children: [
        Text(msg,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: kSmorto)),
        if (!eco)
          TextButton.icon(
              onPressed: _riparti,
              icon: const Icon(Icons.view_in_ar_outlined),
              label: Text(_errore ? tr('Riprova') : tr('Guarda in 3D'))),
      ]);
    }
    return Column(mainAxisSize: MainAxisSize.min, children: [
      Text(
          _pronto
              ? tr('Trascina per ruotare · Allarga con due dita')
              : tr('Apertura del modello…'),
          style: const TextStyle(color: kSmorto, fontSize: 13),
          textAlign: TextAlign.center),
      Wrap(alignment: WrapAlignment.center, children: [
        _tasto('left', Icons.rotate_left, tr('Ruota a sinistra')),
        _tasto('zoomOut', Icons.remove, tr('Riduci')),
        _tasto('reset', Icons.center_focus_strong, tr('Vista iniziale')),
        _tasto('zoomIn', Icons.add, tr('Ingrandisci')),
        _tasto('right', Icons.rotate_right, tr('Ruota a destra')),
      ]),
      Wrap(spacing: 8, alignment: WrapAlignment.center, children: [
        FilterChip(
            selected: _argilla,
            label: Text(tr('Argilla')),
            onSelected: _pronto
                ? (on) {
                    setState(() => _argilla = on);
                    _invia(on ? 'clay' : 'color');
                  }
                : null),
        ActionChip(
            label: Text(tr('Illustrazione')),
            onPressed: () => setState(() {
                  _illustrazione = true;
                  _pronto = false;
                })),
      ]),
    ]);
  }

  Widget _vista(bool eco) {
    final m = _modello;
    final arte = Padding(
        padding: const EdgeInsets.all(18), child: Center(child: _Arte(m)));
    return CustomPaint(
      painter: const _Piedistallo(),
      child: eco || _errore || _illustrazione || _sfoglio != null
          ? arte
          : Visore3D(
              key: ValueKey(_tentativo),
              asset: m.asset,
              descrizione: _nome(m),
              anteprima: arte,
              comando: _comando,
              onPronto: (v) {
                if (mounted && v != _pronto)
                  setState(() {
                    _pronto = v;
                    _argilla = false;
                  });
              },
              onErrore: () {
                if (mounted)
                  setState(() {
                    _pronto = false;
                    _errore = true;
                  });
              },
            ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final m = _modello;
    return Scaffold(
        body: Cosmo(
            scena: 'trofei',
            sfondoAnimato: false,
            child: SafeArea(
              child: Column(children: [
                _Testata(
                    titolo: _nome(m),
                    fine: !_sfogliabile
                        ? null
                        : Row(mainAxisSize: MainAxisSize.min, children: [
                            IconButton(
                                tooltip: tr('Modello precedente'),
                                onPressed: () => _cambia(-1),
                                icon: const Icon(Icons.chevron_left_rounded,
                                    color: kOroChiaro)),
                            IconButton(
                                tooltip: tr('Modello successivo'),
                                onPressed: () => _cambia(1),
                                icon: const Icon(Icons.chevron_right_rounded,
                                    color: kOroChiaro)),
                          ])),
                Expanded(
                    child: ListenableBuilder(
                  listenable: Listenable.merge([
                    GraficaVfx.protezione,
                    GraficaVfx.qualita,
                    GraficaVfx.riserva
                  ]),
                  builder: (context, _) {
                    final eco = GraficaVfx.protezione.value != null ||
                        GraficaVfx.riserva.value ||
                        GraficaVfx.qualita.value == QualitaVfx.eco;
                    final pannello = DecoratedBox(
                      decoration: BoxDecoration(
                          color: const Color(0xec11132c),
                          border: Border.all(color: const Color(0x66e9c88d)),
                          borderRadius: BorderRadius.circular(22)),
                      child: SingleChildScrollView(
                          padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
                          child: _pannello(eco)),
                    );
                    return LayoutBuilder(builder: (context, c) {
                      final orizzontale = c.maxWidth > c.maxHeight * 1.25;
                      final vista = _vista(eco);
                      return Padding(
                          padding: const EdgeInsets.all(12),
                          child: orizzontale
                              ? Row(children: [
                                  Expanded(child: vista),
                                  SizedBox(
                                      width: c.maxWidth * .43, child: pannello)
                                ])
                              : Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                      Expanded(child: vista),
                                      ConstrainedBox(
                                          constraints: BoxConstraints(
                                              maxHeight: c.maxHeight * .47),
                                          child: pannello),
                                    ]));
                    });
                  },
                )),
              ]),
            )));
  }
}

/// Incisioni statiche dietro il modello. Nessun ticker o animazione a riposo.
class _Piedistallo extends CustomPainter {
  const _Piedistallo();
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r = size.shortestSide * .46;
    if (r <= 0) return;
    final sfondo = Rect.fromCircle(center: center, radius: r * 1.27);
    canvas.drawRect(
        Offset.zero & size,
        Paint()
          ..shader = const RadialGradient(
            colors: [Color(0x99262851), Color(0x750d0c23), Color(0x000d0c23)],
            stops: [0, .69, 1],
          ).createShader(sfondo));
    final bordo = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = .75
      ..color = const Color(0x6Bf6c880);
    for (final a in [0.18, math.pi + .18]) {
      canvas.drawArc(Rect.fromCircle(center: center, radius: r), a,
          math.pi - .36, false, bordo);
    }
    for (var i = 0; i < 32; i++) {
      final ang = i * math.pi / 16;
      final punto = center + Offset.fromDirection(ang, r);
      if (i % 8 == 0) {
        final forma = Path()
          ..moveTo(punto.dx, punto.dy - 6)
          ..lineTo(punto.dx + 2.6, punto.dy)
          ..lineTo(punto.dx, punto.dy + 6)
          ..lineTo(punto.dx - 2.6, punto.dy)
          ..close();
        canvas.drawPath(forma, Paint()..color = const Color(0xCFf6d69d));
      } else {
        canvas.drawLine(punto,
            punto + Offset.fromDirection(ang, i % 4 == 0 ? 6 : 2), bordo);
      }
    }
    final base = Rect.fromCenter(
        center: center + Offset(0, r * .91), width: r * 1.27, height: r * .17);
    canvas.save();
    canvas.translate(base.center.dx, base.center.dy);
    canvas.scale(1, .15);
    final ombra = Rect.fromCircle(center: Offset.zero, radius: base.width * .5);
    canvas.drawOval(
        ombra,
        Paint()
          ..shader = const RadialGradient(
                  colors: [Color(0xd0070818), Color(0x00070818)])
              .createShader(ombra));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Piedistallo oldDelegate) => false;
}
