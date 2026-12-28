part of 'detective.dart';

// Gli indici appartengono alla copia del caso nel segnalibro.
// Le note rimangono in locale e spariscono al termine dell'indagine.
class _Taccuino {
  final fili = <String, Set<int>>{};
  final note = <String, String>{};
  final deduzioni = <String, String>{};
  Map<String, Object> get dati => {
        'fili': {
          for (final e in fili.entries)
            if (e.value.isNotEmpty) e.key: e.value.toList()
        },
        'note': note,
        'deduzioni': deduzioni,
      };

  static _Taccuino leggi(Object? j, Caso c) {
    final t = _Taccuino();
    if (j is! Map) return t;
    Map sezione(String k) => j[k] is Map ? j[k] as Map : const {};
    for (final (n, cap) in c.capitoli.indexed) {
      for (final i in cap.indizi.asMap().keys) {
        final k = '$n-$i', nomi = sezione('fili')[k], nota = sezione('note')[k];
        if (nomi is List)
          t.fili[k] = nomi
              .whereType<int>()
              .where((s) => s >= 0 && s < c.sospettati.length)
              .toSet();
        if (nota is String && nota.isNotEmpty)
          t.note[k] = nota.characters.take(220).toString();
      }
    }
    for (final pista in _PistaCorvo.values) {
      final scelta = sezione('deduzioni')[pista.name];
      if (scelta is String && pista.chiavi.contains(scelta))
        t.deduzioni[pista.name] = scelta;
    }
    return t;
  }
}

const _inchiostri = [
  Color(0xFFFF9785),
  Color(0xFF8CDBE6),
  Color(0xFFE9C67D),
  Color(0xFFCCB2FF),
  Color(0xFF9CE2B8),
  Color(0xFFFFB6DF),
];
Color _filo(int i) => _inchiostri[i % _inchiostri.length];

class _TavoloIndagini extends StatefulWidget {
  final List<CapitoloCaso> capitoli;
  final List<Sospettato> persone;
  final List<int> ordinePersone;
  final List<List<int>> ordineProve;
  final Set<String> scartati;
  final Map<String, bool> scelte;
  final _Taccuino appunti;
  final VoidCallback salva;
  const _TavoloIndagini(
      {required this.capitoli,
      required this.persone,
      required this.ordinePersone,
      required this.ordineProve,
      required this.scartati,
      required this.scelte,
      required this.appunti,
      required this.salva});
  @override
  State<_TavoloIndagini> createState() => _TavoloIndaginiState();
}

class _TavoloIndaginiState extends State<_TavoloIndagini> {
  late int capitolo = widget.capitoli.length - 1;
  int persona = 0;

  void _collega(String k) {
    if (widget.persone.isEmpty) return;
    setState(() {
      final s = widget.appunti.fili.putIfAbsent(k, () => {});
      final indice = widget.ordinePersone[persona];
      if (!s.add(indice)) s.remove(indice);
    });
    widget.salva();
  }

