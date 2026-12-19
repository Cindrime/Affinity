import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../widget/scheletro.dart';
import 'sociale.dart';
import '../servizi/lingua.dart';

Widget _ritratto(Map p, double raggio) {
  final nome = ritrattoRivale((p['rivale'] ?? p['id']).toString());
  return CircleAvatar(
      radius: raggio,
      backgroundColor: kBordoOro,
      backgroundImage: AssetImage('assets/grafica/avatar/$nome.webp'));
}

Future<void> mostraProfiloRivale(BuildContext context, Gioco gioco, Map p) => Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => SchermataProfiloPubblico(gioco: gioco,
      nick:p['nick'].toString(),rivale:(p['rivale'] ?? p['id']).toString())));

class RivaliClassica extends StatefulWidget {
  final Gioco gioco;
  final bool admin;
  const RivaliClassica({super.key, required this.gioco, this.admin = false});
  @override
  State<RivaliClassica> createState() => _RivaliClassicaState();
}

class _RivaliClassicaState extends State<RivaliClassica> {
  Map<String, dynamic>? dati;
  String? errore;
  String ricerca = '';
  bool archiviati = false;

  @override
  void initState() {
    super.initState();
    carica();
  }

  bool _inLettura = false;

  Future<void> carica() async {
    if (_inLettura) return;
    _inLettura = true;
    if (errore != null) setState(() => errore = null);
    final (j, e) = await widget.gioco.account.acc(widget.admin ? 'rivali-calibra' : 'rivali-circuito');
    _inLettura = false;
    if (!mounted) return;
    setState(() {
      if (j?['rivali'] is List) {
        dati = j;
        errore = null;
      } else {
        errore = e ?? tr('Errore del server.');
      }
    });
  }

  Future<void> modifica([Map? p]) async {
    final nuovo = p == null;
    final profilo = p ?? {'nome':'','nick':'','bio':'','livello':'medio',
      ...((dati?['livelli'] as Map?)?['medio'] as Map? ?? const {'ritmo':15,'pazienza':3,'precisione':60,'curiosita':50})};
    final aggiornati = await showDialog<Map<String, dynamic>>(
        context: context, builder: (c) => _Taratura(gioco: widget.gioco, profilo: profilo,
          livelli: (dati?['livelli'] as Map?) ?? const {}));
    if (!mounted) return;
    if (aggiornati != null) {
      setState(() { dati = aggiornati; if (nuovo) archiviati = false; });
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(nuovo ? tr('Bot aggiunto ai rivali attivi.') : tr('Profilo del rivale aggiornato.'))));
    } else {
      await carica();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (dati == null && errore != null) return ErroreCaricamento(errore!, riprova: carica);
    if (dati == null) return const Scheletro();
    final rivali = (dati!['rivali'] as List).whereType<Map>();
    final attivi = rivali.where((p) => p['attivo'] != false).length;
    final gruppo = rivali.where((p) => (p['attivo'] == false) == archiviati);
    final visibili = gruppo.where((p) => "${p['nome']} ${p['nick']}".toLowerCase().contains(ricerca));
    final recenti = (dati!['recenti'] as List? ?? const []).whereType<Map>();
    return RefreshIndicator(
        onRefresh: carica,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              TestataScena(arte: 'anfiteatro', child: Row(children: [
                const IconaAffinity(Icons.emoji_events_outlined, lato: 34),
                const SizedBox(width: 10),
                Expanded(child: Semantics(header: true, child: Text(tr('Circuito dei rivali'),
                    style: serif(22, color: kOroChiaro)))),
              ])),
              if (errore != null) ErroreCaricamento(errore!, riprova: carica),
              const SizedBox(height: 6),
              Text(tr('{attivi} rivali simulati attivi. Una vittoria nel circuito vale 3 punti, un pareggio 1.', {'attivi': attivi}),
                  style: const TextStyle(color: kSmorto)),
              if (widget.admin) ...[
                FilledButton.icon(onPressed: () => modifica(), icon: const Icon(Icons.person_add_alt_1),
                    label: Text(tr('Aggiungi bot'))),
                const SizedBox(height: 8),
                _Riepilogo(rivali: rivali.where((p) => p['attivo'] != false)),
                Wrap(spacing: 8, children: [
                  ChoiceChip(label: Text(tr('Attivi ({attivi})', {'attivi': attivi})), selected: !archiviati,
                      onSelected: (_) => setState(() => archiviati = false)),
                  ChoiceChip(label: Text(tr('Archiviati ({attivi})', {'attivi': rivali.length-attivi})), selected: archiviati,
                      onSelected: (_) => setState(() => archiviati = true)),
                ]),
              ],
              if (widget.admin && (rivali.length > 10 || ricerca.isNotEmpty))
                TextField(decoration: InputDecoration(labelText: tr('Cerca per nome o nickname'), prefixIcon: Icon(Icons.search)),
                  onChanged: (v) => setState(() => ricerca = v.trim().toLowerCase())),
              if (visibili.isEmpty) Text(ricerca.isNotEmpty ? tr('Nessun rivale trovato.') :
                  archiviati ? tr('Nessun bot archiviato.') : tr('Nessun bot attivo.')),
              const SizedBox(height: 12),
              for (final p in visibili)
                Pannello(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: _ritratto(p, 22),
                        title: Text('@${p['nick']}',
                            style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            tr("{testo}{punti} pt · {partite} sfide · {vinte} vinte\n{testo2}", {'testo': widget.admin ? '${etichettaLivello(p)} · ' : '', 'punti': p['punti'], 'partite': p['partite'], 'vinte': p['vinte'], 'testo2': widget.admin ? "Contro giocatori: ${p['umani']['vinte']} vinte su ${p['umani']['partite']}" : p['nome']}),
                            style: const TextStyle(color: kSmorto)),
                        onTap: () => mostraProfiloRivale(context, widget.gioco, p),
                        trailing: widget.admin
                            ? IconButton(
                                tooltip: tr('Imposta {nome}', {'nome': p['nome']}),
                                icon: const Icon(Icons.tune_rounded, color: kCiano),
                                onPressed: () => modifica(p))
                            : null)),
              const SizedBox(height: 12),
              Semantics(header: true, child: Text(tr('Ultime sfide'), style: serif(20))),
              if (recenti.isEmpty)
                Text(tr('Il primo risultato apparirà al termine della prossima sfida.'),
                    style: TextStyle(color: kSmorto)),
              for (final m in recenti)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text("${m['a']} · ${m['b']}", style: const TextStyle(color: kTesto)),
                    subtitle: Text(
                        tr("{testo} · Tentativi {tentativiA}–{tentativiB}", {'testo': m['vincitore'] == null ? tr('Pareggio') : tr("Vince {vincitore}", {'vincitore': m['vincitore']}), 'tentativiA': m['tentativiA'], 'tentativiB': m['tentativiB']}),
                        style: const TextStyle(color: kSmorto))),
            ]));
  }
}

