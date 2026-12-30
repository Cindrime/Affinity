import '../servizi/mira_personale.dart';
import '../widget/mira_fine.dart';
import '../widget/prologo_solo.dart';
import '../widget/figure_celesti.dart';
import '../widget/vittorie_astrali.dart';
import '../widget/traguardo_vittoria.dart';
import '../servizi/modi.dart';
import '../widget/home/sala_celeste.dart' show DidascaliaCeleste;
import '../servizi/frase_giorno.dart' show dataRoma;
import '../servizi/aspetto_remoto.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../servizi/effetti.dart';
import '../widget/regia_esito.dart';
import '../servizi/disponibilita_aethra.dart';
import '../widget/atlante_partita.dart';
import '../widget/nascita_orbe.dart';
import 'package:flutter/material.dart';
import '../widget/icona_ricompensa.dart';
import '../widget/ricompensa_esito.dart';
import 'package:motore_gioco/motore_gioco.dart';
import '../servizi/aehtra_gioco.dart';
import '../servizi/dati.dart';
import '../servizi/coach.dart';
import '../widget/coach_fine.dart';
import '../servizi/premi.dart' show cosmetico;
import '../widget/effetto_vittoria.dart';
import '../widget/cosmetici.dart';
import '../widget/costellazione_tentativi.dart';
import '../widget/partita/aurora.dart';
import '../tema.dart';
import '../widget/collezione.dart' show annunciaTrofei;
import 'minigiochi.dart' show apriForziere;
import 'archivio_daily.dart' show SchermataArchivioDaily;
import '../widget/condividi.dart';
import '../widget/voto_enigma.dart';
import '../widget/trionfo.dart';
import '../servizi/lingua.dart';
import '../servizi/posizione_lingua.dart';
import '../servizi/notifiche.dart';
import '../servizi/recensione.dart';
import '../servizi/parere.dart';
import '../servizi/eta.dart';
import 'dart:async' show unawaited;

/// Fondo della fascia con Home / Prossimo enigma in fondo alla fine partita.
const kFondoTastiFine = Color(0xFF0D1020);

/// La cartolina e il racconto devono invitare alla stessa partita.
String _linkSfida(Partita p, Gioco g) {
  if (p.modo == Modo.daily) {
    final scheda = linkSchedaDaily(
      attiva: AspettoRemoto.funzione('scheda_daily'),
      lingua: Lingua.codice.value,
      id: p.enigma.id,
      risolta: p.risolta,
      giorno: Progressi.giorno(g.oggiDaily),
      indizi: p.indiziUsati,
    );
    if (scheda != null) return scheda;
  }
  return 'https://cindrime.eu/e/${Uri.encodeComponent(p.enigma.id)}';
}

String? _statisticheDifficolta(Map<String, dynamic>? dati) {
  if (dati == null) return null;
  final livello = Enigma.nomeDifficoltaDi(dati['livello']);
  if (livello == null) return null;
  final giocate = dati['g'], vinte = dati['v'], indizi = dati['i'];
  if (dati['provvisorio'] == true || giocate is! num || !giocate.isFinite || giocate <= 0 ||
      vinte is! num || !vinte.isFinite || vinte < 0 || vinte > giocate ||
      indizi is! num || !indizi.isFinite || indizi < 0) {
    return tr('Difficoltà stimata · {livello}', {'livello': livello});
  }
  final percentuale = (vinte / giocate * 100).round();
  return tr('Difficoltà {livello} · La trova il {percentuale}% dei giocatori, in media con {replaceAll} indizi', {'livello': livello, 'percentuale': percentuale, 'replaceAll': Lingua.decimale(indizi, 1)});
}

/// Fine partita nello stile del gioco web: la parola, la definizione (resta leggibile
/// finché non si va avanti), stelle e punti. Restituisce true per il prossimo enigma.
Future<bool> mostraFineGioco(BuildContext context, Partita p, Gioco g, Ricompensa r, {SerieVinta? serie, MondoVinto? mondo, bool libera = false, int? restano, String? uscita, String? continua, Commento? commento, bool percorsoSolo = false, bool salvaRivincita = false, bool senzaPremi = false, bool unoSolo = false, bool senzaDomande = false, int? stelle, String? regolaStelle}) async {
  // «Ti piace Allusive?»: una volta sola, dalla quinta partita, in fondo alla fine partita
  // 18/12: nelle partite a tempo con altri (stanze, duelli, tornei) niente domande: la partita va avanti
  // sugli altri telefoni. Si chiede alla prossima partita normale.
  final invito = !senzaPremi && !senzaDomande && Parere.invitoDaMostrare(g.prefs, g.progressi.partite);
  if (invito) await Parere.invitoVisto(g.prefs);
  if (!context.mounted) return false;
  final recente = g.progressi.storico.firstOrNull;
  final mira = libera && !senzaPremi && !senzaDomande && recente?['id'] == p.enigma.id &&
      recente?['l'] == Lingua.codice.value && recente?['libera'] == true &&
      CoachGioco.finaleDi(p)?.passo == null && CoachGioco.scelto(g.prefs) == null &&
      CoachGioco.attivo && AspettoRemoto.funzione('mira_personale')
      ? BattutaMira.values.where((b) => b.name == recente?['mira']).firstOrNull : null;
  final astrali = !senzaPremi && AspettoRemoto.funzione('vittorie_astrali');
  final traguardo = p.risolta && !senzaPremi ? traguardoVittoria(
    astrali: astrali,
    impresa: astrali ? impresaDi(p, g.progressi.storico, restano: restano) : null,
    serie: serie, mondo: mondo,
    sogliaBonus: serie == null ? null : Modi(g.progressi).prossimaSogliaClassica,
    premio: r.esperienza > 0 || r.totale > 0,
  ) : null;
  final suono = traguardo?.accento;
  final esito = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    backgroundColor: Colors.transparent,
    barrierColor: const Color(0xB208091E),
    builder: (c) => RegiaEsito(
      allArrivo: suono == null ? null : () => unawaited(Effetti.suono(suono)),
      child: _Fine(mira: mira, traguardo: traguardo, invitoParere: invito, unoSolo: unoSolo, p: p, g: g, r: r, uscita: uscita, continua: continua, commento: commento, percorsoSolo: percorsoSolo, salvaRivincita: salvaRivincita, senzaPremi: senzaPremi, stelle: stelle, regolaStelle: regolaStelle)),
  );
  // fascia d'età (13/12/2026): una volta sola dalla terza partita, se l'admin l'ha accesa; mai insieme
  // all'invito a dare un parere né alla finestra della recensione. Altrimenti manda ciò che è rimasto indietro.
  final domandaEta = !senzaPremi && !senzaDomande && !invito && context.mounted && Eta.daChiedere(g.prefs, g.progressi.partite);
  if (domandaEta) {
    await Eta.chiedi(context, g);
  } else {
    unawaited(Eta.sincronizza(g));
  }
  // F5: dopo il terzo Daily vinto, a fine partita già chiusa, la finestra di Apple per la recensione
  // (mai insieme all'invito a dare un parere, per non chiedere due cose alla volta)
  if (p.modo == Modo.daily && p.risolta && !senzaPremi && !invito && !domandaEta) {
    unawaited(Recensione.dailyVinto(partite: g.progressi.partite, serie: g.progressi.serieDaily));
  }
  // promemoria del Daily: permesso di iOS chiesto una volta, dopo il primo Daily giocato
  if (p.modo == Modo.daily) unawaited(_notificheDopoDaily(g));
  return esito ?? false;
}