  Future<void> _annota(String k) async {
    var testo = widget.appunti.note[k] ?? '';
    final r = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
              scrollable: true,
              title: Text(tr('Nota sul reperto'), style: serif(20)),
              content: TextFormField(
                  initialValue: testo,
                  autofocus: true,
                  minLines: 2,
                  maxLines: 4,
                  maxLength: 220,
                  decoration: InputDecoration(
                      hintText: tr('La tua ipotesi'),
                      hintStyle: const TextStyle(color: kSmorto)),
                  onChanged: (s) => testo = s),
              actions: [
                if (widget.appunti.note.containsKey(k))
                  TextButton(
                      onPressed: () => Navigator.pop(ctx, ''),
                      child: Text(tr('Elimina nota'))),
                TextButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(tr('Annulla'))),
                TextButton(
                    onPressed: () => Navigator.pop(ctx, testo.trim()),
                    child: Text(tr('Salva'))),
              ],
            ));
    if (!mounted || r == null) return;
    setState(() {
      if (r.isEmpty) {
        widget.appunti.note.remove(k);
      } else {
        widget.appunti.note[k] = r;
      }
    });
    widget.salva();
  }

  @override
  Widget build(BuildContext context) {
    final cap = widget.capitoli[capitolo];
    final persone = widget.persone;
    final prove = widget.ordineProve[capitolo];
    final collegamenti = [
      for (final i in prove)
        <int>{
          for (final (n, indice) in widget.ordinePersone.indexed)
            if (widget.appunti.fili['$capitolo-$i']?.contains(indice) == true) n,
        },
    ];
    return _Fascicolo(
      titolo: tr('Tavolo delle indagini'),
      child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 30),
          children: [
            Row(children: [
              IconButton(
                  tooltip: tr('Capitolo precedente'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  onPressed:
                      capitolo > 0 ? () => setState(() => capitolo--) : null),
              Expanded(
                  child: Semantics(
                      liveRegion: true,
                      child: Text(tr('Capitolo {n}', {'n': capitolo + 1}),
                          style: serif(21), textAlign: TextAlign.center))),
              IconButton(
                  tooltip: tr('Capitolo successivo'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  onPressed: capitolo + 1 < widget.capitoli.length
                      ? () => setState(() => capitolo++)
                      : null),
            ]),
            if (persone.isNotEmpty && cap.indizi.isNotEmpty) ...[
              Text(tr('Scegli una persona. Tocca una prova per collegarla, toccala di nuovo per rimuovere il filo.'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      color: kTesto, fontSize: 13, height: 1.32)),
              const SizedBox(height: 12),
              Pannello(
                  padding: const EdgeInsets.all(10),
                  child: Column(children: [
                    LayoutBuilder(builder: (_, box) {
                      final count = persone.length > cap.indizi.length
                          ? persone.length
                          : cap.indizi.length;
                      final width =
                          (count * 52.0).clamp(box.maxWidth, double.infinity);
                      return SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                              width: width,
                              child: Column(children: [
                                Row(children: [
                                  for (final (i, s) in persone.indexed)
                                    _sigillo(
                                        'sospetto-$i',
                                        s.nome,
                                        s.nome
                                            .split(' ')
                                            .where((v) => v.isNotEmpty)
                                            .take(2)
                                            .map((v) => v.characters.first)
                                            .join()
                                            .toUpperCase(),
                                        _filo(i),
                                        persona == i,
                                        () => setState(() => persona = i),
                                        barrato:
                                            widget.scartati.contains(s.nome)),
                                ]),
                                CustomPaint(
                                    size: Size(width, 42),
                                    painter: _LegamiProve(
                                        persone.length, collegamenti)),
                                Row(children: [
                                  for (final (i, originale) in prove.indexed)
                                    _sigillo(
                                        'filo-$capitolo-$originale',
                                        tr('Prova {n} · {nome}', {
                                          'n': i + 1,
                                          'nome': persone[persona].nome
                                        }),
                                        (i + 1).toString(),
                                        _filo(persona),
                                        collegamenti[i].contains(persona),
                                        () => _collega('$capitolo-$originale'),
                                        prova: true),
                                ]),
                              ])));
                    }),
                    const SizedBox(height: 5),
                    Semantics(
                        liveRegion: true,
                        child: Text(persone[persona].nome,
                            style: serif(19, color: _filo(persona)))),
                    Text(persone[persona].ruolo,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 13, color: kSmorto)),
                  ])),
            ],
            const SizedBox(height: 10),
            for (final (i, originale) in prove.indexed)
              _carta(i, cap.indizi[originale].testo, collegamenti[i]),
            _FoglioCaso(
                child: Text(cap.svelato,
                    style: const TextStyle(color: kTesto, height: 1.4))),
          ]),
    );
  }

  Widget _sigillo(String id, String nome, String sigla, Color col, bool attivo,
      VoidCallback tocca,
      {bool prova = false, bool barrato = false}) {
    return Expanded(
        child: Semantics(
            selected: attivo,
            child: IconButton(
                key: ValueKey(id),
                tooltip: nome,
                onPressed: tocca,
                padding: const EdgeInsets.all(3),
                icon: Container(
                    width: prova ? 34 : 42,
                    height: prova ? 34 : 42,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(prova ? 9 : 30),
                      color: attivo ? col : kInchiostro,
                      border: Border.all(color: col, width: attivo ? 2 : 1),
                      boxShadow: attivo
                          ? [
                              BoxShadow(
                                  color: col.withValues(alpha: .28),
                                  blurRadius: 12)
                            ]
                          : null,
                    ),
                    child: Padding(
                        padding: const EdgeInsets.all(5),
                        child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(sigla,
                                style:
                                    serif(17, color: attivo ? kInchiostro : col)
                                        .copyWith(
                                            shadows: attivo ? const [] : null,
                                            decoration: barrato
                                                ? TextDecoration.lineThrough
                                                : null))))))));
  }

  Widget _carta(int i, String testo, Set<int> fili) {
    final k = '$capitolo-${widget.ordineProve[capitolo][i]}',
        nota = widget.appunti.note[k],
        scelta = widget.scelte[k];
    final legato = fili.contains(persona);
    return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
            color: legato
                ? _filo(persona).withValues(alpha: .15)
                : const Color(0xEA19192F),
            shape: RoundedRectangleBorder(
                side: BorderSide(color: legato ? _filo(persona) : kBordoOro),
                borderRadius: BorderRadius.circular(15)),
            child: InkWell(
                onTap: () => _collega(k),
                borderRadius: BorderRadius.circular(15),
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 4, 6, 12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(children: [
                            Icon(legato ? Icons.link : Icons.push_pin_outlined,
                                color: legato ? _filo(persona) : kOroChiaro,
                                size: 19),
                            const SizedBox(width: 8),
                            Expanded(
                                child: Text(tr('Prova {n}', {'n': i + 1}),
                                    style: serif(18))),
                            if (scelta != null)
                              Icon(
                                  scelta
                                      ? Icons.bookmark
                                      : Icons.bookmark_remove_outlined,
                                  semanticLabel:
                                      scelta ? tr('Tieni') : tr('Scarta'),
                                  color: kSmorto,
                                  size: 17),
                            IconButton(
                                tooltip: tr('Nota sul reperto'),
                                key: ValueKey('nota-$k'),
                                onPressed: () => _annota(k),
                                icon: const Icon(Icons.edit_note_rounded,
                                    color: kOroChiaro)),
                          ]),
                          Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: Text(testo,
                                  style: const TextStyle(
                                      color: kTesto,
                                      fontSize: 14,
                                      height: 1.4))),
                          if (fili.isNotEmpty)
                            Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child:
                                    Wrap(spacing: 12, runSpacing: 4, children: [
                                  for (final n in fili)
                                    Text(widget.persone[n].nome,
                                        style: TextStyle(
                                            color: _filo(n),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700)),
                                ])),
                          if (nota != null)
                            Padding(
                                padding:
                                    const EdgeInsets.only(top: 7, right: 8),
                                child: Text('“$nota”',
                                    style: const TextStyle(
                                        color: kOroChiaro,
                                        fontSize: 14,
                                        fontStyle: FontStyle.italic,
                                        height: 1.4))),
                        ])))));
  }
}

