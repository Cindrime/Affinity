import 'scultura_3d.dart';
import 'package:flutter/material.dart';
import '../servizi/grafica_nuova.dart';
import 'icona_ricompensa.dart';
import '../servizi/account.dart';
import '../tema.dart';
import 'avatar.dart';
import 'collezione.dart';
import '../servizi/posta.dart';
import '../servizi/lingua.dart';
import '../servizi/studio_remoto.dart';

String _nomeOggetto(String id) {
  final r = StudioRemoto.premio(id);
  if (r != null) return '${r.tipo == 'skin' ? 'Skin' : '🏆'} ${r.nome}';
  for (final c in Cornice.tutte) {
    if (c.id == id) return tr('Cornice «{nome}»', {'nome': c.nome});
  }
  for (final t in [...Titolo.tutti, ...Titolo.premi]) {
    if (t.id == id) return tr('Titolo «{testo}»', {'testo': t.testo});
  }
  for (final r in Ritratto.tutti) {
    if (r.id == id) return tr('Ritratto {nome}', {'nome': r.nome});
  }
  for (final t in Trofeo.tutti) {
    if (t.id == id) return '🏆 ${t.nome}';
  }
  return id;
}

/// Finestra «Regalo da Allusive» con tutto quello che è arrivato.
Future<void> mostraRegali(BuildContext context, List<Regalo> regali) {
  final monete = regali.fold<int>(0, (s, r) => s + r.monete);
  final gettoni = regali.fold<int>(0, (s, r) => s + r.gettoni);
  final scudi = regali.fold<int>(0, (s, r) => s + r.scudi);
  final punti = regali.fold<int>(0, (s, r) => s + r.punti);
  final soloMessaggi = monete + scudi + punti + regali.fold<int>(0, (s, r) => s + r.gettoni) == 0 && regali.every((r) => r.oggetto.isEmpty);
  final oggetti = [for (final r in regali) if (r.oggetto.isNotEmpty) _nomeOggetto(r.oggetto)];
  final messaggi = [for (final r in regali) if (r.messaggio.isNotEmpty) r.messaggio];
  return showDialog<void>(
    context: context,
    builder: (c) => Dialog(
      backgroundColor: Colors.transparent,
      child: Pannello(
        raggio: 22,
        padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (!soloMessaggi && GraficaNuova.c(percorsoRicompensa(Bottino.regalo)))
            SizedBox.square(dimension: 84, child: Scultura3D(
              percorso: percorsoRicompensa(Bottino.regalo),
              stile: Stile3D.premio,
              alternativa: Image.asset(percorsoRicompensa(Bottino.regalo), width: 84, height: 84),
            ))
          else
            Text(soloMessaggi ? '✉️' : '🎁', style: const TextStyle(fontSize: 54)),
          const SizedBox(height: 6),
          Text(soloMessaggi ? tr('Un messaggio per te') : (regali.length == 1 ? tr('Un regalo per te!') : tr('{regali} regali per te!', {'regali': regali.length})), textAlign: TextAlign.center, style: serif(24)),
          const SizedBox(height: 4),
          Text(tr('da Allusive'), style: TextStyle(color: kSmorto)),
          const SizedBox(height: 16),
          if (monete > 0) FittedBox(fit: BoxFit.scaleDown, child: Monete(monete, dimensione: 26)),
          if (punti > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(tr('✨ +{punti} punti', {'punti': punti}), style: const TextStyle(color: kOroChiaro, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          if (gettoni > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _rigaBottino(Bottino.gettone, '🎟', trN(gettoni, '{n} gettone', '{n} gettoni indizio'),
                  const TextStyle(color: kCiano, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          if (scudi > 0)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: _rigaBottino(Bottino.scudo, '🛡', trN(scudi, '{n} scudo serie', '{n} scudi serie'),
                  const TextStyle(color: Color(0xFFFFB566), fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          for (final o in oggetti)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(o, textAlign: TextAlign.center, style: const TextStyle(color: kCiano, fontSize: 16, fontWeight: FontWeight.w600)),
            ),
          for (final m in messaggi)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('«$m»',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: kTesto, fontSize: 15, fontStyle: FontStyle.italic, height: 1.35)),
            ),
          const SizedBox(height: 18),
          PulsanteOro(tr('Grazie!'), altezza: 48, dimensione: 16, onTap: () => Navigator.pop(c)),
        ])),
      ),
    ),
  );
}

/// Un regalo diventa una lettera della Posta (già accreditato: si legge quando si vuole).
Lettera letteraDaRegalo(Regalo r) {
  final cose = [
    if (r.punti > 0) tr('+{punti} punti', {'punti': r.punti}),
    if (r.gettoni > 0) trN(r.gettoni, '{n} gettone', '{n} gettoni indizio'),
    if (r.scudi > 0) trN(r.scudi, '{n} scudo serie', '{n} scudi serie'),
    if (r.oggetto.isNotEmpty) _nomeOggetto(r.oggetto),
  ];
  final solo = r.monete == 0 && cose.isEmpty;
  return Lettera(
    id: 'regalo-${r.id}',
    tipo: solo ? 'avviso' : 'regalo',
    titolo: solo ? tr('Un messaggio da Allusive') : tr('Un regalo da Allusive'),
    testo: [
      if (r.messaggio.isNotEmpty) '«${r.messaggio}»',
      if (cose.isNotEmpty) tr('Ricevuto: {cose}.', {'cose': cose.join(' · ')}) else if (!solo) tr('Già aggiunto al tuo saldo.'),
    ].join('\n'),
    monete: r.monete,
    // l'ora in cui il messaggio è arrivato sul server, non quella in cui il telefono l'ha ritirato
    quando: r.quando?.toLocal(),
  );
}

/// Una riga del regalo: l'immagine dipinta della ricompensa se c'è, altrimenti l'emoji di prima.
Widget _rigaBottino(Bottino b, String emoji, String testo, TextStyle stile) {
  if (!GraficaNuova.c(percorsoRicompensa(b))) return Text('$emoji $testo', style: stile);
  return Row(mainAxisSize: MainAxisSize.min, children: [
    Miniatura3D(percorso: percorsoRicompensa(b), lato: 26,
      alternativa: Image.asset(percorsoRicompensa(b), width: 26, height: 26)),
    const SizedBox(width: 6),
    Flexible(child: Text(testo, textAlign: TextAlign.center, style: stile)),
  ]);
}
