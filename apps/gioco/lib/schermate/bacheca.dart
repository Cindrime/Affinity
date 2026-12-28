import 'osservatorio.dart';
import '../widget/lustro_premi.dart';
import 'benvenuto.dart' show InvitoAccount;
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/premi.dart';
import '../tema.dart';
import '../widget/scheletro.dart';
import '../widget/stato_vuoto.dart';
import '../servizi/lingua.dart';
import '../servizi/date_lingua.dart';
import '../servizi/grafica_nuova.dart';
import '../widget/collezione.dart' show Trofeo;
import '../widget/collezione_3d.dart';
import '../widget/scultura_3d.dart';

/// Stesso insieme di premi per il contatore del Profilo e per la Bacheca.
List<Trofeo> trofeiBacheca() => Trofeo.tutti.where((t) =>
    GraficaNuova.c(t.immagine) &&
    const ['badge', 'medaglie', 'coppe', 'trofei'].any((c) => t.immagine.contains('/grafica/$c/'))).toList();

String rapportoBacheca(Progressi p, List<Trofeo> trofei) {
  final premi = premiBacheca;
  final vinti = premi.where((x) => x.vinto(p)).length + trofei.where((t) => t.vinto(p)).length;
  return '$vinti/${premi.length + trofei.length}';
}

/// La bacheca della collezione Allusive: badge, medaglie e trofei che si vincono giocando.
/// Quelli non ancora vinti restano in ombra con la barra di quanto manca.
class SchermataBacheca extends StatelessWidget {
  final Gioco gioco;
  final int scheda;
  const SchermataBacheca({super.key, required this.gioco, this.scheda = 0});