/// Dopo un Daily: permesso di iOS (una volta) e, se c'è, il token per le notifiche del pannello admin
/// mandato al server, che così sa a chi inviarle e in che lingua.
Future<void> _notificheDopoDaily(Gioco g) async {
  await Notifiche.dopoDaily(g.prefs);
  // salvaserie: il promemoria dei prossimi giorni dice a che punto è la serie
  await g.aggiornaPromemoria();
  if (Notifiche.ora(g.prefs) == null || !g.account.registrato) return;
  final token = await Notifiche.tokenPush();
  if (token != null) await g.account.acc('push-token', {'token': token});
}

class _Fine extends StatelessWidget {
  final Partita p;
  final Gioco g;
  final Ricompensa r;
  final String? uscita, continua;
  final Commento? commento;
  final bool percorsoSolo, salvaRivincita, senzaPremi;
  /// Nessun enigma dopo: un solo tasto «Continua» che torna da dove si è partiti.
  final bool unoSolo;
  /// Mostra in fondo l'invito «Ti piace Allusive? Dicci cosa ne pensi» (una volta sola nella vita del gioco).
  final bool invitoParere;
  /// Stelle di una modalità con regole sue (Avventura: dagli indizi), al posto di quelle della partita.
  final int? stelle;
  final String? regolaStelle;
  int get _stelle => stelle ?? p.stelle;
  final TraguardoVittoria? traguardo;
  final BattutaMira? mira;
  const _Fine({this.mira, this.traguardo, this.invitoParere = false, this.unoSolo = false, this.stelle, this.regolaStelle, required this.percorsoSolo, required this.salvaRivincita, required this.senzaPremi,required this.p, required this.g, required this.r, this.uscita, this.continua, this.commento});

