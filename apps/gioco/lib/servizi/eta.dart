import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../tema.dart';
import 'aspetto_remoto.dart';
import 'dati.dart';
import 'lingua.dart';

/// Fascia d'età del giocatore (13/12/2026).
///
/// Si chiede SOLO una fascia, mai la data o l'anno di nascita, una volta sola dopo la terza partita e solo
/// se l'interruttore admin «Domanda sull'età» (`funzioni.domanda_eta`) è acceso (spento di base).
/// Se il giocatore chiude la finestra senza rispondere non si chiede più; la fascia si cambia in Impostazioni.
///
/// A cosa serve: tono dei coach (Loki più morbido con i minorenni), difficoltà consigliata e conteggi
/// anonimi nel pannello admin. Mai per pubblicità o profilazione.
///
/// Dove sta:
/// - sul telefono, sempre: chiave [chiave] con uno dei valori di [FasciaEta.codice] ('sotto14', '14-17',
///   '18-24', '25-34', '35-44', '45+', 'nd'); chiave assente = mai risposto. I coach la leggono da qui.
/// - sull'account (server, /api/acc/eta), tranne «sotto14»: per i minori di 14 anni sul server arriva
///   solo +1/-1 per un contatore anonimo (in Italia il consenso per i loro dati spetta ai genitori).
enum FasciaEta {
  sotto14('sotto14'),
  da14a17('14-17'),
  da18a24('18-24'),
  da25a34('25-34'),
  da35a44('35-44'),
  da45('45+'),
  nonDetto('nd'),
  sconosciuta('');

  final String codice;
  const FasciaEta(this.codice);

  static FasciaEta daCodice(String? c) =>
      FasciaEta.values.firstWhere((f) => f.codice == c && f != FasciaEta.sconosciuta, orElse: () => FasciaEta.sconosciuta);

  /// Le scelte della finestra, nell'ordine in cui si vedono.
  static const scelte = [sotto14, da14a17, da18a24, da25a34, da35a44, da45];

  String get nome => switch (this) {
        sotto14 => tr('Meno di 14 anni'),
        da14a17 => tr('14-17 anni'),
        da18a24 => tr('18-24 anni'),
        da25a34 => tr('25-34 anni'),
        da35a44 => tr('35-44 anni'),
        da45 => tr('45 anni o più'),
        nonDetto => tr('Preferisco non dirlo'),
        sconosciuta => tr('Non indicata'),
      };

  /// true = minorenne, false = adulto, null = non si sa (non detto o mai risposto).
  bool? get minorenne => switch (this) {
        sotto14 || da14a17 => true,
        da18a24 || da25a34 || da35a44 || da45 => false,
        nonDetto || sconosciuta => null,
      };
}

class Eta {
  Eta._();

  /// Chiave sul telefono (letta anche dai coach): uno dei [FasciaEta.codice].
  static const chiave = 'allusive-fascia-eta';
  static const _chiesta = 'allusive-eta-chiesta';
  static const _daInviare = 'allusive-eta-da-inviare';
  static const _contoAnonimo = 'allusive-eta-conto-anonimo';
  static const _lettaDalServer = 'allusive-eta-letta';

  /// Partite giocate prima che compaia (una sola volta) la domanda.
  static const partitePerDomanda = 3;

  /// Interruttore admin: spento di base.
  static bool get attiva => AspettoRemoto.funzione('domanda_eta', ripiego: false);

  static FasciaEta fascia(SharedPreferences p) => FasciaEta.daCodice(p.getString(chiave));

  /// Per i coach: 'minore', 'adulto' oppure null (non detto o mai risposto).
  static String? categoria(SharedPreferences p) => switch (fascia(p).minorenne) {
        true => 'minore',
        false => 'adulto',
        null => null,
      };

  /// Vero se la domanda va fatta adesso: interruttore acceso, dalla terza partita, mai chiesta prima.
  static bool daChiedere(SharedPreferences p, int partite, {bool? accesa}) =>
      (accesa ?? attiva) && partite >= partitePerDomanda && !(p.getBool(_chiesta) ?? false) && !p.containsKey(chiave);