  @override
  Widget build(BuildContext context) {
    final p = gioco.progressi;
    // grafica nuova: badge, medaglie, coppe e trofei a livelli stanno in cima alla scheda giusta
    final nuovi = trofeiBacheca();
    List<Trofeo> di(List<String> cartelle) => nuovi.where((t) => cartelle.any((c) => t.immagine.contains('/grafica/$c/'))).toList();
    final nBadge = di(['badge']), nMedaglie = di(['medaglie']), nTrofei = di(['coppe', 'trofei']);
    return DefaultTabController(
      length: 4,
      initialIndex: scheda,
      child: Scaffold(
        body: Cosmo(scena: 'castello',
          child: SafeArea(
            child: Column(children: [
              TestataScena(arte: 'cittadella', child: Row(children: [
                IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                Expanded(child: Semantics(header: true, child: Text(tr('Bacheca'), style: serif(24)))),
                Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .32),
                    child: FittedBox(fit: BoxFit.scaleDown, child: Column(children: [
                      Text(tr('Premi'), style: const TextStyle(color: kSmorto, fontSize: 12)),
                      Text(rapportoBacheca(p, nuovi), style: const TextStyle(color: kOro, fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
                    ])),
                  ),
                ),
              ])),
              if (osservatorioAttivo)
                ColoredBox(color: const Color(0xD710112B), child: Row(children:[
                  Expanded(child: AccessoOsservatorio.mio(p)),
                  const SizedBox(height: 24, child: VerticalDivider(color: kBordoOro, width: 1)),
                  Expanded(child: TextButton.icon(
                    onPressed: () => apriCollezione3D(context),
                    icon: const Icon(Icons.view_in_ar_outlined, color: kOro, size: 19),
                    label: Text(tr('Galleria 3D'), style: serif(17), textAlign: TextAlign.center),
                  )),
                ]))
              else
                const AccessoCollezione3D(),
              ColoredBox(color: const Color(0xB3090C21), child: TabBar(
                // testo grande o lingue lunghe: la scritta si stringe invece di finire sotto la vicina
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                tabs: [
                  for (final t in ['Badge', 'Medaglie', 'Trofei', 'Ticket'])
                    Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr(t), maxLines: 1))),
                ],
              )),
              Expanded(
                child: TabBarView(children: [
                  _Griglia(p: p, premi: premiBadge, nuovi: nBadge),
                  _Griglia(p: p, premi: premiMedaglie, nuovi: nMedaglie),
                  _Griglia(p: p, premi: premiTrofei, nuovi: nTrofei, mostraTeca: true),
                  _TicketMondiali(gioco: gioco),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _Griglia extends StatelessWidget {
  final Progressi p;
  final List<PremioStudio> premi;
  final List<Trofeo> nuovi;
  final bool mostraTeca;
  const _Griglia({required this.p, required this.premi, this.nuovi = const [], this.mostraTeca = false});

  /// Un solo premio in primo piano. Una data di sblocco non basta a dimostrare
  /// il possesso, che segue sempre la regola del premio.
  Widget? _teca() {
    PremioStudio? scelta;
    int data = -1;
    for (final x in premi) {
      final quando = p.premiStudio?[x.id] ?? 0;
      if (quando <= data || !x.vinto(p) || !haModello3D(x.immagine)) continue;
      scelta = x;
      data = quando;
    }
    if (scelta != null) {
      return _InMostra(nome: scelta.nome, percorso: scelta.immagine, colore: scelta.colore);
    }
    for (final t in nuovi) {
      if (t.vinto(p) && haModello3D(t.immagine)) {
        return _InMostra(nome: t.nome, percorso: t.immagine, colore: kOro);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, spazio) {
      final scala = MediaQuery.textScalerOf(context);
      final colonne = (spazio.maxWidth / scala.scale(116)).floor().clamp(2, 7).toInt();
      final teca = mostraTeca ? _teca() : null;
      return CustomScrollView(slivers: [
        if (teca != null) SliverToBoxAdapter(child: teca),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
          sliver: SliverGrid.builder(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: colonne,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              mainAxisExtent: 96 + scala.scale(88),
            ),
            itemCount: nuovi.length + premi.length,
            itemBuilder: (_, i) => i < nuovi.length
                ? _TesseraNuova(p: p, t: nuovi[i])
                : _Tessera(p: p, x: premi[i - nuovi.length]),
          ),
        ),
      ]);
    },
  );
}

class _InMostra extends StatelessWidget {
  final String nome, percorso;
  final Color colore;
  const _InMostra({required this.nome, required this.percorso, required this.colore});

  @override
  Widget build(BuildContext context) {
    final lato = (MediaQuery.sizeOf(context).width * .29).clamp(86.0, 124.0);
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 0),
      child: Semantics(
        button: true, label: nome, hint: tr('Guarda in 3D'),
        child: GestureDetector(
          onTap: () => apriCollezione3D(context, percorso: percorso),
          behavior: HitTestBehavior.opaque,
          child: ExcludeSemantics(child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: tecaPremio(true, colore),
            child: Row(children: [
              LustroPremio(colore: colore, child: SizedBox.square(
                dimension: lato,
                child: Scultura3D(percorso: percorso, alternativa: Image.asset(percorso, fit: BoxFit.contain)),
              )),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(nome, style: serif(19, color: kOroChiaro)),
                const SizedBox(height: 4),
                Text(tr('Guarda in 3D'), style: const TextStyle(color: kCiano, fontSize: 13)),
              ])),
              const Icon(Icons.chevron_right_rounded, color: kOroChiaro),
            ]),
          )),
        ),
      ),
    );
  }
}

BoxDecoration tecaPremio(bool vinto, Color accento) => BoxDecoration(
  borderRadius: BorderRadius.circular(16),
  gradient: RadialGradient(
    center: const Alignment(0, -.38),
    radius: .96,
    colors: [
      vinto ? Color.alphaBlend(accento.withValues(alpha: .22), kInchiostro) : const Color(0xE2242041),
      const Color(0xF212122B),
    ],
  ),
  border: Border.all(color: vinto ? accento.withValues(alpha: .65) : const Color(0xFF3A365A)),
);

/// Il sigillo lascia libera la parte centrale delle illustrazioni.
class _SigilloPremio extends StatelessWidget {
  final bool vinto;
  const _SigilloPremio(this.vinto);
  @override
  Widget build(BuildContext context) => ExcludeSemantics(child: Container(
    padding: const EdgeInsets.all(4),
    decoration: BoxDecoration(
      color: const Color(0xF5101127), shape: BoxShape.circle,
      border: Border.all(color: vinto ? kOro : kBordoTasto),
    ),
    child: Icon(vinto ? Icons.check_rounded : Icons.lock_outline,
      color: vinto ? kOroChiaro : kSmorto, size: 15),
  ));
}

/// In ombra (grigio e trasparente) i premi non ancora vinti.
Widget _ombra(Widget img) => Opacity(
      opacity: .66,
      child: ColorFiltered(
        colorFilter: const ColorFilter.matrix([
          .3, .5, .1, 0, 0, //
          .3, .5, .1, 0, 0, //
          .3, .5, .1, 0, 0, //
          0, 0, 0, 1, 0,
        ]),
        child: img,
      ),
    );

