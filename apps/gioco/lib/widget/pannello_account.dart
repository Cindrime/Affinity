import 'package:flutter/material.dart';
import '../servizi/dati.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import '../schermate/admin.dart';
import '../schermate/benvenuto.dart';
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

  void _alBenvenuto() => Navigator.of(context).pushAndRemoveUntil(rottaBenvenuto(g), (_) => false);

  Future<void> _esci() async {
    final si = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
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
              child: Text(tr('Elimina per sempre'), style: TextStyle(color: Color(0xFFFF8A8A))),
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
    final ok = await g.account.salvaSulServer();
    if (!mounted) return;
    setState(() {});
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
          Icon(icona, color: kViola, size: 18),
          const SizedBox(width: 10),
          Text(etichetta, style: const TextStyle(color: kSmorto, fontSize: 13.5)),
          const Spacer(),
          Flexible(
            child: Text(valore,
                textAlign: TextAlign.right, overflow: TextOverflow.ellipsis, style: const TextStyle(color: kTesto, fontSize: 13.5)),
          ),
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
          PulsanteOro(tr('Crea account o entra'), altezza: 46, dimensione: 16, onTap: _alBenvenuto),
        ]),
      );
    }
    return Pannello(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _rigaAccount(Icons.alternate_email, tr('Nickname'), '@${a.nick}'),
        _rigaAccount(Icons.mail_outline, tr('Email'), a.email),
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
                  Text(tr('Pannello admin'), style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800)),
                ]),
              ),
            ),
          ),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: PulsanteOro(tr('Salva ora'), altezza: 44, dimensione: 15, onTap: _salvaOra)),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(44),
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