List<(String, String, Color)> get kLivelli => [
  ('facile', tr('Facile'), Color(0xFF7BE0A0)),
  ('medio', tr('Medio'), kCiano),
  ('difficile', tr('Difficile'), Color(0xFFFFB86B)),
  ('campione', tr('Campione'), Color(0xFFFF6B8B)),
];
String nomeLivello(String? id) => kLivelli.firstWhere((l) => l.$1 == id, orElse: () => kLivelli[1]).$2;
String etichettaLivello(Map p) =>
    p['personalizzato'] == true ? tr('Su misura (vicino a {p})', {'p': nomeLivello(p['livello'] as String?)}) : nomeLivello(p['livello'] as String?);

/// Quanti bot attivi ci sono per livello, per vedere a colpo d'occhio se il circuito è sbilanciato.
class _Riepilogo extends StatelessWidget {
  final Iterable<Map> rivali;
  const _Riepilogo({required this.rivali});
  @override
  Widget build(BuildContext context) {
    final conta = {for (final l in kLivelli) l.$1: rivali.where((p) => p['livello'] == l.$1).length};
    final totale = rivali.length;
    return Pannello(
        margin: const EdgeInsets.only(bottom: 8),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(tr('Bot attivi per livello'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (totale > 0)
            ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Row(children: [
                  for (final l in kLivelli)
                    if (conta[l.$1]! > 0) Expanded(flex: conta[l.$1]!, child: Container(height: 10, color: l.$3)),
                ])),
          const SizedBox(height: 8),
          Wrap(spacing: 12, runSpacing: 4, children: [
            for (final l in kLivelli)
              Row(mainAxisSize: MainAxisSize.min, children: [
                Container(width: 10, height: 10, decoration: BoxDecoration(color: l.$3, shape: BoxShape.circle)),
                const SizedBox(width: 5),
                Text('${l.$2} ${conta[l.$1]}', style: const TextStyle(color: kSmorto)),
              ]),
          ]),
        ]));
  }
}

/// Frase semplice su come gioca un bot, dai numeri dell'anteprima del server.
String fraseAnteprima(Map a) {
  final partite = (a['partite'] as num?)?.toInt() ?? 0, risolti = (a['risolti'] as num?)?.toInt() ?? 0;
  if (partite == 0) return '';
  if (risolti == 0) return tr('Non risolve quasi mai un enigma: perde contro chiunque.');
  final su10 = (risolti * 10 / partite).round();
  final s = (a['secondiMedi'] as num).toInt();
  final tempo = s < 60 ? '$s secondi' : s % 60 < 15 ? '${s ~/ 60} min' : s % 60 < 45 ? tr('{s} min e mezzo', {'s': s ~/ 60}) : '${s ~/ 60 + 1} min';
  final indizio = (a['indiziMedi'] as num).round();
  return tr('Risolve circa {su10} enigmi su 10, in media in {tempo}, di solito al {indizio}° indizio.', {'su10': su10, 'tempo': tempo, 'indizio': indizio});
}

