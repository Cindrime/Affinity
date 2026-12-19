import '../widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../servizi/dati.dart';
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

  @override
  void initState() {
    super.initState();
    _lettere = Posta.tutte(g.prefs);
    _nuove = {for (final x in _lettere) if (!x.letta) x.id};
    Posta.segnaTutteLette(g.prefs);
  }

  Future<void> _ritiraAccesso(int giorno) async {
    final (monete, oggetto) = await Obiettivi.ritiraAccesso(g.progressi, giorno);
    if (!mounted) return;
    setState(() {});
    if (monete == 0) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('+{monete} monete{testo}', {'monete': monete, 'testo': oggetto != null ? ' · $oggetto' : ''}))));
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
              Expanded(child: Text(tr('Posta'), style: serif(24))),
            ])),
            Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Text(tr('Inviti, regali e avvisi'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
                itemCount: (_lettere.isEmpty ? 1 : _lettere.length) + (giorno == null ? 0 : 1),
                itemBuilder: (context, indice) {
                  if (giorno != null && indice == 0) {
                    return _CartaAccesso(giorno: giorno, onRitira: () => _ritiraAccesso(giorno));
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
                      gradient: LinearGradient(colors: _nuove.contains(x.id) ? const [Color(0xFF36334F), Color(0xFF1C2038)] : const [Color(0xFF22263B), Color(0xFF191B31)]),
                      border: Border.all(color: _nuove.contains(x.id) ? kOro : const Color(0xFF3F3578)),
                    ),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      switch (x.tipo) {
                        'regalo' || 'premio' => IconaRicompensa(Bottino.regalo, ripiego: _icona(x.tipo), colore: kOro, lato: 26),
                        _ => Icon(_icona(x.tipo), color: kOro, size: 26),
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
                              Text(x.titolo, style: const TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w700)),
                              if (_nuove.contains(x.id))
                                Text(tr('NUOVA'), style: TextStyle(color: kCiano, fontSize: Scala.minima, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(x.testo, style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
                          const SizedBox(height: 6),
                          Wrap(spacing: 10, runSpacing: 4, crossAxisAlignment: WrapCrossAlignment.center, children: [
                            if (x.monete > 0) Monete(x.monete, dimensione: 14),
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
  final VoidCallback onRitira;
  const _CartaAccesso({required this.giorno, required this.onRitira});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: const Color(0x33E9C88D),
          border: Border.all(color: kOro),
        ),
        child: Column(children: [
          Text(giorno == 7 ? tr('Il forziere ti aspetta!') : tr('Premio del giorno'), style: serif(20)),
          const SizedBox(height: 2),
          Text(tr('Giorno {giorno} di 7 · torna domani per il premio dopo', {'giorno': giorno}), style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          const SizedBox(height: 10),
          // i sette giorni sempre su una riga (prima il settimo andava a capo da solo sugli iPhone da 390 punti)
          Row(children: [
            for (var i = 1; i <= 7; i++)
              Expanded(child: Container(
                constraints: const BoxConstraints(maxWidth: 44),
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                padding: const EdgeInsets.symmetric(vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: i == giorno ? const Color(0x55E9C88D) : (i < giorno ? const Color(0x2266E9AE) : const Color(0xFF1B1738)),
                  border: Border.all(color: i == giorno ? kOro : (i < giorno ? const Color(0x997BE0A0) : const Color(0xFF3F3578))),
                ),
                child: Column(children: [
                  Text(i == 7 ? '🎁' : '$i', style: serif(14, spacing: 0)),
                  Text('${Obiettivi.premiAccesso[i - 1]}', style: const TextStyle(color: kOroChiaro, fontSize: Scala.minima)),
                ]),
              )),
          ]),
          const SizedBox(height: 12),
          Text(trN(Obiettivi.premiAccesso[giorno - 1], '{n} moneta', '{n} monete'),
              textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          PulsanteOro(tr('Ritira'), altezza: 48, dimensione: 16, onTap: onRitira),
        ]),
      );
}
