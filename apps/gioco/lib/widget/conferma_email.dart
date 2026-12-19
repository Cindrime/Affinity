import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../servizi/account.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// Conferma dell'email (dicembre 2026): codice di 6 cifre mandato per email, premio una volta per account.
/// Si apre dopo la registrazione (il codice è già partito) e dalle Impostazioni › Account.
/// Restituisce le monete del premio se l'email è stata confermata, altrimenti null (Più tardi).
Future<int?> chiediConfermaEmail(BuildContext context, Account account, {bool inviato = false, int premio = 0, String? errore}) =>
    showDialog<int>(
      context: context,
      barrierDismissible: false,
      builder: (_) => FinestraConfermaEmail(account: account, inviato: inviato, premio: premio, errore: errore),
    );

class FinestraConfermaEmail extends StatefulWidget {
  final Account account;
  final bool inviato;
  final int premio;
  final String? errore;
  const FinestraConfermaEmail({super.key, required this.account, this.inviato = false, this.premio = 0, this.errore});
  @override
  State<FinestraConfermaEmail> createState() => _FinestraConfermaEmailState();
}

class _FinestraConfermaEmailState extends State<FinestraConfermaEmail> {
  final _codice = TextEditingController();
  late bool _inviato = widget.inviato;
  late int _premio = widget.premio;
  late String? _errore = widget.errore;
  String? _avviso;
  bool _occupato = false;

  @override
  void dispose() {
    _codice.dispose();
    super.dispose();
  }

  Future<void> _manda() async {
    setState(() {
      _occupato = true;
      _errore = null;
      _avviso = null;
    });
    final (premio, e) = await widget.account.mandaCodiceEmail();
    if (!mounted) return;
    setState(() {
      _occupato = false;
      _errore = e;
      if (e == null) {
        _inviato = true;
        _premio = premio ?? _premio;
        _avviso = tr('Codice mandato: controlla la posta (anche lo spam).');
      }
    });
  }

  Future<void> _conferma() async {
    if (_occupato) return;
    if (_codice.text.trim().length != 6) {
      setState(() => _errore = tr('Il codice ha 6 cifre.'));
      return;
    }
    setState(() {
      _occupato = true;
      _errore = null;
      _avviso = null;
    });
    final (premio, e) = await widget.account.confermaEmail(_codice.text);
    if (!mounted) return;
    if (e != null) {
      setState(() {
        _occupato = false;
        _errore = e;
      });
      return;
    }
    Navigator.of(context).pop(premio ?? 0);
  }

  @override
  Widget build(BuildContext context) {
    final email = widget.account.email;
    final compatto = MediaQuery.sizeOf(context).width < 380 || MediaQuery.textScalerOf(context).scale(16) > 20;
    return AlertDialog(
      insetPadding: EdgeInsets.symmetric(horizontal: compatto ? 14 : 32, vertical: 16),
      constraints: const BoxConstraints(maxWidth: 480),
      backgroundColor: const Color(0xFF1B1738),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: const BorderSide(color: kBordoOro)),
      title: Row(children: [
        const Icon(Icons.mark_email_unread_outlined, color: kOro),
        const SizedBox(width: 10),
        Expanded(child: Text(tr('Conferma la tua email'), style: serif(20))),
      ]),
      content: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(
            _inviato
                ? tr('Ti abbiamo mandato un codice di 6 cifre a {email}.', {'email': email})
                : tr('Ti mandiamo un codice di 6 cifre a {email}.', {'email': email}),
            style: const TextStyle(color: kTesto, fontSize: 14.5, height: 1.35),
          ),
          if (_premio > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: const Color(0x33E9C88D),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBordoOro),
              ),
              child: Row(children: [
                const Icon(Icons.monetization_on_outlined, color: kOro, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(tr('Conferma e ricevi {n} monete in regalo.', {'n': Lingua.numero(_premio)}),
                      style: const TextStyle(color: kOroChiaro, fontSize: 14, fontWeight: FontWeight.w600)),
                ),
              ]),
            ),
          ],
          const SizedBox(height: 8),
          Text(tr('Con l\'email confermata puoi sempre recuperare la password.'),
              style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3)),
          if (_inviato) ...[
            const SizedBox(height: 12),
            TextField(
              key: const ValueKey('codice-conferma-email'),
              controller: _codice,
              autofocus: true,
              readOnly: _occupato,
              keyboardType: TextInputType.number,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(6)],
              textAlign: TextAlign.center,
              style: TextStyle(color: kOroChiaro, fontSize: compatto ? 22 : 26, fontWeight: FontWeight.w700, letterSpacing: compatto ? 4 : 8),
              onSubmitted: (_) => _conferma(),
              decoration: InputDecoration(
                hintText: '••••••',
                hintStyle: TextStyle(color: const Color(0x99C0BBDA), letterSpacing: compatto ? 4 : 8),
                labelText: tr('Codice di 6 cifre'),
                labelStyle: const TextStyle(color: kSmorto, letterSpacing: 0, fontSize: 14),
                filled: true,
                fillColor: const Color(0xCC110E26),
                enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF4E4392))),
                focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: kOro, width: 1.5)),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: _occupato ? null : _manda,
                child: Text(tr('Rimanda il codice'), style: const TextStyle(color: kSmorto, fontSize: 13)),
              ),
            ),
          ],
          if (_avviso != null)
            Semantics(liveRegion: true, child: Text(_avviso!, style: const TextStyle(color: Color(0xFF7BE0A0), fontSize: 14))),
          if (_errore != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Semantics(liveRegion: true, child: Text(_errore!, style: const TextStyle(color: Color(0xFFFF9B9B), fontSize: 14))),
            ),
          if (_occupato) const Padding(padding: EdgeInsets.only(top: 10), child: Center(child: CircularProgressIndicator(color: kOro))),
        ]),
      ),
      actions: [
        TextButton(
          onPressed: _occupato ? null : () => Navigator.of(context).pop(),
          child: Text(tr('Più tardi'), style: const TextStyle(color: kSmorto)),
        ),
        TextButton(
          onPressed: _occupato ? null : (_inviato ? _conferma : _manda),
          child: Text(_inviato ? tr('Conferma') : tr('Mandami il codice'), style: const TextStyle(color: kOro, fontWeight: FontWeight.w700)),
        ),
      ],
    );
  }
}

/// Avviso dopo la conferma: il premio arriva nella Posta.
void avvisoEmailConfermata(BuildContext context, int premio) {
  ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
    content: Text(premio > 0
        ? tr('Email confermata! {n} monete ti aspettano nella Posta.', {'n': Lingua.numero(premio)})
        : tr('Email confermata!')),
  ));
}
