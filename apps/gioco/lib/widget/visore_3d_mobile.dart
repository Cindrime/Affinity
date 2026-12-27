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

  /// Il GLB non passa attraverso un URL data: né una singola chiamata nativa
  /// da diversi MB. Il codice iniettato riceve solo blocchi di base64.
  Future<void> carica(String base64) async {
    final controller = _controller;
    if (controller == null) return;
    const passo = 64 * 1024;
    await controller.runJavaScript('void(window._glb = [])');
    for (var i = 0; i < base64.length; i += passo) {
      if (_chiuso) return;
      final fine = (i + passo).clamp(0, base64.length);
      final blocco = jsonEncode(base64.substring(i, fine));
      await controller.runJavaScript('void(window._glb.push($blocco))');
    }
    if (!_chiuso) {
      await controller.runJavaScript(
        'void(window.allusive3d.load(window._glb.join(""))); window._glb = null; void 0;',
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