  @override
  Widget build(BuildContext context) {
    final e = p.enigma;
    final anima = RegiaEsito.attiva(context);
    final compatto = MediaQuery.sizeOf(context).height < 650;
    final percorso = [for (final t in p.tentativi) t.percentuale.toDouble()];
    // Il foglio resta montato durante l'uscita. Un secondo tocco o un
    // salvataggio tardivo non devono chiudere anche la partita sottostante.
    void chiudi(bool prossimo) {
      if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
        Navigator.pop(context, prossimo);
      }
    }
    Widget quadro(int xp, bool passaggio) => _QuadroEsito(
            eclissi: !senzaPremi && p.risolta && p.indiziUsati == 1 && p.extraSvelati == 0 &&
                AspettoRemoto.funzione('vittorie_astrali'),
            impresa: traguardo?.gesto, traguardo: traguardo?.riga,
            p: p, g: g, anima: anima, stelle: _stelle, compatto: compatto,
            regola: regolaStelle, esperienza: senzaPremi ? null : xp, nuovoLivello: passaggio,
          );
    final azioni = unoSolo
        ? PulsanteOro(uscita ?? tr('Continua'), onTap: () => chiudi(false), dimensione: 15)
        : Row(children: [
            Expanded(
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kOroChiaro,
                  side: const BorderSide(color: Color(0xFF8A7049)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: () => chiudi(false),
                child: Text(uscita ?? tr('Home'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15)),
              ),
            ),
            if (p.modo != Modo.daily) ...[
              const SizedBox(width: 12),
              Expanded(
                  flex: 2,
                  child: PulsanteOro(continua ?? (p.modo == Modo.filo ? tr('Continua il filo') : tr('Prossimo enigma')),
                      onTap: () => chiudi(true), dimensione: 15)),
            ],
          ]);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .94,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        // fondo pieno sotto i tasti: senza, la tastiera della partita (sotto il foglio) si vedeva tra i tasti (build 685)
        bottomNavigationBar: DecoratedBox(
          decoration: const BoxDecoration(color: kFondoTastiFine),
          child: SafeArea(top: false,
          child: Padding(padding: const EdgeInsets.all(10), child: Column(mainAxisSize: MainAxisSize.min, children: [
            if (invitoParere) Padding(padding: const EdgeInsets.only(bottom: 10),
              child: InvitoParere(onApri: () => Parere.apri(context, g, dove: 'Fine partita'))),
            azioni,
          ])))),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: SingleChildScrollView(
          child: Pannello(
        opaco: true,
        padding: compatto ? const EdgeInsets.fromLTRB(12, 10, 12, 12) : const EdgeInsets.fromLTRB(16, 14, 16, 16),
        raggio: 22,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (r.esitoServer == null)
            quadro(r.esperienza, r.nuovoLivello)
          else
            FutureBuilder(
              future: r.esitoServer,
              builder: (_, stato) => quadro(stato.data?.xp ?? 0, stato.data?.livello != null),
            ),
          if (!senzaPremi && r.esitoLega != null) RisultatoLega(r.esitoLega!),
          const SizedBox(height: 6),
          if (percorsoSolo && p.risolta && AspettoRemoto.funzione('prologo_solo'))
            PrologoSolo.da(g)
          else if (!percorsoSolo && p.risolta && !senzaPremi && atlanteAttivo)
            StellaTrovata(g,e),
          // coach personali: la frase del coach per questa partita vince su quella fissa
          if (mira case final battuta?)
            MiraFine(battuta)
          else if (CoachGioco.finaleDi(p) case final coach?)
            VoceCoachFine(frase: coach, gioco: g)
          else if (commento case final c?)
            Text('${c.chi.nome} · «${c.frase}»', textAlign: TextAlign.center, style: const TextStyle(color: kOroChiaro)),
          if (p.tentativi.isNotEmpty) ...[
            SizedBox(height: compatto ? 2 : 8),
            CostellazioneFinale(tentativi: p.tentativi, spiega: (parola) => g.sasd.percentuali?.spiegaLegame(e.id, e.parola, parola)),
          ],
          if (percorsoSolo && p.risolta) ...[
            const SizedBox(height: 12),
            MappaSolo(semi: g.semiCostellazioniSolo, completate: g.soloRisolti),
          ],
          if (r.totale > 0 || (r.conferma != null && p.risolta))
            PremioMonetePartita(premio: r, anima: anima),
          if (salvaRivincita && !p.risolta && p.tentativi.isNotEmpty)
            TextButton.icon(icon: const Icon(Icons.bookmark_add_outlined),
              label: Text(tr('Riprova domani')), onPressed: () async {
                final pista = p.classifica.first;
                final oggi = DateTime.now();
                final domani = DateTime(oggi.year, oggi.month, oggi.day + 1);
                await g.prefs.setStringList(g.chiaveRivincitaSolo,
                  [e.id, pista.parola, pista.percentuale.toString(), domani.toIso8601String()]);
                if (context.mounted) chiudi(false);
              }),
          if (p.risolta && !senzaPremi) _ForzierePartita(gioco: g),
          // pubblicità gentili: dopo il Daily vinto, le stesse monete ancora una volta con un video (scelta del giocatore)
          if (p.modo == Modo.daily && p.risolta && !senzaPremi && r.monete + r.bonusDaily > 0)
            if (r.conferma == null)
              _DoppioDaily(gioco: g, monete: r.premioVideoDaily(saldoServer: false), doppio: true)
            else
              FutureBuilder<AccreditiPartita>(future: r.conferma, builder: (_, stato) {
                final n = r.videoConfermato(stato.data);
                if (n <= 0) return const SizedBox.shrink();
                return _DoppioDaily(gioco: g, monete: n, doppio: false);
              }),
          if (e.definizione.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Text(e.definizione, textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 15, height: 1.4, color: kTesto, fontStyle: FontStyle.italic)),
          ),
          ],
          if (e.spiegazioni.isNotEmpty) PercheIndizi(enigma: e, usati: p.indiziUsati, aperto: !p.risolta),
          if (_statisticheDifficolta(g.difficoltaVere[e.parolaItaliana]) case final descrizione?) ...[
            const SizedBox(height: 6),
            Text(descrizione,
                textAlign: TextAlign.center,
                style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          ],
          if (p.tentativi.length > 1)
            Theme(data: Theme.of(context).copyWith(dividerColor: Colors.transparent), child: ExpansionTile(
              tilePadding: const EdgeInsets.symmetric(horizontal: 4),
              iconColor: kOroChiaro, collapsedIconColor: kOroChiaro,
              title: Text(tr('Andamento dell’affinità'), style: const TextStyle(color: kOroChiaro, fontSize: 15)),
              children: [Semantics(
                label: percorso.map(formattaPct).join(', '),
                child: SizedBox(height: 96, width: double.infinity,
                  child: CustomPaint(painter: MappaTentativi(percorso))),
              )],
            )),
          if (!p.risolta && p.tentativi.isNotEmpty) _Spiegazione(p: p, g: g),
          const SizedBox(height: 10),
          // Il Daily si chiude anche dopo la rivelazione immediata. Mantieni
          // i due pulsanti facoltativi senza sollecitare un giudizio.
          if (p.tentativi.isNotEmpty || p.modo == Modo.daily)
            VotoEnigma(gioco: g, enigma: e, domanda: p.tentativi.isNotEmpty),
          // idea 6: sfida un amico su questo stesso enigma (link con il codice)
          Builder(
            builder: (b) => TextButton.icon(
              onPressed: () => condividi(b,
                  tr('Ti sfido su Allusive! Trova la parola nascosta di questo enigma{testo}: {e}', {'testo': p.risolta ? tr(' (io ce l\'ho fatta con {indiziUsati} indizi)', {'indiziUsati': p.indiziUsati}) : '', 'e': _linkSfida(p, g)}), immagine: () => cartolinaPartita(percorso, p.indiziUsati, p.risolta)),
              icon: const Icon(Icons.ios_share, color: kOroChiaro, size: 18),
              label: Text(tr('Sfida un amico su questo enigma'), style: TextStyle(color: kOroChiaro)),
            ),
          ),
          const SizedBox(height: 10),
          _Racconto(p: p, g: g),
          if (p.modo == Modo.daily) _ClassificaDaily(p: p, g: g),
          const SizedBox(height: 12),
          Wrap(alignment: WrapAlignment.spaceEvenly, spacing: 12, runSpacing: 8, children: [
            if (p.comboMassima >= 2) _Dato(tr('Combo'), '×${p.comboMassima + 1}'),
          ]),

          if (r.scudiUsati > 0) ...[
            const SizedBox(height: 8),
            Text(tr('🛡 {testo} la tua serie Daily: {serieDaily} giorni!', {'testo': r.scudiUsati == 1 ? tr('Uno scudo ha salvato') : tr('{scudiUsati} scudi hanno salvato', {'scudiUsati': r.scudiUsati}), 'serieDaily': g.progressi.serieDaily}),
                textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFB566), fontSize: 13.5, fontWeight: FontWeight.w600)),
          ],
          // salvaserie: la serie si era fermata, ma i giorni saltati si recuperano gratis dall'Archivio Daily
          if (r.seriePersa > 0) ...[
            const SizedBox(height: 8),
            Text(
                r.daRecuperare == 1
                    ? tr('🛡 La tua serie di {serie} giorni si era fermata: recupera il giorno saltato dall’Archivio Daily e riprende da lì.', {'serie': r.seriePersa})
                    : tr('🛡 La tua serie di {serie} giorni si era fermata: recupera i {n} giorni saltati dall’Archivio Daily e riprende da lì.', {'serie': r.seriePersa, 'n': r.daRecuperare}),
                textAlign: TextAlign.center, style: const TextStyle(color: Color(0xFFFFB566), fontSize: 13.5, fontWeight: FontWeight.w600)),
            TextButton(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SchermataArchivioDaily(gioco: g))),
              child: Text(tr('Salva la serie'))),
          ],
          const SizedBox(height: 8),
          ValueListenableBuilder<int>(
            valueListenable: g.progressi.saldo,
            builder: (_, monete, __) => Text.rich(
            TextSpan(children: [
              TextSpan(text: tr('Abilità enigmi {livelloOnesto} ', {'livelloOnesto': g.progressi.livelloOnesto})),
              if (r.deltaElo != 0)
                TextSpan(
                    text: '(${r.deltaElo > 0 ? '+' : ''}${r.deltaElo})',
                    style: TextStyle(color: r.deltaElo > 0 ? const Color(0xFF7BE0A0) : const Color(0xFFFF8A8A), fontWeight: FontWeight.w700)),
              TextSpan(text: tr(' · {grado} · {monete} monete', {'grado': g.progressi.grado, 'monete': monete})),
            ]),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kSmorto, fontSize: 13),
          )),
          if (r.provaSbloccata)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(tr('Hai sbloccato la prova per diventare {prossimoGrado}: la trovi in Home.', {'prossimoGrado': g.progressi.prossimoGrado}),
                  textAlign: TextAlign.center, style: const TextStyle(color: kOro, fontSize: 13.5, fontWeight: FontWeight.w700)),
            ),

        ]),
          ),
        ),
        ),
      ),
    );
  }
}