/// Nel dettaglio di un premio ancora in ombra resta solo il comando di chiusura.
Widget _azioniPremio(BuildContext context, String immagine, bool vinto) {
  final chiudi = PulsanteScuro(icona: Icons.close, testo: tr('Chiudi'), onTap: () => Navigator.pop(context));
  if (!vinto || !haModello3D(immagine)) return chiudi;
  return Row(children: [
    PulsanteModello3D(percorso: immagine),
    const SizedBox(width: 8),
    Expanded(child: chiudi),
  ]);
}

/// Tessera di un premio della grafica nuova (badge a livelli, medaglie, coppe, trofei).
class _TesseraNuova extends StatelessWidget {
  final Progressi p;
  final Trofeo t;
  const _TesseraNuova({required this.p, required this.t});
  @override
  Widget build(BuildContext context) {
    final vinto = t.vinto(p);
    Widget img(double d, {bool dettaglio = false}) => _figuraPremio(t.immagine, d, vinto, dettaglio);

    return Semantics(
      button: true,
      label: vinto ? tr('Vinto') : tr('Non ancora vinto'),
      child: GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (c) => Dialog(
            backgroundColor: Colors.transparent,
            child: Pannello(
              raggio: 22,
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
              child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
                LustroPremio(attivo: vinto, colore: kOro, child: img(170, dettaglio: true)),
                const SizedBox(height: 8),
                Text(t.nome, textAlign: TextAlign.center, style: serif(24)),
                const SizedBox(height: 10),
                Text(t.come, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 15)),
                const SizedBox(height: 8),
                Text(vinto ? tr('Vinto') : tr('Non ancora vinto'), style: TextStyle(color: vinto ? kCiano : kSmorto, fontSize: 13)),
                const SizedBox(height: 12),
                _azioniPremio(c, t.immagine, vinto),
              ])),
            ),
          ),
        ),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: tecaPremio(vinto, kOro),
          child: Column(children: [
            Expanded(
              child: Stack(alignment: Alignment.center, children: [
                img(86),
                Positioned(bottom: 0, right: 0, child: _SigilloPremio(vinto)),
              ]),
            ),
            Text(
              t.nome,
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: vinto ? kOroChiaro : kTesto, fontWeight: FontWeight.w700, fontSize: 13),
            ),
            const SizedBox(height: 4),
            Text(
              vinto ? tr('Vinto') : t.come,
              maxLines: 3,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: vinto ? kOro : kSmorto, fontSize: 12, height: 1.2),
            ),
          ]),
        ),
      ),
    );
  }
}

Widget _figuraPremio(String percorso, double lato, bool vinto, bool dettaglio) {
  final disegno = Image.asset(percorso, width: lato, height: lato, fit: BoxFit.contain);
  if (!vinto) return _ombra(disegno);
  if (!haModello3D(percorso)) return disegno;
  if (!dettaglio) return Miniatura3D(percorso: percorso, lato: lato, alternativa: disegno);
  return SizedBox.square(
    dimension: lato,
    child: Scultura3D(percorso: percorso, alternativa: disegno, priorita: 10, stile: Stile3D.premio),
  );
}

/// Immagine del premio: a colori se vinto, in ombra se no.
class ImmaginePremio extends StatelessWidget {
  final PremioStudio x;
  final bool vinto;
  final double dimensione;
  final bool dettaglio;
  const ImmaginePremio({super.key, required this.x, required this.vinto, required this.dimensione, this.dettaglio = false});
  @override
  Widget build(BuildContext context) => _figuraPremio(x.immagine, dimensione, vinto, dettaglio);
}

