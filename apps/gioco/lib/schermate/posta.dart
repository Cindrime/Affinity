import '../widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../servizi/dati.dart';
import '../servizi/disponibilita_aethra.dart' show testoDellaGuida;
import '../servizi/missioni.dart';
import '../servizi/posta.dart';
import '../tema.dart';
import '../widget/avatar.dart';
import '../servizi/lingua.dart';

/// La Posta: premio del giorno da ritirare, regali, riepiloghi e avvisi.
/// Niente finestre che si aprono da sole: arriva tutto qui e si legge quando si vuole.
class SchermataPosta extends StatefulWidget {
  final Gioco gioco;
  const SchermataPosta({super.key, required this.gioco});
  @override
  State<SchermataPosta> createState() => _SchermataPostaState();
}

class _SchermataPostaState extends State<SchermataPosta> {
  Gioco get g => widget.gioco;
  late final List<Lettera> _lettere;
  late final Set<String> _nuove;
  bool _ritiroInCorso = false;

  @override
  void initState() {
    super.initState();
    _lettere = Posta.tutte(g.prefs);
    _nuove = {for (final x in _lettere) if (!x.letta) x.id};
    if (_nuove.isNotEmpty) Posta.segnaTutteLette(g.prefs);
  }

  Future<void> _ritiraAccesso(int giorno) async {
    if (_ritiroInCorso || giorno != Obiettivi.accessoDiOggi(g.progressi)) return;
    setState(() => _ritiroInCorso = true);
    try {
      final (monete, oggetto) = await Obiettivi.ritiraAccesso(g.progressi, giorno);
      if (!mounted || monete == 0) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('+{monete} monete{testo}', {'monete': monete, 'testo': oggetto != null ? ' · $oggetto' : ''}))));
    } finally {
      if (mounted) setState(() => _ritiroInCorso = false);
    }
  }

  Future<void> _elimina(Lettera lettera) async {
    final ok = await confermaAzioneDistruttiva(context,
      titolo: tr('Elimina messaggio'),
      dettaglio: lettera.titolo,
      conferma: tr('Elimina per sempre'),
    );
    if (!ok || !mounted) return;
    await g.account.cancellaLettera(lettera.id);
    if (!mounted) return;
    setState(() {
      _lettere.removeWhere((x) => x.id == lettera.id);
      _nuove.remove(lettera.id);
    });
  }
  String _data(DateTime d) {
    final locale = d.toLocal();
    final oggi = DateTime.now();
    final formati = MaterialLocalizations.of(context);
    final ora = formati.formatTimeOfDay(
      TimeOfDay.fromDateTime(locale),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    if (DateUtils.isSameDay(locale, oggi)) return tr('oggi, {ora}', {'ora': ora});
    return '${formati.formatShortMonthDay(locale)}, $ora';
  }

  IconData _icona(String tipo) => switch (tipo) {
        'regalo' => Icons.card_giftcard,
        'premio' => Icons.redeem,
        'settimana' => Icons.insights,
        'sfida' => Icons.bolt,
        _ => Icons.mail_outline,
      };

  @override
  Widget build(BuildContext context) {
    final giorno = Obiettivi.accessoDiOggi(g.progressi);
    return Scaffold(
      body: Cosmo(scena: 'atlante', 
        child: SafeArea(
          child: Column(children: [
            TestataScena(arte: 'atlante', child: Row(children: [
              IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Semantics(header: true, child: Text(tr('Posta'), style: serif(24))),
                Text(tr('Inviti, regali e avvisi'), style: const TextStyle(color: kSmorto, fontSize: 13)),
              ])),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 10),
                  child: IconaAffinity(Icons.mark_email_unread_outlined, lato: 32)),
            ])),
            const SizedBox(height: 8),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                itemCount: (_lettere.isEmpty ? 1 : _lettere.length) + (giorno == null ? 0 : 1),
                itemBuilder: (context, indice) {
                  if (giorno != null && indice == 0) {
                    return _CartaAccesso(giorno: giorno, onRitira: _ritiroInCorso ? null : () => _ritiraAccesso(giorno));
                  }
                  if (_lettere.isEmpty) {
                    return StatoVuoto(arte: 'carta_bacheca', frase: tr('Nessun messaggio per ora.'),
                      azione: tr('Indietro'), onTap: () => Navigator.pop(context));
                  }
                  final x = _lettere[indice - (giorno == null ? 0 : 1)];
                  return Container(
                    key: ValueKey(x.id),
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: LinearGradient(colors: _nuove.contains(x.id) ? const [Color(0xF02E3260), Color(0xF0181C3A)] : const [Color(0xF01C2041), Color(0xF0141832)]),
                      border: Border.all(color: _nuove.contains(x.id) ? kOro : kFiletto),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      switch (x.tipo) {
                        'regalo' || 'premio' => IconaRicompensa(Bottino.regalo, ripiego: _icona(x.tipo), colore: kOro, lato: 26),
                        _ => IconaAffinity(_icona(x.tipo), lato: 28),
                      },
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Semantics(header: true, child: Text(testoDellaGuida(x.titolo), style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700))),
                              if (_nuove.contains(x.id))
                                Text(tr('NUOVA'), style: TextStyle(color: kCiano, fontSize: Scala.minima, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(testoDellaGuida(x.testo), style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                            if (x.monete > 0) FittedBox(fit: BoxFit.scaleDown, child: Monete(x.monete, dimensione: 14)),
                            Text(_data(x.quando), style: TextStyle(color: kSmorto, fontSize: 12)),
                          ]),
                        ]),
                      ),
                      IconButton(
                        style: IconButton.styleFrom(minimumSize: const Size.square(48)),
                        tooltip: tr('Elimina messaggio'),
                        onPressed: () => _elimina(x),
                        icon: const Icon(Icons.delete_outline_rounded, color: kSmorto, size: 20),
                      ),
                    ]),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Il premio di accesso del giorno: si ritira dalla Posta, quando si vuole.