  /// Salva la scelta sul telefono e la manda al server (o la tiene da parte se non c'è rete o account).
  static Future<void> scegli(Gioco g, FasciaEta f) async {
    final p = g.prefs;
    final prima = fascia(p);
    await p.setBool(_chiesta, true);
    if (f == FasciaEta.sconosciuta) {
      await p.remove(chiave);
    } else {
      await p.setString(chiave, f.codice);
    }
    // contatore anonimo dei «meno di 14»: +1 entrando, -1 uscendo (una sola volta per telefono)
    final conto = p.getInt(_contoAnonimo) ?? 0;
    final deve = f == FasciaEta.sotto14 ? 1 : 0;
    final contato = (p.getBool('$_contoAnonimo-fatto') ?? false) ? 1 : 0;
    if (deve != contato) {
      await p.setInt(_contoAnonimo, conto + deve - contato);
      await p.setBool('$_contoAnonimo-fatto', deve == 1);
    }
    if (prima != f) await p.setBool(_daInviare, true);
    await sincronizza(g);
  }

  /// La finestra è stata chiusa senza rispondere: non si chiede più.
  static Future<void> rifiutata(SharedPreferences p) => p.setBool(_chiesta, true);

  /// Manda al server quello che manca (dopo la scelta, all'accesso o quando torna la rete).
  /// Con un account e nessuna fascia sul telefono, riprende quella salvata sull'account (telefono nuovo).
  static Future<void> sincronizza(Gioco g) async {
    final p = g.prefs, registrato = g.account.registrato;
    final conto = p.getInt(_contoAnonimo) ?? 0;
    final inviare = registrato && (p.getBool(_daInviare) ?? false);
    if (conto == 0 && !inviare) {
      if (registrato && !p.containsKey(chiave) && !(p.getBool(_lettaDalServer) ?? false)) {
        final (j, e) = await _chiama(g, null);
        if (e != null || j == null) return;
        await p.setBool(_lettaDalServer, true);
        final f = FasciaEta.daCodice(j['fascia']?.toString());
        if (f != FasciaEta.sconosciuta && f != FasciaEta.sotto14) {
          await p.setString(chiave, f.codice);
          await p.setBool(_chiesta, true);
        }
      }
      return;
    }
    final corpo = <String, dynamic>{
      if (conto != 0) 'conta': conto.sign,
      // «sotto14» non si salva sull'account: mandarlo serve solo a CANCELLARE una fascia vecchia
      if (inviare) 'fascia': p.getString(chiave),
    };
    final (_, e) = await _chiama(g, corpo);
    if (e != null) return;
    if (conto != 0) await p.setInt(_contoAnonimo, conto - conto.sign);
    if (inviare) await p.setBool(_daInviare, false);
    if ((p.getInt(_contoAnonimo) ?? 0) != 0) await sincronizza(g);
  }

  /// Per le prove: risposta del server al posto della chiamata vera (riceve il corpo, null = lettura).
  @visibleForTesting
  static Future<(Map<String, dynamic>?, String?)> Function(Map<String, dynamic>? corpo)? serverPerProva;

  static Future<(Map<String, dynamic>?, String?)> _chiama(Gioco g, Map<String, dynamic>? corpo) =>
      serverPerProva != null ? serverPerProva!(corpo) : g.account.acc('eta', corpo);

  /// Chiavi da spostare con l'account se due persone usano lo stesso telefono (vedi DatiAccount, PR 309).
  static const chiaviAccount = [chiave, _chiesta, _daInviare, _lettaDalServer];

  /// La finestra della domanda. Restituisce la scelta, oppure null se chiusa senza rispondere.
  static Future<FasciaEta?> chiedi(BuildContext context, Gioco g, {bool daImpostazioni = false}) async {
    final scelta = await showModalBottomSheet<FasciaEta>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FinestraEta(attuale: fascia(g.prefs), daImpostazioni: daImpostazioni),
    );
    if (scelta == null) {
      if (!daImpostazioni) await rifiutata(g.prefs);
      return null;
    }
    await scegli(g, scelta);
    return scelta;
  }
}

/// Riquadro con le fasce: un tocco e basta. In fondo «Preferisco non dirlo».
class FinestraEta extends StatelessWidget {
  final FasciaEta attuale;
  final bool daImpostazioni;
  const FinestraEta({super.key, this.attuale = FasciaEta.sconosciuta, this.daImpostazioni = false});

