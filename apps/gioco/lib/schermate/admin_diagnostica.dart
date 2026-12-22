// Schermata «Diagnostica» del pannello admin, parte leggibile (13/12/2026, «Non si capisce molto»):
// riquadri su fondo scuro pieno, colpo d'occhio in alto, numeri grandi con «x su y», tabella dei giorni
// con intestazioni e «—» dove il dato non c'è ancora, una riga di spiegazione per ogni misura.
// Solo presentazione: legge gli stessi dati di /api/gestione/imbuto (eco/imbuto.js), niente dati nuovi.
import 'package:flutter/material.dart';
import '../tema.dart';

const _kFondo = Color(0xFF141A2E);
const _kFondoRiga = Color(0xFF1B2340);
const _kVerde = Color(0xFF8FE5BE);
const _kRosso = Color(0xFFFF8A8A);

/// Riquadro pieno (non trasparente) del pannello admin: titolo, eventuale nota, contenuto.
class RiquadroAdmin extends StatelessWidget {
  final String titolo;
  final String? nota;
  final Widget? destra;
  final List<Widget> children;
  const RiquadroAdmin({super.key, required this.titolo, this.nota, this.destra, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: _kFondo,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBordoOro.withValues(alpha: .45)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(child: Semantics(header: true, child: Text(titolo, style: serif(19)))),
            if (destra != null) destra!,
          ]),
          if (nota != null) ...[
            const SizedBox(height: 3),
            Text(nota!, style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.35)),
          ],
          const SizedBox(height: 10),
          ...children,
        ]),
      );
}

/// Esito di una misura per il colpo d'occhio.
enum Esito { bene, attenzione, male, pochiDati, info }

Color _colore(Esito e) => switch (e) {
      Esito.bene => _kVerde,
      Esito.attenzione => kArancio,
      Esito.male => _kRosso,
      Esito.pochiDati || Esito.info => kSmorto,
    };

String _parola(Esito e) => switch (e) {
      Esito.bene => 'BENE',
      Esito.attenzione => 'DA GUARDARE',
      Esito.male => 'MALE',
      Esito.pochiDati => 'POCHI DATI',
      Esito.info => 'INFO',
    };

/// Una misura con numeratore e denominatore («6 su 11»). [n] e [su] null = dato non disponibile.
class Misura {
  final int? n, su;
  const Misura(this.n, this.su);
  int? get percento => (n == null || su == null || su == 0) ? null : (n! * 100 / su!).round();
  String get testoPercento => percento == null ? '—' : '$percento%';
  String get testoSu => (n == null || su == null) ? 'non ancora misurabile' : '$n su $su';

  /// Sotto i 10 telefoni le percentuali cambiano troppo da un giorno all'altro: niente verde/rosso.
  Esito esito(int bene, int male) {
    final p = percento;
    if (p == null || (su ?? 0) < 10) return Esito.pochiDati;
    if (p >= bene) return Esito.bene;
    if (p < male) return Esito.male;
    return Esito.attenzione;
  }
}

/// I numeri dell'imbuto, ricavati dal riepilogo del server (stessa forma di eco/imbuto.js `riepilogo`).
class NumeriImbuto {
  final int giorni, installazioni, dalBrowser;
  final Misura partita, parola, giornoDopo, setteGiorni;
  final List<Map<String, dynamic>> righe;
  const NumeriImbuto._(this.giorni, this.installazioni, this.dalBrowser, this.partita, this.parola, this.giornoDopo,
      this.setteGiorni, this.righe);

