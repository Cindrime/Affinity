import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import 'sociale.dart';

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

  Future<void> carica() async {
    final (j, e) = await widget.gioco.account.acc(widget.admin ? 'rivali-calibra' : 'rivali-circuito');
    if (mounted)
      setState(() {
        dati = j;
        errore = e;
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
          .showSnackBar(SnackBar(content: Text(nuovo ? 'Bot aggiunto ai rivali attivi.' : 'Profilo del rivale aggiornato.')));
    } else {
      await carica();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (errore != null)
      return Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(errore!, textAlign: TextAlign.center),
        TextButton(onPressed: carica, child: const Text('Riprova'))
      ]));
    if (dati == null) return const Center(child: CircularProgressIndicator());
    final rivali = (dati!['rivali'] as List).whereType<Map>();
    final attivi = rivali.where((p) => p['attivo'] != false).length;
    final gruppo = rivali.where((p) => (p['attivo'] == false) == archiviati);
    final visibili = gruppo.where((p) => "${p['nome']} ${p['nick']}".toLowerCase().contains(ricerca));
    final recenti = (dati!['recenti'] as List).whereType<Map>();
    return RefreshIndicator(
        onRefresh: carica,
        child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Text('Circuito dei rivali', style: serif(23, color: kOroChiaro)),
              const SizedBox(height: 6),
              Text('$attivi rivali simulati attivi. Una vittoria nel circuito vale 3 punti, un pareggio 1.',
                  style: const TextStyle(color: kSmorto)),
              if (widget.admin) ...[
                FilledButton.icon(onPressed: () => modifica(), icon: const Icon(Icons.person_add_alt_1),
                    label: const Text('Aggiungi bot')),
                const SizedBox(height: 8),
                _Riepilogo(rivali: rivali.where((p) => p['attivo'] != false)),
                Wrap(spacing: 8, children: [
                  ChoiceChip(label: Text('Attivi ($attivi)'), selected: !archiviati,
                      onSelected: (_) => setState(() => archiviati = false)),
                  ChoiceChip(label: Text('Archiviati (${rivali.length-attivi})'), selected: archiviati,
                      onSelected: (_) => setState(() => archiviati = true)),
                ]),
              ],
              if (widget.admin && (rivali.length > 10 || ricerca.isNotEmpty))
                TextField(decoration: const InputDecoration(labelText: 'Cerca per nome o nickname', prefixIcon: Icon(Icons.search)),
                  onChanged: (v) => setState(() => ricerca = v.trim().toLowerCase())),
              if (visibili.isEmpty) Text(ricerca.isNotEmpty ? 'Nessun rivale trovato.' :
                  archiviati ? 'Nessun bot archiviato.' : 'Nessun bot attivo.'),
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
                            "${widget.admin ? '${etichettaLivello(p)} · ' : ''}${p['punti']} pt · ${p['partite']} sfide · ${p['vinte']} vinte\n${widget.admin ? "Contro giocatori: ${p['umani']['vinte']} vinte su ${p['umani']['partite']}" : p['nome']}",
                            style: const TextStyle(color: kSmorto)),
                        onTap: () => mostraProfiloRivale(context, widget.gioco, p),
                        trailing: widget.admin
                            ? IconButton(
                                tooltip: 'Imposta ${p['nome']}',
                                icon: const Icon(Icons.tune_rounded, color: kCiano),
                                onPressed: () => modifica(p))
                            : null)),
              const SizedBox(height: 12),
              Text('Ultime sfide', style: serif(19)),
              if (recenti.isEmpty)
                const Text('Il primo risultato apparirà al termine della prossima sfida.',
                    style: TextStyle(color: kSmorto)),
              for (final m in recenti)
                ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text("${m['a']} · ${m['b']}", style: const TextStyle(color: kTesto)),
                    subtitle: Text(
                        "${m['vincitore'] == null ? 'Pareggio' : "Vince ${m['vincitore']}"} · Tentativi ${m['tentativiA']}–${m['tentativiB']}",
                        style: const TextStyle(color: kSmorto))),
            ]));
  }
}

