import '../servizi/promemoria_ospite.dart';
import 'frase_giorno.dart';
import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import '../schermate/admin.dart';
import '../schermate/benvenuto.dart';
import 'conferma_email.dart';
import 'qr_amico.dart';

/// Account del giocatore (nickname, codice, salvataggio, esci, elimina).
/// Sta nelle Impostazioni (prima era una scheda del Profilo).
class PannelloAccount extends StatefulWidget {
  final Gioco gioco;
  const PannelloAccount({super.key, required this.gioco});
  @override
  State<PannelloAccount> createState() => _PannelloAccountState();
}

class _PannelloAccountState extends State<PannelloAccount> {
  Gioco get g => widget.gioco;

  /// Conferma dell'email: (da confermare, premio in monete) chiesto al server, solo se serve.
  (bool, int)? _statoEmail;
  bool _salvataggio = false;

  @override
  void initState() {
    super.initState();
    _leggiStatoEmail();
  }

  Future<void> _leggiStatoEmail() async {
    if (!g.account.registrato || g.account.emailConfermata == true) return;
    final s = await g.account.statoEmail();
    if (mounted && s != null) setState(() => _statoEmail = s);
  }

  Future<void> _confermaEmail() async {
    final premio = await chiediConfermaEmail(context, g.account, premio: _statoEmail?.$2 ?? 0);
    if (!mounted || premio == null) return;
    setState(() => _statoEmail = (false, 0));
    avvisoEmailConfermata(context, premio);
  }

  Widget _boxConfermaEmail() {
    final premio = _statoEmail?.$2 ?? 0;
    return Container(
      margin: const EdgeInsets.only(top: 4, bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0x22E9C88D),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBordoOro),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Row(children: [
          const Icon(Icons.mark_email_unread_outlined, color: kOro, size: 20),
          const SizedBox(width: 8),
          Expanded(child: Text(tr('Email da confermare'), style: const TextStyle(color: kTesto, fontSize: 14.5, fontWeight: FontWeight.w600))),
        ]),
        const SizedBox(height: 4),
        Text(tr('Senza un\'email confermata non puoi recuperare la password.'),
            style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3)),
        const SizedBox(height: 10),
        PulsanteOro(
            premio > 0 ? tr('Conferma email · +{n} monete', {'n': Lingua.numero(premio)}) : tr('Conferma email'),
            altezza: 48,
            dimensione: 15,
            onTap: _confermaEmail),
      ]),
    );
  }

  void _alBenvenuto() => Navigator.of(context).pushAndRemoveUntil(rottaBenvenuto(g), (_) => false);

  Future<void> _esci() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        scrollable: true,
        backgroundColor: const Color(0xFF1C1838),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
        title: Text(tr('Esci dall\'account?'), style: serif(20)),
        content: Text(tr('I tuoi progressi restano salvati sull\'account: li ritrovi quando rientri.'),
            style: TextStyle(color: kSmorto)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
          TextButton(onPressed: () => Navigator.pop(c, true), child: Text(tr('Esci'), style: TextStyle(color: kOro))),
        ],
      ),
    );
    if (si != true) return;
    await g.account.esci();
    if (mounted) _alBenvenuto();
  }

  /// Cancellazione dell'account (Apple la richiede): doppia conferma, poi tutto sparisce dal server.
  Future<void> _elimina() async {
    final scritto = TextEditingController();
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, aggiorna) => AlertDialog(
          scrollable: true,
          backgroundColor: const Color(0xFF1C1838),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: Color(0xFFFF8A8A))),
          title: Text(tr('Eliminare l\'account?'), style: serif(20)),
          content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(
                tr('Account, progressi, monete, amici, club e classifiche vengono cancellati dal server per sempre. Non si può annullare. I backup notturni si cancellano da soli entro 7 giorni.'),
                style: TextStyle(color: kSmorto, height: 1.35)),
            const SizedBox(height: 10),
            Text(tr('Per confermare scrivi ELIMINA:'), style: TextStyle(color: kTesto)),
            TextField(
              controller: scritto,
              autocorrect: false,
              textCapitalization: TextCapitalization.characters,
              style: const TextStyle(color: kTesto),
              onChanged: (_) => aggiorna(() {}),
            ),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Annulla'), style: TextStyle(color: kSmorto))),
            TextButton(
              onPressed: scritto.text.trim().toUpperCase() == 'ELIMINA' ? () => Navigator.pop(c, true) : null,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFFFF8A8A), disabledForegroundColor: kSmorto),
              child: Text(tr('Elimina per sempre')),
            ),
          ],
        ),
      ),
    );
    scritto.dispose();
    if (si != true) return;
    final e = await g.account.eliminaAccount();
    if (!mounted) return;
    if (e != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e)));
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Account eliminato.'))));
    _alBenvenuto();
  }

  Future<void> _salvaOra() async {
    if (_salvataggio) return;
    setState(() => _salvataggio = true);
    bool ok;
    try {
      ok = await g.account.salvaSulServer();
    } finally {
      if (mounted) setState(() => _salvataggio = false);
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(ok ? tr('Progressi salvati sull\'account.') : tr('Nessuna connessione: riprovo più tardi.')),
    ));
  }

  static String _quando(String? iso) {
    if (iso == null) return tr('non ancora');
    final d = DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso;
    String due(int n) => n.toString().padLeft(2, '0');
    return tr('{day}/{month}/{year} alle {hour}:{minute}', {'day': due(d.day), 'month': due(d.month), 'year': d.year, 'hour': due(d.hour), 'minute': due(d.minute)});
  }

  Widget _rigaAccount(IconData icona, String etichetta, String valore) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(children: [
          Icon(icona, color: kOroChiaro, size: 19),
          const SizedBox(width: 10),
          Expanded(child: LayoutBuilder(builder: (context, box) {
            final titolo = Text(etichetta, style: const TextStyle(color: kSmorto, fontSize: 13.5));
            final stretto = box.maxWidth < MediaQuery.textScalerOf(context).scale(340);
            final dato = Text(valore, textAlign: stretto ? TextAlign.start : TextAlign.end,
                style: const TextStyle(color: kTesto, fontSize: 14, fontWeight: FontWeight.w600));
            if (stretto) {
              return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                titolo, if (valore.isNotEmpty) dato,
              ]);
            }
            return Row(children: [Expanded(child: titolo), const SizedBox(width: 8), Expanded(child: dato)]);
          })),
        ]),
      );

  Widget _account() {
    final a = g.account;
    if (!a.registrato) {
      return Pannello(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Icon(Icons.person_outline, color: kOro),
            SizedBox(width: 8),
            Expanded(child: Text(tr('Stai giocando come ospite'), style: TextStyle(color: kTesto, fontSize: 15.5, fontWeight: FontWeight.w600))),
          ]),
          const SizedBox(height: 6),
          Text(tr('Crea un account per scegliere il tuo nickname e non perdere i progressi. Quelli fatti finora passano all\'account.'),
              style: TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35)),
          const SizedBox(height: 12),
          PulsanteOro(tr('Crea account o entra'), altezza: 48, dimensione: 16, onTap: _alBenvenuto),
        ]),
      );
    }
    return Pannello(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _rigaAccount(Icons.alternate_email, tr('Nickname'), '@${a.nick}'),
        _rigaAccount(Icons.mail_outline, tr('Email'), a.email),
        if (_statoEmail?.$1 == true) _boxConfermaEmail(),
        _rigaAccount(Icons.qr_code_2, tr('Codice giocatore'), a.codice),
        if (a.codice.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: OutlinedButton.icon(
              onPressed: () => mostraQrAmico(context, codice: a.codice, nick: a.nick),
              icon: const Icon(Icons.qr_code_2, color: kOroChiaro),
              label: Text(tr('Il mio QR per gli amici'), style: TextStyle(color: kOroChiaro, fontSize: 15)),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: Color(0xFF8A7049)),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        _rigaAccount(Icons.cloud_done_outlined, tr('Ultimo salvataggio'), _quando(a.ultimoSalvataggio)),
        if (a.admin) ...[
          const SizedBox(height: 12),
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                await Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataAdmin(gioco: g)));
                if (mounted) setState(() {});
              },
              child: Ink(
                height: 48,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(colors: [Color(0xFF3B2A78), Color(0xFF6A3FB0)]),
                  border: Border.all(color: kViola),
                ),
                child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  Icon(Icons.admin_panel_settings_outlined, color: Colors.white),
                  SizedBox(width: 8),
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text(tr('Pannello admin'),
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)))),
                ]),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _salvataggio
              ? SizedBox(height: 48, child: Center(child: SizedBox.square(dimension: 23,
                  child: CircularProgressIndicator(semanticsLabel: tr('Salva ora'), strokeWidth: 2, color: kOro))))
              : PulsanteOro(tr('Salva ora'), altezza: 48, dimensione: 15, onTap: _salvaOra)),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
                side: const BorderSide(color: Color(0xFF8A7049)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              onPressed: _esci,
              child: Text(tr('Esci'), style: TextStyle(color: kOroChiaro, fontSize: 15, fontWeight: FontWeight.w600)),
            ),
          ),
        ]),
        const SizedBox(height: 6),
        Center(
          child: TextButton(
            onPressed: _elimina,
            child: Text(tr('Elimina account'), style: TextStyle(color: Color(0xFFFF8A8A), fontSize: 13.5)),
          ),
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) => _account();
}

