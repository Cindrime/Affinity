import '../widget/scena_destinazione.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../tema.dart';
import '../versione.dart';
import '../servizi/lingua.dart';

bool _visoreAggiunto = false;

/// Il visore 3D è una pagina inclusa nell'app: Flutter non ne conosce la licenza da solo.
void _aggiungiVisore3D() {
  if (_visoreAggiunto) return;
  _visoreAggiunto = true;
  LicenseRegistry.addLicense(() => Stream.value(const LicenseEntryWithLineBreaks(['three.js'], _licenzaThree)));
}

const _licenzaThree = '''The MIT License

Copyright © 2010-2025 three.js authors

Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.''';

/// Crediti e licenze (rivisti l'8/12/2026): le attribuzioni richieste dalle licenze dei dati, dei modelli,
/// delle immagini e della musica, più l'elenco automatico delle licenze dei componenti Flutter.
/// Tenere allineato con CREDITI.txt e con le pagine legali (strumenti/legale/testi.py).
class SchermataCrediti extends StatelessWidget {
  const SchermataCrediti({super.key});

  static List<(String, String)> get voci => <(String, String)>[
    (tr("Musica e suoni"), tr("Musica originale composta per Allusive con i campioni strumentali di VSCO 2 Community Edition (Versilian Studios e collaboratori), CC0 1.0.")),
    (tr("Musica creata con IA"), tr("Alcuni brani di sottofondo sono creati con intelligenza artificiale (Suno, abbonamento con uso commerciale) e arrivano dal server.")),
    (tr("Caratteri tipografici"), tr("DM Sans e Cormorant Garamond, SIL Open Font License 1.1.")),
    (tr("Parole e vettori nelle 6 lingue"), tr("Frequenze e vettori delle parole addestrati da noi con fastText (Facebook AI Research, licenza MIT) su testi della Leipzig Corpora Collection, CC BY. D. Goldhahn, T. Eckart, U. Quasthoff, «Building Large Monolingual Dictionaries at the Leipzig Corpora Collection: From 100 to 200 Languages», LREC 2012.")),
    (tr("Frasi usate per creare gli enigmi"), tr("Tatoeba (tatoeba.org), contributori di Tatoeba, CC BY 2.0 FR; UD Italian-MarkIT (Paccosi, Palmero Aprosio, Tonelli), CC BY 4.0.")),
    (tr("Tutte le parole"), tr("Parole contate e confrontate da noi su testi web di FineWeb e FineWeb-2 (Hugging Face, da Common Crawl), licenza ODC-BY 1.0; nomi di cose, luoghi e persone da Wikidata, CC0 1.0.")),
    (tr("Relazioni tra le parole"), tr("MultiWordNet (Fondazione Bruno Kessler), CC BY 3.0; Princeton WordNet 3.0, licenza WordNet.")),
    (tr("Paesi, capitali e comuni"), tr("Alcuni indizi contengono informazioni da «countries» di mledoze (github.com/mledoze/countries), disponibile con licenza Open Database License (ODbL) 1.0; «comuni-italiani» di Michele Locati, dati ISTAT, licenza CC BY 4.0.")),
    (firmaSurrexi, tr("Mira, la guida di Allusive, è basata su un modello linguistico della famiglia Qwen (© Alibaba Cloud, licenza Apache 2.0), modificato con un nostro ulteriore addestramento, e gira sui nostri server con llama.cpp (licenza MIT). Allusive non è affiliato né sponsorizzato da Alibaba Cloud.")),
    (tr("Immagini create con IA"), tr("Carte, sfondi, temi delle feste, premi e copertine dei casi Detective sono generati con FLUX.1 [schnell] (Black Forest Labs), licenza Apache 2.0.")),
    (tr("Animazioni create con IA"), tr("Gli sfondi animati sono generati da una macchina con LTX-Video (Lightricks), LTXV Open Weights License; ognuno porta la scritta «Animazione creata con IA».")),
    (tr("Testi automatici del server"), tr("Traduzioni, diario di Mira, testi dei temi delle feste e proposte di indizi sono preparati con Cloudflare Workers AI usando Mistral Small 3.1 (Mistral AI) e Qwen3 30B A3B (Alibaba Cloud), entrambi con licenza Apache 2.0, M2M100 (Meta, MIT) e BGE-M3 (BAAI, MIT).")),
    (tr("Codice dell’app"), tr("Allusive è scritto con Flutter (Google, licenza BSD) e pacchetti open source: l’elenco completo, con il testo di ogni licenza, è nel tasto qui sotto.")),
  ];

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        body: Cosmo(scena: 'atlante', child: SafeArea(child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: TestataScena(arte: 'atlante', child: Row(children: [
                const BackButton(),
                Expanded(child: Semantics(header: true, child: Text(tr('Crediti e licenze'), style: serif(21)))),
              ])),
            ),
          ),
          Expanded(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: ListView(padding: const EdgeInsets.all(16), children: [
          ScenaDestinazione(arte: kImgArte('atlante'), altezzaArte: 64,
            child: Column(children: [
          Text(firmaAllusive, style: serif(21, spacing: .025), textAlign: TextAlign.center),
          const SizedBox(height: 5),
          Text(tr("Gli autori e le licenze dei dati, dei modelli, delle immagini e della musica usati nel gioco."),
              textAlign: TextAlign.center, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.4)),
          ])),
          const SizedBox(height: 12),
          Pannello(opaco: true, padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              for (final (i, (titolo, testo)) in voci.indexed) ...[
                  if (i != 0) const Divider(height: 24, color: kBordoOro),
                  Row(children: [
                    Icon(switch (i) {
                      0 || 1 => Icons.music_note_rounded,
                      2 => Icons.text_fields_rounded,
                      3 || 4 || 5 => Icons.menu_book_rounded,
                      6 => Icons.public_rounded,
                      7 => Icons.record_voice_over_rounded,
                      8 || 9 => Icons.palette_outlined,
                      _ => Icons.code_rounded,
                    }, color: kOro, size: 17),
                    const SizedBox(width: 7),
                    Expanded(child: Semantics(header: true, child: Text(titolo, style: const TextStyle(color: kOroChiaro, fontWeight: FontWeight.w700)))),
                  ]),
                  const SizedBox(height: 5),
                  Text(testo, style: const TextStyle(color: kTesto, fontSize: 14, height: 1.48)),
              ],
            ]),
          ),
          const SizedBox(height: 6),
          OutlinedButton(
            onPressed: () async {
              final v = await VersioneApp.installata;
              if (!context.mounted) return;
              _aggiungiVisore3D();
              showLicensePage(context: context, applicationName: tr('Allusive'), applicationVersion: v?.completa, applicationLegalese: firmaAllusive);
            },
            child: Text(tr('Licenze dei componenti dell\'app')),
          ),
          ])))),
        ]))),
      );
}
