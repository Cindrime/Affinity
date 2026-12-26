import 'online.dart' show SchermataTorneo;
import '../widget/scena_destinazione.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../servizi/aspetto_remoto.dart';
import '../servizi/indirizzo_server.dart' show kServerGioco;
import '../servizi/dati.dart';
import '../tema.dart';
import 'amici.dart';
import 'club.dart';
import 'modalita.dart' show SchermataDuello;
import 'party.dart';
import 'stanze.dart';
import '../servizi/lingua.dart';

class SchermataPartyHub extends StatelessWidget {
  final Gioco gioco;
  const SchermataPartyHub({super.key, required this.gioco});

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kInchiostro,
    body: Cosmo(scena: 'party', accento: const Color(0xFFFA87D4), lettura: true, child: SafeArea(child: Column(children: [
      TestataScena(arte: 'lanterne', child: Row(children: [
        IconButton(style: IconButton.styleFrom(minimumSize: const Size.square(48)), tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_rounded)),
        Expanded(child: Semantics(header: true, child: Text(tr('Party Mode'), style: serif(23)))),
      ])),
      Expanded(child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ValueListenableBuilder<int>(
            valueListenable: AspettoRemoto.versione,
            builder: (_, __, ___) => AspettoRemoto.funzione('party_tv')
                ? const Padding(padding: EdgeInsets.only(bottom: 11), child: _PartyTV())
                : const SizedBox.shrink(),
          ),
          CartaDestinazione(
            titolo: tr('Un telefono sul tavolo'), descrizione: tr('Scegli giocatori e round'),
            arte: kImgScena('arena'), icona: Icons.play_arrow_rounded,
            azione: tr('Prepara la partita'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataParty(gioco: gioco)))),
          const SizedBox(height: 11),
          CartaDestinazione(titolo: tr('Ognuno dal suo telefono'), descrizione: gioco.account.registrato || !gioco.account.ospitiSpenti
              ? tr('Crea stanza o entra con codice')
              : tr('Accedi per creare una stanza o entrare con un codice.'),
            azione: "${tr('2 contro 2')}   ·   ${tr('Battaglia')}",
            arte: kImgScena('anfiteatro'), icona: Icons.public_rounded, accento: kCiano,
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStanze(gioco: gioco)))),
          SezioneCeleste(tr('Con gli amici')),
          RigaCeleste(icona: Icons.sports_kabaddi_rounded, titolo: tr('Sfida tra amici'), testo: tr('Un enigma in diretta, uno contro uno.'),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => SchermataDuello(gioco: gioco, amichevole: true)))),
          RigaCeleste(icona: Icons.emoji_events_outlined, titolo: tr('Torneo tra amici'),
            testo: tr('Un torneo privato con codice, a punteggio o a eliminazione. Ingresso gratuito, senza montepremi.'),
            onTap: () => Navigator.push(context, MaterialPageRoute(
              builder: (_) => SchermataTorneo(gioco: gioco, soloParty: true)))),
          RigaCeleste(icona: Icons.person_add_alt_1_rounded, titolo: tr('Amici e inviti'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataAmici(gioco: gioco)))),
          RigaCeleste(icona: Icons.shield_moon_rounded, titolo: tr('Il tuo club'),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataClub(gioco: gioco)))),
        ]))),
    ]))),
  );
}

/// Sul web anche il tabellone deve rimanere sull'origine dell'anteprima.
/// Non inoltrare parametri, frammenti o credenziali del gioco.
Uri indirizzoPartyTV({Uri? paginaWeb}) =>
    Uri.parse(paginaWeb?.origin ?? kServerGioco).resolve('/party/');

/// Il codice viene dalla TV. Una sequenza di cinque cifre conserva anche gli
/// zeri iniziali e non può introdurre altri percorsi nell'indirizzo di gioco.
bool codicePartyValido(String codice) => RegExp(r'^[0-9]{5}$').hasMatch(codice);

class _PartyTV extends StatefulWidget {
  const _PartyTV();

  @override
  State<_PartyTV> createState() => _PartyTVState();
}

class _PartyTVState extends State<_PartyTV> {
  final _uri = indirizzoPartyTV(paginaWeb: kIsWeb ? Uri.base : null);
  bool _apertura = false, _dialogo = false;

  // La regia e i round del sito Party TV sono attualmente in italiano.
  static const _testi = {
    'it': ('Apri il tabellone su TV o PC. Inquadra il QR o inserisci qui le 5 cifre.',
        'Apri questo indirizzo nel browser per giocare.'),
    'en': ('Open the board on a TV or PC. Scan the QR code or enter the 5 digits here. Game in Italian.',
        'Open this address in your browser to play.'),
    'es': ('Abre el tablero en la TV o el PC. Escanea el QR o escribe aquí los 5 dígitos. Juego en italiano.',
        'Abre esta dirección en el navegador para jugar.'),
    'pt': ('Abra o tabuleiro na TV ou no PC. Escaneie o QR ou digite os 5 números aqui. Jogo em italiano.',
        'Abra este endereço no navegador para jogar.'),
    'fr': ('Ouvre le plateau sur la télé ou le PC. Scanne le QR code ou saisis ici les 5 chiffres. Jeu en italien.',
        'Ouvre cette adresse dans ton navigateur pour jouer.'),
    'de': ('Öffne das Spielfeld am TV oder PC. Scanne den QR-Code oder gib hier die 5 Ziffern ein. Spiel auf Italienisch.',
        'Öffne diese Adresse zum Spielen im Browser.'),
  };

