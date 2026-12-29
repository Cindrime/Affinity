import '../widget/movimento.dart' show movimentoRidotto;
import '../widget/stato_vuoto.dart';
import '../servizi/lingua.dart';
import '../servizi/listino.dart';
import '../servizi/categorie_nomi.dart';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/diagnostica.dart';
import '../servizi/categorie.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/modi.dart';
import '../tema.dart';
import 'partita.dart';

/// Gioca per categoria (1/12/2026): Geografia, Storia… e dentro le sottocategorie
/// (Fiumi, Antico Egitto…). Le sottocategorie ancora senza enigmi si vedono «in arrivo»:
/// le riempie Mira.
class SchermataCategorie extends StatefulWidget {
  final Gioco gioco;
  const SchermataCategorie({super.key, required this.gioco});
  @override
  State<SchermataCategorie> createState() => _SchermataCategorieState();
}

class _SchermataCategorieState extends State<SchermataCategorie> {
  Gioco get g => widget.gioco;
  String? _aperta;

  Future<void> _gioca(String categoria, [String? sottocategoria]) async {
    Diagnostica.usa('categoria');
    final titolo = nomeCategoria(sottocategoria ?? categoria).toUpperCase();
    var prossimo = true;
    while (prossimo && mounted) {
      final e = g.enigmaPerTe(categoria: categoria, sottocategoria: sottocategoria);
      if (!g.categorie.corrisponde(e, categoria, sottocategoria)) break;
      final r = await Navigator.of(context).push<bool>(MaterialPageRoute(
        builder: (_) => SchermataPartita(gioco: g, enigma: e, modo: Modo.classic, libera: true, titolo: titolo, etichettaUscita: tr('Categorie')),
      ));
      if (!mounted) return;
      prossimo = r == true;
      await _medaglie(categoria);
      if (mounted) setState(() {});
    }
  }

