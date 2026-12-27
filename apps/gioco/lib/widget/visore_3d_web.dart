import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/widgets.dart';
import 'package:web/web.dart' as web;

/// Il documento srcdoc ha origine opaca (sandbox senza allow-same-origin).
/// Accettiamo solo messaggi provenienti dalla sua specifica finestra.
class Superficie3D {
  web.HTMLIFrameElement? _frame;
  StreamSubscription<web.MessageEvent>? _messaggi;
  bool _chiuso = false;

  Future<Widget> apri(
      String html, String descrizione, ValueChanged<String> ricevi,
      {required bool passiva}) async {
    return HtmlElementView.fromTagName(
      tagName: 'iframe',
      onElementCreated: (elemento) {
        if (_chiuso) return;
        final frame = elemento as web.HTMLIFrameElement;
        unawaited(_messaggi?.cancel());
        _frame = frame;
        _messaggi = web.window.onMessage.listen((evento) {
          final origine = frame.contentWindow;
          if (_chiuso ||
              frame != _frame ||
              origine == null ||
              !origine.strictEquals(evento.source).toDart ||
              evento.origin != 'null') {
            return;
          }
          final dati = evento.data;
          if (dati.typeofEquals('string')) ricevi((dati as JSString).toDart);
        });
        frame
          ..title = descrizione
          ..setAttribute('sandbox', 'allow-scripts')
          ..setAttribute('referrerpolicy', 'no-referrer')
          ..style.cssText =
              'display:block;border:0;width:100%;height:100%;touch-action:none'
          ..srcdoc = html.toJS;
        if (passiva) {
          frame.style.pointerEvents = 'none';
          frame.tabIndex = -1;
          frame.setAttribute('aria-hidden', 'true');
        }
      },
    );
  }

  void _invia(String dati) {
    // Solo '*' raggiunge un iframe con origine opaca. La finestra destinataria
    // è quella creata sopra, priva di accesso al DOM del genitore.
    _frame?.contentWindow?.postMessage(dati.toJS, '*'.toJS);
  }

  Future<void> carica(String base64) async => _invia('load:$base64');

  Future<void> comando(String comando) async => _invia('command:$comando');

  Future<void> chiudi() async {
    _chiuso = true;
    _invia('dispose');
    _frame = null;
    await _messaggi?.cancel();
  }
}
