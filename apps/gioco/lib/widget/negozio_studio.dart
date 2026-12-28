import 'pc_largo.dart';
import 'piedistallo.dart';
import 'movimento.dart' show SuperficieTattile;
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/premi.dart';
import '../servizi/studio_remoto.dart';
import '../tema.dart';
import 'avatar.dart';
import 'collezione.dart';
import '../servizi/lingua.dart';
import 'sfondo_animato.dart';

/// Parti del negozio che arrivano dal pannello admin (catalogo Studio, 6/12/2026): bundle, premi in
/// vendita e skin dei personaggi. Tutto si paga con le monete del gioco. I titoli non ci sono mai:
/// si meritano giocando.

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

/// Il nome leggibile di un oggetto del gioco (per dire cosa c'è in un bundle).
String nomeOggettoStudio(String id) {
  final r = StudioRemoto.premio(id);
  if (r != null) return r.tipo == 'skin' ? tr('Skin «{nome}»', {'nome': r.nome}) : '${_tipoNome(r.tipo)} «${r.nome}»';
  for (final c in Cornice.tutte) {
    if (c.id == id) return tr('Cornice «{nome}»', {'nome': c.nome});
  }
  for (final x in Ritratto.tutti) {
    if (x.id == id) return tr('Ritratto {nome}', {'nome': x.nome});
  }
  for (final s in SkinOrbe.tutte) {
    if (s.id == id) return tr('Orbe «{nome}»', {'nome': s.nome});
  }
  for (final s in SfondoGioco.tutti) {
    if (s.id == id) return tr('Sfondo «{nome}»', {'nome': s.nome});
  }
  for (final x in [...premiCornici, ...premiRitratti]) {
    if (x.id == id) return '${x.categoria == 'cornici' ? 'Cornice' : 'Ritratto'} «${x.nome}»';
  }
  return id;
}

String _tipoNome(String tipo) => switch (tipo) {
      'emblema' => tr('Emblema'),
      'medaglia' => tr('Medaglia'),
      'trofeo' => tr('Trofeo'),
      'coppa' => tr('Coppa'),
      'traguardo' => tr('Traguardo'),
      'sfondo' => tr('Sfondo del profilo'),
      'ritratto' => tr('Ritratto'),
      _ => tr('Skin'),
    };

Future<bool> _conferma(BuildContext context, String titolo, String testo, int prezzo) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Annulla'))),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Compra · {prezzo} monete', {'prezzo': prezzo}))),
        ],
      ),
    ) ??
    false;

/// I bundle in vendita adesso (vetrina). Niente da mostrare = nessun widget.
class BundleStudio extends StatefulWidget {
  final Progressi pr;
  final VoidCallback? cambiato;
  const BundleStudio({super.key, required this.pr, this.cambiato});
  @override
  State<BundleStudio> createState() => _BundleStudioState();
}

class _BundleStudioState extends State<BundleStudio> {
  Progressi get pr => widget.pr;

  Future<void> _compra(BundleRemoto b) async {
    final scudi = b.contenuto.where((c) => c['tipo'] == 'scudi').fold<int>(0, (s, c) => s + (c['n'] as num).toInt());
    if (scudi > 0 && pr.scudi + scudi > Progressi.maxScudi) {
      return _avviso(context, tr('Hai già {scudi} scudi: puoi tenerne al massimo {maxScudi}. Usane uno e torna!', {'scudi': pr.scudi, 'maxScudi': Progressi.maxScudi}));
    }
    if (!await _conferma(context, b.nome, tr('Dentro trovi:\n• {nomeOggettoStudio}', {'nomeOggettoStudio': b.righe(nomeOggettoStudio).join('\n• ')}), b.prezzo)) return;
    if (!await pr.spendi(b.prezzo, 'bundle')) {
      if (mounted) _avviso(context, tr('Ti servono {monete} monete in più', {'monete': b.prezzo - pr.monete}));
      return;
    }
    b.consegna(pr);
    await pr.salva();
    Effetti.vibra(2);
    Effetti.suono('moneta');
    if (!mounted) return;
    _avviso(context, tr('{nome}: è tutto tuo!', {'nome': b.nome}));
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final lista = StudioRemoto.bundle;
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato(tr('Bundle'), arte: 'emporio'),
      for (final b in lista) _CartaBundle(b: b, preso: b.unaVolta && b.comprato(pr), onTap: () => _compra(b)),
    ]);
  }
}