  factory NumeriImbuto.da(Map<String, dynamic> d) {
    int n(Object? x) => (x as num?)?.toInt() ?? 0;
    final t = Map<String, dynamic>.from(d['totale'] as Map? ?? const {});
    final righe = [for (final x in d['righe'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    // giorno dopo / 7 giorni: contano solo i giorni già finiti, come fa il server per le percentuali
    var su2 = 0, si2 = 0, su7 = 0, si7 = 0;
    for (final r in righe) {
      if (r['g2Pronto'] == true) {
        su2 += n(r['inst']);
        si2 += n(r['g2']);
      }
      if (r['g7Pronto'] == true) {
        su7 += n(r['inst']);
        si7 += n(r['g7']);
      }
    }
    final inst = n(t['inst']);
    return NumeriImbuto._(
      n(d['giorni']) == 0 ? 30 : n(d['giorni']),
      inst,
      n(t['web']),
      Misura(n(t['gioc']), inst),
      Misura(n(t['trov']), inst),
      su2 == 0 ? const Misura(null, null) : Misura(si2, su2),
      su7 == 0 ? const Misura(null, null) : Misura(si7, su7),
      righe,
    );
  }
}

/// Riquadro in cima: cosa va bene e cosa no, in una riga ciascuno.
class ColpoDOcchio extends StatelessWidget {
  final int? segnalazioniDaGuardare;
  final int? errori, erroriVolte;
  final NumeriImbuto? imbuto;
  const ColpoDOcchio({super.key, this.segnalazioniDaGuardare, this.errori, this.erroriVolte, this.imbuto});

  Widget _riga(Esito e, String testo) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(children: [
          Container(
            width: 92,
            padding: const EdgeInsets.symmetric(vertical: 3),
            decoration: BoxDecoration(
              color: _colore(e).withValues(alpha: .15),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: _colore(e).withValues(alpha: .6)),
            ),
            child: Text(_parola(e),
                textAlign: TextAlign.center,
                style: TextStyle(color: _colore(e), fontSize: Scala.minima, fontWeight: FontWeight.w900, letterSpacing: .8)),
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(testo, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.3))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final s = segnalazioniDaGuardare, e = errori, i = imbuto;
    final pochi = i != null && i.installazioni < 10;
    return RiquadroAdmin(
      titolo: 'A colpo d’occhio',
      nota: pochi
          ? 'Con meno di 10 installazioni le percentuali cambiano troppo da un giorno all’altro: le leggiamo come «pochi dati».'
          : 'Verde = va bene, giallo = da tenere d’occhio, rosso = da sistemare.',
      children: [
        if (s == null && e == null && i == null)
          const Text('Dati non disponibili. Aggiorna la diagnostica per riprovare.', style: TextStyle(color: kTesto)),
        if (s != null) _riga(s == 0 ? Esito.bene : Esito.attenzione, s == 0 ? 'Nessuna segnalazione da guardare' : '$s segnalazioni dei giocatori da guardare'),
        if (e != null)
          _riga(e == 0 ? Esito.bene : Esito.male,
              e == 0 ? 'Nessun errore dell’app' : '$e errori diversi dell’app${erroriVolte != null ? ', $erroriVolte volte in tutto' : ''}'),
        if (i != null) ...[
          _riga(Esito.info, '${i.installazioni} installazioni negli ultimi ${i.giorni} giorni'),
          _riga(i.partita.esito(70, 40), 'Hanno giocato almeno una partita: ${i.partita.testoSu} (${i.partita.testoPercento})'),
          _riga(i.giornoDopo.esito(35, 20),
              i.giornoDopo.n == null ? 'Tornati il giorno dopo: non ancora misurabile' : 'Tornati il giorno dopo: ${i.giornoDopo.testoSu} (${i.giornoDopo.testoPercento})'),
        ],
      ],
    );
  }
}

/// Numero grande con etichetta, «x su y» e una riga di spiegazione.
class _Casella extends StatelessWidget {
  final String etichetta, numero, dettaglio, spiegazione;
  final Esito esito;
  const _Casella(this.etichetta, this.numero, this.dettaglio, this.spiegazione, this.esito);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 11),
        decoration: BoxDecoration(
          color: _kFondoRiga,
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: _colore(esito), width: 3)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(etichetta, style: const TextStyle(color: kSmorto, fontSize: 12, fontWeight: FontWeight.w700)),
          const SizedBox(height: 2),
          Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
            Text(numero, style: const TextStyle(color: kOroChiaro, fontSize: 28, fontWeight: FontWeight.w800, height: 1.1)),
            const SizedBox(width: 8),
            Flexible(child: Text(dettaglio, style: const TextStyle(color: kTesto, fontSize: 13, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 3),
          Text(spiegazione, style: const TextStyle(color: kSmorto, fontSize: 11.5, height: 1.3)),
        ]),
      );
}

/// Due caselle per riga.
Widget _griglia(List<Widget> caselle) => Column(children: [
      for (var k = 0; k < caselle.length; k += 2)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: caselle[k]),
              const SizedBox(width: 8),
              Expanded(child: k + 1 < caselle.length ? caselle[k + 1] : const SizedBox()),
            ]),
          ),
        ),
    ]);