  /// Medaglie (dicembre 2026): finire tutti gli enigmi di una sottocategoria, o di tutta la
  /// categoria, dà una medaglia e 30 monete, una volta sola.
  Future<void> _medaglie(String categoria) async {
    final m = Modi(g.progressi), gioco = g;
    final sessione = (gioco.account.token, gioco.account.codice);
    bool attiva() => mounted && sessione == (gioco.account.token, gioco.account.codice);
    for (final s in [null, ...?g.categorie.tassonomia[categoria]]) {
      if (!attiva()) return;
      final (tot, liberi) = g.quantiIn(categoria, s);
      if (tot == 0 || liberi > 0) continue;
      final chiave = s == null ? categoria : '$categoria|$s';
      if (!await m.segnaMedaglia(chiave)) continue;
      if (sessione != (gioco.account.token, gioco.account.codice)) return;
      final premio = await PremioModo.riscuoti(gioco, 'categoria-medaglia', premioMedaglia, rif: chiave);
      if (!attiva() || ModalRoute.isCurrentOf(context) == false) return;
      Effetti.suono('trovata');
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          backgroundColor: const Color(0xFF141832),
          icon: const IconaRicompensa(Bottino.medaglia, ripiego: Icons.military_tech_rounded, colore: kOro, lato: 52),
          title: Text(tr('Medaglia: {categoria}', {'categoria': nomeCategoria(s ?? categoria)}), style: serif(21), textAlign: TextAlign.center),
          content: Text(premio.avviso((n) => s == null
              ? tr('Hai risolto tutti i {tot} enigmi della categoria.\n+{premioMedaglia} monete', {'tot': tot, 'premioMedaglia': n})
              : tr('Hai risolto tutti i {tot} enigmi.\n+{premioMedaglia} monete', {'tot': tot, 'premioMedaglia': n})),
              textAlign: TextAlign.center, style: const TextStyle(color: kTesto, height: 1.4)),
          actions: [TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Evviva!')))],
        ),
      );
    }
  }

  static int get premioMedaglia => Listino.premio('categoria-medaglia', 30);

  void _sorprendimi() {
    final piene = [for (final c in g.categorie.tassonomia.keys) if (g.quantiIn(c).$1 > 0) c];
    if (piene.isEmpty) return;
    _gioca(piene[math.Random().nextInt(piene.length)]);
  }

  @override
  Widget build(BuildContext context) {
    final cat = g.categorie.tassonomia;
    final disponibili = cat.keys.where((c) => g.quantiIn(c).$1 > 0).toList();
    return Scaffold(
      body: Cosmo(scena: 'atlante', 
        accento: kCiano,
        child: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 28), children: [
            TestataScena(arte: 'atlante', child: Row(children: [
              IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: Semantics(header: true, child: Text(tr('Categorie'), style: serif(24)))),
            ])),
            if (disponibili.isEmpty)
              StatoVuoto.informativo(arte: 'atlante', frase: tr('Catalogo non disponibile.'))
            else ...[
            const SizedBox(height: 12),
            CopertinaCeleste(arte: 'carte', sopra: tr('La sala delle carte'), titolo: tr('Dove vuoi iniziare?'),
              testo: tr('Scegli un argomento: gli enigmi arrivano solo da lì, sempre al tuo livello.')),
            const SizedBox(height: 11),
            PulsanteOro(tr('Sorprendimi'), altezza: 50, dimensione: 16, onTap: _sorprendimi),
            const SizedBox(height: 14),
            // niente «in arrivo»: le categorie e gli argomenti senza enigmi non si mostrano finché non ce ne sono
            for (final c in disponibili) _categoria(c, cat[c]!),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _categoria(String c, List<String> subs) {
    final (tot, liberi) = g.quantiIn(c);
    final aperta = _aperta == c;
    return Pannello(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.zero,
      child: Column(children: [
        Semantics(button: true, expanded: aperta, child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => setState(() => _aperta = aperta ? null : c),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
            child: Row(children: [
              MedaglioneCeleste(icona: Categorie.icona(c)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(nomeCategoria(c), style: serif(20, color: aperta ? kOroVivo : kAvorio)),
                  Text(tot == 0 ? tr('in arrivo') : trN(tot, '{n} enigma · {liberi} da risolvere', '{n} enigmi · {liberi} da risolvere', {'liberi': liberi}), style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ]),
              ),
              AnimatedRotation(turns: aperta ? .5 : 0,
                  duration: movimentoRidotto(context) ? Duration.zero : const Duration(milliseconds: 180),
                  child: Icon(Icons.expand_more, color: aperta ? kOroVivo : kAvorio)),
            ]),
          ),
        )),
        if (tot > 0)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Row(children: [
              Expanded(child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(semanticsLabel: nomeCategoria(c), value: (tot - liberi) / tot, minHeight: 6, color: kOro),
              )),
              const SizedBox(width: 8),
              Text('${(100 * (tot - liberi) / tot).round()}%', style: const TextStyle(color: kSmorto, fontSize: 11.5)),
              if (Modi(g.progressi).medaglieCategorie.contains(c)) const Padding(padding: EdgeInsets.only(left: 4), child: IconaRicompensa(Bottino.medaglia, ripiego: Icons.military_tech_rounded, colore: kOro, lato: 18)),
            ]),
          ),
        if (aperta) ...[
          const Divider(height: 1, color: Color(0x33D5AF6A)),
          if (tot > 0) _riga(tr('Tutta la categoria'), tot, liberi, () => _gioca(c), forte: true),
          for (final s in subs)
            if (g.quantiIn(c, s).$1 > 0) () {
              final (t, l) = g.quantiIn(c, s);
              return _riga(nomeCategoria(s), t, l, t == 0 ? null : () => _gioca(c, s), medaglia: Modi(g.progressi).medaglieCategorie.contains('$c|$s'));
            }(),
          const SizedBox(height: 6),
        ],
      ]),
    );
  }

  Widget _riga(String nome, int tot, int liberi, VoidCallback? onTap, {bool forte = false, bool medaglia = false}) {
    final completata = tot > 0 && liberi == 0;
    final conteggio = Text(
      tot == 0 ? tr('in arrivo') : (completata ? tr('tutti risolti · {tot}', {'tot': tot}) : trN(tot, '{n} enigma · {liberi} da risolvere', '{n} enigmi · {liberi} da risolvere', {'liberi': liberi})),
      style: TextStyle(color: tot == 0 ? kSmorto : (completata ? kOroChiaro : kCiano), fontSize: 12.5, fontWeight: FontWeight.w600),
    );
    return ListTile(
      minTileHeight: 48,
      enabled: onTap != null,
      onTap: onTap,
      leading: medaglia ? const IconaRicompensa(Bottino.medaglia, ripiego: Icons.military_tech_rounded, colore: kOro, lato: 20) : null,
      title: Text(nome, style: TextStyle(color: onTap == null ? kSmorto : kTesto, fontSize: 15, fontWeight: forte ? FontWeight.w700 : FontWeight.w500)),
      subtitle: conteggio,
    );
  }
}