class _CartaBundle extends StatelessWidget {
  final BundleRemoto b;
  final bool preso;
  final VoidCallback onTap;
  const _CartaBundle({required this.b, required this.preso, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sconto = b.sconto;
    final lato = MediaQuery.sizeOf(context).width < 380 || MediaQuery.textScalerOf(context).scale(12) > 15 ? 60.0 : 96.0;
    final fine = b.al?.toLocal().subtract(const Duration(minutes: 1));
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kOroChiaro, width: 1.2),
        image: immagineNebulosa(tinta: const Color(0x8A211543)),
        color: kInchiostro,
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(b.immagine, width: lato, height: lato, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => SizedBox(width: lato, height: lato, child: const Icon(Icons.card_giftcard_rounded, color: kOro, size: 48))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.nome, style: serif(20, spacing: .02)),
            if (b.descrizione.isNotEmpty) Text(b.descrizione, style: const TextStyle(color: kTesto, fontSize: 13, height: 1.3)),
            const SizedBox(height: 4),
            for (final r in b.righe(nomeOggettoStudio))
              Padding(padding: const EdgeInsets.only(top: 3), child: Row(children: [
                const Icon(Icons.diamond_outlined, color: kOro, size: 12),
                const SizedBox(width: 6),
                Expanded(child: Text(r, style: const TextStyle(color: kTesto, fontSize: 13))),
              ])),
            if (fine != null || sconto != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [if (sconto != null) '-$sconto%', if (fine != null) tr('fino al {day}/{month}', {'day': fine.day, 'month': fine.month}), if (b.unaVolta) tr('una volta sola')].join(' · '),
                  style: const TextStyle(color: kCiano, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 8),
            if (preso)
              Text(tr('Già tuo'), style: TextStyle(color: kOro, fontWeight: FontWeight.w700))
            else
              Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (b.valore != null && sconto != null)
                  Text('${b.valore}', style: const TextStyle(color: kSmorto, decoration: TextDecoration.lineThrough, fontSize: 14)),
                SizedBox(width: 130, child: PulsanteOro(tr('Compra · {prezzo}', {'prezzo': b.prezzo}), altezza: 48, dimensione: 14, onTap: onTap)),
              ]),
          ]),
        ),
      ]),
    );
  }
}

/// Premi della bacheca che l'admin ha messo anche in vendita (alcuni, scelta di Andrei).
class PremiInVendita extends StatefulWidget {
  final Progressi pr;
  final VoidCallback? cambiato;
  const PremiInVendita({super.key, required this.pr, this.cambiato});
  @override
  State<PremiInVendita> createState() => _PremiInVenditaState();
}

class _PremiInVenditaState extends State<PremiInVendita> {
  Future<void> _compra(PremioRemoto x) async {
    final pr = widget.pr, prezzo = x.prezzo!;
    if (!await _conferma(context, x.nome, tr('{tipo} {rarita}. Oppure vincilo giocando: {toLowerCase}.', {'tipo': _tipoNome(x.tipo), 'rarita': tr(x.rarita), 'toLowerCase': x.come.toLowerCase()}), prezzo)) return;
    if (!await pr.spendi(prezzo, 'premio')) {
      if (mounted) _avviso(context, tr('Ti servono {monete} monete in più', {'monete': prezzo - pr.monete}));
      return;
    }
    pr.posseduti.add(x.id);
    await pr.salva();
    Effetti.suono('moneta');
    if (!mounted) return;
    _avviso(context, tr('{nome} è nella tua bacheca!', {'nome': x.nome}));
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final pr = widget.pr;
    // solo premi della bacheca: skin, sfondi e ritratti hanno le loro sezioni
    final lista = [
      for (final x in StudioRemoto.premi)
        if (const {'badge', 'medaglie', 'trofei'}.contains(x.categoria) && x.prezzo != null && x.inPeriodo() && !x.vinto(pr)) x
    ];
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato(tr('Novità dello Studio'), arte: 'emporio'),
      GridView.count(
        crossAxisCount: colonneVetrina(context),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 94 + MediaQuery.textScalerOf(context).scale(96),
        children: [
          for (final x in lista)
            _CartaStudio(x: x, sotto: Monete(x.prezzo!, dimensione: 13), extra: x.scadenza, onTap: () => _compra(x)),
        ],
      ),
    ]);
  }
}

/// Skin dei personaggi: si indossano se sono tue, si comprano se hanno un prezzo, altrimenti si vincono.
class SkinPersonaggi extends StatefulWidget {
  final Progressi pr;
  final VoidCallback? cambiato;
  const SkinPersonaggi({super.key, required this.pr, this.cambiato});
  @override
  State<SkinPersonaggi> createState() => _SkinPersonaggiState();
}