Widget _sottotitolo(String t, [String? nota]) => Padding(
      padding: const EdgeInsets.only(top: 10, bottom: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t, style: const TextStyle(color: kOro, fontSize: 14.5, fontWeight: FontWeight.w800)),
        if (nota != null) Text(nota, style: const TextStyle(color: kSmorto, fontSize: 11.5, height: 1.3)),
      ]),
    );

Widget _voce(String nome, String valore, String spiegazione) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(nome, style: const TextStyle(color: kTesto, fontSize: 14)),
          Text(spiegazione, style: const TextStyle(color: kSmorto, fontSize: 11.5, height: 1.3)),
        ])),
        const SizedBox(width: 10),
        Text(valore, style: const TextStyle(color: kOroChiaro, fontSize: 17, fontWeight: FontWeight.w800)),
      ]),
    );

const _mesi = ['gen', 'feb', 'mar', 'apr', 'mag', 'giu', 'lug', 'ago', 'set', 'ott', 'nov', 'dic'];
const _giorniSett = ['lun', 'mar', 'mer', 'gio', 'ven', 'sab', 'dom'];

/// «2026-12-13» → «sab 13 dic».
String giornoBreve(String g) {
  final d = DateTime.tryParse(g);
  if (d == null) return g;
  return '${_giorniSett[d.weekday - 1]} ${d.day} ${_mesi[d.month - 1]}';
}

/// Riquadro «Nuovi giocatori»: caselle, prima partita guidata, salvaserie e tabella per giorno.
class PannelloNuoviGiocatori extends StatelessWidget {
  final Map<String, dynamic> dati;
  const PannelloNuoviGiocatori({super.key, required this.dati});

