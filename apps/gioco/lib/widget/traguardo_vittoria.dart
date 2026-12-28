import '../servizi/lingua.dart';
import 'vittorie_astrali.dart';

typedef SerieVinta = ({int vittorie, int recordPrima, int bonus});
typedef MondoVinto = ({
  bool completato,
  int stelle,
  int mancanti,
  bool apreBoss,
});

/// Una sola riga al posto della ripetizione del numero di tentativi.
/// Le soglie arrivano dai salvataggi del percorso o della serie, mai da una
/// stima calcolata sui premi del riepilogo.
typedef TraguardoVittoria = ({String? riga, Impresa? gesto, String? accento});

TraguardoVittoria traguardoVittoria({
  required Impresa? impresa,
  required bool astrali,
  required bool premio,
  SerieVinta? serie,
  int? sogliaBonus,
  MondoVinto? mondo,
}) {
  final n = serie?.vittorie ?? 0;
  final record =
      serie != null && serie.recordPrima > 0 && n > serie.recordPrima;
  final gesto = !astrali
      ? null
      : impresa == Impresa.ultimoSecondo
          ? impresa
          : mondo?.completato == true
              ? Impresa.mondo
              : record
                  ? Impresa.record
                  : impresa;
  // La cometa ha già il suo attacco al tocco. Al termine della scia
  // sostituiamo il normale accento XP, senza sommare due stacchi.
  final accento = switch (gesto) {
    Impresa.ultimoSecondo => 'scia_6',
    Impresa.mondo => 'grado',
    Impresa.record => 'raro',
    _ => premio ? 'costellazione' : null,
  };

  String? didascalia() {
    if (n > 0 && serie != null) {
      final cifra = tr('Serie {n}', {'n': n});
      final guadagno =
          serie.bonus > 0 ? '+${tr('{n} monete', {'n': serie.bonus})}' : null;
      if (astrali && record) {
        final titolo = tr('Serie record · {n}', {'n': n});
        return guadagno == null ? titolo : '$titolo · $guadagno';
      }
      if (guadagno != null) return '$cifra · $guadagno';
      if (astrali && n == serie.recordPrima) {
        return tr('Serie {n} · ancora una per il record', {'n': n});
      }
      if (astrali && sogliaBonus != null && sogliaBonus > n) {
        return tr(
            'Serie {n} · bonus a {soglia}', {'n': n, 'soglia': sogliaBonus});
      }
      return cifra;
    }
    if (!astrali) return null;
    if (mondo != null) {
      if (mondo.completato) {
        if (mondo.mancanti == 0) return tr('Mondo completo · forziere pronto');
        if (mondo.apreBoss) return tr('Mondo completo · boss sbloccato');
        return tr('Mondo completo');
      }
      if (mondo.mancanti == 0) return tr('Forziere pronto');
      if (mondo.mancanti == 1) return tr('Manca una stella al forziere');
      if (mondo.mancanti > 1 && mondo.mancanti <= 5) {
        return tr('Altre {n} stelle per il forziere', {'n': mondo.mancanti});
      }
    }
    return switch (gesto) {
      Impresa.ultimoSecondo => tr('All’ultimo secondo!'),
      Impresa.record => tr('Il tuo miglior tempo recente'),
      Impresa.cometa => tr('Al primo colpo'),
      _ => null,
    };
  }

  return (riga: didascalia(), gesto: gesto, accento: accento);
}
