import 'package:flutter/material.dart';
import '../tema.dart';
import '../versione.dart';
import '../servizi/lingua.dart';

/// Crediti e licenze (rivisti l'8/12/2026): le attribuzioni richieste dalle licenze dei dati, dei modelli,
/// delle immagini e della musica, più l'elenco automatico delle licenze dei componenti Flutter.
/// Tenere allineato con CREDITI.txt e con le pagine legali (strumenti/legale/testi.py).
class SchermataCrediti extends StatelessWidget {
  const SchermataCrediti({super.key});

  static List<(String, String)> get voci => <(String, String)>[
    (tr("Musica e suoni"), tr("Musica originale composta per Allusive con i campioni strumentali di VSCO 2 Community Edition (Versilian Studios e collaboratori), CC0 1.0.")),
    (tr("Caratteri tipografici"), tr("DM Sans e Cormorant Garamond, SIL Open Font License 1.1.")),
    (tr("Parole in inglese, spagnolo, portoghese, francese e tedesco"), tr("Frequenze e vettori delle parole addestrati da noi con fastText (Facebook AI Research, licenza MIT) su testi della Leipzig Corpora Collection, CC BY. D. Goldhahn, T. Eckart, U. Quasthoff, «Building Large Monolingual Dictionaries at the Leipzig Corpora Collection: From 100 to 200 Languages», LREC 2012.")),
    (tr("Vettori delle parole italiane"), tr("Derivati dai vettori fastText cc.it.300 (Facebook AI Research), licenza CC BY-SA 3.0. I vettori italiani del gioco sono un’opera derivata distribuita con la stessa licenza.")),
    (tr("Dizionario, plurali e sinonimi"), tr("Wikizionario italiano (it.wiktionary.org), elaborato con wiktextract (Tatu Ylonen) e kaikki.org, licenza CC BY-SA 4.0. Il dizionario e le equivalenze tra parole del gioco sono opere derivate distribuite con la stessa licenza.")),
    (tr("Frasi usate per creare gli enigmi"), tr("SQuAD-it (Università di Roma Tor Vergata), CC BY-SA 4.0; frasi di Wikipedia in italiano dal dataset «dialettometro», CC BY-SA 4.0; Tatoeba (tatoeba.org), contributori di Tatoeba, CC BY 2.0 FR; UD Italian-MarkIT (Paccosi, Palmero Aprosio, Tonelli), CC BY 4.0.")),
    (tr("Relazioni tra le parole"), tr("MultiWordNet (Fondazione Bruno Kessler), CC BY 3.0; Princeton WordNet 3.0, licenza WordNet.")),
    (tr("Paesi, capitali e comuni"), tr("«countries» di mledoze, licenza ODbL 1.0; «comuni-italiani» di Michele Locati, dati ISTAT, licenza CC BY 4.0.")),
    (tr("Lessico di informatica"), tr("MDN Web Docs in italiano (CC BY-SA 2.5), corso di C (CC BY 4.0) e documentazione di progetti con licenze MIT, BSD e Apache 2.0.")),
    (firmaSurrexi, tr("Surrexi, la guida di Allusive, è basata su un modello linguistico della famiglia Qwen (© Alibaba Cloud, licenza Apache 2.0), modificato con un nostro ulteriore addestramento, e gira sui nostri server con llama.cpp (licenza MIT). Allusive non è affiliato né sponsorizzato da Alibaba Cloud.")),
    (tr("Immagini create con IA"), tr("Carte, sfondi, temi delle feste, premi e copertine dei casi Detective sono generati con FLUX.1 [schnell] (Black Forest Labs), licenza Apache 2.0.")),
    (tr("Animazioni create con IA"), tr("Gli sfondi animati sono generati da una macchina con LTX-Video (Lightricks), LTXV Open Weights License; ognuno porta la scritta «Animazione creata con IA».")),
    (tr("Testi automatici del server"), tr("Traduzioni, diario di Surrexi, testi dei temi delle feste e proposte di indizi sono preparati con Cloudflare Workers AI usando Llama 3.1, Llama 3.3 e Llama 4 (Meta, Llama Community License: Built with Llama; Copyright © Meta Platforms, Inc. All Rights Reserved), Gemma (Google, Gemma Terms of Use, ai.google.dev/gemma/terms), Mistral Small 3.1 (Mistral AI, Apache 2.0), M2M100 (Meta, MIT) e BGE-M3 (BAAI, MIT).")),
    (tr("Codice dell’app"), tr("Allusive è scritto con Flutter (Google, licenza BSD) e pacchetti open source: l’elenco completo, con il testo di ogni licenza, è nel tasto qui sotto.")),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        appBar: AppBar(backgroundColor: Colors.transparent, title: Text(tr('Crediti e licenze'), style: serif(21))),
        body: Cosmo(scena: 'atlante', child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(firmaAllusive, style: serif(24)),
          const SizedBox(height: 8),
          Text(tr("Gli autori e le licenze dei dati, dei modelli, delle immagini e della musica usati nel gioco."),
              style: TextStyle(color: kSmorto, height: 1.4)),
          const SizedBox(height: 12),
          for (final (titolo, testo) in voci)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Pannello(
                padding: const EdgeInsets.all(14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    const Icon(Icons.auto_awesome_rounded, color: kOro, size: 15),
                    const SizedBox(width: 7),
                    Expanded(child: Text(titolo, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w800))),
                  ]),
                  const SizedBox(height: 5),
                  Text(testo, style: const TextStyle(color: kTesto, height: 1.4)),
                ]),
              ),
            ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: () async {
              final v = await VersioneApp.installata;
              if (!context.mounted) return;
              showLicensePage(context: context, applicationName: tr('Allusive'), applicationVersion: v?.completa, applicationLegalese: firmaAllusive);
            },
            child: Text(tr('Licenze dei componenti dell\'app')),
          ),
        ])),
      );
}