  (String, String) get _testo => _testi[Lingua.codice.value] ?? _testi['it']!;

  Future<void> _entra() async {
    if (_dialogo || _apertura || !AspettoRemoto.funzione('party_tv')) return;
    _dialogo = true;
    final String? codice;
    try {
      codice = await showDialog<String>(
        context: context,
        builder: (_) => const _CodicePartyTV(),
      );
    } finally {
      _dialogo = false;
    }
    if (!mounted || codice == null || !codicePartyValido(codice)) return;
    await _apri(_uri.resolve(codice));
  }

  Future<void> _apri([Uri? stanza]) async {
    final destinazione = stanza ?? _uri;
    if (_dialogo || _apertura || !AspettoRemoto.funzione('party_tv')) return;
    _apertura = true;
    try {
      try {
        // Nella stessa scheda anche sui browser TV che bloccano i popup.
        if (await launchUrl(destinazione, mode: LaunchMode.externalApplication,
            webOnlyWindowName: '_self')) return;
      } catch (_) {
        // Alcuni dispositivi non hanno un browser predefinito.
      }
      if (!mounted || ModalRoute.of(context)?.isCurrent != true) return;
      await showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          scrollable: true,
          title: Text('Party TV', style: serif(22)),
          content: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_testo.$2),
            const SizedBox(height: 10),
            SelectableText(destinazione.toString()),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c), child: Text(tr('Chiudi'))),
          ],
        ),
      );
    } finally {
      _apertura = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final giocatori = tr('{n} giocatori', {'n': '2–10'});
    final url = _uri.origin == kServerGioco ? '${_uri.host}/party' : _uri.toString();
    return Material(
      color: const Color(0xff141632),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: kBordoOro)),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(button: true, child: InkWell(
          onTap: _apri,
          child: Stack(children: [
            Positioned.fill(child: Ink.image(image: AssetImage(kImgScena('party')),
                fit: BoxFit.cover)),
            const Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(
              gradient: LinearGradient(colors: [
                Color(0xF610112D), Color(0xCC18173A), Color(0x201A153B),
              ], stops: [0, .45, 1]),
            ))),
            const Positioned.fill(
                child: FractionallySizedBox(widthFactor: .41, heightFactor: .96,
                  alignment: Alignment.bottomRight, child: RitrattoMiraParty())),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 15, 16, 15),
              child: FractionallySizedBox(widthFactor: .61, alignment: Alignment.centerLeft,
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(giocatori, style: const TextStyle(fontWeight: FontWeight.w700,
                      fontSize: 12, color: kCiano)),
                  const SizedBox(height: 4),
                  Row(children: [
                    Flexible(child: Text('Party TV', style: serif(25, color: kOroChiaro))),
                    const SizedBox(width: 6),
                    const Icon(Icons.open_in_new_rounded, color: kOroChiaro, size: 16),
                  ]),
                  const SizedBox(height: 5),
                  if (_uri.origin == kServerGioco)
                    FittedBox(fit: BoxFit.scaleDown, child: Text(url,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: kAvorio)))
                  else
                    Text(url, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: kAvorio)),
                ]),
              ),
            ),
          ]),
        )),
        Padding(
          padding: const EdgeInsets.fromLTRB(15, 10, 15, 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(_testo.$1, style: const TextStyle(fontSize: 13.5, color: kTesto, height: 1.35)),
            const SizedBox(height: 10),
            PulsanteOro(tr('Entra con codice'), altezza: 46, onTap: _entra),
          ]),
        ),
      ]),
    );
  }
}

class _CodicePartyTV extends StatefulWidget {
  const _CodicePartyTV();

  @override
  State<_CodicePartyTV> createState() => _CodicePartyTVState();
}

class _CodicePartyTVState extends State<_CodicePartyTV> {
  String _codice = '';
  bool _inviato = false;

  void _conferma() {
    if (_inviato || !codicePartyValido(_codice)) return;
    _inviato = true;
    Navigator.pop(context, _codice);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text('Party TV', style: serif(22)),
    content: TextField(
      autofocus: true,
      keyboardType: TextInputType.number,
      textInputAction: TextInputAction.go,
      textAlign: TextAlign.center,
      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 21, letterSpacing: 4),
      // Non troncare un codice incollato per errore (ad esempio da una stanza online).
      inputFormatters: [
        TextInputFormatter.withFunction((prima, dopo) =>
            RegExp(r'^[0-9]{0,5}$').hasMatch(dopo.text) ? dopo : prima),
      ],
      decoration: InputDecoration(labelText: tr('Codice della stanza'),
          helperText: tr('Il codice ha 5 cifre.'), helperMaxLines: 2),
      onChanged: (v) => setState(() => _codice = v),
      onSubmitted: (_) => _conferma(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: Text(tr('Annulla'))),
      FilledButton(onPressed: codicePartyValido(_codice) ? _conferma : null,
          child: Text(tr('Continua'))),
    ],
  );
}
