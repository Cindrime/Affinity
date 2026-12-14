import 'dart:async';
import 'dart:io';
import 'package:affinity/main.dart';
import 'package:affinity/servizi/dati.dart';
import 'package:affinity/tema.dart';
import 'package:affinity/widget/avvio_allusive.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Fondo scuro prima del caricamento e dietro lo splash', (t) async {
    const colore = Color(0xFF0D1020);
    expect(temaAffinity.scaffoldBackgroundColor.computeLuminance(), lessThan(.02));
    final configurazione = File('pubspec.yaml').readAsStringSync().split('flutter_native_splash:\n').last;
    expect(configurazione, contains('image: ${AvvioAllusive.simbolo}'));
    expect(File(RegExp(r'background_image: (\S+)').firstMatch(configurazione)!.group(1)!).existsSync(), isTrue);
    await t.pumpWidget(AffinityApp(gioco: Completer<Gioco>().future));
    await t.pump();
    final avvio = find.byType(AvvioAllusive);
    final sfondo = find.byWidgetPredicate((w) => w is ColoredBox && w.color == colore);
    expect(find.ancestor(of: avvio, matching: sfondo), findsWidgets);
    expect(find.descendant(of: avvio, matching: sfondo), findsWidgets);
    await t.pumpWidget(const SizedBox.shrink());
    await t.pump(const Duration(seconds: 5));
  });
}
