import 'lingua.dart';

// Alcuni endpoint restituiscono JSON valido con il dettaglio del gateway nel
// campo errore. Non propagare quei dettagli nei dialoghi o nelle notifiche.
final _tecnico = RegExp(
  r'(?:^\s*\d{3}\s*$|\bHTTP\s+\d{3}\b|\b\w*(?:Exception|Error):|'
  r'\bJSON Parse error\b|\bStack trace:|<!DOCTYPE\s|<html\b|'
  r'^\s*#\d+\s+.*\bpackage:)',
  caseSensitive: false,
  multiLine: true,
);

String messaggioServizio(Object? valore) {
  if (valore is! String || valore.trim().isEmpty) {
    return tr('Errore del server.');
  }
  final rete = tr('Nessuna connessione con il server. Riprova tra poco.');
  if (valore.startsWith('$rete\n[')) return rete;
  if (_tecnico.hasMatch(valore)) return tr('Errore del server.');
  return valore;
}
