import 'dart:async';

import 'package:flutter/material.dart';

import '../servizi/dati.dart';
import '../servizi/frase_giorno.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

/// Sfida del giorno (18/12/2026, sì di Andrei): un anagramma al giorno, uguale per tutti nella stessa lingua,
/// con un premio in monete una sola volta al giorno. Lettere, premio e controllo della risposta stanno sul
/// server (eco/sfide_giorno_5a.js, rotta /api/acc/sfida-giorno); si spegne dal pannello › Interruttori.
/// In Home compare una «pastiglia» solo a chi ha un account e non l'ha ancora risolta oggi.
class SfidaGiornoHome extends StatefulWidget {
  final Gioco gioco;
  const SfidaGiornoHome({super.key, required this.gioco});

  @override
  State<SfidaGiornoHome> createState() => _SfidaGiornoHomeState();
}

class _SfidaGiornoHomeState extends State<SfidaGiornoHome> with WidgetsBindingObserver {
  Map<String, dynamic>? _sfida;
  String? _id;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Lingua.codice.addListener(_ricarica);
    _ricarica();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    Lingua.codice.removeListener(_ricarica);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState stato) {
    if (stato == AppLifecycleState.resumed) _ricarica(soloSeCambiato: true);
  }

  Future<void> _ricarica({bool soloSeCambiato = false}) async {
    final ora = DateTime.now();
    final lingua = Lingua.codice.value;
    final id = '$lingua/${dataRoma(ora)}';
    if (soloSeCambiato && id == _id) return;
    _id = id;
    _timer?.cancel();
    _timer = Timer(prossimaMezzanotte(ora).difference(ora), _ricarica);
    final account = widget.gioco.account;
    if (!account.registrato) {
      if (mounted && _sfida != null) setState(() => _sfida = null);
      return;
    }
    final (j, e) = await account.acc('sfida-giorno?lingua=${Uri.encodeQueryComponent(lingua)}');
    if (!mounted || _id != id) return;
    setState(() => _sfida = (e == null && j != null && j['lettere'] is String && j['ritirato'] != true) ? j : null);
  }

  Future<void> _apri() async {
    final sfida = _sfida;
    if (sfida == null) return;
    final vinte = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1B1538),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => _FoglioSfida(gioco: widget.gioco, sfida: sfida),
    );
    if (!mounted || vinte == null) return;
    setState(() => _sfida = null);
    if (vinte > 0) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
        content: Text(tr('Sfida del giorno risolta! +{n} monete', {'n': vinte}))));
    }
    unawaited(widget.gioco.account.aggiorna());
  }

  @override
  Widget build(BuildContext context) {
    final s = _sfida;
    if (s == null) return const SizedBox.shrink();
    final monete = s['monete'] is num ? (s['monete'] as num).toInt() : 0;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Center(child: Material(
        color: const Color(0xE615122C),
        shape: const StadiumBorder(side: BorderSide(color: kBordoOro)),
        child: InkWell(
          key: const ValueKey('sfida-giorno-apri'),
          customBorder: const StadiumBorder(),
          onTap: _apri,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              monete > 0
                  ? '${tr('Sfida del giorno')} · ${s['lettere'].toString().toUpperCase()} · +$monete 🪙'
                  : '${tr('Sfida del giorno')} · ${s['lettere'].toString().toUpperCase()}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: kOroChiaro, fontSize: 15, fontWeight: FontWeight.w600)),
          ),
        ),
      )),
    );
  }
}

class _FoglioSfida extends StatefulWidget {
  final Gioco gioco;
  final Map<String, dynamic> sfida;
  const _FoglioSfida({required this.gioco, required this.sfida});

  @override
  State<_FoglioSfida> createState() => _FoglioSfidaState();
}

class _FoglioSfidaState extends State<_FoglioSfida> {
  final _ctl = TextEditingController();
  bool _invio = false;
  String? _messaggio;

  @override
  void dispose() {
    _ctl.dispose();
    super.dispose();
  }

  Future<void> _manda() async {
    final risposta = _ctl.text.trim();
    if (risposta.isEmpty || _invio) return;
    setState(() { _invio = true; _messaggio = null; });
    // la lingua della risposta è quella delle lettere mostrate, anche se nel frattempo è cambiata
    final (j, e) = await widget.gioco.account.acc('sfida-giorno', {
      'giorno': widget.sfida['giorno'], 'risposta': risposta, 'lingua': widget.sfida['lingua'],
    });
    if (!mounted) return;
    if (e != null || j == null) {
      setState(() { _invio = false; _messaggio = e ?? tr('Errore del server.'); });
      return;
    }
    if (j['corretta'] == true) {
      Navigator.of(context).pop(j['monete'] is num ? (j['monete'] as num).toInt() : 0);
      return;
    }
    setState(() { _invio = false; _messaggio = tr('Non è la parola giusta. Riprova!'); });
  }

  @override
  Widget build(BuildContext context) {
    final lettere = widget.sfida['lettere'].toString().toUpperCase();
    final monete = widget.sfida['monete'] is num ? (widget.sfida['monete'] as num).toInt() : 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 18, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(tr('Sfida del giorno'), textAlign: TextAlign.center, style: serif(22, color: kOroChiaro)),
        const SizedBox(height: 8),
        Text(widget.sfida['istruzioni']?.toString() ?? '', textAlign: TextAlign.center,
          style: const TextStyle(color: kTesto, fontSize: 14)),
        const SizedBox(height: 14),
        Wrap(alignment: WrapAlignment.center, spacing: 6, runSpacing: 6, children: [
          for (final (i, c) in lettere.characters.indexed)
            Container(
              width: 38, height: 44, alignment: Alignment.center,
              decoration: BoxDecoration(
                color: i == 0 ? const Color(0xFF6853A2) : const Color(0xFF2C2456),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: kBordoOro)),
              child: Text(c, style: const TextStyle(color: kOroChiaro, fontSize: 20, fontWeight: FontWeight.w700)),
            ),
        ]),
        const SizedBox(height: 16),
        TextField(
          key: const ValueKey('sfida-giorno-risposta'),
          controller: _ctl,
          autofocus: true,
          enabled: !_invio,
          maxLength: 64,
          textInputAction: TextInputAction.done,
          textCapitalization: TextCapitalization.none,
          autocorrect: false,
          style: const TextStyle(color: kTesto, fontSize: 18),
          decoration: InputDecoration(hintText: tr('Scrivi la parola'), counterText: ''),
          onSubmitted: (_) => _manda(),
        ),
        if (_messaggio != null) Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Text(_messaggio!, textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFB4A8))),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const ValueKey('sfida-giorno-invia'),
          onPressed: _invio ? null : _manda,
          child: Text(monete > 0 ? tr('Conferma (+{n} monete)', {'n': monete}) : tr('Conferma')),
        ),
      ]),
    );
  }
}