class _CartaAccesso extends StatelessWidget {
  final int giorno;
  final VoidCallback? onRitira;
  const _CartaAccesso({required this.giorno, required this.onRitira});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const RadialGradient(
            center: Alignment.topCenter, radius: 1.15,
            colors: [Color(0xFF343968), Color(0xFF1A1E3E), Color(0xFF10132C)]),
          boxShadow: [BoxShadow(color: kOro.withValues(alpha: .10), blurRadius: 18)],
          border: Border.all(color: kOro.withValues(alpha: .64)),
        ),
        child: Column(children: [
          Text(giorno == 7 ? tr('Il forziere ti aspetta!') : tr('Premio del giorno'), textAlign: TextAlign.center, style: serif(19)),
          const SizedBox(height: 2),
          Text(tr('Giorno {giorno} di 7 · torna domani per il premio dopo', {'giorno': giorno}), textAlign: TextAlign.center, style: const TextStyle(color: kSmorto, fontSize: 13)),
          const SizedBox(height: 10),
          LayoutBuilder(builder: (context, spazio) {
            // Sette tappe in una riga, oppure quattro e tre a caratteri grandi.
            final min = MediaQuery.textScalerOf(context).scale(32);
            final colonne = spazio.maxWidth >= min * 7 + 24 ? 7 : 4;
            final lato = ((spazio.maxWidth + 4) / colonne - 4).clamp(0.0, 62.0).toDouble();
            return Wrap(alignment: WrapAlignment.center, spacing: 4, runSpacing: 6, children: [
              for (var i = 1; i <= 7; i++)
                Semantics(selected: i == giorno, excludeSemantics: true,
                  label: "$i/7 · ${trN(Obiettivi.premiAccesso[i - 1], '{n} moneta', '{n} monete')}",
                  child: Container(
                    width: lato,
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(13),
                      gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: i == giorno ? const [Color(0xFFFFEDB9), Color(0xFFE7B46E)]
                          : i < giorno ? const [Color(0xFF2A2F58), Color(0xFF191D3C)]
                          : const [Color(0xFF262342), Color(0xFF111327)]),
                      boxShadow: i == giorno ? [BoxShadow(color: kOro.withValues(alpha: .36), blurRadius: 12)] : null,
                      border: Border.all(color: i == giorno ? kOroChiaro : i < giorno ? kFiletto : kBordoTasto),
                    ),
                    child: Column(children: [
                      SizedBox(height: MediaQuery.textScalerOf(context).scale(21),
                        child: Center(child: i < giorno
                          ? const Icon(Icons.check_rounded, color: kOroVivo, size: 18)
                          : i == 7 ? const IconaRicompensa(Bottino.regalo, ripiego: Icons.redeem, colore: kOro, lato: 17)
                          : Text('$i', style: serif(15, color: i == giorno ? kInchiostro : kSmorto, spacing: 0)))),
                      FittedBox(fit: BoxFit.scaleDown, child: Text('${Obiettivi.premiAccesso[i - 1]}',
                        style: TextStyle(color: i == giorno ? kInchiostro : kOroChiaro, fontSize: 13, fontWeight: FontWeight.w700, fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()]))),
                    ]),
                  )),
            ]);
          }),
          const SizedBox(height: 12),
          Text(trN(Obiettivi.premiAccesso[giorno - 1], '{n} moneta', '{n} monete'),
              textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          PulsanteOro(tr('Ritira'), altezza: 48, dimensione: 16, onTap: onRitira),
        ]),
      );
}