  Widget _tabella(List<Map<String, dynamic>> righe) {
    String cella(Map<String, dynamic> r, String k, [String? pronto]) => (pronto != null && r[pronto] != true) ? '—' : '${r[k] ?? 0}';
    const intestazioni = ['Giorno', 'Instal-\nlazioni', 'Prima\npartita', 'Prima\nparola', 'Giorno\ndopo', '7\ngiorni'];
    TableRow riga(List<String> v, {bool testa = false, bool pari = false}) => TableRow(
          decoration: BoxDecoration(color: testa ? const Color(0xFF232D52) : (pari ? _kFondoRiga : Colors.transparent)),
          children: [
            for (final (k, x) in v.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 7),
                child: Text(x,
                    textAlign: k == 0 ? TextAlign.left : TextAlign.center,
                    style: testa
                        ? const TextStyle(color: kOro, fontSize: Scala.minima, fontWeight: FontWeight.w800, height: 1.15)
                        : TextStyle(color: x == '—' ? kSmorto.withValues(alpha: .6) : kTesto, fontSize: 13, fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
              ),
          ],
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(1.6)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          riga(intestazioni, testa: true),
          for (final (i, r) in righe.take(14).indexed)
            riga([giornoBreve('${r['giorno']}'), cella(r, 'inst'), cella(r, 'gioc'), cella(r, 'trov'), cella(r, 'g2', 'g2Pronto'), cella(r, 'g7', 'g7Pronto')],
                pari: i.isOdd),
        ],
      ),
    );
  }

  /// «Da dove arrivano»: per giorno, app e browser separati (installazioni, prima partita guidata, partite).
  Widget _tabellaFonte(List<Map<String, dynamic>> righe) {
    String c(Map<String, dynamic> r, String k) => '${r[k] ?? 0}';
    const testa = ['Giorno', 'App\nnuovi', 'App\nguidata', 'App\ngiocato', 'Web\nnuovi', 'Web\nguidata', 'Web\ngiocato'];
    TableRow riga(List<String> v, {bool t = false, bool pari = false}) => TableRow(
          decoration: BoxDecoration(color: t ? const Color(0xFF232D52) : (pari ? _kFondoRiga : Colors.transparent)),
          children: [
            for (final (k, x) in v.indexed)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                child: Text(x,
                    textAlign: k == 0 ? TextAlign.left : TextAlign.center,
                    style: t
                        ? const TextStyle(color: kOro, fontSize: Scala.minima, fontWeight: FontWeight.w800, height: 1.15)
                        : TextStyle(color: kTesto, fontSize: 13, fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
              ),
          ],
        );
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Table(
        columnWidths: const {0: FlexColumnWidth(1.6)},
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        children: [
          riga(testa, t: true),
          for (final (i, r) in righe.take(14).indexed)
            riga([giornoBreve('${r['giorno']}'), c(r, 'appInst'), c(r, 'appIntro'), c(r, 'appGioc'), c(r, 'web'), c(r, 'webIntro'), c(r, 'webGioc')],
                pari: i.isOdd),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final i = NumeriImbuto.da(dati);
    final intro = Map<String, dynamic>.from(dati['intro'] as Map? ?? const {});
    final serie = dati['serie'] is Map ? Map<String, dynamic>.from(dati['serie'] as Map) : null;
    final giocate = (intro['giocate'] as num?)?.toInt() ?? 0;
    final vinte = (intro['vinta'] as num?)?.toInt() ?? 0;
    final app = i.installazioni - i.dalBrowser;
    return RiquadroAdmin(
      titolo: 'Nuovi giocatori',
      nota: 'Ultimi ${i.giorni} giorni, contati per giorno di installazione (ora italiana). Solo conteggi anonimi: nessun nome.',
      children: [
        _griglia([
          _Casella('Installazioni', '${i.installazioni}', i.dalBrowser > 0 ? '$app app · ${i.dalBrowser} browser' : 'dall’app',
              'Telefoni nuovi che hanno aperto Allusive la prima volta.', Esito.info),
          _Casella('Hanno giocato', i.partita.testoPercento, i.partita.testoSu, 'Hanno finito almeno una partita.', i.partita.esito(70, 40)),
          _Casella('Prima parola trovata', i.parola.testoPercento, i.parola.testoSu, 'Hanno indovinato almeno una parola.', i.parola.esito(60, 30)),
          _Casella('Tornati il giorno dopo', i.giornoDopo.testoPercento, i.giornoDopo.testoSu,
              'Riaperta il giorno dopo l’installazione. Contano solo i giorni già passati.', i.giornoDopo.esito(35, 20)),
          _Casella('Ancora attivi dopo 7 giorni', i.setteGiorni.testoPercento, i.setteGiorni.testoSu,
              'Usata di nuovo 7 o più giorni dopo l’installazione. Contano solo le installazioni di almeno 8 giorni fa.', i.setteGiorni.esito(15, 8)),
        ]),
        if (giocate > 0) ...[
          _sottotitolo('Prima partita guidata', 'La partita di benvenuto con l’aiuto, solo dalle build nuove.'),
          _voce('Iniziate', '$giocate', 'Nuovi giocatori che l’hanno cominciata.'),
          _voce('Vinte', '$vinte su $giocate${intro['vinte'] != null ? ' (${intro['vinte']}%)' : ''}', 'Hanno trovato la parola da soli.'),
          _voce('Svelate', '${intro['svelata'] ?? 0}', 'Hanno chiesto di vedere la soluzione.'),
          _voce('Saltate', '${intro['saltata'] ?? 0}', 'Hanno toccato «Salta».'),
          if (intro['mediaTentativi'] != null) _voce('Tentativi per vincerla', '${intro['mediaTentativi']}', 'In media, solo tra chi l’ha vinta.'),
        ],
        if (serie != null) ...[
          _sottotitolo('Salvaserie', 'Cosa è successo alle serie di Daily nello stesso periodo.'),
          _voce('Scudi usati', '${serie['scudo'] ?? 0}', 'Una serie salvata da uno scudo dopo un giorno saltato.'),
          _voce('Serie fermate', '${serie['fermata'] ?? 0}', 'Serie perse perché mancava lo scudo.'),
          _voce('Serie ricucite', '${serie['ricucita'] ?? 0}', 'Serie perse e poi recuperate dall’Archivio.'),
        ],
        if (dati['ricostruzione'] is Map)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Sto ancora leggendo gli eventi passati: ne mancano ${(dati['ricostruzione'] as Map)['mancano']}. I numeri possono ancora salire.',
                style: const TextStyle(color: kArancio, fontSize: 12.5)),
          ),
        if (i.righe.isNotEmpty) ...[
          _sottotitolo('Giorno per giorno', 'Quanti telefoni installati quel giorno hanno fatto ogni passo. «—» = quel giorno non è ancora abbastanza lontano per saperlo.'),
          _tabella(i.righe),
          _sottotitolo('Da dove arrivano', 'Gli stessi nuovi giocatori divisi tra app e browser. «Guidata» = hanno finito o saltato la prima partita guidata; «giocato» = una partita vera dopo.'),
          _tabellaFonte(i.righe),
        ] else
          const Padding(padding: EdgeInsets.only(top: 8), child: Text('Ancora nessuna installazione nel periodo.', style: TextStyle(color: kSmorto))),
      ],
    );
  }
}