const kLivelli = [
  ('facile', 'Facile', Color(0xFF7BE0A0)),
  ('medio', 'Medio', kCiano),
  ('difficile', 'Difficile', Color(0xFFFFB86B)),
  ('campione', 'Campione', Color(0xFFFF6B8B)),
];
String nomeLivello(String? id) => kLivelli.firstWhere((l) => l.$1 == id, orElse: () => kLivelli[1]).$2;
String etichettaLivello(Map p) =>
    p['personalizzato'] == true ? 'Su misura (vicino a ${nomeLivello(p['livello'] as String?)})' : nomeLivello(p['livello'] as String?);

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
          const Text('Bot attivi per livello', style: TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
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
  if (risolti == 0) return 'Non risolve quasi mai un enigma: perde contro chiunque.';
  final su10 = (risolti * 10 / partite).round();
  final s = (a['secondiMedi'] as num).toInt();
  final tempo = s < 60 ? '$s secondi' : s % 60 < 15 ? '${s ~/ 60} min' : s % 60 < 45 ? '${s ~/ 60} min e mezzo' : '${s ~/ 60 + 1} min';
  final indizio = (a['indiziMedi'] as num).round();
  return 'Risolve circa $su10 enigmi su 10, in media in $tempo, di solito al $indizio° indizio.';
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
  static const campi = [
    ('ritmo', 'Tempo medio tra le mosse', 4, 30, ' s'),
    ('pazienza', 'Tentativi prima del prossimo indizio', 1, 5, ''),
    ('precisione', 'Preferenza per le ipotesi più pertinenti', 0, 100, '%'),
    ('curiosita', 'Probabilità di esplorare una pista alternativa', 0, 100, '%'),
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
        title: Text('Rimuovere @${widget.profilo['nick']}?'),
        content: const Text('Il bot terminerà le partite già avviate. Potrai riattivarlo con i suoi punti e premi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c,false), child: const Text('Annulla')),
          FilledButton(onPressed: () => Navigator.pop(c,true), child: const Text('Rimuovi')),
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
        setState(() { salva = false; errore = 'Il server non ha confermato la modifica.'; });
        return;
      }
      Navigator.pop(context, j);
      return;
    }
    setState(() {
      salva = false;
      errore = e ?? 'Salvataggio non riuscito.';
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF201B38),
          title: Text(nuovo ? 'Nuovo bot' : 'Imposta ${widget.profilo['nome']}', style: serif(21)),
          content: SizedBox(
              width: 350,
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Quanto è bravo?', style: TextStyle(color: kTesto, fontWeight: FontWeight.w700)),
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
                      const Padding(padding: EdgeInsets.only(top: 4),
                          child: Text('Su misura: valori scelti a mano in Avanzate.', style: TextStyle(color: kSmorto, fontSize: 12))),
                    const SizedBox(height: 10),
                    Pannello(
                        margin: EdgeInsets.zero,
                        child: Row(children: [
                          const Icon(Icons.visibility_outlined, color: kCiano, size: 20),
                          const SizedBox(width: 8),
                          Expanded(child: anteprima == null
                              ? const Text('Provo il bot su 60 enigmi…', style: TextStyle(color: kSmorto))
                              : Text(anteprima!.isEmpty ? 'Anteprima non disponibile.' : fraseAnteprima(anteprima!),
                                  style: const TextStyle(color: kTesto))),
                          IconButton(tooltip: 'Prova di nuovo', onPressed: anteprima == null ? null : prova,
                              icon: const Icon(Icons.refresh_rounded, size: 20)),
                        ])),
                    const SizedBox(height: 10),
                    Row(children: [
                      const Expanded(child: Text('Chi è', style: TextStyle(color: kTesto, fontWeight: FontWeight.w700))),
                      TextButton.icon(onPressed: salva ? null : suggerisci,
                          icon: const Icon(Icons.casino_outlined, size: 18), label: const Text('Altro nome')),
                    ]),
                    TextField(controller: nome, enabled: !salva, maxLength: 24,
                        decoration: const InputDecoration(labelText: 'Nome del profilo')),
                    TextField(controller: nick, enabled: !salva, maxLength: 16,
                        autocorrect: false, decoration: const InputDecoration(labelText: 'Nickname pubblico', prefixText: '@')),
                    TextField(controller: bio, enabled: !salva, maxLength: 120, maxLines: 2, minLines: 1,
                        decoration: const InputDecoration(labelText: 'Frase di presentazione')),
                    Theme(
                        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                        child: ExpansionTile(
                            tilePadding: EdgeInsets.zero,
                            childrenPadding: EdgeInsets.zero,
                            title: const Text('Avanzate', style: TextStyle(color: kSmorto)),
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
                          label: Text(widget.profilo['attivo'] == false ? 'Riattiva bot' : 'Rimuovi bot')),
                    if (errore != null) Text(errore!, style: const TextStyle(color: kOroChiaro)),
                  ])),
          actions: [
            TextButton(onPressed: salva ? null : () => Navigator.pop(context), child: const Text('Chiudi')),
            FilledButton(onPressed: salva ? null : () => conferma(), child: Text(nuovo ? 'Crea bot' : 'Salva'))
          ]);
}