class _Tessera extends StatelessWidget {
  final Progressi p;
  final PremioStudio x;
  const _Tessera({required this.p, required this.x});
  @override
  Widget build(BuildContext context) {
    final vinto = x.vinto(p);
    return Semantics(
      button: true,
      label: vinto ? tr('Vinto') : tr('Non ancora vinto'),
      child: GestureDetector(
        onTap: () => mostraPremio(context, p, x),
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: tecaPremio(vinto, x.colore),
          child: Column(children: [
            Expanded(
              child: Stack(alignment: Alignment.center, children: [
                ImmaginePremio(x: x, vinto: vinto, dimensione: 86),
                Positioned(bottom: 0, right: 0, child: _SigilloPremio(vinto)),
              ]),
            ),
            Text(x.nome, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: TextStyle(color: vinto ? kOroChiaro : kTesto, fontWeight: FontWeight.w700, fontSize: 13)),
            const SizedBox(height: 4),
            if (vinto)
              FittedBox(fit: BoxFit.scaleDown, child: Text(x.raritaNome, maxLines: 1, style: TextStyle(color: x.colore, fontSize: Scala.minima, fontWeight: FontWeight.w700)))
            else
              ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: LinearProgressIndicator(
                  value: x.avanzamento(p),
                  minHeight: 4,
                  backgroundColor: const Color(0xFF2A2450),
                  color: x.colore,
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Il dettaglio di un premio: immagine grande, rarità, come si vince e quando l'hai vinto.
void mostraPremio(BuildContext context, Progressi p, PremioStudio x) {
  final vinto = x.vinto(p);
  final quando = p.premiStudio?[x.id];
  final d = quando == null ? null : DateTime.fromMillisecondsSinceEpoch(quando);
  showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      child: Pannello(
        raggio: 22,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 16),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          LustroPremio(attivo: vinto, colore: x.colore, child: ImmaginePremio(x: x, vinto: vinto, dimensione: 170, dettaglio: true)),
          const SizedBox(height: 8),
          Text(x.nome, textAlign: TextAlign.center, style: serif(24)),
          const SizedBox(height: 4),
          Text(x.raritaNome.toUpperCase(), style: TextStyle(color: x.colore, letterSpacing: 2, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 10),
          Text(x.come, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 15)),
          const SizedBox(height: 8),
          if (vinto)
            Text(d == null ? tr('Vinto') : tr('Vinto il {day} {month} {year}', {'day': d.day, 'month': DateLingua.meseBreve(d.month), 'year': d.year}), style: const TextStyle(color: kCiano, fontSize: 13))
          else
            Text('${x.valore(p).clamp(0, x.soglia)} / ${x.soglia}', style: const TextStyle(color: kSmorto, fontSize: 13)),
          const SizedBox(height: 12),
          _azioniPremio(c, x.immagine, vinto),
        ])),
      ),
    ),
  );
}

class _TicketMondiali extends StatefulWidget {
  final Gioco gioco;
  const _TicketMondiali({required this.gioco});
  @override
  State<_TicketMondiali> createState() => _TicketMondialiState();
}

class _TicketMondialiState extends State<_TicketMondiali> {
  late var carica = widget.gioco.account.acc('collezione-mondiale');
  @override
  Widget build(BuildContext context) {
    if (!widget.gioco.account.registrato) return InvitoAccount(widget.gioco, tr('Accedi per vedere i tuoi ticket mondiali.'));
    return FutureBuilder(future: carica, builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) return const Scheletro();
      final dati = snap.data?.$1;
      if (dati == null) return ErrorePagina(snap.data?.$2 ?? tr('Impossibile caricare i ticket mondiali.'), riprova: () => setState(() { carica = widget.gioco.account.acc('collezione-mondiale'); }));
      final tickets = (dati['biglietti'] as List? ?? const []).whereType<Map>();
      return ListView(padding: const EdgeInsets.all(16), children: [
        if (tickets.isEmpty) StatoVuoto.informativo(arte: 'trofei', frase: tr('Vinci la finale del circuito per conquistare il tuo primo ticket mondiale.')),
        for (final t in tickets) Pannello(child: ExpansionTile(
          leading: const MedaglioneCeleste(icona: Icons.workspace_premium),
          title: Text(tr('Ticket mondiale · {nome}', {'nome': t['nome']}),style:serif(18)),
          subtitle: Text(tr('Finale del circuito · {t}\n{testo}', {'t': _data(t['data']), 'testo': t['usatoPer'] == null ? tr('Disponibile') : tr('Usato per il Mondiale')})),
          children: [for (final g in (t['podio'] as List? ?? const []).whereType<Map>())
            ListTile(title:Text("${g['posizione']}° · ${g['nick']}"), subtitle:Text(trN((g['punti'] ?? 0) as num, '{n} punto', '{n} punti')))])),
      ]);
    });
  }
  String _data(dynamic valore) {
    final d = DateTime.tryParse(valore.toString())?.toLocal();
    return d == null ? tr('Data non disponibile') : MaterialLocalizations.of(context).formatCompactDate(d);
  }
}
