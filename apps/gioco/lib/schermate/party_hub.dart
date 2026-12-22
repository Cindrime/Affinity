import 'online.dart' show SchermataTorneo;
import '../widget/scena_destinazione.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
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
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 16, 16, 28), children: [
        CopertinaCeleste(
          arte: 'arena', sopra: tr('Al tavolo'), titolo: tr('Un telefono sul tavolo'), testo: tr('Scegli giocatori e round'),
          altezza: 250,
          figlio: FilledButton.icon(icon: const Icon(Icons.play_arrow_rounded), label: Text(tr('Prepara la partita')),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataParty(gioco: gioco))))),
        const SizedBox(height: 11),
        CartaDestinazione(titolo: tr('Ognuno dal suo telefono'), descrizione: gioco.account.registrato || !gioco.account.ospitiSpenti
            ? tr('Crea stanza o entra con codice')
            : tr('Accedi per creare una stanza o entrare con un codice.'),
          azione: "${tr('2 contro 2')}   ·   ${tr('Battaglia')}",
          arte: kImgScena('party'), icona: Icons.public_rounded, accento: kCiano,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => SchermataStanze(gioco: gioco)))),
        const SizedBox(height: 11),
        ValueListenableBuilder<int>(
          valueListenable: AspettoRemoto.versione,
          builder: (_, __, ___) => AspettoRemoto.funzione('party_tv') ? const _PartyTV() : const SizedBox.shrink(),
        ),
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
      ])),
    ]))),
  );
}

/// Sul web anche il tabellone deve rimanere sull'origine dell'anteprima.
/// Non inoltrare parametri, frammenti o credenziali del gioco.
Uri indirizzoPartyTV({Uri? paginaWeb}) =>
    Uri.parse(paginaWeb?.origin ?? kServerGioco).resolve('/party/');

class _PartyTV extends StatefulWidget {
  const _PartyTV();

  @override
  State<_PartyTV> createState() => _PartyTVState();
}

class _PartyTVState extends State<_PartyTV> {
  final _uri = indirizzoPartyTV(paginaWeb: kIsWeb ? Uri.base : null);
  bool _apertura = false;

  // La regia e i round del sito Party TV sono attualmente in italiano.
  static const _testi = {
    'it': ('Apri il tabellone su TV o PC. Dal telefono entra con il codice TV.',
        'Apri questo indirizzo nel browser per giocare.'),
    'en': ('Open the board on a TV or PC. Join by phone with the TV code. Game in Italian.',
        'Open this address in your browser to play.'),
    'es': ('Abre el tablero en la TV o el PC. Entra desde el móvil con el código de la TV. Juego en italiano.',
        'Abre esta dirección en el navegador para jugar.'),
    'pt': ('Abra o tabuleiro na TV ou no PC. Entre pelo celular com o código da TV. Jogo em italiano.',
        'Abra este endereço no navegador para jogar.'),
    'fr': ('Ouvre le plateau sur la télé ou le PC. Sur ton téléphone, saisis le code de la télé. Jeu en italien.',
        'Ouvre cette adresse dans ton navigateur pour jouer.'),
    'de': ('Öffne das Spielfeld am TV oder PC. Gib den TV-Code am Handy ein. Spiel auf Italienisch.',
        'Öffne diese Adresse zum Spielen im Browser.'),
  };

  (String, String) get _testo => _testi[Lingua.codice.value] ?? _testi['it']!;

  Future<void> _apri() async {
    if (_apertura || !AspettoRemoto.funzione('party_tv')) return;
    _apertura = true;
    try {
      try {
        // Nella stessa scheda anche sui browser TV che bloccano i popup.
        if (await launchUrl(_uri, mode: LaunchMode.externalApplication,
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
            SelectableText(_uri.toString()),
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
    return RigaCeleste(
      icona: Icons.live_tv_rounded, titolo: 'Party TV',
      testo: '${_uri.origin == kServerGioco ? '${_uri.host}/party  ·  $giocatori' : giocatori}\n${_testo.$1}',
      onTap: _apri,
    );
  }
}
