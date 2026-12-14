import 'package:motore_gioco/motore_gioco.dart';
import 'package:test/test.dart';

void main() {
  const base = {
    'version': 1,
    'situazioni': {
      'apertura': {
        'nova': ['Originale'],
        'loki': {
          'deciso': ['Prima']
        },
      },
    },
  };
  const nuove = {
    'apertura': {
      'nova': [
        {'it': 'Nuova', 'en': 'New'}
      ],
      'loki': {
        'deciso': ['Dopo']
      },
    },
  };
  String frase(CatalogoCoach c, String nome) =>
      c.frasi('apertura', nome).single['it']!;

  test('Correzioni storiche e versione uno mantengono la precedenza', () {
    for (final fonte in [
      nuove,
      {'situazioni': nuove},
      {'version': 1, ...nuove},
      {'versione': 1, 'situazioni': nuove},
      {'version': 1, 'versione': 1, 'situazioni': nuove},
    ]) {
      final c = CatalogoCoach.da(base, fonte);
      expect(frase(c, 'nova'), 'Nuova');
      expect(frase(c, 'loki'), 'Dopo');
    }
  });

  test('Versioni non supportate non sostituiscono le frasi incluse', () {
    for (final v in [0, 2, '1', 1.0, null, false, {}]) {
      for (final intestazione in [
        {'version': v},
        {'versione': v},
        {'version': 1, 'versione': v},
        {'version': v, 'versione': 1}
      ]) {
        final fonte = {...intestazione, 'situazioni': nuove};
        final c = CatalogoCoach.da(base, fonte);
        expect(frase(c, 'nova'), 'Originale');
        expect(frase(c, 'loki'), 'Prima');
        expect(CatalogoCoach.da(fonte).tutte, isEmpty);
      }
    }
  });

  test('Un contenitore nullo non diventa una correzione in formato storico',
      () {
    final c = CatalogoCoach.da(base, {'situazioni': null, ...nuove});
    expect(frase(c, 'nova'), 'Originale');
  });

  test('Correzioni vuote non creano situazioni né cancellano frasi', () {
    final c = CatalogoCoach.da(base, {
      'apertura': {
        'nova': [
          '  ',
          {'it': ' ', 'en': 'Text'}
        ],
        'loki': {
          'deciso': [
            {'it': 'Valida', 'en': '  '}
          ]
        },
      },
      'vuota': {
        'nova': [' ']
      },
    });
    expect(c.situazioni, ['apertura']);
    expect(frase(c, 'nova'), 'Originale');
    expect(c.frasi('apertura', 'loki').single, {'it': 'Valida'});
  });
}
