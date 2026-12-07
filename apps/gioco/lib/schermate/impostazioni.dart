import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../servizi/dati.dart';
import '../servizi/effetti.dart';
import '../servizi/qualita_vfx.dart';
import '../servizi/notifiche.dart';
import '../tema.dart';
import '../servizi/tema_festa.dart';
import 'tutorial.dart';
import 'studio_vfx.dart';
import 'crediti.dart';
import '../servizi/diagnostica.dart';
import '../servizi/lingua.dart';
import '../widget/pannello_account.dart';

/// Idea 96, 76, 79: suoni, vibrazioni, musica ambient e la notifica giornaliera.
class SchermataImpostazioni extends StatefulWidget {
  final Gioco gioco;
  const SchermataImpostazioni({super.key, required this.gioco});
  @override
  State<SchermataImpostazioni> createState() => _SchermataImpostazioniState();
}

class _SchermataImpostazioniState extends State<SchermataImpostazioni> {
  late int? _ora = Notifiche.ora(widget.gioco.prefs);

  Widget _interruttore(String titolo, String testo, IconData icona, bool valore, ValueChanged<bool> cambia) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: const Color(0xFF1B1738),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF3F3578))),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
          value: valore,
          onChanged: cambia,
          activeColor: kOro,
          secondary: Icon(icona, color: kOro),
          title: Text(titolo, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
          subtitle: Text(testo, style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          ),
        ),
      );

  Future<void> _scegliOra() async {
    final scelta = await showModalBottomSheet<int>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: const EdgeInsets.all(10),
        child: Pannello(
          raggio: 20,
          child: ColonnaFinestra(children: [
            Text(tr('A che ora?'), style: serif(20)),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 8, alignment: WrapAlignment.center, children: [
              for (final h in [8, 9, 10, 12, 13, 15, 18, 19, 20, 21, 22])
                ChoiceChip(
                  label: Text('$h:00', style: const TextStyle(fontFamily: 'AffinitySans')),
                  selected: _ora == h,
                  selectedColor: kOro,
                  backgroundColor: const Color(0xFF1B1738),
                  labelStyle: TextStyle(color: _ora == h ? const Color(0xFF21132A) : kTesto),
                  onSelected: (_) => Navigator.pop(c, h),
                ),
            ]),
          ]),
        ),
      ),
    );
    if (scelta == null) return;
    final ok = await Notifiche.imposta(widget.gioco.prefs, scelta);
    if (!mounted) return;
    setState(() => _ora = ok ? scelta : null);
    if (!ok) {
      await Notifiche.imposta(widget.gioco.prefs, null);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Permesso negato: attiva le notifiche di Allusive nelle impostazioni del telefono.'))));
    }
  }

  /// Lingue (dicembre 2026): la lingua del gioco. All'inizio segue quella del telefono.
  Widget _lingua() => Material(
        color: const Color(0xFF1B1738),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF3F3578))),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          leading: const Icon(Icons.translate, color: kOro),
          title: Text(tr('Lingua'), style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
          // la lingua scelta sta sotto il titolo, non a destra: con nomi lunghi («Português (Brasil)»)
          // e testo grande la colonna del titolo restava larga una lettera (prova 320 pt, dicembre 2026)
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Lingua.nomi[Lingua.codice.value]!, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w600)),
            Text(
              Lingua.sceltaAMano ? tr('Menu, enigmi e parole in questa lingua') : tr('Come il telefono: menu, enigmi e parole in questa lingua'),
              style: const TextStyle(color: kSmorto, fontSize: 12.5)),
          ]),
          trailing: const Icon(Icons.chevron_right, color: kSmorto),
          onTap: _scegliLingua,
        ),
      );

  Future<void> _scegliLingua() async {
    final scelta = await showModalBottomSheet<String>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: const Color(0xFF15122E),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (c) => SafeArea(
        child: ColonnaFinestra(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 18, 20, 8), child: Text(tr('Lingua'), style: serif(20))),
          for (final l in Lingua.supportate)
            ListTile(
              title: Text(Lingua.nomi[l]!, style: const TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
              subtitle: Lingua.beta.contains(l) ? const Text('beta', style: TextStyle(color: kSmorto, fontSize: 12)) : null,
              trailing: l == Lingua.codice.value ? const Icon(Icons.check, color: kOro) : null,
              onTap: () => Navigator.pop(c, l),
            ),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (scelta == null || scelta == Lingua.codice.value) return;
    await Lingua.scegli(scelta);
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Cosmo(scena: 'carte',
          intensitaNebulosa: .14,
          child: SafeArea(
            child: ListView(padding: const EdgeInsets.fromLTRB(14, 4, 14, 24), children: [
              TestataScena(arte: 'osservatorio', child: Row(children: [
                IconButton(tooltip: tr('Indietro'), onPressed: () => Navigator.pop(context), icon: const Icon(Icons.arrow_back, color: kOroChiaro)),
                Expanded(child: Text(tr('Impostazioni'), style: serif(24))),
              ])),
              const SizedBox(height: 6),
              _lingua(),
              const SizedBox(height: 14),
              Text(tr('Account'), style: serif(18)),
              const SizedBox(height: 6),
              PannelloAccount(gioco: widget.gioco),
              const SizedBox(height: 10),
              Pannello(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('Qualità grafica'), style: serif(18)),
                const SizedBox(height: 6),
                Text(tr('Standard (consigliata): animazioni leggere a 30 fotogrammi al secondo. Eco: niente effetti animati, il telefono resta più fresco e la batteria dura di più (si accende da sola col Risparmio energetico o col telefono caldo). Ultra e Cinematic: 60 fotogrammi e più particelle, scaldano di più. Rispetta Riduci movimento del dispositivo.'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                const SizedBox(height: 8),
                ValueListenableBuilder<QualitaVfx>(
                  valueListenable: GraficaVfx.scelta,
                  builder: (context, q, _) => Wrap(spacing: 8, runSpacing: 4, children: [
                    for (final (valore, titolo) in [(QualitaVfx.eco, tr('Eco')), (QualitaVfx.standard, tr('Standard')), (QualitaVfx.ultra, tr('Ultra')), (QualitaVfx.cinematic, tr('Cinematic'))])
                      ChoiceChip(label: Text(titolo, style: const TextStyle(fontFamily: 'AffinitySans')), selected: q == valore, onSelected: (_) => GraficaVfx.imposta(valore)),
                  ]),
                ),
                ValueListenableBuilder<String?>(
                  valueListenable: GraficaVfx.protezione,
                  builder: (context, motivo, _) => motivo == null ? const SizedBox.shrink() : Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(tr('Adesso Allusive usa la grafica Eco perché {motivo}: torna alla tua scelta appena passa.', {'motivo': motivo}),
                      style: const TextStyle(color: kOroChiaro, fontSize: 12.5)),
                  ),
                ),
              ])),
              const SizedBox(height: 10),
              ListTile(leading: const Icon(Icons.auto_awesome, color: kOro), title: Text(tr('Studio VFX')), subtitle: Text(tr('Prova orbe, premi e personaggi')), trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const StudioVfx()))),
              const SizedBox(height: 10),
              _interruttore(tr('Temi delle feste'), tr('A Natale, Halloween e nelle altre feste la Home si veste a tema'), Icons.celebration_outlined, TemaFesta.acceso.value, (v) async {
                await TemaFesta.imposta(v);
                setState(() {});
              }),
              _interruttore(tr('Suoni'), tr('Tentativi, parola trovata, monete'), Icons.volume_up_outlined, Effetti.suoni, (v) async {
                await Effetti.imposta(suoni: v);
                if (v) Effetti.suono('trovata');
                setState(() {});
              }),
              _interruttore(tr('Vibrazioni'), tr('Leggera se lontano, media se vicino, doppia alla soluzione'), Icons.vibration, Effetti.vibrazioni, (v) async {
                await Effetti.imposta(vibrazioni: v);
                if (v) Effetti.provaVibrazioni();
                setState(() {});
              }),
              _interruttore(tr('Musica ambient'), tr('Cosmica, si scalda quando sei vicino alla parola'), Icons.music_note_outlined, Effetti.musica, (v) async {
                await Effetti.imposta(musica: v);
                setState(() {});
              }),
              Container(
                margin: const EdgeInsets.only(bottom: 10),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: BoxDecoration(
                    color: const Color(0xFF1B1738), borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFF3F3578))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Icon(Icons.nightlight_round, color: kOro),
                    SizedBox(width: 14),
                    Text(tr('Modalità notte'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600, fontSize: 16)),
                  ]),
                  Padding(
                    padding: EdgeInsets.only(left: 38, top: 2, bottom: 8),
                    child: Text(tr('Colori più caldi e meno luce blu, per giocare a letto'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(left: 38),
                    child: Wrap(spacing: 8, children: [
                      for (final (v, t) in [('spenta', tr('Spenta')), ('auto', tr('Dalle 22 alle 7')), ('accesa', tr('Sempre'))])
                        ChoiceChip(
                          label: Text(t, style: const TextStyle(fontFamily: 'AffinitySans')),
                          selected: Notte.modo.value == v,
                          selectedColor: kOro,
                          showCheckmark: false,
                          backgroundColor: const Color(0xFF221C45),
                          labelStyle: TextStyle(color: Notte.modo.value == v ? const Color(0xFF21132A) : kTesto),
                          onSelected: (_) async {
                            await Notte.imposta(v);
                            setState(() {});
                          },
                        ),
                    ]),
                  ),
                ]),
              ),
              if (!kIsWeb) Material(
                color: const Color(0xFF1B1738),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: const BorderSide(color: Color(0xFF3F3578))),
                clipBehavior: Clip.antiAlias,
                child: Column(children: [
                  SwitchListTile(
                    value: _ora != null,
                    activeColor: kOro,
                    secondary: const Icon(Icons.notifications_none, color: kOro),
                    title: Text(tr('Una notifica al giorno'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Solo una, per ricordarti il Daily'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                    onChanged: (v) async {
                      if (v) {
                        await _scegliOra();
                      } else {
                        await Notifiche.imposta(widget.gioco.prefs, null);
                        setState(() => _ora = null);
                      }
                    },
                  ),
                  if (_ora != null)
                    ListTile(
                      leading: const SizedBox(width: 24),
                      title: Text(tr('Alle {ora}:00', {'ora': _ora}), style: const TextStyle(color: kOroChiaro)),
                      trailing: Text(tr('Cambia'), style: TextStyle(color: kSmorto)),
                      onTap: _scegliOra,
                    ),
                ]),
              ),
              const SizedBox(height: 12),
              Material(
                color: const Color(0xFF1B1738),
                borderRadius: BorderRadius.circular(16),
                child: ListTile(
                  leading: const Icon(Icons.school_outlined, color: kOro),
                  title: Text(tr('Rivedi il tutorial con Surrexi'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => SchermataTutorial(gioco: widget.gioco))),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: const Color(0xFF1B1738),
                borderRadius: BorderRadius.circular(16),
                child: Column(children: [
                  ListTile(
                    leading: const Icon(Icons.campaign_outlined, color: kOro),
                    title: Text(tr('Preferenze sulla pubblicità'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Il consenso per i video con premio'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                    onTap: () async {
                      final p = widget.gioco.pubblicita;
                      if (await p.puoiCambiareConsenso()) {
                        await p.cambiaConsenso();
                      } else if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('Nel tuo paese non ci sono scelte da fare sulla pubblicità.'))));
                      }
                    },
                  ),
                  ListTile(
                    leading: const Icon(Icons.bug_report_outlined, color: kOro),
                    title: Text(tr('Segnala un problema'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Arriva direttamente agli sviluppatori'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                    onTap: () => segnalaProblema(context, widget.gioco, dove: 'Impostazioni'),
                  ),
                  ListTile(
                    leading: const Icon(Icons.privacy_tip_outlined, color: kOro),
                    title: Text(tr('Informativa privacy'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    onTap: () => launchUrl(Uri.parse('https://affinity.sascau1607.workers.dev/legale/privacy.html'), mode: LaunchMode.inAppBrowserView),
                  ),
                  ListTile(
                    leading: const Icon(Icons.gavel_outlined, color: kOro),
                    title: Text(tr('Termini d\'uso'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    onTap: () => launchUrl(Uri.parse('https://affinity.sascau1607.workers.dev/legale/termini.html'), mode: LaunchMode.inAppBrowserView),
                  ),
                  ListTile(
                    leading: const Icon(Icons.copyright_outlined, color: kOro),
                    title: Text(tr('Crediti e licenze'), style: TextStyle(color: kTesto, fontWeight: FontWeight.w600)),
                    subtitle: Text(tr('Dati, modelli e componenti usati da Allusive'), style: TextStyle(color: kSmorto, fontSize: 12.5)),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const SchermataCrediti())),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      );
}
