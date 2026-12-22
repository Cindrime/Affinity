import 'package:flutter/material.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../widget/scena_musica.dart';
import '../servizi/dati.dart';
import '../servizi/notifiche.dart';
import '../tema.dart';
import 'partita.dart';
import '../servizi/lingua.dart';

/// Torneo serale: ogni sera dalle 21:00 alle 21:30, 5 enigmi uguali per tutti, premi ai primi 3.
/// Tutto il punteggio lo tiene il server; qui c'è anche l'avviso 10 minuti prima (notifica locale).
class TorneoSerale extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic>? prova;
  const TorneoSerale({super.key, required this.gioco, this.prova});
  @override
  State<TorneoSerale> createState() => _TorneoSeraleState();
}

class _TorneoSeraleState extends State<TorneoSerale> with ScenaMusica<TorneoSerale> {
  @override
  String get scenaMusica => 'battaglia';

  Map<String, dynamic>? _d;
  String? _errore;
  bool _attesa = false, _salvoAvviso = false;
  late bool _avviso = Notifiche.avvisoSerale(widget.gioco.prefs);

  Gioco get g => widget.gioco;

  @override
  void initState() {
    super.initState();
    _aggiorna();
  }

  Future<void> _aggiorna() async {
    if (widget.prova != null) {
      setState(() => _d = widget.prova);
      return;
    }
    if (!g.account.registrato || _attesa) return;
    setState(() {
      _attesa = true;
      _errore = null;
    });
    final (j, e) = await g.account.acc('serale', {});
    if (!mounted) return;
    setState(() {
      _attesa = false;
      final valida = e == null && j?['attivo'] is bool && j?['enigmi'] is List;
      if (valida) _d = j;
      _errore = valida ? null : e ?? tr('Errore del server.');
    });
  }