/// Parola, stelle e progressi restano nello stesso campo visivo anche
/// quando il resto del resoconto supera l’altezza del telefono.
class _QuadroEsito extends StatelessWidget {
  final Partita p;
  final Gioco g;
  final bool anima, compatto, nuovoLivello;
  final int stelle;
  final String? regola;
  final int? esperienza;
  final Impresa? impresa;
  final String? traguardo;
  final bool eclissi;
  const _QuadroEsito({this.impresa, this.traguardo, required this.eclissi, required this.p, required this.g, required this.anima,
    required this.stelle, required this.regola, required this.esperienza, required this.compatto, required this.nuovoLivello});

  @override
  Widget build(BuildContext context) {
    // Celestial: la parola in serif grande con l'iniziale maiuscola, come nel prototipo («Faro»)
    final grezza = p.enigma.parola;
    final parola = grezza.isEmpty ? grezza : grezza[0].toUpperCase() + grezza.substring(1);
    final accento = p.risolta ? kOroChiaro : const Color(0xFFB7EBFF);
    final tinta = p.risolta ? sceltaCosmetica(g.progressi, 'vittorie')?.colore : null;
    final stile = serif(compatto ? 36 : 46, spacing: -.01, color: tinta == null ? accento : Color.lerp(tinta, Colors.white, .6)!).copyWith(
      shadows: [const Shadow(color: kInchiostro, blurRadius: 8),
        if (tinta != null) Shadow(color: tinta.withValues(alpha: .75), blurRadius: 12)]);
    final dati = [
      _Dato(tr('Tentativi'), '${p.tentativi.length}'),
      _Dato(tr('Indizi usati'), '${p.indiziUsati}/${p.indiziTotali}'),
      if ((esperienza ?? 0) > 0)
        _Dato(tr('Punti esperienza'), '+$esperienza')
      else if (!p.risolta && esperienza != null)
        _Dato(tr('Punteggio'), '0'),
    ];
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.risolta ? kBordoOro : const Color(0x7070B3D4)),
        image: DecorationImage(
          image: AssetImage(p.risolta ? 'assets/grafica/sfondi/sfondo_aurora.jpg' : kImgNebulosa),
          fit: BoxFit.cover, alignment: const Alignment(0, -.35),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(children: [
        // Le scintille restano nella scena, dietro parola e numeri.
        if (p.risolta && anima)
          Positioned.fill(child: EffettoVittoriaAnimato.di(
            cosmetico('effetti', g.progressi.effetto), centroY: .38)),
        // Sul primo indizio la corona sostituisce il gesto ordinario. Lasciamo
        // la precedenza ai record e alle soluzioni all'ultimo secondo.
        if (eclissi && (impresa == null || impresa == Impresa.eclissi || impresa == Impresa.rinascita))
          const Positioned.fill(child: LuceTrionfo(Trionfo.eclissi))
        else if (impresa case final tipo?) Positioned.fill(child: GestoVittoria(tipo)),
        Container(
        margin: const EdgeInsets.all(1),
        padding: compatto ? const EdgeInsets.all(7) : const EdgeInsets.fromLTRB(8, 13, 8, 12),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(15),
          gradient: const LinearGradient(
            begin: Alignment.topCenter, end: Alignment.bottomCenter,
            colors: [Color(0x55111026), Color(0x30111026), Color(0xC80D1025), Color(0xF20D1025)],
            stops: [0, .4, .78, 1],
          ),
        ),
        child: Column(children: [
          SizedBox(height: compatto ? 4 : 18),
          DidascaliaCeleste(p.risolta ? tr('Hai trovato la parola') : tr('La parola era'), dimensione: 10.5),
          const SizedBox(height: 6),
          Stack(alignment: Alignment.center, children: [
            if (p.risolta) const Positioned.fill(child: AuroraEsito()),
            SizedBox(width: double.infinity, child:
              FaseEsito(
                inizio: .05, fine: .24,
                builder: (_, fase, child) {
                  final luce = Curves.easeOutCubic.transform(fase);
                  return Opacity(opacity: .32 + .68 * luce,
                    child: Transform.translate(offset: Offset(0, 4 * (1 - luce)), child: child));
                },
                child: Semantics(header: true, child:
                    Text(parola, textAlign: TextAlign.center, style: stile)),
              ),
            ),
          ]),
          Padding(padding: const EdgeInsets.only(top: 2, bottom: 6), child: Text(
            p.risolta
                ? traguardo ?? trN(p.tentativi.length, 'Hai risolto l’enigma con {n} tentativo.', 'Hai risolto l’enigma con {n} tentativi.')
                : tr('La prossima è tua: riprova con un nuovo enigma.'),
            textAlign: TextAlign.center,
            style: TextStyle(color: traguardo == null ? const Color(0xFFEDEFFF) : kOroChiaro,
                fontSize: 14.5, fontWeight: traguardo == null ? null : FontWeight.w600,
                shadows: const [Shadow(color: kInchiostro, blurRadius: 6)]))),
          if (p.risolta) ...[
            Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12, children: [
                _StelleVittoria(stelle: stelle, anima: anima),
                if (esperienza != null)
                  Text(tr('{n} punti', {'n': p.punti}), style: serif(17, color: kOroTitolo, spacing: 0)),
              ]),
            if (regola != null)
              Text(regola!, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: kSmorto)),
          ],
          if ((esperienza ?? 0) > 0)
            ProgressoEsito(progressi: g.progressi, guadagno: esperienza!, nuovoLivello: nuovoLivello, anima: anima)
          else
            const Divider(color: kBordoOro, height: 18, indent: 12, endIndent: 12),
          LayoutBuilder(builder: (context, box) {
            final larga = box.maxWidth / dati.length >= MediaQuery.textScalerOf(context).scale(74);
            if (!larga) {
              return Wrap(alignment: WrapAlignment.center, spacing: 16, runSpacing: 6, children: dati);
            }
            return Row(crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (indice, dato) in dati.indexed) ...[
                  if (indice != 0)
                    Container(
                      width: 1, height: 36,
                      decoration: BoxDecoration(gradient: LinearGradient(
                        begin: Alignment.topCenter, end: Alignment.bottomCenter,
                        colors: [accento.withValues(alpha: 0), accento.withValues(alpha: .5),
                          accento.withValues(alpha: 0)],
                      )),
                    ),
                  Expanded(child: dato),
                ],
              ]);
          }),
        ]),
        ),
        ]),
      ),
    );
  }
}

