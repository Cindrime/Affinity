import 'package:flutter/material.dart';
import '../servizi/bivio.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/lingua.dart';
import '../tema.dart';
import '../widget/rosa_celeste.dart';
import 'negozio.dart' show Intestazione;

// Stesso ordine delle carte di gioco in servizi/bivio.dart.
int get _lingua => Lingua.supportate.indexOf(Lingua.codice.value).clamp(0, 5);
const _titolo = [
  'Il bivio',
  'Crossroads',
  'La encrucijada',
  'A encruzilhada',
  'À la croisée des chemins',
  'Am Scheideweg'
];
const _invito = [
  'Tre parole, un indizio in comune. Scegli tu quale pista seguire.',
  'Three words share a clue. Pick your own trail.',
  'Tres palabras comparten una pista. Elige cómo investigar.',
  'Três palavras têm uma pista em comum. Escolha como investigar.',
  'Trois mots ont un indice en commun. Choisis ta piste.',
  'Drei Wörter, ein gemeinsamer Hinweis. Wähle deine Spur.'
];
const _regole = [
  'Apri una pista, poi scegli una parola. Ogni pista in più costa una stella.',
  'Open a clue, then pick a word. Each extra clue costs a star.',
  'Abre una pista y elige una palabra. Cada pista extra cuesta una estrella.',
  'Revele uma pista e escolha uma palavra. Cada pista extra custa uma estrela.',
  'Ouvre une piste et choisis un mot. Chaque piste en plus coûte une étoile.',
  'Öffne eine Spur und wähle ein Wort. Jede weitere Spur kostet einen Stern.'
];
const _piste = [
  [
    'Dove si trova?',
    'Where is it?',
    '¿Dónde está?',
    'Onde fica?',
    'Où le trouver ?',
    'Wo ist es?'
  ],
  [
    'Che aspetto ha?',
    'What does it look like?',
    '¿Qué aspecto tiene?',
    'Como é?',
    'À quoi ça ressemble ?',
    'Wie sieht es aus?'
  ],
  [
    'Come si usa?',
    'How is it used?',
    '¿Cómo se usa?',
    'Como se usa?',
    'Comment l’utiliser ?',
    'Wie nutzt man es?'
  ],
];
const _icone = [
  Icons.place_outlined,
  Icons.visibility_outlined,
  Icons.pan_tool_alt_outlined
];
const _prossimo = [
  'Prossimo bivio',
  'Next puzzle',
  'Siguiente reto',
  'Próximo desafio',
  'Énigme suivante',
  'Nächstes Rätsel'
];
const _dubbio = [
  'Restano due possibilità',
  'Two possibilities remain',
  'Quedan dos opciones',
  'Restam duas opções',
  'Deux possibilités restent',
  'Zwei Möglichkeiten bleiben'
];
const _tentativo = [
  'Una sola risposta',
  'One guess',
  'Un solo intento',
  'Uma só tentativa',
  'Un seul essai',
  'Ein Versuch'
];
const _corretta = [
  'Esatto!',
  'Correct!',
  '¡Correcto!',
  'Acertou!',
  'Exact !',
  'Richtig!'
];
const _soluzione = [
  'La risposta era',
  'The answer was',
  'La respuesta era',
  'A resposta era',
  'La réponse était',
  'Die Antwort war'
];

/// Fuori dalla rotazione del giorno e dai premi in monete.
class InvitoBivio extends StatelessWidget {
  final Gioco gioco;
  const InvitoBivio({super.key, required this.gioco});
  @override
  Widget build(BuildContext context) => TestataScena(
        arte: 'osservatorio',
        child: TextButton(
          onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => SchermataBivio(gioco: gioco))),
          child: Row(children: [
            const RosaCeleste(
                lato: 38,
                accento: kOro,
                simbolo:
                    Icon(Icons.alt_route_rounded, color: kOroChiaro, size: 20)),
            const SizedBox(width: 10),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(_titolo[_lingua], style: serif(18, color: kOroChiaro)),
                  const SizedBox(height: 3),
                  Text(_invito[_lingua],
                      style: const TextStyle(
                          fontSize: 13, height: 1.3, color: kTesto)),
                ])),
            const Icon(Icons.chevron_right_rounded, color: kOroChiaro),
          ]),
        ),
      );
}