  Future<void> _cambiaAvviso(bool v) async {
    if (_salvoAvviso) return;
    setState(() => _salvoAvviso = true);
    final ok = await Notifiche.impostaSerale(g.prefs, v);
    if (!mounted) return;
    setState(() {
      _salvoAvviso = false;
      if (ok) _avviso = v;
    });
    if (!ok && v) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Per l\'avviso servono le notifiche: attivale nelle Impostazioni dell\'iPhone.'))));
    }
  }

  bool _inPartita = false;

  Future<void> _gioca(int i, Enigma e) async {
    if (_inPartita || ModalRoute.isCurrentOf(context) == false) return;
    setState(() => _inPartita = true);
    try {
      await _partita(i, e);
    } finally {
      if (mounted) setState(() => _inPartita = false);
    }
  }

  Future<void> _partita(int i, Enigma e) async {
    final account = g.account;
    final sera = _d!['sera'].toString();
    Partita? fatta;
    await Navigator.of(context).push(MaterialPageRoute(
      builder: (_) => SchermataPartita(unoSolo: true, 
        gioco: g,
        enigma: e,
        modo: Modo.classic,
        titolo: '${tr('Torneo serale').toUpperCase()} · ${i + 1}/5',
        onFine: (p) => fatta = p,
      ),
    ));
    final p = fatta;
    if (p != null) {
      final (j, errore) = await account.acc('serale-esito', {
        'sera': sera, 'enigma': e.id, if (p.risolta) 'parola': p.tentativi.last.parola,
        'indice': i, 'risolta': p.risolta, 'indizi': p.indiziUsati, 'secondi': p.durata.inSeconds,
      });
      if (!mounted) return;
      if (errore != null) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errore)));
      if (errore == null && j?['attivo'] is bool && j?['enigmi'] is List) {
        setState(() => _d = j);
      } else {
        await _aggiorna();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = _d;
    final attivo = d?['attivo'] == true, finito = d?['finito'] == true;
    final mancano = (d?['mancano'] as num?)?.toInt() ?? 0, restano = (d?['restano'] as num?)?.toInt() ?? 0;
    final fatti = {for (final x in (d?['mio'] as Map?)?['fatti'] as List? ?? const []) (x as num).toInt()};
    final enigmi = [for (final id in (d?['enigmi'] as List? ?? const [])) g.catalogo.perId(id.toString())];
    final lista = [for (final x in d?['classifica'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    final premi = (d?['premi'] as List? ?? const [80, 50, 30]).join(' · ');
    String stato() {
      if (attivo) return tr('Aperto! Restano {restano} minuti', {'restano': restano});
      if (finito) return tr('Finito per stasera: si rigioca domani alle 21:00');
      if (mancano > 0 && mancano <= 90) return tr('Apre tra {mancano} minuti', {'mancano': mancano});
      return tr('Apre stasera alle 21:00');
    }

    return Material(type: MaterialType.transparency, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Semantics(header: true, child: Text(tr('Torneo serale'), style: serif(21, color: kOroTitolo)))),
        if (d != null && widget.prova == null && g.account.registrato)
          IconButton(tooltip: tr('Aggiorna'), icon: const Icon(Icons.refresh_rounded, color: kOroChiaro),
            onPressed: _inPartita || _attesa ? null : _aggiorna),
      ]),
      const SizedBox(height: 8),
      Pannello(
        child: Column(children: [
          RiquadroIllustrato(arte: 'orizzonte', cielo: 60, child: Padding(
            padding: EdgeInsets.zero,
            child: Column(children: [
              Icon(attivo ? Icons.bolt_rounded : Icons.nights_stay_rounded, color: attivo ? kCiano : kOroChiaro, size: 32),
              const SizedBox(height: 4),
              Semantics(header: true, child: Text(d == null ? tr('Ogni sera alle 21:00') : stato(),
                style: serif(26, color: kAvorio), textAlign: TextAlign.center)),
              if (enigmi.isNotEmpty) Padding(
                padding: const EdgeInsets.only(top: 10),
                child: ExcludeSemantics(child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var i = 0; i < enigmi.length; i++) Flexible(child: Icon(
                    fatti.contains(i) ? Icons.star_rounded : Icons.star_outline_rounded,
                    color: fatti.contains(i) ? kOroChiaro : kSmorto, size: 21)),
                ])),
              ),
            ]),
          )),
          const SizedBox(height: 4),
          Text(tr('Mezz\'ora, 5 enigmi uguali per tutti. Meno indizi usi, più punti fai. Ai primi 3: {premi} monete.', {'premi': premi}),
              textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          if (fatti.isNotEmpty && (d?['mio'] as Map?)?['punti'] is num) ...[
            const SizedBox(height: 6),
            Text(tr('I tuoi punti: {punti}{testo}', {'punti': (d!['mio'] as Map)['punti'], 'testo': (d['posizione'] as num? ?? 0) > 0 ? tr(' · {posizione}° posto', {'posizione': d['posizione']}) : ''}),
                style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _avviso,
            onChanged: _salvoAvviso ? null : _cambiaAvviso,
            title: Text(tr('Avvisami 10 minuti prima'), style: TextStyle(color: kTesto)),
            subtitle: Text(tr('Una notifica alle 20:50, solo se la vuoi.'), style: TextStyle(color: kSmorto, fontSize: 12)),
          ),
        ]),
      ),
      if (_attesa || _inPartita) Semantics(liveRegion: true, child: Text(tr('Caricamento…'), style: const TextStyle(color: kCiano))),
      if (_errore != null) ErroreCaricamento(_errore!, riprova: _aggiorna),
      const SizedBox(height: 10),
      for (var i = 0; i < enigmi.length; i++)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Material(
            color: const Color(0xFF141832),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: fatti.contains(i) ? kBordoOro : kFiletto)),
            child: ListTile(
              enabled: attivo && !_attesa && _errore == null && !_inPartita && !fatti.contains(i) && enigmi[i] != null,
              leading: Text('${i + 1}', style: serif(22, color: kOro)),
              title: Text(fatti.contains(i) || finito ? (enigmi[i]?.parola.toUpperCase() ?? tr('Enigma {i}', {'i': i + 1})) : tr('Enigma {i}', {'i': i + 1}),
                  style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
              subtitle: Text(fatti.contains(i) ? tr('Giocato')
                  : attivo && enigmi[i] == null ? tr('Enigma non disponibile su questo telefono: aggiorna l\'app.')
                  : _errore != null ? tr('Riprova') : (attivo ? tr('tocca per giocare') : finito ? tr('Concluso') : stato()),
                  style: const TextStyle(color: kSmorto)),
              trailing: Icon(fatti.contains(i) ? Icons.check_circle : attivo && _errore == null && enigmi[i] != null ? Icons.play_circle_outline : Icons.lock_outline_rounded,
                  color: fatti.contains(i) ? const Color(0xFF7BE0A0) : attivo && _errore == null && enigmi[i] != null ? kOroChiaro : kSmorto),
              onTap: enigmi[i] == null ? null : () => _gioca(i, enigmi[i]!),
            ),
          ),
        ),
      if (lista.isNotEmpty) ...[
        Semantics(header: true, child: Text(finito ? tr('Classifica di stasera') : tr('Classifica in diretta'), style: serif(18))),
        const SizedBox(height: 6),
        for (var k = 0; k < lista.length && k < 10; k++)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              SizedBox(width: 36, child: k < 3 ? MedagliaPodio(k + 1, lato: 26) : Text('${k + 1}°', style: const TextStyle(color: kOroChiaro))),
              Expanded(child: Text('@${lista[k]['nick']}',
                  style: TextStyle(color: lista[k]['io'] == true ? kOro : kTesto, fontWeight: FontWeight.w600))),
              Flexible(child: Text(tr('{punti} pt · {fatti}/5', {'punti': lista[k]['punti'], 'fatti': lista[k]['fatti']}), textAlign: TextAlign.end, style: const TextStyle(color: kSmorto))),
            ]),
          ),
      ],
      const SizedBox(height: 18),
    ]));
  }
}
