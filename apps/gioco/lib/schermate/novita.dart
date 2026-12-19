import '../widget/stato_vuoto.dart';
import 'package:flutter/material.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

class SchermataNovita extends StatelessWidget {
  final List<String> voci;
  const SchermataNovita({super.key, required this.voci});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        body: Cosmo(
            scena: 'atlante',
            child: SafeArea(
                child: Column(children: [
              Padding(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 2),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 620),
                      child: TestataScena(
                          arte: 'lanterne',
                          child: Row(children: [
                            const BackButton(),
                            Expanded(
                                child: Semantics(
                                    header: true,
                                    child:
                                        Text(tr('Novità'), style: serif(23)))),
                          ])))),
              Expanded(
                  child: Center(
                      child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: voci.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: StatoVuoto.informativo(
                            arte: 'lanterne',
                            frase: tr('Nessun messaggio per ora.')))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: voci.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => Pannello(
                          opaco: true,
                          child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                    padding: const EdgeInsets.only(right: 12),
                                    child: Text('${i + 1}'.padLeft(2, '0'),
                                        style: serif(20, color: kOroChiaro))),
                                Expanded(
                                    child: Text(voci[i],
                                        style: const TextStyle(
                                            color: kTesto,
                                            fontSize: 16,
                                            height: 1.45))),
                              ]),
                        ),
                      ),
              ))),
            ]))),
      );
}