class _LegamiProve extends CustomPainter {
  final int persone;
  final List<Set<int>> fili;
  const _LegamiProve(this.persone, this.fili);
  @override
  void paint(Canvas canvas, Size size) {
    final penna = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    for (final (i, nomi) in fili.indexed) {
      final x = size.width * (i + .5) / fili.length;
      for (final n in nomi) {
        final a = size.width * (n + .5) / persone;
        final filo = Path()
          ..moveTo(a, -3)
          ..cubicTo(a, 12, x, size.height - 12, x, size.height + 5);
        canvas.drawPath(filo, penna..color = _filo(n));
      }
    }
    for (final (count, dy) in [(persone, 0.0), (fili.length, size.height)]) {
      for (var i = 0; i < count; i++) {
        final p = Offset(size.width * (i + .5) / count, dy);
        canvas.drawCircle(
            p, 2.4, Paint()..color = dy == 0 ? _filo(i) : kOroChiaro);
      }
    }
  }

  @override
  bool shouldRepaint(_LegamiProve old) =>
      old.persone != persone || old.fili != fili;
}

class _Fascicolo extends StatelessWidget {
  final String titolo;
  final Widget child;
  const _Fascicolo({required this.titolo, required this.child});
  @override
  Widget build(BuildContext context) => Scaffold(
      body: Cosmo(
          scena: 'cittadella',
          accento: const Color(0xFFDC385E),
          lettura: true,
          child: SafeArea(
              child: Column(children: [
            TestataScena(
                arte: 'carta_detective',
                child: Row(children: [
                  IconButton(
                      tooltip: tr('Indietro'),
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                  Expanded(
                      child: Text(titolo,
                          style: serif(21),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis)),
                ])),
            Expanded(
                child: Center(
                    child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 580),
                        child: child))),
          ]))));
}

// Riferimenti alle prove del primo episodio, uguali nelle sei localizzazioni.
// Nessun indizio generato ad hoc e nessuna anticipazione dell'epilogo.
enum _PistaCorvo {
  metodo(['1-2', '3-3', '4-1'], '3-3'),
  firma(['5-0', '0-1', '5-1'], '5-0');