/// Le stelle si accendono in sequenza sul ritmo della vittoria.
/// Il risultato è letto per intero anche durante l'animazione.
class _StelleVittoria extends StatelessWidget {
  final int stelle;
  final bool anima;
  const _StelleVittoria({required this.stelle, required this.anima});

  @override
  Widget build(BuildContext context) => Semantics(
    label: trN(stelle, '{n} stella', '{n} stelle'),
    excludeSemantics: true,
    child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [
      for (var i = 0; i < 3; i++)
        FaseEsito(
          inizio: .19 + .085 * i, fine: .32 + .085 * i,
          anima: anima && i < stelle,
          builder: (_, t, child) => Transform.scale(
            scale: .65 + .35 * Curves.easeOutCubic.transform(t),
            child: DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: i < stelle ? [BoxShadow(
                    color: kOro.withValues(alpha: .17 * t), blurRadius: 13,
                    spreadRadius: 2)] : null,
              ),
              child: child,
            ),
          ),
          child: IconaRicompensa(Bottino.stella, lato: i == 1 ? 40 : 34, spenta: i >= stelle, protagonista: i == 1 && stelle >= 2,
              ripiego: i < stelle ? Icons.star_rounded : Icons.star_outline_rounded, colore: kOro),
        ),
    ])),
  );
}

/// L'esito arriva con la risposta della partita. Nessuna seconda richiesta
/// di classifica e nessun punto presunto se il telefono è offline.
class RisultatoLega extends StatelessWidget {
  final Future<EsitoLega?> ricevuta;
  const RisultatoLega(this.ricevuta, {super.key});

  @override
  Widget build(BuildContext context) => FutureBuilder<EsitoLega?>(
    future: ricevuta,
    builder: (_, stato) {
      final r = stato.data;
      if (stato.connectionState != ConnectionState.done || r == null) {
        return const SizedBox.shrink();
      }
      final prima = r.posizionePrima, dopo = r.posizioneDopo;
      final sale = prima != null && dopo != null && dopo < prima;
      final punti = r.guadagno == 0 ? tr('Nessun punto di Lega') :
          tr('Lega · +{n} punti', {'n': r.guadagno});
      String posto(int n) => etichettaPosizione(n, Lingua.codice.value);
      return Semantics(
        liveRegion: true, excludeSemantics: true,
        label: [
          punti,
          if (dopo != null) tr('Posizione {n}', {'n': dopo}),
          if (sale) trN(prima - dopo, 'Un posto guadagnato', '{n} posti guadagnati'),
        ].join('. '),
        child: Padding(
          padding: const EdgeInsets.only(top: 7),
          child: Wrap(alignment: WrapAlignment.center, crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10, runSpacing: 4, children: [
              Text(punti, textAlign: TextAlign.center, style: TextStyle(
                color: r.guadagno == 0 ? kSmorto : kOroChiaro, fontSize: 13, fontWeight: FontWeight.w700)),
              if (dopo != null) Row(mainAxisSize: MainAxisSize.min, children: [
                if (sale) ...[
                  Text(posto(prima), style: const TextStyle(fontSize: 13, color: kSmorto)),
                  const Padding(padding: EdgeInsets.symmetric(horizontal: 4),
                    child: Icon(Icons.trending_up_rounded, size: 17, color: kCiano)),
                ] else ...[
                  const Icon(Icons.leaderboard_rounded, size: 15, color: kCiano),
                  const SizedBox(width: 4),
                ],
                Text(posto(dopo), style: const TextStyle(color: kCiano, fontWeight: FontWeight.w800, fontSize: 14)),
              ]),
            ]),
        ),
      );
    },
  );
}

/// La richiesta è partita con il salvataggio della partita. Ricostruire
/// la schermata non riaccredita nulla, neppure dopo un errore di rete.
class PremioMonetePartita extends StatelessWidget {
  final Ricompensa premio;
  final bool anima;
  const PremioMonetePartita({super.key, required this.premio, required this.anima});