class _Taratura extends StatefulWidget {
  final Gioco gioco;
  final Map profilo;
  final Map livelli;
  const _Taratura({required this.gioco, required this.profilo, required this.livelli});
  @override
  State<_Taratura> createState() => _TaraturaState();
}

class _TaraturaState extends State<_Taratura> {
  static List<(String, String, int, int, String)> get campi => [
    ('ritmo', tr('Tempo medio tra le mosse'), 4, 30, ' s'),
    ('pazienza', tr('Tentativi prima del prossimo indizio'), 1, 5, ''),
    ('precisione', tr('Preferenza per le ipotesi più pertinenti'), 0, 100, '%'),
    ('curiosita', tr('Probabilità di esplorare una pista alternativa'), 0, 100, '%'),
  ];
  late final valori = <String, int>{for (final c in campi) c.$1: (widget.profilo[c.$1] as num?)?.toInt() ??
      ((widget.livelli[widget.profilo['livello'] ?? 'medio'] as Map?)?[c.$1] as num?)?.toInt() ?? (c.$3 + c.$4) ~/ 2};
  // null = valori su misura dalla sezione Avanzate.
  late String? livello = widget.profilo['personalizzato'] == true || widget.profilo['livello'] == null
      ? null : widget.profilo['livello'] as String;
  final nome = TextEditingController(), nick = TextEditingController(), bio = TextEditingController();
  bool get nuovo => widget.profilo['id'] == null;
  bool salva = false;
  String? errore;
  Map? anteprima;
  int _richiesta = 0;

  @override
  void initState() {
    super.initState();
    nome.text = (widget.profilo['nome'] ?? '').toString();
    nick.text = (widget.profilo['nick'] ?? '').toString();
    bio.text = (widget.profilo['bio'] ?? '').toString();
    if (nuovo) suggerisci();
    prova();
  }

  @override
  void dispose() {
    nome.dispose();
    nick.dispose();
    bio.dispose();
    super.dispose();
  }

  Future<void> suggerisci() async {
    final (j, _) = await widget.gioco.account.acc('rivali-calibra', {'azione': 'suggerisci'});
    if (!mounted || j == null || j['nome'] == null) return;
    setState(() {
      nome.text = j['nome'].toString();
      nick.text = j['nick'].toString();
      bio.text = j['bio'].toString();
    });
  }

  Map<String, Object> get scelta => livello != null ? {'livello': livello!} : {...valori};

  Future<void> prova() async {
    final n = ++_richiesta;
    setState(() => anteprima = null);
    final (j, _) = await widget.gioco.account.acc('rivali-calibra', {'azione': 'anteprima', ...scelta});
    if (mounted && n == _richiesta) setState(() => anteprima = j ?? const {});
  }

  void scegliLivello(String id) {
    setState(() {
      livello = id;
      final v = widget.livelli[id] as Map?;
      if (v != null) for (final c in campi) valori[c.$1] = (v[c.$1] as num).toInt();
    });
    prova();
  }

