import '../widget/lustro_premi.dart';
import 'package:flutter/material.dart';
import '../servizi/grafica_nuova.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/movimento.dart';
import '../widget/scheletro.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/stagioni.dart';
import '../servizi/missioni_stagione.dart';
import '../tema.dart';
import 'diario.dart';
import '../servizi/lingua.dart';

Color _colore(String hex) => Color(int.parse('FF${hex.replaceAll('#', '')}', radix: 16));

/// Idea 16 e 61: la stagione in corso con la storia di Surrexi (un capitolo a settimana)
/// e il pass a 20 livelli. Dall'alto si apre l'archivio delle stagioni passate (idea 32).
class SchermataStagione extends StatefulWidget {
  final Gioco gioco;
  const SchermataStagione({super.key, required this.gioco});
  @override
  State<SchermataStagione> createState() => _SchermataStagioneState();
}

Widget _iconaLivello(int livello, bool ritirato) {
  if (ritirato) return const Icon(Icons.check_circle_rounded, size: 16, color: Color(0xFF7BE0A0));
  final (_, gettoni, scudi, cornice) = Stagioni.premio(livello);
  final (tipo, icona) = cornice ? (Bottino.regalo, Icons.filter_frames_outlined)
      : scudi > 0 ? (Bottino.scudo, Icons.shield_outlined)
      : gettoni > 0 ? (Bottino.gettone, Icons.token_outlined)
      : (Bottino.moneta, Icons.toll_outlined);
  return IconaRicompensa(tipo, ripiego: icona, colore: kOroChiaro, lato: 16);
}

class _SchermataStagioneState extends State<SchermataStagione> {
  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    Stagioni.assicura(g.progressi);
  }

  Future<void> _ritira(int liv) async {
    final t = await Stagioni.ritira(g.progressi, liv);
    if (t == null || !mounted) return;
    Effetti.suono('moneta');
    Effetti.vibra(2);
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(backgroundColor: const Color(0xFF1E3A2C), content: Text(tr('Livello {liv}: {t}', {'liv': liv, 't': t}))));
  }

  @override
  Widget build(BuildContext context) {
    final restanti = Stagioni.giorniRimasti();
    final pr = g.progressi, n = Stagioni.numero(), s = Stagioni.storia(n), sett = Stagioni.settimana();
    final liv = Stagioni.livello(pr.stagionePS), colore = _colore(s?.colore ?? '#E9C88D');
    final frazione = liv >= Stagioni.livelliPass ? 1.0 :
        (pr.stagionePS % Stagioni.puntiPerLivello) / Stagioni.puntiPerLivello;
    final fermo = movimentoRidotto(context);
    return Scaffold(
      body: Cosmo(scena: 'stagione',
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 24), children: [
            TestataScena(arte: 'anfiteatro', child: Row(children: [
              IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: ParoleIntere(tr('Stagione {n}', {'n': n}), righe: 2, allineamento: TextAlign.start, stile: serif(24))),
              TextButton.icon(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataArchivio(gioco: g))),
                icon: const Icon(Icons.inventory_2_outlined, color: kOroChiaro, size: 18),
                label: Text(tr('Archivio'), style: TextStyle(color: kOroChiaro)),
              ),
            ])),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                image: DecorationImage(image: AssetImage(kImgArte('carta_diario')),
                  fit: BoxFit.cover, alignment: const Alignment(0, -.3),
                  colorFilter: const ColorFilter.mode(Color(0xB413112D), BlendMode.srcATop)),
                color: kInchiostro,
                border: Border.all(color: colore.withValues(alpha: .75)),
              ),
              child: Column(children: [
                Semantics(header: true, child: Text(s?.titolo ?? tr('Una storia nuova'),
                  textAlign: TextAlign.center, style: serif(22, color: kOroChiaro))),
                const SizedBox(height: 10),
                ExcludeSemantics(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (int i = 1; i <= 4; i++) ...[
                    if (i > 1) Flexible(child: Container(
                      constraints: const BoxConstraints(maxWidth: 42),
                      height: 1, color: i <= sett ? colore : const Color(0x607F8FAE))),
                    Icon(i <= sett ? Icons.auto_awesome : Icons.star_outline_rounded,
                      size: i == sett ? 24 : 16,
                      color: i == sett ? kOroChiaro : i < sett ? colore : kSmorto,
                      shadows: i == sett ? [Shadow(color: colore, blurRadius: 12)] : null),
                  ],
                ])),
                const SizedBox(height: 8),
                Text(trN(restanti, 'Settimana {sett} di 4 · finisce tra {giorniRimasti} giorno', 'Settimana {sett} di 4 · finisce tra {giorniRimasti} giorni', {'sett': sett, 'giorniRimasti': restanti}),
                    textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 13)),
              ]),
            ),
            const SizedBox(height: 14),
            Text(tr('Missioni della settimana'), style: serif(19, color: kOroChiaro)),
            const SizedBox(height: 4),
            Text(tr('Capitolo {sett}{testo} · +{premio} punti stagione l\'una', {'sett': sett, 'testo': s != null && sett <= s.capitoli.length ? ' · ${s.capitoli[sett - 1].titolo}' : '', 'premio': MissioniStagione.premio}),
                style: const TextStyle(color: kSmorto, fontSize: 12.5)),
            const SizedBox(height: 8),
            for (final m in MissioniStagione.di(g))
              Container(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xF21B1738),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: m.completa ? colore.withValues(alpha: .8) : const Color(0xFF3F3578)),
                ),
                child: Row(children: [
                  Icon(m.completa ? Icons.check_circle : Icons.flag_outlined, color: m.completa ? const Color(0xFF7BE0A0) : colore),
                  const SizedBox(width: 10),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Text(m.testo, style: const TextStyle(color: kTesto, fontSize: 14.5)),
                    if (m.serve > 0) ...[
                      const SizedBox(height: 8),
                      ExcludeSemantics(child: LinearProgressIndicator(
                        value: m.fatto.clamp(0, m.serve) / m.serve,
                        minHeight: 3, borderRadius: BorderRadius.circular(3),
                        color: m.completa ? const Color(0xFF7BE0A0) : colore,
                        backgroundColor: const Color(0x28FFFFFF))),
                    ],
                  ])),
                  const SizedBox(width: 10),
                  Text('${m.fatto.clamp(0, m.serve)}/${m.serve}', style: TextStyle(color: m.completa ? const Color(0xFF7BE0A0) : kOroChiaro, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.tabularFigures()])),
                ]),
              ),
            const SizedBox(height: 14),
            Text(tr('Il mistero di Surrexi'), style: serif(19, color: kOroChiaro)),
            const SizedBox(height: 8),
            for (var i = 0; i < (s?.capitoli.length ?? 0); i++)
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xF21B1738),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: i < sett ? colore.withValues(alpha: .7) : const Color(0xFF3F3578)),
                ),
                child: i < sett
                    ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(tr('Capitolo {i} · {titolo}', {'i': i + 1, 'titolo': s!.capitoli[i].titolo}), style: TextStyle(color: colore, fontSize: 15, fontWeight: FontWeight.w700)),
                        const SizedBox(height: 6),
                        Text(s.capitoli[i].testo, style: const TextStyle(color: kTesto, fontSize: 15, height: 1.45)),
                      ])
                    : Row(children: [
                        const Icon(Icons.lock_outline, color: kSmorto),
                        const SizedBox(width: 10),
                        Expanded(child: Text(
                            i == sett
                                ? trN(Stagioni.giorniAlCapitolo(), 'Capitolo {i}: si svela tra {n} giorno', 'Capitolo {i}: si svela tra {n} giorni', {'i': i + 1})
                                : tr('Capitolo {i}: settimana {i}', {'i': i + 1}),
                            style: const TextStyle(color: kSmorto))),
                      ]),
              ),
            const SizedBox(height: 6),
            Wrap(alignment: WrapAlignment.spaceBetween, spacing: 8, runSpacing: 6, children: [
              Text(tr('Pass di stagione'), style: serif(18)),
              Text(tr('Livello {liv}/20 · {stagionePS} punti', {'liv': liv, 'stagionePS': pr.stagionePS}), style: const TextStyle(color: kOroChiaro, fontSize: 13)),
            ]),
            const SizedBox(height: 6),
            Semantics(
              label: tr('Pass di stagione'),
              value: '${(frazione * 100).round()}%',
              child: TraguardoPremio(frazione),
            ),
            const SizedBox(height: 4),
            Text(tr('Ogni partita dà punti stagione: trovata con pochi indizi fino a 22, Daily +10. Medaglia di bronzo al livello 5, argento al 12, oro al 20.'),
                style: TextStyle(color: kSmorto, fontSize: 12)),
            const SizedBox(height: 10),
            if (List.generate(liv, (i) => i + 1).any((l) => !pr.stagioneRitirati.contains(l))) ...[
              Text(tr('Tocca un livello dorato per ritirare il premio.'),
                  style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w600)),
              const SizedBox(height: 8),
            ],
            GridView.count(
              crossAxisCount: MediaQuery.sizeOf(context).width / MediaQuery.textScalerOf(context).scale(1) < 280 ? 3 : 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              mainAxisExtent: 42 + MediaQuery.textScalerOf(context).scale(48),
              children: [
                for (var l = 1; l <= Stagioni.livelliPass; l++)
                  Semantics(
                    button: true,
                    hint: l <= liv && !pr.stagioneRitirati.contains(l) ? tr('Ritira') : null,
                    enabled: l <= liv && !pr.stagioneRitirati.contains(l),
                    selected: pr.stagioneRitirati.contains(l),
                    child: GestureDetector(
                      onTap: l <= liv && !pr.stagioneRitirati.contains(l) ? () => _ritira(l) : null,
                      child: AnimatedContainer(
                        duration: fermo ? Duration.zero : const Duration(milliseconds: 320),
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(12),
                          gradient: RadialGradient(
                            center: const Alignment(0, -.38), radius: .92,
                            colors: [
                              pr.stagioneRitirati.contains(l) ? const Color(0xFF215054)
                                  : l <= liv ? const Color(0xFF6D482C) : const Color(0xFF262144),
                              const Color(0xFF15122C),
                            ],
                          ),
                          border: Border.all(
                              color: l <= liv && !pr.stagioneRitirati.contains(l)
                                  ? kOro
                                  : (l % 5 == 0 ? colore.withValues(alpha: .6) : const Color(0xFF3F3578))),
                        ),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Stack(alignment: Alignment.center, children: [
                            if (Stagioni.medaglia(l) != Stagioni.medaglia(l - 1))
                              PositionedDirectional(start: 0, child: ExcludeSemantics(child:
                                MedagliaPodio(l == 5 ? 3 : l == 12 ? 2 : 1, lato: 14))),
                            SizedBox(width: double.infinity, child: Text('$l', textAlign: TextAlign.center, style: serif(16, spacing: 0))),
                          ]),
                          const SizedBox(height: 2),
                          SizedBox(height: 16, child: AnimatedSwitcher(
                            duration: fermo ? Duration.zero : const Duration(milliseconds: 320),
                            child: KeyedSubtree(key: ValueKey(pr.stagioneRitirati.contains(l)),
                              child: _iconaLivello(l, pr.stagioneRitirati.contains(l))),
                          )),
                          Text(Stagioni.descrizionePremio(l),
                              textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: kSmorto, fontSize: Scala.minima)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: kOroChiaro,
                side: const BorderSide(color: Color(0xFF8A7049)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataDiario(gioco: g))),
              icon: const Icon(Icons.menu_book_outlined),
              label: Text(tr('Il diario di Surrexi')),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Idea 32 e 31: le stagioni passate con la medaglia e la storia completa.
class SchermataArchivio extends StatefulWidget {
  final Gioco gioco;
  const SchermataArchivio({super.key, required this.gioco});

  @override
  State<SchermataArchivio> createState() => _ArchivioState();
}

class _ArchivioState extends State<SchermataArchivio> {
  final _mesi = <ClassificaMese>[];
  int _pagina = 1;
  bool _attesa = false, _errore = false, _ancora = true;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (_attesa) return;
    setState(() {
      _attesa = true;
      _errore = false;
    });
    try {
      final (mesi, totale) = await Stagioni.archivio(widget.gioco, _pagina);
      if (!mounted) return;
      setState(() {
        for (final m in mesi) {
          if (!_mesi.any((x) => x.mese == m.mese)) _mesi.add(m);
        }
        _ancora = mesi.isNotEmpty && _pagina * 3 < totale;
        _pagina++;
        _attesa = false;
      });
    } catch (_) {
      if (mounted) setState(() {
        _attesa = false;
        _errore = true;
      });
    }
  }

  Widget _classifica(ClassificaMese m) => ExpansionTile(
    key: PageStorageKey(m.mese),
    title: Text("${tr('Classifica')} · ${m.mese}", style: const TextStyle(color: kTesto)),
    children: [
      for (final r in m.primi)
        ListTile(
          leading: r.pos >= 1 && r.pos <= 3
              ? LustroPremio(colore: LustroPremio.metallo(r.pos), child: MedagliaPodio(r.pos))
              : SizedBox(width: 30, child: Center(child: Text('${r.pos}°', style: serif(16)))),
          title: Text('@${r.nick}', style: const TextStyle(color: kTesto)),
          subtitle: Text(tr('{n} punti', {'n': Lingua.numero(r.punti)}), style: const TextStyle(color: kOroChiaro))),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final l = widget.gioco.progressi.archivioStagioni;
    final fine = l.length + _mesi.length + 1;
    return Scaffold(
      body: Cosmo(scena: 'stagione',
        child: SafeArea(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
            itemCount: fine + 1,
            itemBuilder: (context, i) {
              if (i == 0) return TestataScena(arte: 'anfiteatro', child: Row(children: [
              IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: ParoleIntere(tr('Archivio delle stagioni'), righe: 2, allineamento: TextAlign.start, stile: serif(22))),
            ]));
              if (i == fine) {
                if (_attesa) return const Scheletro.inLinea(righe: 2);
                if (_errore) return ErroreCaricamento(tr('Errore del server.'), riprova: _carica);
                if (_ancora) return TextButton(onPressed: _carica, child: Text(tr('Avanti')));
                if (fine == 1) {
                  return MessaggioScena(icona: Icons.history, child: Text(tr('A fine stagione ritroverai qui la tua medaglia e tutti i capitoli della storia.'), style: const TextStyle(color: kTesto)));
                }
                return const SizedBox.shrink();
              }
              if (i > l.length) return _classifica(_mesi[i - l.length - 1]);
              final x = l[i - 1];
                final n = (x['n'] as num).toInt(), s = Stagioni.storia(n), med = x['medaglia'] as String?;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Material(
                  color: const Color(0xF21B1738),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF3F3578))),
                  clipBehavior: Clip.antiAlias,
                  child: ExpansionTile(
                    iconColor: kOroChiaro,
                    collapsedIconColor: kOroChiaro,
                    leading: med != null && GraficaNuova.c('assets/grafica/medaglie/medaglia_stagione_$med.webp')
                        ? Image.asset('assets/grafica/medaglie/medaglia_stagione_$med.webp', width: 40, height: 40)
                        : Icon(Icons.military_tech,
                        size: 34,
                        color: switch (med) {
                          'oro' => const Color(0xFFFFD86B),
                          'argento' => const Color(0xFFD8DDE8),
                          'bronzo' => const Color(0xFFD08A4E),
                          _ => const Color(0xFF3F3578),
                        }),
                    title: Text(tr('Stagione {n} · {titolo}', {'n': n, 'titolo': s?.titolo ?? ''}), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                    subtitle: Text(tr('Pass livello {livello}/20{testo}', {'livello': x['livello'], 'testo': med == null ? '' : tr(' · medaglia d\'{med}', {'med': med})}),
                        style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                    children: [
                      for (final c in s?.capitoli ?? const <Capitolo>[]) ...[
                        Align(alignment: Alignment.centerLeft, child: Text(c.titolo, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700))),
                        const SizedBox(height: 4),
                        Text(c.testo, style: const TextStyle(color: kTesto, height: 1.4)),
                        const SizedBox(height: 10),
                      ],
                    ],
                  ),
                  ),
                );
            },
          ),
        ),
      ),
    );
  }
}
