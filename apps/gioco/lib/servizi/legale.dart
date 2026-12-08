import 'package:url_launcher/url_launcher.dart';

import 'lingua.dart';

/// Pagine legali (privacy, termini, supporto) pubblicate dal Worker in /legale/.
/// Italiano in /legale/<tipo>.html, le altre lingue in /legale/<lingua>/<tipo>.html.
const kSitoLegale = 'https://affinity.sascau1607.workers.dev/legale';

String indirizzoLegale(String tipo, [String? lingua]) {
  final l = lingua ?? Lingua.codice.value;
  return l == 'it' ? '$kSitoLegale/$tipo.html' : '$kSitoLegale/$l/$tipo.html';
}

Future<void> apriPaginaLegale(String tipo) =>
    launchUrl(Uri.parse(indirizzoLegale(tipo)), mode: LaunchMode.inAppBrowserView);
