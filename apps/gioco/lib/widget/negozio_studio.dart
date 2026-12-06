import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/premi.dart';
import '../servizi/studio_remoto.dart';
import '../tema.dart';
import 'avatar.dart';
import 'collezione.dart';

/// Parti del negozio che arrivano dal pannello admin (catalogo Studio, 6/12/2026): bundle, premi in
/// vendita e skin dei personaggi. Tutto si paga con le monete del gioco. I titoli non ci sono mai:
/// si meritano giocando.

void _avviso(BuildContext context, String t) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t)));

/// Il nome leggibile di un oggetto del gioco (per dire cosa c'è in un bundle).
String nomeOggettoStudio(String id) {
  final r = StudioRemoto.premio(id);
  if (r != null) return r.tipo == 'skin' ? 'Skin «${r.nome}»' : '${_tipoNome(r.tipo)} «${r.nome}»';
  for (final c in Cornice.tutte) {
    if (c.id == id) return 'Cornice «${c.nome}»';
  }
  for (final x in Ritratto.tutti) {
    if (x.id == id) return 'Ritratto ${x.nome}';
  }
  for (final s in SkinOrbe.tutte) {
    if (s.id == id) return 'Orbe «${s.nome}»';
  }
  for (final s in SfondoGioco.tutti) {
    if (s.id == id) return 'Sfondo «${s.nome}»';
  }
  for (final x in [...premiCornici, ...premiRitratti]) {
    if (x.id == id) return '${x.categoria == 'cornici' ? 'Cornice' : 'Ritratto'} «${x.nome}»';
  }
  return id;
}

String _tipoNome(String tipo) => switch (tipo) {
      'emblema' => 'Emblema',
      'medaglia' => 'Medaglia',
      'trofeo' => 'Trofeo',
      'coppa' => 'Coppa',
      'traguardo' => 'Traguardo',
      _ => 'Skin',
    };