/// Riquadro «Link di sfida»: cosa succede quando un giocatore condivide un enigma (cindrime.eu/e/…).
class PannelloLinkSfida extends StatelessWidget {
  final Map<String, dynamic> dati;
  final TextEditingController appStore;
  final VoidCallback onSalva;
  const PannelloLinkSfida({super.key, required this.dati, required this.appStore, required this.onSalva});

  @override
  Widget build(BuildContext context) {
    final l = Map<String, dynamic>.from((dati['link'] as Map?)?['totale'] as Map? ?? const {});
    int n(String k) => (l[k] as num?)?.toInt() ?? 0;
    return RiquadroAdmin(
      titolo: 'Link di sfida',
      nota: 'Quando un giocatore condivide un enigma, l’amico riceve un link. Ultimi ${dati['giorni'] ?? 30} giorni.',
      children: [
        _griglia([
          _Casella('Pagine aperte', '${n('visite')}', 'volte', 'Il link di sfida è stato aperto da qualcuno.', Esito.info),
          _Casella('Anteprime social', '${n('anteprime')}', 'non sono persone',
              'WhatsApp, Telegram e simili hanno letto il link per mostrarne l’anteprima.', Esito.info),
        ]),
        _sottotitolo('Tasti toccati nella pagina'),
        _voce('Apri nell’app', '${n('app')}', 'Avevano già Allusive.'),
        _voce('Gioca nel browser', '${n('web')}', 'Hanno giocato senza installare.'),
        _voce('Scarica dall’App Store', '${n('store')}', 'Sono andati a installarla.'),
        _sottotitolo('Link dell’App Store nella pagina', 'Vuoto = il tasto App Store non si vede.'),
        TextField(
            controller: appStore,
            style: const TextStyle(color: kTesto),
            decoration: const InputDecoration(hintText: 'https://apps.apple.com/app/…')),
        const SizedBox(height: 10),
        PulsanteOro('Salva il link App Store', altezza: 44, dimensione: 15, onTap: onSalva),
      ],
    );
  }
}
