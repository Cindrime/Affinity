part of 'tornei_online.dart';

extension _Qualificazioni on _TorneiOnlineState {
  Widget _qualificazioni() {
    final q = _dati?['circuito_annuale']?['qualifica'] as Map?;
    if (q == null || q['attivo'] == false || q['errore'] != null || q['fasce'] is! List) return const SizedBox.shrink();
    final fasce = (q['fasce'] as List).whereType<Map>().where((f) =>
        f['attivo'] != false && f['errore'] == null && _dataFinale(f['inizio']).isNotEmpty).toList();
    final scelto = (_dati?['tornei'] as List? ?? const []).whereType<Map>()
      .where((t) => t['id'] == q['scelta']).firstOrNull;
    if (fasce.isNotEmpty && q['quota'] is! num) return const SizedBox.shrink();
    final quota = fasce.isEmpty ? 0 : (q['quota'] as num).toInt();
    final puoCambiare = scelto == null || scelto['stato'] == 'iscrizioni';
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      const Divider(),
      Text(tr('Qualificazioni settimanali'), style: serif(19)),
      if (scelto != null)
        Text(tr('Il tuo torneo · {scelto}', {'scelto': _dataFinale(scelto['iscrizioniFino'])})),
      if (fasce.isEmpty) DettaglioFascia(q, vuota: true),
      if (scelto != null)
        TextButton(onPressed: () => _apri(Map<String,dynamic>.from(scelto)),
          child: Text(scelto['stato'] == 'in_corso' ? tr('Rientra nella qualificazione') : tr('Apri il tuo torneo'))),
      if (puoCambiare && fasce.isNotEmpty)
        Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: PulsanteOro(
          scelto == null ? tr('Scegli quando giocare') : tr('Cambia fascia'),
          onTap: _occupato ? null : () => _scegliQualificazione(fasce, quota, scelto))),
    ]);
  }
}

extension _RigheSfide on _SchermataTorneoOnlineState {
  /// I motivi arrivano dal server in italiano (eco/serie_torneo.js): qui diventano frasi tradotte.
  static String _motivoSfida(String motivo) => switch (motivo) {
    'vittorie nella serie' => tr('vittorie nella serie'),
    'abbandono del torneo' => tr('abbandono del torneo'),
    'meno indizi totali' => tr('meno indizi totali'),
    'meno tentativi totali' => tr('meno tentativi totali'),
    'meno tempo totale' => tr('meno tempo totale'),
    'parità completa: ordine di iscrizione' => tr('parità completa: ordine di iscrizione'),
    _ => motivo,
  };

  Widget _rigaSfida(Map s, String? io) {
    final a = s['a']?.toString() ?? '—', b = s['b']?.toString() ?? '—';
    final vincitore = s['vincitore']?.toString();
    final mia = a == io || b == io;
    TextStyle stile(String nome) => TextStyle(
        color: vincitore == null ? kTesto : vincitore == nome ? kOroChiaro : kSmorto,
        fontWeight: vincitore == nome || nome == io ? FontWeight.w700 : FontWeight.w400, fontSize: 15);
    final dettagli = [
      if (s['limite'] is num && s['manche'] is num) tr('Enigma {manche}/{limite}', {'manche': s['manche'], 'limite': s['limite']}),
      if ((s['spareggio'] as num? ?? 0) > 0) tr('spareggio'),
      if (vincitore != null && s['motivo'] != null && s['motivo'] != 'bye') _motivoSfida(s['motivo'].toString()),
    ];
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: mia ? .09 : .04), borderRadius: BorderRadius.circular(12),
        border: Border.all(color: mia ? kCiano.withValues(alpha: .5) : Colors.transparent)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        LayoutBuilder(builder: (context, limiti) {
          final punteggio = Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: kInchiostro, borderRadius: BorderRadius.circular(9),
              border: Border.all(color: mia ? kCiano : kBordoTasto)),
            child: Text(s['limite'] != null && s['vinteA'] is num && s['vinteB'] is num ? '${s['vinteA']} – ${s['vinteB']}' : tr('contro'),
              textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)));
          if (limiti.maxWidth < 285 || MediaQuery.textScalerOf(context).scale(15) > 18) {
            return Column(children: [
              Text(a, style: stile(a), textAlign: TextAlign.center),
              Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: punteggio),
              Text(b, style: stile(b), textAlign: TextAlign.center),
            ]);
          }
          return Row(children: [
            Expanded(child: Text(a, style: stile(a))),
            const SizedBox(width: 6),
            punteggio,
            const SizedBox(width: 6),
            Expanded(child: Text(b, style: stile(b), textAlign: TextAlign.end)),
          ]);
        }),
        if (dettagli.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 4),
            child: Text(dettagli.join(' · '), style: const TextStyle(color: kSmorto, fontSize: 13), textAlign: TextAlign.center)),
      ]),
    );
  }
}
