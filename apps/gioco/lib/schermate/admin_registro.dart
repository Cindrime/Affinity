part of 'admin.dart';

/// Registro delle azioni: chi ha fatto cosa nel pannello admin, e quando (le più recenti in alto).
class _RegistroAzioni extends StatefulWidget {
  final Gioco gioco;
  final List<Map<String, dynamic>>? prova;
  const _RegistroAzioni({required this.gioco, this.prova});
  @override
  State<_RegistroAzioni> createState() => _RegistroAzioniState();
}

class _RegistroAzioniState extends State<_RegistroAzioni> {
  List<Map<String, dynamic>>? _azioni;
  String? _errore, _cerca;

  @override
  void initState() {
    super.initState();
    _carica();
  }

  Future<void> _carica() async {
    if (widget.prova != null) {
      setState(() => _azioni = widget.prova);
      return;
    }
    setState(() => _errore = null);
    final (j, e) = await widget.gioco.account.gestione('registro');
    if (!mounted) return;
    setState(() {
      _errore = e;
      _azioni = [for (final x in j?['azioni'] as List? ?? const []) Map<String, dynamic>.from(x as Map)];
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_errore != null) return ErroreCaricamento(_errore!, riprova: _carica);
    if (_azioni == null) return const Center(child: CircularProgressIndicator(color: kOro));
    final q = (_cerca ?? '').trim().toLowerCase();
    final lista = q.isEmpty ? _azioni! : _azioni!.where((a) => '${a['azione']} ${a['chi']}'.toLowerCase().contains(q)).toList();
    String? giornoPrima;
    return RefreshIndicator(
      onRefresh: _carica,
      color: kOro,
      child: ListView(physics: const AlwaysScrollableScrollPhysics(), padding: const EdgeInsets.fromLTRB(16, 4, 16, 24), children: [
        TextField(
          style: const TextStyle(color: kTesto),
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search_rounded, color: kSmorto), hintText: 'Cerca (es. regalo, approvato, @nome)'),
          onChanged: (v) => setState(() => _cerca = v),
        ),
        const SizedBox(height: 8),
        if (lista.isEmpty)
          Pannello(opaco: true, child: Text(q.isEmpty ? 'Ancora nessuna azione registrata.' : 'Nessuna azione corrisponde alla ricerca.', style: const TextStyle(color: kTesto))),
        for (final a in lista) ...() {
          final t = DateTime.fromMillisecondsSinceEpoch((a['quando'] as num? ?? 0).toInt()).toLocal();
          final giorno = '${t.day}/${t.month}/${t.year}';
          final intestazione = giorno != giornoPrima;
          giornoPrima = giorno;
          final chi = '${a['chi'] ?? ''}';
          final testo = '${a['azione'] ?? ''}';
          final grave = testo.startsWith('RIPRISTINO') || testo.contains('eliminato') || testo.contains('tolto admin') || testo.startsWith('bloccato');
          return [
            if (intestazione)
              Padding(padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
                  child: Semantics(header: true, child: Text(_titoloGiorno(t), style: serif(17, color: kOroChiaro)))),
            Padding(padding: const EdgeInsets.only(bottom: 5), child: Material(
              color: grave ? const Color(0xFF351D30) : const Color(0xD4111731),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                side: BorderSide(color: grave ? kArancio : kBordoTasto)),
              child: ListTile(
              dense: true,
              visualDensity: const VisualDensity(vertical: -2),
              horizontalTitleGap: 8,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10),
              leading: Icon(grave ? Icons.warning_amber_rounded : Icons.check_circle_outline_rounded,
                  color: grave ? kArancio : const Color(0xFF8FE5BE), size: 20),
              title: Text(testo, style: const TextStyle(color: kTesto)),
              subtitle: Text('${chi.isEmpty ? 'sistema' : '@$chi'} · ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
                  style: const TextStyle(color: kSmorto, fontSize: 13)),
            ))),
          ];
        }(),
      ]),
    );
  }

  static String _titoloGiorno(DateTime t) {
    final ora = DateTime.now(), oggi = DateTime.utc(ora.year, ora.month, ora.day);
    final d = oggi.difference(DateTime.utc(t.year, t.month, t.day)).inDays;
    if (d == 0) return 'Oggi';
    if (d == 1) return 'Ieri';
    const mesi = ['gennaio', 'febbraio', 'marzo', 'aprile', 'maggio', 'giugno', 'luglio', 'agosto', 'settembre', 'ottobre', 'novembre', 'dicembre'];
    return '${t.day} ${mesi[t.month - 1]}';
  }
}