  @override
  Widget build(BuildContext context) => FutureBuilder<AccreditiPartita>(
    future: premio.conferma,
    builder: (_, snapshot) {
      final ricevuta = snapshot.connectionState == ConnectionState.done ? snapshot.data : null;
      final stima = premio.conferma != null &&
          (ricevuta?.partita == null || ricevuta?.daily == null || ricevuta?.livello == null);
      final daily = ricevuta?.daily ?? premio.bonusDaily;
      final livello = ricevuta?.livello ?? premio.bonusLivello;
      final totale = (ricevuta?.partita ?? premio.monete) + daily + livello;
      final rinviate = ricevuta?.dettaglio?.accantonate ?? 0;
      final incluse = ricevuta?.dettaglio?.recuperate ?? 0;
      if (totale == 0 && premio.totale == 0 && rinviate == 0) return const SizedBox.shrink();
      const stile = TextStyle(color: kOroChiaro, fontSize: 13);
      final saldo = Container(
        margin: const EdgeInsets.only(top: 10),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(borderRadius: BorderRadius.circular(99), color: const Color(0x20E9C88D)),
        child: totale == 0
            ? Text(tr('Nessuna moneta accreditata'), style: stile)
            : Row(mainAxisSize: MainAxisSize.min, children: [
                MoneteEsito(totale, anima: anima && !stima),
                Flexible(child: Text(
                  tr('  monete{testo}{testo2}', {
                    'testo': daily > 0 ? tr(' · bonus Daily {bonusDaily}', {'bonusDaily': daily}) : '',
                    'testo2': livello > 0 ? tr(' · nuovo livello!') : '',
                  }) + (stima ? " · ${tr('Stima')}" : ''),
                  style: stile)),
              ]),
      );
      if (rinviate == 0 && incluse == 0) return saldo;
      return Column(mainAxisSize: MainAxisSize.min, children: [
        if (totale != 0 || rinviate == 0) saldo,
        if (rinviate > 0) Text(tr('Tetto giornaliero. Monete messe da parte: {n}. Recuperale da domani risolvendo di nuovo enigmi già vinti.', {'n': rinviate}),
            style: stile, textAlign: TextAlign.center),
        if (incluse > 0) Text(tr('Monete recuperate incluse nel totale: {n}', {'n': incluse}),
            style: stile, textAlign: TextAlign.center),
      ]);
    },
  );
}

String messaggioVideoDaily(int previsti, int? accreditati) {
  if (accreditati == 0) return tr('Nessuna moneta accreditata');
  final n = accreditati ?? previsti;
  final importo = "+${trN(n, '{n} moneta', '{n} monete')}";
  return accreditati == null ? "${tr('Stima')} · $importo" : importo;
}

class _DoppioDaily extends StatefulWidget {
  final Gioco gioco;
  final int monete;
  final bool doppio;
  const _DoppioDaily({required this.gioco, required this.monete, required this.doppio});
  static const chiave = 'pub-doppio-daily';
  @override
  State<_DoppioDaily> createState() => _DoppioDailyState();
}

class _DoppioDailyState extends State<_DoppioDaily> {
  bool _occupato = false;
  @override
  Widget build(BuildContext context) {
    final g = widget.gioco;
    final monete = widget.monete;
    final doppio = widget.doppio;
    final oggi = Progressi.giorno(DateTime.now());
    if (kIsWeb || !g.pubblicita.regole.value.premioDoppioDaily || g.prefs.getString(_DoppioDaily.chiave) == oggi || !g.videoDisponibile) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OutlinedButton.icon(
        onPressed: _occupato ? null : () async {
          if (_occupato) return;
          setState(() => _occupato = true);
          final sessione = g.account.token;
          var ok = false;
          int? accreditati;
          try {
            try {
              ok = await g.guardaVideoPremio();
            } catch (_) {
              // Il lettore può interrompersi senza restituire un esito.
            }
            if (g.account.token != sessione) return;
            if (ok) {
              await g.prefs.setString(_DoppioDaily.chiave, oggi);
              if (g.account.token != sessione) return;
              accreditati = await g.progressi.riscuotiVideoDaily(monete,
                  saldoServer: g.account.economiaAttiva && g.account.registrato);
            }
          } finally {
            if (mounted) setState(() => _occupato = false);
          }
          if (!mounted || g.account.token != sessione) return;
          if ((accreditati ?? 0) > 0) Effetti.suono('moneta');
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(ok ? messaggioVideoDaily(monete, accreditati) : tr('Nessun video disponibile in questo momento, riprova tra poco.')),
              backgroundColor: const Color(0xFF141832)));
        },
        icon: const Icon(Icons.play_circle_outline),
        label: Text(doppio
            ? tr('Raddoppia le monete con un video (+{n})', {'n': monete})
            : tr('Guarda un video · +{n} monete', {'n': monete})),
      ),
    );
  }
}

class _ForzierePartita extends StatefulWidget {
  final Gioco gioco;
  const _ForzierePartita({required this.gioco});
  @override
  State<_ForzierePartita> createState() => _ForzierePartitaState();
}

class _ForzierePartitaState extends State<_ForzierePartita> {
  bool _occupato = false;
  @override
  Widget build(BuildContext context) {
    final oggi = Progressi.giorno(DateTime.now());
    if (widget.gioco.progressi.forziereGiorno == oggi) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: OutlinedButton.icon(
        onPressed: _occupato ? null : () async {
          if (_occupato) return;
          setState(() => _occupato = true);
          try {
            await apriForziere(context, widget.gioco);
          } finally {
            if (mounted) setState(() => _occupato = false);
          }
        },
        icon: const Icon(Icons.card_giftcard_rounded),
        label: Text(_occupato ? tr('Apertura…') : tr('Apri il forziere del giorno')),
      ),
    );
  }
}

class _Spiegazione extends StatelessWidget {
  final Partita p;
  final Gioco g;
  const _Spiegazione({required this.p, required this.g});
  @override
  Widget build(BuildContext context) {
    final migliore = p.tentativi.reduce((a, b) => a.percentuale >= b.percentuale ? a : b);
    final ponte = g.sasd.ponte(migliore.parola, p.enigma.parola, escludi: {for (final t in p.tentativi) t.parola});
    final pct = formattaPct(migliore.percentuale);
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Text.rich(
        TextSpan(children: [
          const TextSpan(text: 'MIRA  ', style: TextStyle(color: kOro, fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w800)),
          TextSpan(
              text: ponte == null
                  ? tr('Ti sei fermato a «{parola}» ({pct}): eri sulla strada, mancava l\'ultimo passo.', {'parola': migliore.parola, 'pct': pct})
                  : tr('Ti sei fermato a «{parola}» ({pct}). Da lì la strada passava per «{ponte}».', {'parola': migliore.parola, 'pct': pct, 'ponte': ponte})),
        ]),
        textAlign: TextAlign.center,
        style: const TextStyle(color: kTesto, fontSize: 14.5, fontStyle: FontStyle.italic, height: 1.35),
      ),
    );
  }
}

