import 'package:flutter/material.dart';
import '../servizi/lingua.dart';
import '../tema.dart';

class SchermataNovita extends StatelessWidget {
  final List<String> voci;
  const SchermataNovita({super.key, required this.voci});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: kInchiostro,
        appBar: AppBar(title: Text(tr('Novità'), style: serif(23))),
        body: Cosmo(
            scena: 'atlante',
            child: SafeArea(
                child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: voci.isEmpty
                    ? SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Pannello(
                            child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.mark_email_read_outlined, size: 38, color: kOro),
                          const SizedBox(height: 12),
                          Text(tr('Nessun messaggio per ora.'), textAlign: TextAlign.center, style: serif(20)),
                        ])))
                    : ListView.separated(
                        padding: const EdgeInsets.all(16),
                        itemCount: voci.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 12),
                        itemBuilder: (_, i) => Pannello(
                          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Padding(
                                padding: EdgeInsets.only(top: 3, right: 10),
                                child: Icon(Icons.auto_awesome_rounded, color: kOroChiaro, size: 17)),
                            Expanded(child: Text(voci[i], style: const TextStyle(color: kTesto, fontSize: 16, height: 1.45))),
                          ]),
                        ),
                      ),
              ),
            ))),
      );
}
