import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Solo la pagina locale inclusa nell'app. La sua Content Security Policy
/// permette le immagini interne al GLB e impedisce richieste verso la rete.
class Superficie3D {
  WebViewController? _controller;
  bool _chiuso = false;

  Future<Widget> apri(
      String html, String descrizione, ValueChanged<String> ricevi,
      {required bool passiva}) async {
    final controller = WebViewController();
    _controller = controller;
    await controller.setNavigationDelegate(NavigationDelegate(
      onNavigationRequest: (richiesta) {
        final locale = richiesta.url.isEmpty || richiesta.url == 'about:blank';
        return locale
            ? NavigationDecision.navigate
            : NavigationDecision.prevent;
      },
      onWebResourceError: (errore) {
        if (errore.isForMainFrame == true) ricevi('error');
      },
    ));
    await controller.setBackgroundColor(const Color(0x00000000));
    await controller.setJavaScriptMode(JavaScriptMode.unrestricted);
    if (_chiuso) return const SizedBox.shrink();
    await controller.addJavaScriptChannel(
      'Visore3D',
      onMessageReceived: (messaggio) => ricevi(messaggio.message),
    );
    if (_chiuso) return const SizedBox.shrink();
    await controller.loadHtmlString(html);
    return WebViewWidget(
      controller: controller,
      gestureRecognizers: passiva
          ? const {}
          : {
              Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
            },
    );
  }

  /// Un solo blocco di 48 KiB (64 KiB in base64) per chiamata al canale.
  /// La vista decodifica ogni blocco direttamente nella posizione finale.
  Future<void> carica(Uint8List dati, Future<bool> Function() attiva) async {
    final controller = _controller;
    if (controller == null) return;
    const passo = 48 * 1024;
    await controller.runJavaScript(
      'void(window._glb = window.allusive3d.chunks(${dati.length}))',
    );
    for (var i = 0; i < dati.length; i += passo) {
      if (!await attiva() || _chiuso) return;
      final fine = (i + passo).clamp(0, dati.length);
      final blocco = base64Encode(Uint8List.sublistView(dati, i, fine));
      // L'alfabeto base64 non contiene virgolette o caratteri di escape.
      await controller.runJavaScript('void(window._glb.push("$blocco"))');
    }
    if (await attiva() && !_chiuso) {
      await controller.runJavaScript(
        'void(window.allusive3d.load(window._glb.finish())); window._glb = null; void 0;',
      );
    }
  }

  Future<void> comando(String comando) async {
    await _controller?.runJavaScript(
      'void(window.allusive3d.command(${jsonEncode(comando)}))',
    );
  }

  Future<void> chiudi() async {
    _chiuso = true;
    final controller = _controller;
    _controller = null;
    if (controller == null) return;
    try {
      await controller.runJavaScript(
        'window._glb = null; if (window.allusive3d) window.allusive3d.dispose(); void 0;',
      );
    } catch (_) {
      // La piattaforma può aver già smontato la vista.
    }
    try {
      await controller.removeJavaScriptChannel('Visore3D');
    } catch (_) {
      // La creazione del canale può essere stata interrotta.
    }
  }
}