  final List<String> chiavi;
  final String soluzione;
  const _PistaCorvo(this.chiavi, this.soluzione);
  String get domanda => this == metodo
      ? tr('Come si spiega il silenzio del lettore dei badge?')
      : tr('Quale reperto collega il ladro alla piuma trovata a terra?');
  String get titolo => this == metodo ? tr('Il passaggio') : tr('La firma');
  IconData get icona =>
      this == metodo ? Icons.meeting_room_outlined : Icons.history_edu_outlined;
}

IndizioGiallo _provaCorvo(Caso c, String id) {
  final p = id.split('-');
  return c.capitoli[int.parse(p.first)].indizi[int.parse(p.last)];
}

bool _primoCorvo(Caso c) {
  if (c.sagaId != 'eredita-del-corvo' ||
      c.episodio != 1 ||
      c.mistero ||
      c.colpevole != 'Dario Neri' ||
      c.capitoli.length != 6) return false;
  // Se una revisione del caso cambia o riordina le prove non confrontiamo
  // risposte diverse con lo schema precedente.
  for (final p in _PistaCorvo.values) {
    for (final id in p.chiavi) {
      final v = id.split('-');
      if (c.capitoli[int.parse(v[0])].indizi.length <= int.parse(v[1]))
        return false;
      if (_provaCorvo(c, id).vero != (id == p.soluzione)) return false;
    }
  }
  return true;
}

class _DeduzioneCorvo extends StatefulWidget {
  final Caso caso;
  final _Taccuino appunti;
  final VoidCallback salva;
  const _DeduzioneCorvo(
      {required this.caso, required this.appunti, required this.salva});
  @override
  State<_DeduzioneCorvo> createState() => _DeduzioneCorvoState();
}

class _DeduzioneCorvoState extends State<_DeduzioneCorvo> {
  @override
  Widget build(BuildContext context) => _Fascicolo(
      titolo: tr('Ricostruisci il furto'),
      child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Text(
                tr('Puoi scegliere una prova per ogni domanda. Il punteggio non cambia.'),
                style: const TextStyle(color: kSmorto, height: 1.35)),
            for (final p in _PistaCorvo.values) ...[
              const SizedBox(height: 18),
              Row(children: [
                MedaglioneCeleste(icona: p.icona),
                const SizedBox(width: 10),
                Expanded(child: Text(p.domanda, style: serif(19))),
              ]),
              for (final id in p.chiavi) _pista(p, id),
            ],
            const SizedBox(height: 16),
            PulsanteOro(tr('Unisci gli indizi'),
                onTap: () => Navigator.pop(context, true)),
          ]));
  Widget _pista(_PistaCorvo p, String id) {
    final selezionata = widget.appunti.deduzioni[p.name] == id;
    return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Semantics(
            selected: selezionata,
            child: Material(
                shape: RoundedRectangleBorder(
                    side:
                        BorderSide(color: selezionata ? kOroChiaro : kBordoOro),
                    borderRadius: BorderRadius.circular(14)),
                clipBehavior: Clip.antiAlias,
                color: selezionata
                    ? const Color(0xFF472C3C)
                    : const Color(0xFF19182F),
                child: ListTile(
                  key: ValueKey('pista-$id'),
                  leading: Icon(
                      selezionata
                          ? Icons.check_circle
                          : Icons.radio_button_unchecked,
                      color: selezionata ? kOroChiaro : kSmorto),
                  title: Text(_provaCorvo(widget.caso, id).testo,
                      style: const TextStyle(
                          color: kTesto, fontSize: 14.5, height: 1.35)),
                  onTap: () {
                    setState(() {
                      if (selezionata) {
                        widget.appunti.deduzioni.remove(p.name);
                      } else {
                        widget.appunti.deduzioni[p.name] = id;
                      }
                    });
                    widget.salva();
                  },
                ))));
  }
}