/// Il server decide a quante partite proporre l'accesso.
class InvitoOspite extends StatefulWidget {
  final Gioco gioco;
  const InvitoOspite(this.gioco, {super.key});

  @override
  State<InvitoOspite> createState() => _InvitoOspiteState();
}

class _InvitoOspiteState extends State<InvitoOspite> {
  bool _chiuso = false;

  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    if (_chiuso || g.account.registrato) return const SizedBox.shrink();
    final servizio = PromemoriaOspite(g.prefs, (via) async {
      final r = await g.server.get(via, attesa: const Duration(seconds: 6));
      return (stato: r.statusCode, dati: r.bodyBytes);
    });
    return ContenutoDelGiorno<String>(
      key: ValueKey(g.progressi.partite),
      carica: (lingua, ora) => servizio.leggi(registrato: g.account.registrato,
          partite: g.progressi.partite, lingua: lingua, ora: ora),
      builder: (testo) {
        if (testo == null || g.account.registrato) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Pannello(child: Column(children: [
            Row(children: [
              Expanded(child: Text(testo, style: const TextStyle(color: kTesto, fontSize: 16))),
              IconButton(
                tooltip: tr('Chiudi'), icon: const Icon(Icons.close_rounded, color: kOroChiaro),
                onPressed: () async {
                  setState(() => _chiuso = true);
                  try {
                    await servizio.chiudi(DateTime.now());
                  } catch (_) {
                    // Resta chiuso nella Home corrente anche se il disco non risponde.
                  }
                },
              ),
            ]),
            TextButton(
              onPressed: () => Navigator.of(context).pushAndRemoveUntil(rottaBenvenuto(g), (_) => false),
              child: Text(tr('Crea account o entra'), textAlign: TextAlign.center),
            ),
          ])),
        );
      },
    );
  }
}