/// «Perché questi indizi?»: una riga per indizio che spiega il legame con la parola.
/// Così anche chi perde capisce che l'enigma era giusto, e impara qualcosa.
/// Si apre da solo se la partita è persa; gli indizi non visti sono segnati.
class PercheIndizi extends StatelessWidget {
  final Enigma enigma;
  final int usati;
  final bool aperto;
  const PercheIndizi({super.key, required this.enigma, required this.usati, this.aperto = false});

  @override
  Widget build(BuildContext context) {
    final e = enigma;
    final n = e.indizi.length < e.spiegazioni.length ? e.indizi.length : e.spiegazioni.length;
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: aperto,
        tilePadding: const EdgeInsets.symmetric(horizontal: 4),
        childrenPadding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
        iconColor: kOroChiaro,
        collapsedIconColor: kOroChiaro,
        title: Text(tr('Perché questi indizi?'), style: TextStyle(color: kOroChiaro, fontSize: 15)),
        children: [
          for (var i = 0; i < n; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Container(
                  constraints: const BoxConstraints(minWidth: 24, minHeight: 24),
                  padding: const EdgeInsets.all(4),
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(right: 10, top: 1),
                  decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: i < usati ? kOro : kSmorto)),
                  child: Text('${i + 1}', style: TextStyle(color: i < usati ? kOro : kSmorto, fontSize: 12, fontWeight: FontWeight.w700)),
                ),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(e.indizi[i] + (i < usati ? '' : tr('  · non visto')),
                        style: TextStyle(color: i < usati ? kTesto : kSmorto, fontSize: 13.5, fontStyle: FontStyle.italic, height: 1.3)),
                    const SizedBox(height: 3),
                    Text(e.spiegazioni[i], style: const TextStyle(color: kTesto, fontSize: 14.5, height: 1.35)),
                  ]),
                ),
              ]),
            ),
        ],
      ),
    );
  }
}

/// Idea 80: il risultato del Daily va al server, che lo controlla e dice la posizione di oggi.
class _ClassificaDaily extends StatefulWidget {
  final Partita p;
  final Gioco g;
  const _ClassificaDaily({required this.p, required this.g});
  @override
  State<_ClassificaDaily> createState() => _ClassificaDailyState();
}

class _ClassificaDailyState extends State<_ClassificaDaily> {
  final _giorno = dataRoma(DateTime.now());
  late Future<Map<String, dynamic>?> _esito = widget.g.esitoDaily(widget.p);
  bool _scaduta = false;

  void _riprova() {
    // La classifica registra il primo esito del giorno. Mai reinviare ieri per oggi.
    if (dataRoma(DateTime.now()) != _giorno) {
      setState(() => _scaduta = true);
      return;
    }
    setState(() { _esito = widget.g.esitoDaily(widget.p); });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, dynamic>?>(
        future: _esito,
        builder: (_, s) {
          if (s.connectionState != ConnectionState.done) {
            return Text(tr('Caricamento…'), style: const TextStyle(color: kTesto));
          }
          if (_scaduta) return Text(tr('Riprova domani'), style: const TextStyle(color: kTesto));
          final j = s.data;
          if (j == null || j['su'] is! int) {
            return ErroreCaricamento("${tr('Classifica')} · ${tr('Errore del server.')}", riprova: _riprova);
          }
          final pos = j['posizione'], su = j['su'];
          final totale = int.tryParse('$su') ?? 0;
          final righe = j['primi'];
          final primi = righe is List
              ? righe.whereType<Map>().where((x) => x['chi'] is String && (x['chi'] as String).trim().isNotEmpty).take(3).toList()
              : const <Map>[];
          String risultato(Map r) {
            if (r['risolta'] != true) return tr('non trovata');
            final indizi = r['indizi'], tentativi = r['tentativi'];
            final extra = r['extra'];
            return extra is int && extra > 0
                ? tr('{indizi} indizi, {extra} extra, {tentativi} tentativi',
                    {'indizi': indizi, 'extra': extra, 'tentativi': tentativi})
                : tr('{indizi} indizi, {tentativi} tentativi',
                    {'indizi': indizi, 'tentativi': tentativi});
          }
          final sospetto = j['sospetto'];
          return Container(
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: const Color(0xFF141832),
              border: Border.all(color: kCiano.withValues(alpha: .5)),
            ),
            child: Column(children: [
              Text(
                  sospetto is String && sospetto.isNotEmpty
                      ? tr('Risultato non in classifica: {sospetto}', {'sospetto': j['sospetto']})
                      : pos == null
                          ? trN(totale, 'Classifica del Daily: {su} giocatore oggi', 'Classifica del Daily: {su} giocatori oggi', {'su': Lingua.numero(totale)})
                          : tr('Oggi sei {pos}° su {su}{testo}', {'pos': pos, 'su': su, 'testo': j['ripetuta'] == true ? tr(' (conta la prima partita)') : ''}),
                  style: const TextStyle(color: kCiano, fontSize: 14, fontWeight: FontWeight.w700)),
              for (var i = 0; i < primi.length && i < 3; i++)
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                      tr('{i}. {chi} · {testo}', {
                        'i': primi[i]['posto'] ?? i + 1,
                        'chi': primi[i]['chi'],
                        'testo': risultato(primi[i]),
                      }),
                      style: const TextStyle(color: kSmorto, fontSize: 12.5)),
                ),
            ]),
          );
        },
      );
}

class _Dato extends StatelessWidget {
  final String etichetta, valore;
  const _Dato(this.etichetta, this.valore);
  @override
  Widget build(BuildContext context) => Semantics(
    label: '$etichetta, $valore',
    excludeSemantics: true,
    child: Column(children: [
      Text(valore, style: serif(19, color: kOroTitolo, spacing: 0).copyWith(
        fontFeatures: const [FontFeature.liningFigures(), FontFeature.tabularFigures()])),
      Text(etichetta, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: kSmorto)),
    ]),
  );
}