class _SkinPersonaggiState extends State<SkinPersonaggi> {
  Progressi get pr => widget.pr;
  bool _inUso(PremioRemoto x) => pr.cosmetiche['skin_${x.personaggio}'] == x.id;

  Future<void> _tocca(PremioRemoto x) async {
    if (x.vinto(pr)) {
      // indossa / togli (togliendola torna il personaggio normale, o la skin dell'evento)
      if (_inUso(x)) {
        pr.cosmetiche.remove('skin_${x.personaggio}');
      } else {
        pr.cosmetiche['skin_${x.personaggio}'] = x.id;
      }
    } else if (x.prezzo != null && x.inPeriodo()) {
      if (!await _conferma(context, x.nome, tr('Skin {rarita} per {personaggio}.', {'rarita': tr(x.rarita), 'personaggio': _nomePersonaggio(x.personaggio)}), x.prezzo!)) return;
      if (!await pr.spendi(x.prezzo!, 'skin')) {
        if (mounted) _avviso(context, tr('Ti servono {monete} monete in più', {'monete': x.prezzo! - pr.monete}));
        return;
      }
      pr.posseduti.add(x.id);
      pr.cosmetiche['skin_${x.personaggio}'] = x.id;
      Effetti.suono('moneta');
    } else {
      return _avviso(context, x.come);
    }
    await pr.salva();
    StudioRemoto.applicaSkin(pr);
    if (!mounted) return;
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final lista = StudioRemoto.di('skin', pr);
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato(tr('Skin dei personaggi'), arte: 'emporio'),
      GridView.count(
        crossAxisCount: colonneVetrina(context),
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        mainAxisExtent: 94 + MediaQuery.textScalerOf(context).scale(96),
        children: [
          for (final x in lista)
            _CartaStudio(
              x: x,
              attivo: _inUso(x),
              sotto: x.vinto(pr)
                  ? Text(_inUso(x) ? tr('In uso') : tr('Indossa'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600))
                  : x.prezzo != null && x.inPeriodo()
                      ? Monete(x.prezzo!, dimensione: 13)
                      : Text('${(x.avanzamento(pr) * 100).round()}%', style: const TextStyle(color: kSmorto, fontWeight: FontWeight.w600)),
              extra: x.evento ? tr('Evento {scadenza}', {'scadenza': x.scadenza ?? ''}).trim() : x.scadenza,
              onTap: () => _tocca(x),
            ),
        ],
      ),
    ]);
  }
}

/// Sfondi del profilo creati con l'IA (fase 2 dello Studio, 7/12/2026), alcuni animati con un video
/// LTX: si comprano con le monete del gioco e si usano subito nel profilo.
class SfondiStudio extends StatefulWidget {
  final Progressi pr;
  final VoidCallback? cambiato;
  const SfondiStudio({super.key, required this.pr, this.cambiato});
  @override
  State<SfondiStudio> createState() => _SfondiStudioState();
}

class _SfondiStudioState extends State<SfondiStudio> {
  Progressi get pr => widget.pr;