class SchermataBivio extends StatefulWidget {
  final Gioco gioco;
  const SchermataBivio({super.key, required this.gioco});
  @override
  State<SchermataBivio> createState() => _SchermataBivioState();
}

class _SchermataBivioState extends State<SchermataBivio> {
  ManoBivio _mano = ManoBivio();

  void _apri(int i) {
    if (!_mano.apri(i)) return;
    Effetti.suono('indizio');
    setState(() {});
  }

  void _rispondi(int i) {
    if (!_mano.rispondi(i)) return;
    Effetti.suono(_mano.indovinata ? 'costellazione' : 'persa');
    setState(() {});
  }

  void _avanti() {
    if (!_mano.risposto) return;
    setState(() {
      if (_mano.finita) {
        _mano = ManoBivio(evita: _mano.tema);
      } else {
        _mano.avanti();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = _lingua;
    final m = _mano;
    final fine = m.risposto;
    final vinta = m.indovinata;
    final valore = fine && !vinta ? 0 : m.valore;
    return Scaffold(
      body: Cosmo(
          scena: 'lanterne',
          child: SafeArea(
            child: Column(children: [
              Intestazione(gioco: widget.gioco, titolo: _titolo[l]),
              Expanded(
                  child: Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: SingleChildScrollView(
                    key: ValueKey(m.tema),
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TestataScena(
                              arte: 'osservatorio',
                              child: Padding(
                                padding: const EdgeInsets.all(9),
                                child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: [
                                      Row(children: [
                                        const Icon(Icons.alt_route_rounded,
                                            color: kCiano, size: 18),
                                        const SizedBox(width: 5),
                                        Text(
                                            '${m.numero} / ${ManoBivio.durata}',
                                            style: const TextStyle(
                                                color: kCiano,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700)),
                                        const Spacer(),
                                        const Icon(Icons.auto_awesome,
                                            color: kOro, size: 16),
                                        const SizedBox(width: 5),
                                        Text(
                                            '${m.punti} / ${ManoBivio.massimo}',
                                            style: const TextStyle(
                                                color: kOroChiaro,
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700)),
                                      ]),
                                      const SizedBox(height: 6),
                                      Semantics(
                                          header: true,
                                          liveRegion: true,
                                          child: Text(m.tema.apertura[l],
                                              textAlign: TextAlign.center,
                                              style: serif(22,
                                                  color: kOroChiaro))),
                                      if (!fine) ...[
                                        const SizedBox(height: 6),
                                        Text(_regole[l],
                                            textAlign: TextAlign.center,
                                            style: const TextStyle(
                                                color: kTesto,
                                                fontSize: 13,
                                                height: 1.32)),
                                      ],
                                    ]),
                              )),
                          const SizedBox(height: 9),
                          Pannello(
                              opaco: true,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 4),
                              child: Column(children: [
                                for (int i = 0; i < 3; i++) ...[
                                  if (i > 0)
                                    const Divider(
                                        height: 1, color: Color(0x46668FA7)),
                                  _pista(i, l),
                                ],
                              ])),
                          const SizedBox(height: 10),
                          Pannello(
                              opaco: true,
                              padding: const EdgeInsets.all(10),
                              child: Column(children: [
                                Semantics(
                                    liveRegion: true,
                                    child: Wrap(
                                        spacing: 8,
                                        runSpacing: 4,
                                        alignment: WrapAlignment.center,
                                        crossAxisAlignment:
                                            WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                              fine
                                                  ? vinta
                                                      ? _corretta[l]
                                                      : _soluzione[l]
                                                  : m.inBilico
                                                      ? _dubbio[l]
                                                      : _tentativo[l],
                                              textAlign: TextAlign.center,
                                              style: const TextStyle(
                                                  fontSize: 14,
                                                  color: kOroChiaro,
                                                  fontWeight: FontWeight.w700)),
                                          if (fine)
                                            Text(m.soluzione(l)!,
                                                style: const TextStyle(
                                                    color: kCiano,
                                                    fontSize: 15,
                                                    fontWeight:
                                                        FontWeight.w700)),
                                          Semantics(
                                              label: trN(valore, '{n} stella',
                                                  '{n} stelle'),
                                              child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    for (int j = 0; j < 3; j++)
                                                      Icon(
                                                          j < valore
                                                              ? Icons
                                                                  .star_rounded
                                                              : Icons
                                                                  .star_border_rounded,
                                                          size: 20,
                                                          color: j < valore
                                                              ? kOro
                                                              : kSmorto)
                                                  ])),
                                        ])),
                                const SizedBox(height: 6),
                                if (fine) ...[
                                  if (m.finita)
                                    Text('${m.punti} / ${ManoBivio.massimo}',
                                        style: serif(25, color: kOro)),
                                  PulsanteOro(
                                      m.finita ? tr('Ancora') : _prossimo[l],
                                      key: const ValueKey('bivio-avanti'),
                                      onTap: _avanti),
                                ] else
                                  for (int i = 0; i < 3; i++)
                                    Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: SizedBox(
                                            width: double.infinity,
                                            child: OutlinedButton(
                                              key: ValueKey('bivio-parola-$i'),
                                              onPressed: m.puoRispondere
                                                  ? () => _rispondi(i)
                                                  : null,
                                              style: OutlinedButton.styleFrom(
                                                minimumSize: const Size(0, 44),
                                                foregroundColor: kOroChiaro,
                                                disabledForegroundColor:
                                                    kSmorto,
                                                backgroundColor: m.puoRispondere
                                                    ? const Color(0x403C405F)
                                                    : Colors.transparent,
                                                side: BorderSide(
                                                    color: m.puoRispondere
                                                        ? const Color(
                                                            0x999FB8CD)
                                                        : const Color(
                                                            0x51484965)),
                                              ),
                                              child: Text(m.parola(i, l),
                                                  textAlign: TextAlign.center),
                                            ))),
                              ])),
                        ]),
                  ),
                ),
              )),
            ]),
          )),
    );
  }

  Widget _pista(int i, int lingua) {
    final aperta = _mano.aperta(i);
    final mostra = aperta || _mano.risposto;
    return SizedBox(
        width: double.infinity,
        child: TextButton(
          key: ValueKey('bivio-pista-$i'),
          onPressed: mostra ? null : () => _apri(i),
          style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
              minimumSize: const Size(0, 48)),
          child: Row(children: [
            Icon(_icone[i], color: aperta ? kCiano : kOroChiaro, size: 19),
            const SizedBox(width: 10),
            Expanded(
                child: Semantics(
                    liveRegion: true,
                    child: Text(
                        mostra ? _mano.indizio(i, lingua) : _piste[i][lingua],
                        style: TextStyle(
                            color: aperta ? kCiano : kTesto,
                            fontSize: 14,
                            height: 1.28,
                            fontWeight:
                                mostra ? FontWeight.w500 : FontWeight.w700)))),
            if (!mostra) ...[
              if (_mano.puoRispondere)
                const Row(mainAxisSize: MainAxisSize.min, children: [
                  Text('−1', style: TextStyle(color: kOroChiaro, fontSize: 13)),
                  Icon(Icons.star_rounded, color: kOro, size: 15)
                ]),
              const Icon(Icons.chevron_right_rounded,
                  color: kOroChiaro, size: 20),
            ] else if (aperta)
              const Icon(Icons.check_rounded, color: kCiano, size: 18),
          ]),
        ));
  }
}