class _EsitoCorvo extends StatelessWidget {
  final Caso caso;
  final _Taccuino appunti;
  final String? accusato, movente;
  const _EsitoCorvo(
      {required this.caso,
      required this.appunti,
      required this.accusato,
      required this.movente});

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: _FoglioCaso(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('La tua ricostruzione'), style: serif(21)),
        const SizedBox(height: 10),
        // Il movimento compare una volta sola e non blocca la lettura.
        TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: movimentoRidotto(context)
                ? Duration.zero
                : const Duration(milliseconds: 1200),
            builder: (_, v, __) => CustomPaint(
                size: const Size(double.infinity, 76),
                painter: _TeatroCorvo(v))),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (final ora in ['18:04', '18:09'])
            Text(ora,
                style: const TextStyle(
                    color: kOroChiaro,
                    fontFeatures: [FontFeature.tabularFigures()])),
        ]),
        _riscontro(tr('Chi è il colpevole?'), accusato, caso.colpevole),
        for (final p in _PistaCorvo.values)
          _riscontro(
              p.titolo,
              appunti.deduzioni.containsKey(p.name)
                  ? _provaCorvo(caso, appunti.deduzioni[p.name]!).testo
                  : null,
              _provaCorvo(caso, p.soluzione).testo),
        _riscontro(tr('Perché l\'ha fatto?'), movente, caso.movente),
      ])));

  Widget _riscontro(String titolo, String? tua, String confronto) {
    final esatta = confronto == tua;
    return Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(
                tua == null
                    ? Icons.search
                    : esatta
                        ? Icons.check_circle_outline
                        : Icons.cancel_outlined,
                color: tua == null
                    ? kSmorto
                    : esatta
                        ? const Color(0xFF8EE6B0)
                        : const Color(0xFFFF9B9B),
                size: 18,
                semanticLabel: tua == null
                    ? null
                    : esatta
                        ? tr('Vero')
                        : tr('Pista falsa')),
            const SizedBox(width: 7),
            Expanded(child: Text(titolo, style: serif(17))),
          ]),
          if (tua != null && !esatta)
            Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(tr('La tua ipotesi · {testo}', {'testo': tua}),
                    style: const TextStyle(
                        color: kSmorto, fontSize: 13, height: 1.3))),
          const SizedBox(height: 4),
          Text(confronto,
              style:
                  const TextStyle(color: kTesto, fontSize: 14, height: 1.38)),
        ]));
  }
}

// Porta, teca e custodia: il percorso mostra solo ciò che è rivelato nell'epilogo.
class _TeatroCorvo extends CustomPainter {
  final double progresso;
  const _TeatroCorvo(this.progresso);
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width;
    final penna = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..color = kOroChiaro
      ..strokeCap = StrokeCap.round;
    final via = Path()
      ..moveTo(18, 60)
      ..quadraticBezierTo(x * .28, 76, x * .5, 58)
      ..quadraticBezierTo(x * .78, 76, x - 20, 60);
    final m = via.computeMetrics().first;
    canvas.drawPath(via, penna..color = kBordoOro);
    canvas.drawPath(
        m.extractPath(0, m.length * progresso), penna..color = kOroChiaro);
    canvas.drawRect(const Rect.fromLTWH(4, 9, 28, 44), penna);
    canvas.drawPath(
        Path()
          ..moveTo(9, 53)
          ..lineTo(9, 14)
          ..lineTo(25, 19)
          ..lineTo(25, 53),
        penna);
    canvas.drawCircle(const Offset(20, 36), 1, penna);
    canvas.drawRect(Rect.fromLTWH(x * .5 - 27, 12, 54, 30), penna);
    // Il registro sotto vetro e il riflesso sulla teca.
    canvas.drawPath(
        Path()
          ..moveTo(x * .5 - 15, 40)
          ..lineTo(x * .5 - 15, 33)
          ..lineTo(x * .5 + 14, 33)
          ..lineTo(x * .5 + 14, 40)
          ..moveTo(x * .5 - 9, 33)
          ..lineTo(x * .5 - 9, 40)
          ..moveTo(x * .5 + 11, 26)
          ..lineTo(x * .5 + 19, 18)
          ..moveTo(x * .5 + 17, 26)
          ..lineTo(x * .5 + 21, 22),
        penna);
    canvas.drawRect(Rect.fromLTWH(x * .5 - 30, 42, 60, 7), penna);
    canvas.drawLine(Offset(x * .5 - 22, 49), Offset(x * .5 - 22, 54), penna);
    canvas.drawLine(Offset(x * .5 + 22, 49), Offset(x * .5 + 22, 54), penna);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(x - 40, 22, 38, 28), const Radius.circular(4)),
        penna);
    canvas.drawRect(Rect.fromLTWH(x - 28, 15, 14, 7), penna);
    canvas.drawLine(Offset(x - 40, 32), Offset(x - 2, 32), penna);
    canvas.drawRect(Rect.fromLTWH(x - 25, 30, 8, 6), penna);
    final punto = m.getTangentForOffset(m.length * progresso)?.position;
    if (punto != null) {
      canvas.drawCircle(
          punto, 9, Paint()..color = kOroChiaro.withValues(alpha: .28));
      canvas.drawCircle(punto, 3, Paint()..color = kOroChiaro);
    }
  }

  @override
  bool shouldRepaint(_TeatroCorvo old) => old.progresso != progresso;
}