  Future<void> _anteprima(PremioRemoto x) async {
    final tuo = x.vinto(pr), inUso = pr.sfondoProfilo == x.id;
    final compra = !tuo && x.prezzo != null && x.inPeriodo();
    final immagine = Image.asset(x.immagine, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const ColoredBox(
          color: kInchiostro, child: Icon(Icons.image_not_supported_outlined, color: kSmorto),
        ));
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => Dialog(
        backgroundColor: const Color(0xFF141832),
        insetPadding: const EdgeInsets.symmetric(horizontal: 34, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(14),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(c).height * .55),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: AspectRatio(
                    aspectRatio: 9 / 16,
                    child: x.video == null ? immagine : SfondoAnimato(impronta: x.video, immagine: immagine),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(x.nome, textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 16, fontWeight: FontWeight.w700)),
              Text('${x.raritaNome}${x.video != null ? ' · ${tr('animato')}' : ''}', style: TextStyle(color: x.colore, fontSize: 12.5)),
              if (!tuo && !compra) Padding(padding: const EdgeInsets.only(top: 6), child: Text(x.come, textAlign: TextAlign.center, style: const TextStyle(color: kSmorto))),
              const SizedBox(height: 12),
              SizedBox(width: double.infinity, child: Wrap(alignment: WrapAlignment.end, children: [
                TextButton(onPressed: () => Navigator.pop(c, false), child: Text(tr('Chiudi'))),
                if (tuo && !inUso) FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Usa nel profilo'), textAlign: TextAlign.center)),
                if (compra) FilledButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Compra · {prezzo} monete', {'prezzo': x.prezzo}), textAlign: TextAlign.center)),
              ])),
            ]),
          ),
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (compra) {
      if (!await pr.spendi(x.prezzo!, 'sfondo')) {
        if (mounted) _avviso(context, tr('Ti servono {monete} monete in più', {'monete': x.prezzo! - pr.monete}));
        return;
      }
      pr.posseduti.add(x.id);
      Effetti.suono('moneta');
    }
    pr.sfondoProfilo = x.id;
    await pr.salva();
    if (!mounted) return;
    _avviso(context, tr('«{nome}» è lo sfondo del tuo profilo', {'nome': x.nome}));
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final lista = StudioRemoto.di('sfondi', pr);
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato(tr('Sfondi del profilo'), arte: 'emporio'),
      SizedBox(
        height: 210,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: lista.length,
          separatorBuilder: (_, __) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final x = lista[i], tuo = x.vinto(pr), inUso = pr.sfondoProfilo == x.id;
            return GestureDetector(
              onTap: () => _anteprima(x),
              child: Container(
                width: 104,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: inUso ? kOro : x.colore.withValues(alpha: .7), width: inUso ? 2 : 1),
                ),
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(x.immagine, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const ColoredBox(color: Color(0xFF141832))),
                  if (x.video != null)
                    const Positioned(top: 6, left: 6, child: Icon(Icons.play_circle_fill_rounded, color: Color(0xDDFFFFFF), size: 22)),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 14, 6, 6),
                      decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0xCC0B0A1C)])),
                      child: Column(children: [
                        Text(x.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 12)),
                        const SizedBox(height: 2),
                        tuo
                            ? Text(inUso ? tr('In uso') : tr('Usa'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600, fontSize: 12))
                            : x.prezzo != null && x.inPeriodo()
                                ? Monete(x.prezzo!, dimensione: 12)
                                : Text(tr('Da vincere'), style: const TextStyle(color: kSmorto, fontSize: 11.5)),
                      ]),
                    ),
                  ),
                ]),
              ),
            );
          },
        ),
      ),
    ]);
  }
}

String _nomePersonaggio(String? id) => id == null ? '' : id == 'aehtra' ? 'MIRA' : id.toUpperCase();

int colonneVetrina(BuildContext context) {
  final ridotto = MediaQuery.sizeOf(context).width < 370 || MediaQuery.textScalerOf(context).scale(12) > 15;
  return LarghezzaPc.colonne(context, ridotto ? 2 : 3);
}

BoxDecoration tecaVetrina(Color accento, bool attivo) => BoxDecoration(
  borderRadius: BorderRadius.circular(16),
  gradient: RadialGradient(
    center: const Alignment(0, -.38),
    radius: 1.05,
    colors: [
      Color.alphaBlend((attivo ? kOro : accento).withValues(alpha: .18), kInchiostro),
      const Color(0xFF12122B),
    ],
  ),
  border: Border.all(color: attivo ? kOro : accento.withValues(alpha: .34), width: attivo ? 1.5 : 1),
);

class _CartaStudio extends StatelessWidget {
  final PremioRemoto x;
  final Widget sotto;
  final String? extra;
  final bool attivo;
  final VoidCallback onTap;
  const _CartaStudio({required this.x, required this.sotto, required this.onTap, this.extra, this.attivo = false});

  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      selected: attivo,
      child: SuperficieTattile(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Ink(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: tecaVetrina(x.colore, attivo),
          child: Column(children: [
            Expanded(child: SizedBox.expand(child: Piedistallo(tinta: x.colore,
              child: Image.asset(x.immagine, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.auto_awesome, color: kOro))))),
            Text(x.nome, maxLines: 2, textAlign: TextAlign.center, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 12.5)),
            FittedBox(fit: BoxFit.scaleDown, child: Text(x.raritaNome, style: TextStyle(color: Color.lerp(x.colore, kTesto, .25), fontSize: 12, fontWeight: FontWeight.w600))),
            if (extra != null) Text(extra!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kCiano, fontSize: Scala.minima)),
            const SizedBox(height: 4),
            FittedBox(fit: BoxFit.scaleDown, child: sotto),
          ]),
        ),
      ),
    );
}