  Widget _scelta(BuildContext context, FasciaEta f) {
    final sel = f == attuale;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: sel ? const Color(0xFF2E2560) : const Color(0xFF1B1738),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: sel ? kOro : const Color(0xFF3F3578), width: sel ? 1.6 : 1),
        ),
        child: InkWell(
          key: ValueKey('eta-${f.codice}'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => Navigator.pop(context, f),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
            child: Row(children: [
              Expanded(child: Text(f.nome, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w700, fontSize: 15.5))),
              if (sel) const Icon(Icons.check_rounded, color: kOro, size: 20),
            ]),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Color(0xFF120F28),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: Color(0xFF6E5DB0))),
      ),
      padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + MediaQuery.of(context).viewPadding.bottom),
      child: SingleChildScrollView(
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Text(tr('Quanti anni hai?'), style: serif(22))),
            IconButton(
              key: const ValueKey('eta-chiudi'),
              tooltip: tr('Chiudi'),
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: kSmorto),
            ),
          ]),
          const SizedBox(height: 2),
          Text(
            tr('Basta la fascia, mai la data di nascita. I personaggi useranno il tono giusto con te e ti consiglieremo la difficoltà adatta. Non la usiamo per la pubblicità.'),
            style: const TextStyle(color: kSmorto, fontSize: 13.5, height: 1.35),
          ),
          const SizedBox(height: 14),
          for (final f in FasciaEta.scelte) _scelta(context, f),
          const SizedBox(height: 2),
          TextButton(
            key: const ValueKey('eta-nd'),
            onPressed: () => Navigator.pop(context, FasciaEta.nonDetto),
            child: Text(tr('Preferisco non dirlo'), style: TextStyle(color: attuale == FasciaEta.nonDetto ? kOro : kCiano, fontWeight: FontWeight.w700)),
          ),
          Text(
            daImpostazioni
                ? tr('Se hai meno di 14 anni la fascia resta solo su questo telefono.')
                : tr('Puoi cambiarla quando vuoi in Impostazioni. Se hai meno di 14 anni resta solo su questo telefono.'),
            textAlign: TextAlign.center,
            style: const TextStyle(color: kSmorto, fontSize: 11.5),
          ),
        ]),
      ),
    );
  }
}

/// Avviso «chiedi a un genitore» nella registrazione (13/12/2026), interruttore admin
/// «Avviso genitori nella registrazione» (`funzioni.avviso_genitori`, spento di base). Non blocca nulla:
/// - chi ha detto di avere meno di 14 anni vede un riquadro evidente;
/// - chi non ha risposto (o preferisce non dirlo) vede una riga breve sull'età minima;
/// - chi ha 14 anni o più non vede niente.
class AvvisoGenitori extends StatelessWidget {
  final SharedPreferences prefs;
  /// Per le prove: forza l'interruttore.
  final bool? acceso;
  const AvvisoGenitori({super.key, required this.prefs, this.acceso});

  static bool get attivo => AspettoRemoto.funzione('avviso_genitori', ripiego: false);

  @override
  Widget build(BuildContext context) {
    if (!(acceso ?? attivo)) return const SizedBox.shrink();
    final f = Eta.fascia(prefs);
    if (f == FasciaEta.sotto14) {
      return Container(
        key: const ValueKey('avviso-genitori'),
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
        decoration: BoxDecoration(
          color: const Color(0x332E2560),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kOro.withValues(alpha: .7)),
        ),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.family_restroom_rounded, color: kOro, size: 22),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              tr('Hai detto di avere meno di 14 anni: prima di creare un account chiedi a un genitore. Puoi sempre giocare come ospite, senza account.'),
              style: const TextStyle(color: kTesto, fontSize: 13.5, height: 1.35),
            ),
          ),
        ]),
      );
    }
    if (f.minorenne == false || f == FasciaEta.da14a17) return const SizedBox.shrink();
    return Padding(
      key: const ValueKey('avviso-genitori-breve'),
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        tr('Per creare un account servono almeno 14 anni (in alcuni paesi di più), oppure il permesso di un genitore.'),
        textAlign: TextAlign.center,
        style: const TextStyle(color: kSmorto, fontSize: 12.5, height: 1.3),
      ),
    );
  }
}
