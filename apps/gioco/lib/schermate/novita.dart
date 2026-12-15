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
        body: SafeArea(
            child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: voci.length,
          separatorBuilder: (_, __) => const SizedBox(height: 12),
          itemBuilder: (_, i) => Pannello(
              child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(voci[i],
                style:
                    const TextStyle(color: kTesto, fontSize: 16, height: 1.4)),
          )),
        )),
      );
}