  Future<void> cambiaStato() async {
    final riattiva = widget.profilo['attivo'] == false;
    if (!riattiva) {
      final si = await showDialog<bool>(context: context, builder: (c) => AlertDialog(
        title: Text(tr('Rimuovere @{nick}?', {'nick': widget.profilo['nick']})),
        content: Text(tr('Il bot terminerà le partite già avviate. Potrai riattivarlo con i suoi punti e premi.')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c,false), child: Text(tr('Annulla'))),
          FilledButton(onPressed: () => Navigator.pop(c,true), child: Text(tr('Rimuovi'))),
        ]));
      if (si != true || !mounted) return;
    }
    await conferma(stato: riattiva ? 'riattiva' : 'archivia');
  }

  Future<void> conferma({String? stato}) async {
    if (salva) return;
    setState(() {
      salva = true;
      errore = null;
    });
    final n = nome.text.trim(), k = nick.text.trim().toLowerCase();
    final (j, e) = await widget.gioco.account.acc('rivali-calibra',
        {if (!nuovo) 'id': widget.profilo['id'], 'revisione': widget.profilo['revisione'] ?? 0,
          if (stato != null) 'azione': stato else ...{
            if (nuovo) 'azione':'crea', 'nome': n, 'nick': k, 'bio': bio.text.trim(), ...scelta}});
    if (!mounted) return;
    if (j != null && e == null) {
      final confermato = (j['rivali'] as List?)?.whereType<Map>().any((p) =>
          (nuovo || p['id'] == widget.profilo['id']) &&
          (stato == null ? p['nome'] == n && p['nick'] == k
                         : (p['attivo'] != false) == (stato == 'riattiva')));
      if (confermato != true) {
        setState(() { salva = false; errore = tr('Il server non ha confermato la modifica.'); });
        return;
      }
      Navigator.pop(context, j);
      return;
    }
    setState(() {
      salva = false;
      errore = e ?? tr('Salvataggio non riuscito.');
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF201B38),
          title: Text(nuovo ? tr('Nuovo bot') : tr('Imposta {nome}', {'nome': widget.profilo['nome']}), style: serif(21)),
          content: SizedBox(
              width: 350,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('Quanto è bravo?'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Wrap(spacing: 8, runSpacing: 6, children: [
                      for (final l in kLivelli)
                        ChoiceChip(
                            label: Text(l.$2),
                            selected: livello == l.$1,
                            selectedColor: l.$3.withValues(alpha: .35),
                            side: BorderSide(color: l.$3),
                            onSelected: salva ? null : (_) => scegliLivello(l.$1)),
                    ]),
                    if (livello == null)
                      Padding(padding: EdgeInsets.only(top: 4),
                          child: Text(tr('Su misura: valori scelti a mano in Avanzate.'), style: TextStyle(color: kSmorto, fontSize: 12))),
                    const SizedBox(height: 10),
                    Pannello(
                        margin: EdgeInsets.zero,
                        child: Row(children: [
                          const Icon(Icons.visibility_outlined, color: kCiano, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: anteprima == null
                              ? Text(tr('Provo il bot su 60 enigmi…'), style: TextStyle(color: kSmorto))
                              : Text(anteprima!.isEmpty ? tr('Anteprima non disponibile.') : fraseAnteprima(anteprima!),
                                  style: const TextStyle(color: kTesto))),
                          IconButton(tooltip: tr('Prova di nuovo'), onPressed: anteprima == null ? null : prova,
                              icon: const Icon(Icons.refresh_rounded, size: 20)),
                        ])),
                    const SizedBox(height: 10),
                    Row(children: [
                      Expanded(child: Text(tr('Chi è'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w700))),
                      TextButton.icon(onPressed: salva ? null : suggerisci,
                          icon: const Icon(Icons.casino_outlined, size: 18), label: Text(tr('Altro nome'))),
                    ]),
                    TextField(controller: nome, enabled: !salva, maxLength: 24,
                        decoration: InputDecoration(labelText: tr('Nome del profilo'))),
                    TextField(controller: nick, enabled: !salva, maxLength: 16,
                        autocorrect: false, decoration: InputDecoration(labelText: tr('Nickname pubblico'), prefixText: '@')),
                    TextField(controller: bio, enabled: !salva, maxLength: 120, maxLines: 2, minLines: 1,
                        decoration: InputDecoration(labelText: tr('Frase di presentazione'))),
                    Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: EdgeInsets.zero,
                            title: Text(tr('Avanzate'), style: TextStyle(color: kSmorto)),
                            children: [
                              for (final c in campi) ...[
                                Align(alignment: Alignment.centerLeft,
                                    child: Text('${c.$2} · ${valori[c.$1]}${c.$5}', style: const TextStyle(color: kTesto))),
                                Slider(
                                    value: valori[c.$1]!.toDouble(),
                                    min: c.$3.toDouble(),
                                    max: c.$4.toDouble(),
                                    divisions: c.$4 - c.$3,
                                    semanticFormatterCallback: (v) => '${c.$2} ${v.round()}${c.$5}',
                                    onChanged: salva ? null : (v) => setState(() { valori[c.$1] = v.round(); livello = null; }),
                                    onChangeEnd: salva ? null : (_) => prova()),
                              ],
                            ])),
                    if (!nuovo)
                      TextButton.icon(onPressed: salva ? null : cambiaStato,
                          icon: Icon(widget.profilo['attivo'] == false ? Icons.unarchive_outlined : Icons.archive_outlined),
                          label: Text(widget.profilo['attivo'] == false ? tr('Riattiva bot') : tr('Rimuovi bot'))),
                    if (errore != null) Text(errore!, style: const TextStyle(color: kOroChiaro)),
                  ])),
          actions: [
            TextButton(onPressed: salva ? null : () => Navigator.pop(context), child: Text(tr('Chiudi'))),
            FilledButton(onPressed: salva ? null : () => conferma(), child: Text(nuovo ? tr('Crea bot') : tr('Salva')))
          ]);
}
