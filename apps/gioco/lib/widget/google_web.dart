import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_web/web_only.dart' as google;
import '../servizi/account.dart' show kGoogleWebClientId;
import '../servizi/lingua.dart';

Widget pulsanteGoogleWeb(ValueChanged<String> entra) => _GoogleWeb(entra);

class _GoogleWeb extends StatefulWidget {
  final ValueChanged<String> entra;
  const _GoogleWeb(this.entra);
  @override
  State<_GoogleWeb> createState() => _GoogleWebState();
}

class _GoogleWebState extends State<_GoogleWeb> {
  late final StreamSubscription<GoogleSignInAccount?> _accesso;
  Widget? _pulsante;
  bool _visibile = false;

  @override
  void initState() {
    super.initState();
    final client =
        GoogleSignIn(clientId: kGoogleWebClientId, scopes: const ['email']);
    _accesso = client.onCurrentUserChanged.listen((account) async {
      final token = (await account?.authentication)?.idToken;
      if (mounted && token != null) widget.entra(token);
    });
    unawaited(_prepara(client));
  }

  Future<void> _prepara(GoogleSignIn client) async {
    // Anche una risposta negativa conferma che il servizio è pronto.
    // Se il browser lo blocca, gli altri metodi restano disponibili.
    try {
      await client.isSignedIn();
    } catch (_) {
      return;
    }
    if (!mounted) return;
    setState(() {
      _pulsante = google.renderButton(
          configuration: google.GSIButtonConfiguration(
        locale: Lingua.locale.toLanguageTag(),
        text: google.GSIButtonText.continueWith,
      ));
    });
    // Il widget ufficiale mostra un segnaposto inglese nel suo primo frame.
    // Montiamolo una volta sola, senza ricrearlo a ogni cambio di sfondo.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) setState(() => _visibile = true);
    });
  }

  @override
  void dispose() {
    _accesso.cancel();
    super.dispose();
  }

  // Lo spazio è già riservato: quando Google risponde, «Gioca subito» non si sposta
  // sotto il dito o il mouse di chi sta per premerlo.
  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: Offstage(
          offstage: !_visibile,
          child: Center(heightFactor: 1, child: _pulsante),
        ),
      );
}