Future<bool> _conferma(BuildContext context, String titolo, String testo, int prezzo) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(titolo),
        content: Text(testo),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: Text('Compra · $prezzo monete')),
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
      return _avviso(context, 'Hai già ${pr.scudi} scudi: puoi tenerne al massimo ${Progressi.maxScudi}. Usane uno e torna!');
    }
    if (!await _conferma(context, b.nome, 'Dentro trovi:\n• ${b.righe(nomeOggettoStudio).join('\n• ')}', b.prezzo)) return;
    if (!await pr.spendi(b.prezzo, 'bundle')) {
      if (mounted) _avviso(context, 'Ti servono ${b.prezzo - pr.monete} monete in più');
      return;
    }
    b.consegna(pr);
    await pr.salva();
    Effetti.vibra(2);
    Effetti.suono('moneta');
    if (!mounted) return;
    _avviso(context, '${b.nome}: è tutto tuo!');
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final lista = StudioRemoto.bundle;
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato('Bundle', arte: 'emporio'),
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
    final fine = b.al?.toLocal().subtract(const Duration(minutes: 1));
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kOroChiaro, width: 1.2),
        image: immagineNebulosa(tinta: const Color(0x8A211543)),
        boxShadow: const [BoxShadow(color: Color(0x55E9C88D), blurRadius: 16)],
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.asset(b.immagine, width: 96, height: 96, fit: BoxFit.contain,
              errorBuilder: (_, __, ___) => const SizedBox(width: 96, height: 96, child: Icon(Icons.card_giftcard_rounded, color: kOro, size: 48))),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(b.nome, style: serif(20, spacing: .02)),
            if (b.descrizione.isNotEmpty) Text(b.descrizione, style: const TextStyle(color: kTesto, fontSize: 13, height: 1.3)),
            const SizedBox(height: 4),
            for (final r in b.righe(nomeOggettoStudio))
              Text('• $r', style: const TextStyle(color: kSmorto, fontSize: 12.5)),
            if (fine != null || sconto != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  [if (sconto != null) '-$sconto%', if (fine != null) 'fino al ${fine.day}/${fine.month}', if (b.unaVolta) 'una volta sola'].join(' · '),
                  style: const TextStyle(color: kCiano, fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
              ),
            const SizedBox(height: 8),
            if (preso)
              const Text('Già tuo', style: TextStyle(color: kOro, fontWeight: FontWeight.w700))
            else
              Wrap(spacing: 10, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (b.valore != null && sconto != null)
                  Text('${b.valore}', style: const TextStyle(color: kSmorto, decoration: TextDecoration.lineThrough, fontSize: 14)),
                SizedBox(width: 130, child: PulsanteOro('Compra · ${b.prezzo}', altezza: 40, dimensione: 14, onTap: onTap)),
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
    if (!await _conferma(context, x.nome, '${_tipoNome(x.tipo)} ${x.rarita}. Oppure vincilo giocando: ${x.come.toLowerCase()}.', prezzo)) return;
    if (!await pr.spendi(prezzo, 'premio')) {
      if (mounted) _avviso(context, 'Ti servono ${prezzo - pr.monete} monete in più');
      return;
    }
    pr.posseduti.add(x.id);
    await pr.salva();
    Effetti.suono('moneta');
    if (!mounted) return;
    _avviso(context, '${x.nome} è nella tua bacheca!');
    setState(() {});
    widget.cambiato?.call();
  }

  @override
  Widget build(BuildContext context) {
    final pr = widget.pr;
    final lista = [for (final x in StudioRemoto.premi) if (x.tipo != 'skin' && x.prezzo != null && x.inPeriodo() && !x.vinto(pr)) x];
    if (lista.isEmpty) return const SizedBox.shrink();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      TitoloIllustrato('Novità dello Studio', arte: 'emporio'),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .7,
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
      if (!await _conferma(context, x.nome, 'Skin ${x.rarita} per ${_nomePersonaggio(x.personaggio)}.', x.prezzo!)) return;
      if (!await pr.spendi(x.prezzo!, 'skin')) {
        if (mounted) _avviso(context, 'Ti servono ${x.prezzo! - pr.monete} monete in più');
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
      TitoloIllustrato('Skin dei personaggi', arte: 'emporio'),
      GridView.count(
        crossAxisCount: 3,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: .7,
        children: [
          for (final x in lista)
            _CartaStudio(
              x: x,
              attivo: _inUso(x),
              sotto: x.vinto(pr)
                  ? Text(_inUso(x) ? 'In uso' : 'Indossa', style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600))
                  : x.prezzo != null && x.inPeriodo()
                      ? Monete(x.prezzo!, dimensione: 13)
                      : Text('${(x.avanzamento(pr) * 100).round()}%', style: const TextStyle(color: kSmorto, fontWeight: FontWeight.w600)),
              extra: x.evento ? 'Evento ${x.scadenza ?? ''}'.trim() : x.scadenza,
              onTap: () => _tocca(x),
            ),
        ],
      ),
    ]);
  }
}

String _nomePersonaggio(String? id) => id == null ? '' : id == 'aehtra' ? 'SURREXI' : id.toUpperCase();

class _CartaStudio extends StatelessWidget {
  final PremioRemoto x;
  final Widget sotto;
  final String? extra;
  final bool attivo;
  final VoidCallback onTap;
  const _CartaStudio({required this.x, required this.sotto, required this.onTap, this.extra, this.attivo = false});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.fromLTRB(6, 8, 6, 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            color: const Color(0xFF17132E),
            border: Border.all(color: attivo ? kOro : x.colore.withValues(alpha: .7), width: attivo ? 2 : 1),
          ),
          child: Column(children: [
            Expanded(child: Image.asset(x.immagine, fit: BoxFit.contain, errorBuilder: (_, __, ___) => const Icon(Icons.auto_awesome, color: kOro))),
            Text(x.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 12.5)),
            Text(x.rarita, style: TextStyle(color: x.colore, fontSize: 11)),
            if (extra != null) Text(extra!, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kCiano, fontSize: 10.5)),
            const SizedBox(height: 4),
            sotto,
          ]),
        ),
      );
}