/// Idea 9: due righe su come hai ragionato. Subito quelle del gioco, poi (se il pod è acceso)
/// quelle scritte da Mira. Si possono condividere senza svelare la parola.
class _Racconto extends StatefulWidget {
  final Partita p;
  final Gioco g;
  const _Racconto({required this.p, required this.g});
  @override
  State<_Racconto> createState() => _RaccontoState();
}

class _RaccontoState extends State<_Racconto> {
  // racconto scritto dal gioco con i dati veri della partita: Mira qui inventava frasi senza senso
  late final String _testo = _locale();

  /// Una riga di Mira, ogni tanto e solo se ha senso (vedi _chiediAehtra).
  String? _aehtra;
  static int _partite = 0;

  Partita get p => widget.p;

  String _pct(double x) => formattaPct(x);

  String _locale() {
    final t = p.tentativi;
    final w = p.enigma.parola;
    if (t.isEmpty) return tr('Questa volta «{w}» è rimasta nell\'ombra: nessun tentativo.', {'w': w});
    final primo = t.first;
    final chiave = tappeCostellazione(t).where((v) => v.titolo == 'Svolta').firstOrNull?.tentativo;
    if (!p.risolta) {
      final migliore = p.classifica.first;
      return tr('Hai girato intorno a «{w}»: il tentativo più vicino è stato «{parola}» ({percentuale}). La prossima volta parti da lì.', {'w': w, 'parola': migliore.parola, 'percentuale': _pct(migliore.percentuale)});
    }
    if (t.length == 1) return tr('Un colpo solo: hai letto {testo} e sei andato dritto a «{w}».', {'testo': p.indiziUsati == 1 ? tr('il primo indizio') : tr('{n} indizi', {'n': p.indiziUsati}), 'w': w});
    return tr('Sei partito da «{parola}» ({percentuale}){testo}, e in {t} tentativi con {indiziUsati} indizi hai trovato «{w}».', {'parola': primo.parola, 'percentuale': _pct(primo.percentuale), 'testo': chiave != null ? tr(', poi «{parola}» ti ha fatto salire al {percentuale}', {'parola': chiave.parola, 'percentuale': _pct(chiave.percentuale)}) : '', 't': t.length, 'indiziUsati': p.indiziUsati, 'w': w});
  }

  @override
  void initState() {
    super.initState();
    _partite++;
    if (_partite % 3 == 0) _chiediAehtra();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) annunciaTrofei(context, widget.g.progressi);

    });
  }

  /// Mira commenta in poche parole il tentativo migliore: domanda chiusa, risposta corta,
  /// e la riga si mostra solo se cita davvero una parola del giocatore e non si ripete.
  Future<void> _chiediAehtra() async {
    final a = widget.g.aehtra;
    if (!a.forseAccesa || p.tentativi.length < 2) return;
    final provate = [for (final t in p.classifica) if (t.percentuale < 100) t];
    if (provate.isEmpty) return;
    final m = provate.first;
    final r = await a.chiedi(
      tr('La parola segreta era «{parola}». Il giocatore ci si è avvicinato con «{parola2}». In una frase di al massimo 12 parole, spiega che legame c\'è tra «{parola2}» e «{parola}». Esempio: «faro» e «candela» → Entrambi fanno luce nel buio, uno per le navi. Rispondi solo con la frase.', {'parola': p.enigma.parola, 'parola2': m.parola}),
      massimo: 40,
      temperatura: .3,
      attesa: const Duration(seconds: 6),
    );
    if (r == null || !mounted) return;
    final f = r.split('\n').first.replaceAll(RegExp(r'^.*→'), '').replaceAll(RegExp(r'^[«"\s]+|[»"\s]+$'), '').trim();
    final parole = f.toLowerCase().split(RegExp(r"[^a-zàèéìòù']+")).where((x) => x.isNotEmpty).toList();
    final trigrammi = <String>{};
    var ripete = false;
    for (var i = 0; i + 2 < parole.length; i++) {
      if (!trigrammi.add('${parole[i]} ${parole[i + 1]} ${parole[i + 2]}')) ripete = true;
    }
    if (ripete || parole.length < 4 || parole.length > 16 || !AehtraGioco.pulito(f)) return;
    setState(() => _aehtra = testoDellaGuida(f[0].toUpperCase() + f.substring(1)));
  }

  /// Testo da condividere: la parola segreta viene nascosta per non rovinarla agli altri.
  String get _condiviso {
    if (p.modo == Modo.daily) {
      return percorsoDaily(
        risolta: p.risolta,
        valori: [for (final t in p.tentativi) t.percentuale.toDouble()],
        indizi: p.indiziUsati,
        link: _linkSfida(p, widget.g),
      );
    }
    final e = p.enigma;
    final t = oscuraSoluzione(_testo, {...e.forme, e.parola});
    final esito = p.risolta ? tr('✦ trovata in {tentativi} tentativi e {indiziUsati} indizi', {'tentativi': p.tentativi.length, 'indiziUsati': p.indiziUsati}) : tr('✦ non trovata');
    return tr('Allusive · {testo} {esito}\n\n{t}', {'testo': p.modo == Modo.daily ? tr('Daily') : tr('una parola'), 'esito': esito, 't': t});
  }

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: const Color(0x1A71E1F4),
          border: Border.all(color: kCiano.withValues(alpha: .45)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(tr('IL TUO PERCORSO'),
                  style: const TextStyle(color: kCiano, fontSize: Scala.minima, letterSpacing: 1.4, fontWeight: FontWeight.w700)),
              const SizedBox(height: 3),
              Text(_testo, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.35, fontStyle: FontStyle.italic)),
              if (_aehtra != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(tr('Mira: «{aehtra}»', {'aehtra': _aehtra}), style: const TextStyle(color: kCiano, fontSize: 13.5, height: 1.3)),
                ),
            ]),
          ),
          Builder(
            builder: (b) => IconButton(
              tooltip: "${tr('Condividi')} · ${tr('IL TUO PERCORSO')}",
              onPressed: () => condividi(b, _condiviso),
              icon: const Icon(Icons.ios_share, color: kCiano, size: 21),
            ),
          ),
        ]),
      );
}
