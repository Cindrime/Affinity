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
                      Text(rapportoBacheca(p, nuovi), style: const TextStyle(color: kOro, fontSize: 15, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
                    ])),
                  ),
                ),
              ])),
              TabBar(
                indicatorSize: TabBarIndicatorSize.tab,
                indicatorPadding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
                indicator: BoxDecoration(
                  color: kOro.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: kOro.withValues(alpha: .52)),
                ),
                labelColor: kOroChiaro,
                unselectedLabelColor: kSmorto,
                dividerColor: Colors.transparent,
                // testo grande o lingue lunghe: la scritta si stringe invece di finire sotto la vicina
                labelPadding: const EdgeInsets.symmetric(horizontal: 6),
                tabs: [
                  for (final t in ['Badge', 'Medaglie', 'Trofei', 'Ticket'])
                    Tab(child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr(t), maxLines: 1))),
                ],
              ),
              Expanded(
                child: TabBarView(children: [
                  _Griglia(p: p, premi: premiBadge, nuovi: nBadge),
                  _Griglia(p: p, premi: premiMedaglie, nuovi: nMedaglie),
                  _Griglia(p: p, premi: premiTrofei, nuovi: nTrofei),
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
  const _Griglia({required this.p, required this.premi, this.nuovi = const []});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, spazio) {
      final scala = MediaQuery.textScalerOf(context);
      final colonne = (spazio.maxWidth / scala.scale(116)).floor().clamp(2, 7).toInt();
      return GridView.count(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 24),
        crossAxisCount: colonne,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 96 + scala.scale(88),
        children: [
          for (final t in nuovi) _TesseraNuova(p: p, t: t),
          for (final x in premi) _Tessera(p: p, x: x),
        ],
      );
    },
  );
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

/// Tessera di un premio della grafica nuova (badge a livelli, medaglie, coppe, trofei).
class _TesseraNuova extends StatelessWidget {
  final Progressi p;
  final Trofeo t;
  const _TesseraNuova({required this.p, required this.t});
  @override
  Widget build(BuildContext context) {
    final vinto = t.vinto(p);
    Widget img(double d) {
      final i = Image.asset(t.immagine, width: d, height: d, fit: BoxFit.contain);
      return vinto ? i : _ombra(i);
    }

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
                LustroPremio(attivo: vinto, colore: kOro, child: img(170)),
                const SizedBox(height: 8),
                Text(t.nome, textAlign: TextAlign.center, style: serif(24)),
                const SizedBox(height: 10),
                Text(t.come, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 15)),
                const SizedBox(height: 8),
                Text(vinto ? tr('Vinto') : tr('Non ancora vinto'), style: TextStyle(color: vinto ? kCiano : kSmorto, fontSize: 13)),
                const SizedBox(height: 12),
                PulsanteScuro(icona: Icons.close, testo: tr('Chiudi'), onTap: () => Navigator.pop(c)),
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

/// Immagine del premio: a colori se vinto, in ombra se no.
class ImmaginePremio extends StatelessWidget {
  final PremioStudio x;
  final bool vinto;
  final double dimensione;
  const ImmaginePremio({super.key, required this.x, required this.vinto, required this.dimensione});
  @override
  Widget build(BuildContext context) {
    final img = Image.asset(x.immagine, width: dimensione, height: dimensione, fit: BoxFit.contain);
    return vinto ? img : _ombra(img);
  }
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
          LustroPremio(attivo: vinto, colore: x.colore, child: ImmaginePremio(x: x, vinto: vinto, dimensione: 170)),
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
          PulsanteScuro(icona: Icons.close, testo: tr('Chiudi'), onTap: () => Navigator.pop(c)),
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
